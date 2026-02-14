import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:learn9/pageSupport/Post_Edit.dart';

import '../Model/CommentModel.dart';
import '../Model/CommentUserModel.dart';
import '../Model/PostModel.dart';
import '../appConfig.dart';
import '../pageSupport/ExpandableText.dart';
import '../pageSupport/fullImage.dart';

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

  // Fetch posts and follow status
  Future<void> getDataPost() async {
    try {
      final response = await http.get(
        Uri.parse('${AppConfig.baseURL}/getDataPost'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final List data = jsonDecode(response.body);
        postList = data.map((e) => PostModel.fromJson(e)).toList();

        // Check follow status for each post
        for (var post in postList) {
          String status = await checkFollowStatus(post.email);

          if (status == "Follow") {
            post.isFollow = false;
            post.isFriend = false;
            post.followText = "Follow";
          } else if (status == "Following") {
            post.isFollow = true;
            post.isFriend = false;
            post.followText = "Following";
          } else if (status == "Friend") {
            post.isFollow = true;
            post.isFriend = true;
            post.followText = "Friend";
          } else if (status == "Follow Back") {
            post.isFollow = false;
            post.isFriend = true;
            post.followText = "Follow Back";
          }

          post.isLiked = await checkIfUserLiked(post.post_Id);
          post.tempLikeCount = post.like; // optional, for display
        }
        postList.sort((a, b) => b.dataOfPost.compareTo(a.dataOfPost));
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error : Server')));
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  // Example helper function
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

  // Decode Base64 for images
  Uint8List? decodeImage(String? base64Str) {
    if (base64Str == null || base64Str.isEmpty) return null;
    try {
      return base64Decode(base64Str);
    } catch (_) {
      return null;
    }
  }

  // Follow a user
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
      if (response.statusCode == 200 || response.statusCode == 201) {
        final Map<String, dynamic> message = jsonDecode(response.body);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message['Message'])));
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error : Server")));
    }
  }

  // Unfollow a user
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
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Unfollowed')));
      } else {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to unfollow')));
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error : Server")));
    }
  }

  // Check if following/friend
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
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error : Server")));
    }
    return "Follow";
  }

  ///Show Dialog Confirm Delete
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

  ///delete Post
  Future<void> _deletePost(int post_id) async {
    try {
      final response = await http.delete(
        Uri.parse('${AppConfig.baseURL}/deletePost'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"postId_DTO": post_id.toString()}),
      );
      await Future.delayed(const Duration(milliseconds: 3));
      getDataPost();
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error : Server")));
    }
  }

  ///report post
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
        final Map<String, dynamic> data = await jsonDecode(response.body);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(data['Message'])));
      } else {
        final Map<String, dynamic> data = await jsonDecode(response.body);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(data['Message'])));
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error : Server")));
    }
  }

  ///like
  Future<bool> likePost(PostModel post) async {
    final response = await http.post(
      Uri.parse('${AppConfig.baseURL}/like'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'postId_DTO': post.post_Id, 'email_DTO': widget.email}),
    );

    if (response.statusCode == 200) {
      return true; // liked successfully
    } else {
      print('Error: ${response.body}');
      return false;
    }
  }

  ///add comment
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
        print("Failed to add comment: ${response.body}");
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error : Server")));
    }
  }

  ///getUserComment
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

  ///API Edit and Delete Comment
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
        final Map<String, dynamic> data = await jsonDecode(response.body);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(data['Message'])));
      } else {
        final Map<String, dynamic> data = await jsonDecode(response.body);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(data['Message'])));
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error : Server")));
    }
  }

  Future<void> _deleteCommentApi(CommentModel comment) async {
    try {
      final response = await http.delete(
        Uri.parse('${AppConfig.baseURL}/deleteComment/${comment.commentId}'),
      );
      if (response.statusCode == 200) {
        final Map<String, dynamic> data = await jsonDecode(response.body);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(data['Message'])));
      } else {
        final Map<String, dynamic> data = await jsonDecode(response.body);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(data['Message'])));
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error : Server")));
    }
  }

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

  ///delete Comment Function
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
                            post.email == widget.email))...[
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
                                        onTap: () async {
                                          if (post.followText == "Follow" ||
                                              post.followText ==
                                                  "Follow Back") {
                                            await _follow(post.email);
                                            await getDataPost();
                                          } else if (post.followText ==
                                                  "Following" ||
                                              post.followText == "Friend") {
                                            await _unFollow(post.email);
                                            await getDataPost();
                                          }

                                          // Refresh status after API call
                                          String status =
                                              await checkFollowStatus(
                                                post.email,
                                              );
                                          setState(() {
                                            if (status == "Follow") {
                                              post.isFollow = false;
                                              post.isFriend = false;
                                              post.followText = "Follow";
                                            } else if (status == "Following") {
                                              post.isFollow = true;
                                              post.isFriend = false;
                                              post.followText = "Following";
                                            } else if (status == "Friend") {
                                              post.isFollow = true;
                                              post.isFriend = true;
                                              post.followText = "Friend";
                                            } else if (status ==
                                                "Follow Back") {
                                              post.isFollow = false;
                                              post.isFriend = true;
                                              post.followText = "Follow Back";
                                            }
                                          });
                                        },

                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 6,
                                          ),
                                          child: Text(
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
                                  builder: (_) => FullImage(imageBytes: imageBytes),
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
                    ]
                );
              },
            ),
    );
  }
}
