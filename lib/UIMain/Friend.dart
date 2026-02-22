import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../Model/FriendModel.dart';
import '../appConfig.dart';

class FriendPage extends StatefulWidget {
  final String email;

  const FriendPage({super.key, required this.email});

  @override
  FriendPageState createState() => FriendPageState();
}

class FriendPageState extends State<FriendPage> {
  final List<FriendModel> _friendList = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    fetchFriends();
  }

  // ===============================
  // Reusable SnackBar (Clean)
  // ===============================
  void _showMessage(String message, {Color color = Colors.red}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  // ===============================
  // Fetch Friends
  // ===============================
  Future<void> fetchFriends() async {
    setState(() => _isLoading = true);

    try {
      final response = await http.get(
        Uri.parse('${AppConfig.baseURL}/${widget.email}'),
        headers: {"Content-Type": "application/json"},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as List;

        _friendList
          ..clear()
          ..addAll(
            data.map((json) {
              final friend = FriendModel.fromJson(json);
              friend.followText = friend.friendStatus;
              return friend;
            }),
          );

        _sortFriends();
      } else {
        _showMessage("Server Error: ${response.statusCode}");
      }
    } catch (e) {
      _showMessage("Connection Error");
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // ===============================
  // Sort Friends
  // ===============================
  void _sortFriends() {
    _friendList.sort((a, b) {
      const priority = {
        "Follow Back": 1,
        "Friend": 2,
        "Following": 3,
        "Follow": 4,
      };

      return (priority[a.friendStatus] ?? 5)
          .compareTo(priority[b.friendStatus] ?? 5);
    });
  }

  // ===============================
  // Follow
  // ===============================
  Future<void> _follow(String emailFollowing) async {
    try {
      final response = await http.post(
        Uri.parse('${AppConfig.baseURL}/follow'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "emailFollower": widget.email,
          "emailFollowing": emailFollowing,
          "isFriend": false,
        }),
      );

      if (response.statusCode == 200 ||
          response.statusCode == 201) {
        _showMessage("Followed successfully", color: Colors.green);
      } else {
        _showMessage("Failed to follow");
      }
    } catch (e) {
      _showMessage("Connection Error");
    } finally {
      await fetchFriends();
    }
  }

  // ===============================
  // Unfollow
  // ===============================
  Future<void> _unFollow(String emailFollowing) async {
    try {
      final response = await http.delete(
        Uri.parse('${AppConfig.baseURL}/unFollow'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "emailFollower": widget.email,
          "emailFollowing": emailFollowing,
        }),
      );

      if (response.statusCode == 200 ||
          response.statusCode == 201) {
        _showMessage("Unfollowed", color: Colors.green);
      } else {
        _showMessage("Failed to unfollow");
      }
    } catch (e) {
      _showMessage("Connection Error");
    } finally {
      await fetchFriends();
    }
  }

  // ===============================
  // Build UI
  // ===============================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Friends & Followers'),
        centerTitle: true,
        automaticallyImplyLeading: false,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _friendList.isEmpty
          ? const Center(child: Text("No friends found"))
          : RefreshIndicator(
        onRefresh: fetchFriends,
        child: ListView.builder(
          padding: const EdgeInsets.all(15),
          itemCount: _friendList.length,
          itemBuilder: (context, index) {
            final friend = _friendList[index];

            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                border: Border.all(
                    color: const Color(0xffF0E9E9)),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor:
                    Colors.grey.shade300,
                    backgroundImage:
                    friend.profile != null
                        ? MemoryImage(
                        friend.profile!)
                        : null,
                    child: friend.profile == null
                        ? const Icon(Icons.person,
                        color: Colors.white)
                        : null,
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: Text(
                      friend.username,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight:
                        FontWeight.bold,
                      ),
                    ),
                  ),
                  if (friend.emailFollowing !=
                      widget.email)
                    _buildFollowButton(friend),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  // ===============================
  // Follow Button Widget
  // ===============================
  Widget _buildFollowButton(FriendModel friend) {
    final isFriend = friend.friendStatus == "Friend";

    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor:
        isFriend ? Colors.black : Colors.blue,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      onPressed: () async {
        if (friend.followText == "Follow" ||
            friend.followText == "Follow Back") {
          await _follow(friend.emailFollowing);
        } else {
          await _unFollow(friend.emailFollowing);
        }
      },
      child: Text(
        friend.followText,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}