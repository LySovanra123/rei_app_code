import 'dart:convert';
import 'dart:typed_data';

class CommentUserModel {
  final String email;
  final String username;
  final Uint8List profile;

  CommentUserModel({
    required this.email,
    required this.username,
    required this.profile,
  });

  factory CommentUserModel.fromJson(Map<String, dynamic> json) {
    return CommentUserModel(
      email: json['emailDTO'],
      username: json['usernameDTO'],
      profile: json['profileDTO'] != null
          ? base64Decode(json['profileDTO'])
          : Uint8List(0),
    );
  }
}
