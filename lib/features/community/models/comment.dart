/// 评论模型 - 匹配后端API返回格式
class Comment {
  final String? id;
  final String content;
  final String commentUsername;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final int likes;
  final String? userAvatar;
  final String? region;

  const Comment({
    this.id,
    required this.content,
    required this.commentUsername,
    required this.createdAt,
    this.updatedAt,
    this.likes = 0,
    this.userAvatar,
    this.region,
  });

  factory Comment.fromJson(Map<String, dynamic> json) {
    return Comment(
      id: json['id']?.toString(),
      content: json['content']?.toString() ?? '',
      commentUsername: json['comment_username']?.toString() ?? '',
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
      // 注意：后端返回的字段名是 update_at（无 d），不是 updated_at
      updatedAt: json['update_at']?.toString().isNotEmpty == true
          ? DateTime.tryParse(json['update_at'].toString())
          : null,
      likes: json['likes'] is int
          ? json['likes']
          : int.tryParse(json['likes']?.toString() ?? '0') ?? 0,
      userAvatar: json['user_avatar']?.toString(),
      region: json['region']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'content': content,
      'comment_username': commentUsername,
      'created_at': createdAt.toIso8601String(),
      if (updatedAt != null) 'updated_at': updatedAt!.toIso8601String(),
      'likes': likes,
      if (userAvatar != null) 'user_avatar': userAvatar,
      if (region != null) 'region': region,
    };
  }

  Comment copyWith({
    String? id,
    String? content,
    String? commentUsername,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? likes,
    String? userAvatar,
    String? region,
  }) {
    return Comment(
      id: id ?? this.id,
      content: content ?? this.content,
      commentUsername: commentUsername ?? this.commentUsername,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      likes: likes ?? this.likes,
      userAvatar: userAvatar ?? this.userAvatar,
      region: region ?? this.region,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Comment && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    return 'Comment(id: $id, commentUsername: $commentUsername, content: $content)';
  }
}
