import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../Model/CommentModel.dart';
import '../Model/CommentUserModel.dart';
import '../Model/PostModel.dart';
import '../SupportPage/ExpandableText.dart';
import '../SupportPage/Post_Edit.dart';
import '../SupportPage/fullImage.dart';
import '../appConfig.dart';

class HomePage extends StatefulWidget {
  final String email;
  final String fullName;

  const HomePage({super.key, required this.email, required this.fullName});

  @override
  HomePageState createState() => HomePageState();
}

class HomePageState extends State<HomePage> {
  List<PostModel> postList = [];
  Map<String, CommentUserModel> commentUsers = {};

  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    getDataPost();
  }

  //=========================SHOW MESSAGE===========================

  void showMessage(String message, {bool isError = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  // ================FETCH POSTS AND FOLLOW STATUS======================

  Future<void> getDataPost() async {
    setState(() {
      isLoading = true;
    });

    try {
      final response = await http.get(
        Uri.parse('${AppConfig.baseURL}/getDataPost'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final List data = jsonDecode(response.body);
        postList = data.map((e) => PostModel.fromJson(e)).toList();

        // Fetch follow status and like status concurrently for each post
        for (var post in postList) {
          try {
            final status = await checkFollowStatus(post.email);

            switch (status) {
              case "Following":
                post.isFollow = true;
                post.isFriend = false;
                post.followText = "Following";
                break;
              case "Friend":
                post.isFollow = true;
                post.isFriend = true;
                post.followText = "Friend";
                break;
              case "Follow Back":
                post.isFollow = false;
                post.isFriend = true;
                post.followText = "Follow Back";
                break;
              default:
                post.isFollow = false;
                post.isFriend = false;
                post.followText = "Follow";
            }

            post.isLiked = await checkIfUserLiked(post.post_Id);
            post.tempLikeCount = post.like;
          } catch (e) {
            // If one post fails, continue with others
            showMessage(
              "Failed to fetch follow/like for ${post.name}",
              isError: true,
            );
          }
        }

        // Sort posts by date (descending)
        postList.sort((a, b) => b.dataOfPost.compareTo(a.dataOfPost));
      } else {
        showMessage("Failed to load posts", isError: true);
      }
    } catch (e) {
      showMessage("Server error", isError: true);
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  //===========================CHECK LIKE===========================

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

  //========================Decode Base64 for images=========================

  Uint8List? decodeImage(String? base64Str) {
    if (base64Str == null || base64Str.isEmpty) return null;

    try {
      if (base64Str.contains(',')) {
        base64Str = base64Str.split(',').last;
      }
      return base64Decode(base64Str.trim());
    } catch (e) {
      debugPrint("Decode error: $e");
      return null;
    }
  }

  //============================FOLLOW USER=======================

  Future<void> _follow(String email) async {
    try {
      final response = await http.post(
        Uri.parse('${AppConfig.baseURL}/follow'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "emailFollower": widget.email,
          "emailFollowing": email,
          "isFriend": false,
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 || response.statusCode == 201) {
        showMessage(data['Message'] ?? "Followed");
      } else {
        showMessage(data['Message'] ?? "Failed to follow", isError: true);
      }
    } catch (e) {
      showMessage("Server error", isError: true);
    }
  }

  //============================UNFOLLOW USERS==============================

  Future<void> _unFollow(String email) async {
    try {
      final response = await http.delete(
        Uri.parse('${AppConfig.baseURL}/unFollow'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "emailFollower": widget.email,
          "emailFollowing": email,
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        showMessage("Unfollowed", isError: false);
      } else {
        showMessage("Failed to unfollow", isError: true);
      }
    } catch (e) {
      showMessage("Server error", isError: true);
    }
  }

  //==========================CHECK FOLLOWING AND FRIEND========================

  Future<String> checkFollowStatus(String email) async {
    try {
      final response = await http.post(
        Uri.parse('${AppConfig.baseURL}/existsFollow'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "emailFollower": widget.email,
          "emailFollowing": email,
        }),
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        return data['status'] ?? "Follow";
      }
    } catch (e) {
      showMessage("Server error", isError: true);
    }
    return "Follow";
  }

  //===========================SHOW DELETE DIALOG========================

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

  //===========================DELETE POST===========================

  Future<void> _deletePost(int postId) async {
    try {
      await http.delete(
        Uri.parse('${AppConfig.baseURL}/deletePost'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"postId_DTO": postId.toString()}),
      );
      await Future.delayed(const Duration(milliseconds: 3));
      getDataPost();
    } catch (e) {
      showMessage("Server error", isError: true);
    }
  }

  //=============================REPORT POST==========================

  Future<void> _reportPost(int post_id) async {
    try {
      final response = await http.post(
        Uri.parse('${AppConfig.baseURL}/report'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "repostId_DTO": post_id,
          "emailRepost_DTO": widget.email,
        }),
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        showMessage('Report Successfully');
      } else {
        showMessage('Failed to report', isError: true);
      }
    } catch (e) {
      showMessage("Server error", isError: true);
    }
  }

  //==========================LIKE POST============================

  Future<bool> likePost(PostModel post) async {
    final response = await http.post(
      Uri.parse('${AppConfig.baseURL}/like'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'postId_DTO': post.post_Id, 'email_DTO': widget.email}),
    );

    if (response.statusCode == 200) {
      return true; // liked successfully
    } else {
      showMessage("Server error", isError: true);
      return false;
    }
  }

  //===========================ADD COMMENT==========================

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
        showMessage('Failed to comment');
      }
    } catch (e) {
      showMessage("Server error", isError: true);
    }
  }

  //=====================GET USER COMMENT========================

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

  //====================UPDATE COMMENT============================

  Future<void> _updateCommentApi(CommentModel comment) async {
    try {
      final response = await http.put(
        Uri.parse('${AppConfig.baseURL}/updateComment'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "commentId_DTO": comment.commentId, // make sure CommentModel has ID
          "commentText_DTO": comment.text,
        }),
      );
      if (response.statusCode == 200) {
        showMessage('Update Comment Successfully');
      } else {
        showMessage('Failed to Update Comment', isError: true);
      }
    } catch (e) {
      showMessage("Server error", isError: true);
    }
  }

  //===========================DELETE COMMENT========================

  Future<void> _deleteCommentApi(CommentModel comment) async {
    try {
      final response = await http.delete(
        Uri.parse('${AppConfig.baseURL}/deleteComment/${comment.commentId}'),
      );
      if (response.statusCode == 200) {
        showMessage('Delete Comment Successfully');
      } else {
        showMessage('Failed to Delete Comment',isError: true);
      }
    } catch (e) {
      showMessage("Server error", isError: true);
    }
  }

  //==============================SHOW COMMENT==========================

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

                //===========================ROW ADD COMMENT=============================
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

  //===========================EDIT COMMENT FUNCTION==============================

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

  //=======================DELETE COMMENT FUNCTION========================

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
    return Scaffold(
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : postList.isEmpty
          ? const Center(child: Text("No posts found"))
          : ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 15),
              itemCount: postList.length,
              itemBuilder: (context, i) {
                final post = postList[i];
                final imageBytes = decodeImage(post.imagePost);

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 15),
                    if (post.privacy == "Public" ||
                        (post.privacy == "Private" &&
                            post.email == widget.email)) ...[
                      /// PROFILE ROW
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
                              backgroundColor: Colors.grey.shade300,
                              backgroundImage: post.profile != null
                                  ? MemoryImage(post.profile!)
                                  : null,
                              child: post.profile == null
                                  ? const Icon(
                                      Icons.person,
                                      color: Colors.white,
                                    )
                                  : null,
                            ),
                            const SizedBox(width: 15),
                            Expanded(
                              child: Row(
                                children: [
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        post.name,
                                        style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const Text(
                                        "Suggested for you",
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const Spacer(),

                                  // Follow button
                                  if (post.email != widget.email)
                                    Material(
                                      color: post.isFriend
                                          ? Colors.black
                                          : const Color(0xff357DE8),
                                      borderRadius: BorderRadius.circular(5),
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(5),
                                        onTap: post.isLoadingFollow
                                            ? null
                                            : () async {
                                                setState(() {
                                                  post.isLoadingFollow = true;
                                                });

                                                try {
                                                  // Call API based on current state
                                                  if (post.followText ==
                                                          "Follow" ||
                                                      post.followText ==
                                                          "Follow Back") {
                                                    await _follow(post.email);
                                                  } else {
                                                    await _unFollow(post.email);
                                                  }

                                                  // Get updated status
                                                  String status =
                                                      await checkFollowStatus(
                                                        post.email,
                                                      );

                                                  if (!mounted) return;

                                                  setState(() {
                                                    post.followText = status;
                                                    post.isFollow =
                                                        status == "Following" ||
                                                        status == "Friend";
                                                    post.isFriend =
                                                        status == "Friend" ||
                                                        status == "Follow Back";
                                                  });
                                                } catch (e) {
                                                  showMessage(
                                                    "Server error",
                                                    isError: true,
                                                  );
                                                } finally {
                                                  if (mounted) {
                                                    setState(() {
                                                      post.isLoadingFollow =
                                                          false;
                                                    });
                                                  }
                                                }
                                              },
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 6,
                                          ),
                                          child: post.isLoadingFollow
                                              ? const SizedBox(
                                                  height: 14,
                                                  width: 14,
                                                  child:
                                                      CircularProgressIndicator(
                                                        strokeWidth: 2,
                                                        color: Colors.white,
                                                      ),
                                                )
                                              : Text(
                                                  post.followText,
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 20),
                            if (post.email == widget.email)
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
                                      await getDataPost(); // refresh after edit
                                    }
                                  }

                                  if (value == "delete") {
                                    bool? confirm = await showDeleteConfirm(
                                      context,
                                    );
                                    if (confirm == true) {
                                      _deletePost(post.post_Id);
                                    }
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
                              )
                            else
                              PopupMenuButton<String>(
                                icon: const Icon(Icons.more_horiz),
                                onSelected: (value) {
                                  if (value == "report") {
                                    _reportPost(post.post_Id);
                                  }
                                },
                                itemBuilder: (context) {
                                  return const [
                                    PopupMenuItem(
                                      value: "report",
                                      child: Text("Report"),
                                    ),
                                  ];
                                },
                              ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 10),

                      /// POST IMAGE
                      if (imageBytes != null)
                        GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    FullImage(imageBytes: imageBytes),
                              ),
                            );
                          },
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.memory(
                              imageBytes,
                              width: double.infinity,
                              height: MediaQuery.of(context).size.width,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),

                      const SizedBox(height: 10),

                      /// POST TEXT
                      if (post.textPost.isNotEmpty)
                        ExpandableText(
                          text: post.textPost,
                          trimLines: 3,
                          style: const TextStyle(fontSize: 14),
                        ),

                      const SizedBox(height: 10),

                      /// ACTIONS
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          GestureDetector(
                            onTap: () async {
                              final oldLiked = post.isLiked;
                              final oldCount = post.tempLikeCount;

                              setState(() {
                                post.isLiked = !post.isLiked;
                                post.tempLikeCount += post.isLiked ? 1 : -1;
                              });

                              try {
                                bool success = await likePost(post);

                                if (!success) {
                                  setState(() {
                                    post.isLiked = oldLiked;
                                    post.tempLikeCount = oldCount;
                                  });
                                  showMessage("Like failed", isError: true);
                                }
                              } catch (_) {
                                setState(() {
                                  post.isLiked = oldLiked;
                                  post.tempLikeCount = oldCount;
                                });
                                showMessage("Server error", isError: true);
                              }
                            },
                            child: Row(
                              children: [
                                Text('${post.tempLikeCount}'),
                                const SizedBox(width: 3),
                                Icon(
                                  post.isLiked
                                      ? Icons.favorite
                                      : Icons.favorite_border,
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

                      const SizedBox(height: 15),
                      const Divider(),
                    ],
                  ],
                );
              },
            ),
    );
  }
}
