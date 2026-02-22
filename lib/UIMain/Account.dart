import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../Model/CommentModel.dart';
import '../Model/CommentUserModel.dart';
import '../Model/PostModel.dart';
import '../Model/UserModel.dart';
import '../SupportPage/Post_Edit.dart';
import '../SupportPage/Setting.dart';
import '../SupportPage/edit_Information.dart';
import '../appConfig.dart';

class AccountPage extends StatefulWidget {
  final String email;
  final String fullName;
  Uint8List? profile;

  AccountPage({
    super.key,
    required this.email,
    required this.fullName,
    required this.profile,
  });

  @override
  AccountPageState createState() => AccountPageState();
}

class AccountPageState extends State<AccountPage> {
  int? indexSelect = 0;

  // Loading states
  bool isLoadingPost = false;
  bool isLoadingUser = false;

  // Data
  Uint8List? profile;
  List<PostModel> posts = [];
  Map<String, CommentUserModel> commentUsers = {};
  UserModel? _mapUser;
  int countFriend = 0;
  int countPost = 0;

  // =================== COMMON HELPERS ===================

  void _showMessage(String message, {Color color = Colors.red}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _setLoadingPost(bool value) {
    if (mounted) setState(() => isLoadingPost = value);
  }

  void _setLoadingUser(bool value) {
    if (mounted) setState(() => isLoadingUser = value);
  }

  // =================== INIT ===================

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    await Future.wait([
      getYourPost(),
      getUserInformation(),
      getCountFriend(),
      getCountPost(),
    ]);
  }

  //=================GET DATA POST===================

  Future<void> getYourPost() async {
    setState(() => isLoadingPost = true);

    try {
      final response = await http.post(
        Uri.parse('${AppConfig.baseURL}/getYourPost'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"emailPost_DTO": widget.email}),
      );

      if (response.statusCode == 200) {
        final List data = jsonDecode(response.body);

        final loadedPosts = data.map((e) => PostModel.fromJson(e)).toList();
        for (var post in loadedPosts) {
          post.isLiked = await checkIfUserLiked(post.post_Id);
          post.tempLikeCount = post.like; // optional, for display
        }

        loadedPosts.sort((a, b) => b.dataOfPost.compareTo(a.dataOfPost));

        if (mounted) {
          setState(() {
            posts = loadedPosts;
            if (posts.isNotEmpty && posts.first.profile.isNotEmpty) {
              profile = posts.first.profile;
            }
          });
        }
      } else {
        _showMessage("Failed to load posts");
      }
    } catch (e) {
      _showMessage("Network error");
    } finally {
      _setLoadingPost(false);
    }
  }

  //=====================Check Like==========================

  Future<bool> checkIfUserLiked(int postId) async {
    final response = await http.get(
      Uri.parse(
        '${AppConfig.baseURL}/checkLike?postId_DTO=$postId&email_DTO=${widget.email}',
      ),
      headers: {'Content-Type': 'application/json'},
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['isLiked'] ?? false;
    } else {
      return false;
    }
  }

  //=======================GET INFORMATION USER=========================

  Future<void> getUserInformation() async {
    setState(() => isLoadingUser = true);
    try {
      final response = await http.get(
        Uri.parse('${AppConfig.baseURL}/user/${widget.email}'),
        headers: {"Content-Type": "application/json"},
      );

      if (response.statusCode == 200) {
        final jsonMap = jsonDecode(response.body) as Map<String, dynamic>;

        setState(() {
          _mapUser = UserModel.fromJson(jsonMap);
        });

      } else {
        _showMessage('Failed get information');
      }
    } catch (e) {
      _showMessage("Network error");
    } finally {
      _setLoadingUser(false);
    }
  }

  //===================GET COUNT FRIEND=================

  Future<void> getCountFriend() async {
    try {
      final response = await http.get(
        Uri.parse('${AppConfig.baseURL}/friend/Count/${widget.email}'),
        headers: {"Content-Type": "application/json"},
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        final friend = jsonDecode(response.body);
        countFriend = friend['count'];
      } else {
        _showMessage("Failed to get friend");
      }
    } catch (e) {
      _showMessage("Network error");
    } finally {
      _setLoadingUser(false);
    }
  }

  //Get count posts
  Future<void> getCountPost() async {
    try {
      final response = await http.get(
        Uri.parse('${AppConfig.baseURL}/post/Count/${widget.email}'),
        headers: {"Content-Type": "application/json"},
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        final post = jsonDecode(response.body);
        countPost = post['count'];
      } else {
        _showMessage('Failed to get Posts');
      }
    } catch (e) {
      _showMessage("Network error");
    } finally {
      _setLoadingUser(false);
    }
  }

  //=====================Show DELETE DIALOG==================

  Future<bool?> showDeleteConfirm(BuildContext context) {
    return showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Delete Post?"),
          content: const Text(
            "This action cannot be undone. Are you sure you want to delete this post?",
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(context, true),
              child: const Text("Delete"),
            ),
          ],
        );
      },
    );
  }

  //=====================DELETE POST==================

  Future<void> _deletePost(int post_id) async {
    try {
      final response = await http.delete(
        Uri.parse('${AppConfig.baseURL}/deletePost'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"postId_DTO": post_id.toString()}),
      );
      await Future.delayed(const Duration(milliseconds: 3));
      getYourPost();
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  //=========================LIKE POST=====================

  Future<bool> likePost(PostModel post) async {
    final response = await http.post(
      Uri.parse('${AppConfig.baseURL}/like'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'postId_DTO': post.post_Id, 'email_DTO': widget.email}),
    );

    if (response.statusCode == 200) {
      return true; // liked successfully
    } else {
      _showMessage('Failed Like');
      return false;
    }
  }

  //====================COMMENT=============================

  Future<void> _addComment(int postId, String commentText) async {
    try {
      final response = await http.post(
        Uri.parse('${AppConfig.baseURL}/comment'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "postId_DTO": postId,
          "emailUser_DTO": widget.email,
          "commentText_DTO": commentText,
        }),
      );

      if (response.statusCode != 200 && response.statusCode != 201) {
        _showMessage('Failed to Comment');
      }
    } catch (e) {
      _showMessage('Network Error');
    }
    finally{
      _setLoadingPost(false);
    }
  }

  //======================GET COMMENT==================

  Future<void> _getUserComment(String email) async {
    // Already loaded → skip
    if (commentUsers.containsKey(email)) return;

    final response = await http.get(
      Uri.parse('${AppConfig.baseURL}/UserComment?email=$email'),
      headers: {"Content-Type": "application/json"},
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      setState(() {
        commentUsers[email] = CommentUserModel.fromJson(data);
      });
    }
  }

  //==============================UPDATE COMMENT=====================

  Future<void> _updateCommentApi(CommentModel comment) async {
    try {
      await http.put(
        Uri.parse('${AppConfig.baseURL}/updateComment'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "commentId_DTO": comment.commentId, // make sure CommentModel has ID
          "commentText_DTO": comment.text,
        }),
      );
    } catch (e) {
      _showMessage('Failed Edit Comment');
    }finally{
      _setLoadingPost(false);
    }
  }


  //========================DELETE COMMENT====================

  Future<void> _deleteCommentApi(CommentModel comment) async {
    try {
      await http.delete(
        Uri.parse('${AppConfig.baseURL}/deleteComment/${comment.commentId}'),
      );
    } catch (e) {
      _showMessage('Failed Delete Comment');
    }
    finally{
      _setLoadingPost(false);
    }
  }


  //======================SHOW COMMENT==================

  void _showComments(PostModel post) async {
    // Load all users first
    for (var comment in post.comments) {
      await _getUserComment(comment.email);
    }

    TextEditingController commentController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Container(
            height: MediaQuery.of(context).size.height * 0.6,
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                const Text(
                  "Comments",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const Divider(),

                /// Comment List
                Expanded(
                  child: post.comments.isEmpty
                      ? const Center(child: Text("No comments yet"))
                      : ListView.builder(
                          itemCount: post.comments.length,
                          itemBuilder: (context, index) {
                            CommentModel comment = post.comments[index];
                            CommentUserModel? user =
                                commentUsers[comment.email];

                            return Container(
                              margin: const EdgeInsets.symmetric(vertical: 4),
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  CircleAvatar(
                                    radius: 16,
                                    backgroundColor: Colors.grey.shade300,
                                    backgroundImage:
                                        user != null && user.profile.isNotEmpty
                                        ? MemoryImage(user.profile)
                                        : null,
                                    child: user == null || user.profile.isEmpty
                                        ? const Icon(Icons.person, size: 16)
                                        : null,
                                  ),
                                  const SizedBox(width: 8),

                                  Expanded(
                                    child: Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: Colors.grey.shade300,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          /// Text Section (take available space)
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  user?.username ??
                                                      comment.email,
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 14,
                                                  ),
                                                ),
                                                const SizedBox(height: 8),
                                                Text(
                                                  comment.text,
                                                  style: const TextStyle(
                                                    fontSize: 13,
                                                  ),
                                                  softWrap: true,
                                                ),
                                              ],
                                            ),
                                          ),

                                          /// Menu Button
                                          if (user?.email == widget.email)
                                            PopupMenuButton<String>(
                                              icon: const Icon(
                                                Icons.more_horiz,
                                                size: 15,
                                              ),
                                              onSelected: (value) async {
                                                if (value == "edit") {
                                                  _editComment(comment, post);
                                                }

                                                if (value == "delete") {
                                                  _deleteComment(comment, post);
                                                }
                                              },
                                              itemBuilder: (context) {
                                                return const [
                                                  PopupMenuItem(
                                                    value: "edit",
                                                    child: Text("Edit"),
                                                  ),
                                                  PopupMenuItem(
                                                    value: "delete",
                                                    child: Text("Delete"),
                                                  ),
                                                ];
                                              },
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),

                /// Add Comment Box
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: commentController,
                        decoration: InputDecoration(
                          hintText: "Write a comment...",
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 15,
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.send, color: Colors.blue),
                      onPressed: () async {
                        if (commentController.text.isEmpty) return;

                        String text = commentController.text;

                        Navigator.pop(context);

                        setState(() {
                          post.comments.add(
                            CommentModel(
                              commentId: -1,
                              postId: post.post_Id,
                              email: widget.email,
                              text: text,
                            ),
                          );
                          post.tempCommentCount++;
                        });

                        await _addComment(post.post_Id, text);
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  ///edit Comment Function
  void _editComment(CommentModel comment, PostModel post) {
    TextEditingController editController = TextEditingController(
      text: comment.text,
    );

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Edit Comment"),
          content: TextField(
            controller: editController,
            maxLines: 3,
            decoration: const InputDecoration(hintText: "Edit your comment"),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: () async {
                String updatedText = editController.text;
                if (updatedText.isNotEmpty) {
                  setState(() {
                    comment.text = updatedText;
                  });
                  Navigator.pop(context);

                  // Call API to update comment in backend
                  await _updateCommentApi(comment);
                }
              },
              child: const Text("Save"),
            ),
          ],
        );
      },
    );
  }

  //=============================DELETE COMMENT FUNCTION==========================

  void _deleteComment(CommentModel comment, PostModel post) async {
    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Comment"),
        content: const Text("Are you sure you want to delete this comment?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Delete"),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() {
        post.comments.remove(comment);
        post.tempCommentCount--;
      });

      // Call API to delete comment in backend
      await _deleteCommentApi(comment);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool loadingMain = isLoadingPost || isLoadingUser;

    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 15),
        child: SingleChildScrollView(
          child: Column(
            children: [
              const SizedBox(height: 30),

              // Profile
              CircleAvatar(
                radius: 50,
                backgroundColor: const Color(0xffDAE6E6),
                backgroundImage:
                    widget.profile != null && widget.profile!.isNotEmpty
                    ? MemoryImage(widget.profile!)
                    : null,
                child: widget.profile == null || widget.profile!.isEmpty
                    ? const Icon(Icons.person, size: 65, color: Colors.blue)
                    : null,
              ),

              const SizedBox(height: 10),

              Text(
                widget.fullName,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 30,
                ),
              ),

              const SizedBox(height: 10),

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _Counter(title: "Friends", value: "$countFriend"),
                  const SizedBox(width: 45),
                  _Counter(title: "Posts", value: "$countPost"),
                ],
              ),

              const SizedBox(height: 15),

              // Bio (SAFE)
              Text(
                _mapUser?.bio ?? "Loading...",
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w400,
                ),
              ),

              const SizedBox(height: 10),

              // Tabs
              Row(
                children: [
                  _TabButton(
                    title: "Your Post",
                    selected: indexSelect == 0,
                    onTap: () => setState(() => indexSelect = 0),
                  ),
                  _TabButton(
                    title: "Person Details",
                    selected: indexSelect == 1,
                    onTap: () => setState(() => indexSelect = 1),
                  ),
                ],
              ),

              const SizedBox(height: 10),

              // Loading indicator
              if (loadingMain)
                const Padding(
                  padding: EdgeInsets.all(20),
                  child: CircularProgressIndicator(),
                )
              else if (indexSelect == 0)
                _buildPostTab()
              else
                _buildPersonDetailsTab(),
            ],
          ),
        ),
      ),
    );
  }

  // ------------------- TAB 0 (Posts) -------------------
  Widget _buildPostTab() {
    if (posts.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(20),
        child: Text("No posts found"),
      );
    }

    return Column(
      children: posts.map((post) {
        Uint8List? imageBytes;
        if (post.imagePost.isNotEmpty) {
          try {
            imageBytes = base64Decode(post.imagePost);
          } catch (_) {
            imageBytes = null;
          }
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 10),
            Container(
              height: 60,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: const Color(0xffF0E9E9)),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundImage: post.profile.isNotEmpty
                        ? MemoryImage(post.profile)
                        : null,
                    child: post.profile.isEmpty
                        ? const Icon(Icons.person)
                        : null,
                  ),
                  const SizedBox(width: 15),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        post.name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        "${post.dataOfPost.day}/${post.dataOfPost.month}/${post.dataOfPost.year}",
                        style: const TextStyle(
                          color: Colors.black45,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.more_horiz),
                    onSelected: (value) async {
                      if (value == "edit") {
                        final updated = await Navigator.push<bool>(
                          context,
                          MaterialPageRoute(
                            builder: (context) => PostEdit(
                              postId: post.post_Id,
                              profile: post.profile!,
                              username: widget.fullName,
                              textPost: post.textPost,
                              imagePost: post.imagePost,
                              privacy: post.privacy,
                            ),
                          ),
                        );

                        if (updated == true) {
                          await getYourPost(); // refresh after edit
                        }
                      }

                      if (value == "delete") {
                        bool? confirm = await showDeleteConfirm(context);
                        if (confirm == true) {
                          _deletePost(post.post_Id);
                        }
                      }
                    },
                    itemBuilder: (context) {
                      return const [
                        PopupMenuItem(value: "edit", child: Text("Edit")),
                        PopupMenuItem(value: "delete", child: Text("Delete")),
                      ];
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            if (imageBytes != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(
                  imageBytes,
                  width: double.infinity,
                  height: MediaQuery.of(context).size.width,
                  fit: BoxFit.cover,
                ),
              ),
            const SizedBox(height: 10),
            if (post.textPost.isNotEmpty)
              Text(post.textPost, style: const TextStyle(fontSize: 14)),
            const SizedBox(height: 10),
            Row(
              children: [
                GestureDetector(
                  onTap: () async {
                    setState(() {
                      post.isLiked = !post.isLiked;
                      post.tempLikeCount += post.isLiked ? 1 : -1;
                    });

                    // call backend
                    try {
                      await likePost(post);
                    } catch (_) {
                      // revert changes if API fails
                      post.isLiked = !post.isLiked;
                      post.tempLikeCount += post.isLiked ? 1 : -1;
                    }
                  },
                  child: Row(
                    children: [
                      Text('${post.tempLikeCount}'),
                      const SizedBox(width: 3),
                      Icon(
                        post.isLiked ? Icons.favorite : Icons.favorite_border,
                        color: post.isLiked ? Colors.red : Colors.red,
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 20),
                // COMMENT
                GestureDetector(
                  onTap: () {
                    _showComments(post);
                  },
                  child: Row(
                    children: [
                      Text("${post.tempCommentCount}"),
                      const SizedBox(width: 3),
                      const Icon(Icons.comment, color: Colors.blue),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 30),
          ],
        );
      }).toList(),
    );
  }

  // ------------------- TAB 1 (Person Details) -------------------
  Widget _buildPersonDetailsTab() {
    if (_mapUser == null) {
      return const Center(child: Text("No user data"));
    }

    return Padding(
      padding: const EdgeInsets.all(5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.symmetric(horizontal: 20, vertical: 15),
            width: double.infinity,
            decoration: BoxDecoration(
              color: Color(0xffE1E6F2),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "Gender",
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
                const Divider(),
                const SizedBox(height: 15),
                Text(
                  _mapUser?.gender ?? "Loading...",
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w100,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 20, vertical: 15),
            width: double.infinity,
            decoration: BoxDecoration(
              color: Color(0xffE1E6F2),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "Date of Birth",
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
                const Divider(),
                const SizedBox(height: 15),
                Text(
                  "${_mapUser!.dateOfBirth.year}-${_mapUser!.dateOfBirth.month.toString().padLeft(2, '0')}-${_mapUser!.dateOfBirth.day.toString().padLeft(2, '0')}",
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w100,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 20, vertical: 15),
            width: double.infinity,
            decoration: BoxDecoration(
              color: Color(0xffE1E6F2),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "Address",
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
                const Divider(),
                const SizedBox(height: 15),
                Text(
                  _mapUser!.address,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w100,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),
          _PersonDetailButton(
            title: "Edit Information",
            onTap: () async {
              final updated = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => EditInformation(
                    email: widget.email,
                    bio: _mapUser!.bio,
                    gender: _mapUser!.gender,
                    address: _mapUser!.address,
                    dateOfBirth: _mapUser!.dateOfBirth,
                  ),
                ),
              );

              // Refresh parent if update happened
              if (updated == true) {
                getUserInformation();
                getCountPost();
                getYourPost();
              }
            },
          ),

          const SizedBox(height: 10),
          _PersonDetailButton(
            title: "Settings",
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => Setting(email: widget.email),
                ),
              );
            },
          ),
          const SizedBox(height: 10),
          _PersonDetailButton(
            title: "Logout",
            onTap: () {
              Navigator.pushNamedAndRemoveUntil(
                context,
                '/register',
                (route) => false,
              );
            },
          ),
          const SizedBox(height: 15),
        ],
      ),
    );
  }
}

class _Counter extends StatelessWidget {
  final String title;
  final String value;
  const _Counter({required this.title, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        Text(title, style: const TextStyle(color: Colors.black45)),
      ],
    );
  }
}

class _TabButton extends StatelessWidget {
  final String title;
  final bool selected;
  final VoidCallback onTap;

  const _TabButton({
    required this.title,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onTap,
      child: Text(
        title,
        style: TextStyle(
          fontSize: 15,
          color: selected ? Colors.blue : Colors.black,
          fontWeight: selected ? FontWeight.bold : FontWeight.normal,
        ),
      ),
    );
  }
}

class _PersonDetailButton extends StatelessWidget {
  final String title;
  final VoidCallback onTap;

  const _PersonDetailButton({
    super.key,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        alignment: Alignment.center,
        height: 35,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: Color(0xff86A4AD),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
