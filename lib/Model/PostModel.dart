import 'dart:convert';
import 'dart:typed_data';

import 'CommentModel.dart';

class PostModel {
  final int post_Id;
  final String email;
  final String name;
  final String textPost;
  final String privacy;
  final String imagePost;
  final int like;
  final DateTime dataOfPost;
  final Uint8List profile;

  bool isFollow;
  bool isFriend;
  bool isLoadingFollow = false;
  String followText;

  bool isLiked;
  int tempLikeCount;

  int tempCommentCount; // number of comments
  List<CommentModel> comments;
  bool showComments; // list of comments

  PostModel({
    required this.post_Id,
    required this.email,
    required this.name,
    required this.textPost,
    required this.privacy,
    required this.imagePost,
    required this.like,
    required this.dataOfPost,
    required this.profile,
    this.isFollow = false,
    this.isFriend = false,
    this.followText = "Follow",
    this.isLiked = false,
    int? tempLikeCount,
    int? tempCommentCount,
    List<CommentModel>? comments,
    this.showComments = false,
  }) : tempLikeCount = tempLikeCount ?? like,
       tempCommentCount = tempCommentCount ?? 0,
       comments = comments ?? [];

  factory PostModel.fromJson(Map<String, dynamic> json) {
    List<CommentModel> commentList = [];
    if (json['comments_DTO'] != null && json['comments_DTO'] is List) {
      commentList = List<CommentModel>.from(
        json['comments_DTO'].map((e) => CommentModel.fromJson(e)),
      );
    }

    return PostModel(
      post_Id: json['postId_DTO'] ?? 0,
      email: json['emailPost_DTO'] ?? '',
      name: json['username_DTO'] ?? '',
      textPost: json['textPost_DTO'] ?? '',
      privacy: json['privacy_DTO'] ?? '',
      imagePost: json['imagePost_DTO'] ?? '',
      like: json['like_DTO'] ?? 0,
      profile: json['profile_DTO'] != null
          ? base64Decode(json['profile_DTO'])
          : Uint8List(0),
      dataOfPost:
      DateTime.tryParse(json['dateOfPost_DTO'] ?? '') ?? DateTime.now(),
      tempCommentCount: json['commentCount_DTO'] ?? 0,
      comments: commentList,
      // NEW: isLiked from API
      isLiked: json['isLiked'] ?? false,
      // NEW: tempLikeCount defaults to like
      tempLikeCount: json['like_DTO'] ?? 0,
    );
  }

}
