/// 二级评论模型 - 匹配后端 getSubComments 接口返回格式
class SubComment {
  /// 二级评论ID（后端字段名：subcomment_id）
  final String? id;
  final String content;
  final String commentUsername;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final int likes;

  const SubComment({
    this.id,
    required this.content,
    required this.commentUsername,
    required this.createdAt,
    this.updatedAt,
    this.likes = 0,
  });

  factory SubComment.fromJson(Map<String, dynamic> json) {
    return SubComment(
      // 后端字段名是 subcomment_id
      id: json['subcomment_id']?.toString(),
      content: json['content']?.toString() ?? '',
      commentUsername: json['comment_username']?.toString() ?? '',
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
      updatedAt: json['updated_at']?.toString().isNotEmpty == true
          ? DateTime.tryParse(json['updated_at'].toString())
          : null,
      likes: json['likes'] is int
          ? json['likes']
          : int.tryParse(json['likes']?.toString() ?? '0') ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'subcomment_id': id,
      'content': content,
      'comment_username': commentUsername,
      'created_at': createdAt.toIso8601String(),
      if (updatedAt != null) 'updated_at': updatedAt!.toIso8601String(),
      'likes': likes,
    };
  }

  SubComment copyWith({
    String? id,
    String? content,
    String? commentUsername,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? likes,
  }) {
    return SubComment(
      id: id ?? this.id,
      content: content ?? this.content,
      commentUsername: commentUsername ?? this.commentUsername,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      likes: likes ?? this.likes,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SubComment && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    return 'SubComment(id: $id, commentUsername: $commentUsername, content: $content)';
  }
}
