class CommentModel {
  final int commentId;
  final int postId;
  final String email;
  String text;

  CommentModel({
    required this.commentId,
    required this.postId,
    required this.email,
    required this.text,
  });

  factory CommentModel.fromJson(Map<String, dynamic> json) {
    return CommentModel(
      commentId: json['commentId_DTO'],
      postId: json['postId_DTO'] ?? 0,
      email: json['emailUser_DTO'] ?? '',
      text: json['commentText_DTO'] ?? '',
    );
  }

}
