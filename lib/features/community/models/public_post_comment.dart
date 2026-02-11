/// 公共帖子评论模型
///
/// 来自 `/community/firstPagePostsComments` 接口
/// 支持一级评论和二级评论（通过 replyId 区分）
class PublicPostComment {
  /// 评论ID
  final String id;

  /// 帖子ID
  final String postId;

  /// 回复的评论ID（空字符串表示一级评论，有值表示二级评论）
  final String replyId;

  /// 评论用户名
  final String commentUser;

  /// 评论者 PeerID（暂不使用，保留字段）
  final String? commentPeer;

  /// 创建时间
  final DateTime createdAt;

  /// 点赞数
  final int likes;

  /// 评论内容（二级评论格式为 "@用户名 内容"）
  final String content;

  const PublicPostComment({
    required this.id,
    required this.postId,
    required this.replyId,
    required this.commentUser,
    this.commentPeer,
    required this.createdAt,
    required this.likes,
    required this.content,
  });

  /// 是否为一级评论
  bool get isTopLevel => replyId.isEmpty;

  /// 是否为二级评论（回复）
  bool get isReply => replyId.isNotEmpty;

  factory PublicPostComment.fromJson(Map<String, dynamic> json) {
    return PublicPostComment(
      id: json['id']?.toString() ?? '',
      postId: json['postid']?.toString() ?? '',
      replyId: json['replyid']?.toString() ?? '',
      commentUser: json['commentuser']?.toString() ?? '',
      commentPeer: json['commentpeer']?.toString(),
      createdAt: json['create_at'] != null
          ? DateTime.tryParse(json['create_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
      likes: json['likes'] is int
          ? json['likes']
          : int.tryParse(json['likes']?.toString() ?? '0') ?? 0,
      content: json['content']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'postid': postId,
      'replyid': replyId,
      'commentuser': commentUser,
      'commentpeer': commentPeer,
      'create_at': createdAt.toIso8601String(),
      'likes': likes,
      'content': content,
    };
  }

  @override
  String toString() {
    return 'PublicPostComment(id: $id, user: $commentUser, isReply: $isReply)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PublicPostComment && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
