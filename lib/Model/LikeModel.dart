class Like {
  int id;
  int postId;
  String userEmail;

  Like({required this.id, required this.postId, required this.userEmail});

  factory Like.fromJson(Map<String, dynamic> json) => Like(
    id: json['id'],
    postId: json['post']['postId'],
    userEmail: json['user']['email'],
  );
}
