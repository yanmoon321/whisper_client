import 'sub_comment.dart';

/// 评论模型 - 匹配后端API返回格式
class Comment {
  /// 评论ID（后端字段名：comment_id）
  final String? id;
  final String content;
  final String commentUsername;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final int likes;
  final String? userAvatar;
  final String? region;

  /// 二级评论列表（本地维护，用于展开显示）
  final List<SubComment> subComments;

  /// 二级评论总数（用于显示"查看 x 条回复"）
  final int subCommentTotal;

  /// 是否已展开二级评论
  final bool isExpanded;

  /// 是否正在加载二级评论
  final bool isLoadingSubComments;

  const Comment({
    this.id,
    required this.content,
    required this.commentUsername,
    required this.createdAt,
    this.updatedAt,
    this.likes = 0,
    this.userAvatar,
    this.region,
    this.subComments = const [],
    this.subCommentTotal = 0,
    this.isExpanded = false,
    this.isLoadingSubComments = false,
  });

  factory Comment.fromJson(Map<String, dynamic> json) {
    // 解析二级评论数量（后端字段名：reply_count）
    final replyCount = json['reply_count'] is int
        ? json['reply_count']
        : int.tryParse(json['reply_count']?.toString() ?? '0') ?? 0;

    return Comment(
      // 后端字段名：comment_id
      id: json['comment_id']?.toString(),
      content: json['content']?.toString() ?? '',
      commentUsername: json['comment_username']?.toString() ?? '',
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
      // 后端字段名：update_at（无 d）
      updatedAt: json['update_at']?.toString().isNotEmpty == true
          ? DateTime.tryParse(json['update_at'].toString())
          : null,
      likes: json['likes'] is int
          ? json['likes']
          : int.tryParse(json['likes']?.toString() ?? '0') ?? 0,
      userAvatar: json['user_avatar']?.toString(),
      region: json['region']?.toString(),
      subCommentTotal: replyCount,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'comment_id': id,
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
    List<SubComment>? subComments,
    int? subCommentTotal,
    bool? isExpanded,
    bool? isLoadingSubComments,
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
      subComments: subComments ?? this.subComments,
      subCommentTotal: subCommentTotal ?? this.subCommentTotal,
      isExpanded: isExpanded ?? this.isExpanded,
      isLoadingSubComments: isLoadingSubComments ?? this.isLoadingSubComments,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! Comment) return false;
    return other.id == id &&
        other.isExpanded == isExpanded &&
        other.isLoadingSubComments == isLoadingSubComments &&
        other.subCommentTotal == subCommentTotal &&
        other.subComments.length == subComments.length &&
        other.likes == likes;
  }

  @override
  int get hashCode => Object.hash(
    id,
    isExpanded,
    isLoadingSubComments,
    subCommentTotal,
    subComments.length,
    likes,
  );

  @override
  String toString() {
    return 'Comment(id: $id, commentUsername: $commentUsername, content: $content)';
  }
}
