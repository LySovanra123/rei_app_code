import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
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
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchFriends();
  }

  // Fetch friend/follow list from backend
  Future<void> fetchFriends() async {
    setState(() => isLoading = true);
    try {
      final response = await http.get(
        Uri.parse('${AppConfig.baseURL}/${widget.email}'),
        headers: {"Content-Type": "application/json"},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as List;
        _friendList.clear();
        for (var json in data) {
          FriendModel f = FriendModel.fromJson(json);
          f.followText = f.friendStatus; // initialize button text
          _friendList.add(f);
        }

        // Sort follow back -> friend -> others
        _friendList.sort((a, b) {
          if (a.friendStatus == "Follow Back" &&
              b.friendStatus != "Follow Back")
            return -1;
          if (a.friendStatus != "Follow Back" &&
              b.friendStatus == "Follow Back")
            return 1;
          if (a.friendStatus == "Friend" && b.friendStatus != "Friend")
            return -1;
          if (a.friendStatus != "Friend" && b.friendStatus == "Friend")
            return 1;
          return 0;
        });
      } else {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('${response.statusCode}')));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      setState(() => isLoading = false);
    }
  }

  // Follow API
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
      if (response.statusCode == 200 || response.statusCode == 201) {
        final msg = jsonDecode(response.body)['Message'];
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(msg)));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      await fetchFriends(); // refresh list
    }
  }

  // Unfollow API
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
      if (response.statusCode == 200 || response.statusCode == 201) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Unfollowed')));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      await fetchFriends(); // refresh list
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Friends & Followers'),
        automaticallyImplyLeading: false,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : _friendList.isEmpty
          ? const Center(child: Text("No friends found"))
          : ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 15),
              itemCount: _friendList.length,
              itemBuilder: (context, i) {
                final friend = _friendList[i];
                return Column(
                  children: [
                    // Friend row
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
                            backgroundImage: friend.profile != null
                                ? MemoryImage(friend.profile!)
                                : null,
                            child: friend.profile == null
                                ? const Icon(Icons.person, color: Colors.white)
                                : null,
                          ),
                          const SizedBox(width: 15),
                          Expanded(
                            child: Text(
                              friend.username,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          // Follow/Unfollow Button
                          if (friend.emailFollowing != widget.email)
                            InkWell(
                              onTap: () async {
                                if (friend.followText == "Follow" ||
                                    friend.followText == "Follow Back") {
                                  await _follow(friend.emailFollowing);
                                } else if (friend.followText == "Following" ||
                                    friend.followText == "Friend") {
                                  await _unFollow(friend.emailFollowing);
                                }
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: friend.friendStatus == "Friend"
                                      ? Colors.black
                                      : Colors.blue,
                                  borderRadius: BorderRadius.circular(5),
                                ),
                                child: Text(
                                  friend.followText,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 3),
                  ],
                );
              },
            ),
    );
  }
}
