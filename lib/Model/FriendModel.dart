import 'dart:convert';
import 'dart:typed_data';

class FriendModel {
  final String emailFollower;
  final String emailFollowing;
  final String username;
  final Uint8List? profile;
  String friendStatus; // Friend / Follow Back / Following
  String followText;   // Button text

  FriendModel({
    required this.emailFollower,
    required this.emailFollowing,
    required this.username,
    this.profile,
    required this.friendStatus,
  }) : followText = friendStatus;

  factory FriendModel.fromJson(Map<String, dynamic> json) {
    return FriendModel(
      emailFollower: json['emailFollower'],
      emailFollowing: json['emailFollowing'],
      username: json['username'],
      profile: json['profile'] != null ? base64Decode(json['profile']) : null,
      friendStatus: json['friendStatus'],
    );
  }
}
