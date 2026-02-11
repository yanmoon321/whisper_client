import 'post_card_data.dart';

/// 帖子可见性枚举
enum PostVisibility {
  public,
  private,
  friends;

  static PostVisibility fromString(String? value) {
    switch (value?.toLowerCase()) {
      case 'public':
        return PostVisibility.public;
      case 'private':
        return PostVisibility.private;
      case 'friends':
        return PostVisibility.friends;
      default:
        return PostVisibility.public;
    }
  }

  String toJson() => name;
}

/// 帖子状态枚举
enum PostStatus {
  publish,
  draft,
  archived;

  static PostStatus fromString(String? value) {
    switch (value?.toLowerCase()) {
      case 'publish':
        return PostStatus.publish;
      case 'draft':
        return PostStatus.draft;
      case 'archived':
        return PostStatus.archived;
      default:
        return PostStatus.draft;
    }
  }

  String toJson() => name;
}

/// 帖子类型枚举
enum PostType {
  post,
  group;

  static PostType fromString(String? value) {
    switch (value?.toLowerCase()) {
      case 'post':
        return PostType.post;
      case 'group':
        return PostType.group;
      default:
        return PostType.post;
    }
  }

  String toJson() => name;
}

/// 帖子附件简要信息（来自 getPosts 接口）
class PostAttachmentBrief {
  /// 文件名
  final String name;

  /// 文件 MIME 类型
  final String type;

  const PostAttachmentBrief({required this.name, required this.type});

  factory PostAttachmentBrief.fromJson(Map<String, dynamic> json) {
    return PostAttachmentBrief(
      name: json['name']?.toString() ?? '',
      type: json['type']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {'name': name, 'type': type};
}

/// 帖子模型 - 匹配后端API返回格式
class Post implements PostCardData {
  final String id;

  /// 作者显示名（后端字段：nickname）
  final String postUsername;

  /// 作者身份用户名（仅用于内部路径拼接/身份判断，不用于展示）
  final String? authorUsername;

  /// 用户 UUID
  final String? postUserUuid;

  final DateTime createdAt;
  final DateTime? updatedAt;
  final PostVisibility privilege;
  final String content;
  final PostStatus status;
  final String title;
  final String coverImage;
  final int attachmentCost;
  final int views;
  final int likes;
  final int favorites;
  final String? postPosition;
  final List<String> tags;

  /// 存储空间 UUID
  final String? storageUuid;

  /// 封面图宽度（像素）
  final int? coverWidth;

  /// 封面图高度（像素）
  final int? coverHeight;

  /// 附件简要信息列表（来自 getPosts 接口）
  final List<PostAttachmentBrief> attachments;

  // 前端扩展字段
  final String? authorAvatar;
  final PostType type;
  final String? duration;
  final int? price;

  const Post({
    required this.id,
    required this.postUsername,
    this.authorUsername,
    required this.createdAt,
    this.postUserUuid,
    this.updatedAt,
    this.privilege = PostVisibility.public,
    this.content = '',
    this.status = PostStatus.draft,
    this.title = '',
    this.coverImage = '',
    this.attachmentCost = 0,
    this.views = 0,
    this.likes = 0,
    this.favorites = 0,
    this.postPosition,
    this.tags = const [],
    this.storageUuid,
    this.coverWidth,
    this.coverHeight,
    this.attachments = const [],
    this.authorAvatar,
    this.type = PostType.post,
    this.duration,
    this.price,
  });

  /// 计算封面图宽高比（用于瀑布流布局）
  /// 返回 height/width，如果没有宽高信息则返回默认比例 1.25 (4:5)
  double get coverAspectRatio {
    if (coverWidth != null && coverHeight != null && coverWidth! > 0) {
      // 限制比例范围：0.75 (4:3 横图) 到 1.5 (2:3 竖图)
      final ratio = coverHeight! / coverWidth!;
      return ratio.clamp(0.75, 1.5);
    }
    return 1.25; // 默认 4:5 比例
  }

  factory Post.fromJson(Map<String, dynamic> json) {
    final nickname = json['nickname']?.toString().trim() ?? '';
    if (nickname.isEmpty) {
      throw const FormatException('getPosts item missing nickname');
    }

    return Post(
      id: json['id']?.toString() ?? '',
      postUsername: nickname,
      authorUsername: json['username']?.toString(),
      postUserUuid: json['post_user_uuid']?.toString(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
      updatedAt: json['updated_at']?.toString().isNotEmpty == true
          ? DateTime.tryParse(json['updated_at'].toString())
          : null,
      privilege: PostVisibility.fromString(json['privilege']?.toString()),
      content: json['content']?.toString() ?? '',
      status: PostStatus.fromString(json['status']?.toString()),
      title: json['title']?.toString() ?? '',
      coverImage: json['cover_image']?.toString() ?? '',
      attachmentCost: json['attachment_cost'] is int
          ? json['attachment_cost']
          : int.tryParse(json['attachment_cost']?.toString() ?? '0') ?? 0,
      views: json['views'] is int
          ? json['views']
          : int.tryParse(json['views']?.toString() ?? '0') ?? 0,
      likes: json['likes'] is int
          ? json['likes']
          : int.tryParse(json['likes']?.toString() ?? '0') ?? 0,
      favorites: json['favorites'] is int
          ? json['favorites']
          : int.tryParse(json['favorites']?.toString() ?? '0') ?? 0,
      postPosition: json['post_position']?.toString(),
      tags: _parseTags(json['tags']),
      storageUuid: json['storage_uuid']?.toString(),
      coverWidth: json['cover_width'] is int
          ? json['cover_width']
          : int.tryParse(json['cover_width']?.toString() ?? ''),
      coverHeight: json['cover_height'] is int
          ? json['cover_height']
          : int.tryParse(json['cover_height']?.toString() ?? ''),
      attachments: _parseAttachments(json['attachments']),
      authorAvatar: json['author_avatar']?.toString(),
      type: PostType.fromString(json['type']?.toString()),
      duration: json['duration']?.toString(),
      price: json['price'] is int
          ? json['price']
          : int.tryParse(json['price']?.toString() ?? ''),
    );
  }

  static List<PostAttachmentBrief> _parseAttachments(dynamic attachments) {
    if (attachments == null) return [];
    if (attachments is List) {
      return attachments
          .whereType<Map<String, dynamic>>()
          .map((e) => PostAttachmentBrief.fromJson(e))
          .toList();
    }
    return [];
  }

  static List<String> _parseTags(dynamic tags) {
    if (tags == null) return [];
    if (tags is List) {
      return tags.map((e) => e.toString()).toList();
    }
    if (tags is String && tags.isNotEmpty) {
      return tags
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }
    return [];
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nickname': postUsername,
      'username': authorUsername,
      'post_user_uuid': postUserUuid,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
      'privilege': privilege.toJson(),
      'content': content,
      'status': status.toJson(),
      'title': title,
      'cover_image': coverImage,
      'attachment_cost': attachmentCost,
      'views': views,
      'likes': likes,
      'favorites': favorites,
      'post_position': postPosition,
      'tags': tags.join(','),
      'storage_uuid': storageUuid,
      'cover_width': coverWidth,
      'cover_height': coverHeight,
      'attachments': attachments.map((e) => e.toJson()).toList(),
      'author_avatar': authorAvatar,
      'type': type.toJson(),
      'duration': duration,
      'price': price,
    };
  }

  Post copyWith({
    String? id,
    String? postUsername,
    String? authorUsername,
    String? postUserUuid,
    DateTime? createdAt,
    DateTime? updatedAt,
    PostVisibility? privilege,
    String? content,
    PostStatus? status,
    String? title,
    String? coverImage,
    int? attachmentCost,
    int? views,
    int? likes,
    int? favorites,
    String? postPosition,
    List<String>? tags,
    String? storageUuid,
    int? coverWidth,
    int? coverHeight,
    List<PostAttachmentBrief>? attachments,
    String? authorAvatar,
    PostType? type,
    String? duration,
    int? price,
  }) {
    return Post(
      id: id ?? this.id,
      postUsername: postUsername ?? this.postUsername,
      authorUsername: authorUsername ?? this.authorUsername,
      postUserUuid: postUserUuid ?? this.postUserUuid,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      privilege: privilege ?? this.privilege,
      content: content ?? this.content,
      status: status ?? this.status,
      title: title ?? this.title,
      coverImage: coverImage ?? this.coverImage,
      attachmentCost: attachmentCost ?? this.attachmentCost,
      views: views ?? this.views,
      likes: likes ?? this.likes,
      favorites: favorites ?? this.favorites,
      postPosition: postPosition ?? this.postPosition,
      tags: tags ?? this.tags,
      storageUuid: storageUuid ?? this.storageUuid,
      coverWidth: coverWidth ?? this.coverWidth,
      coverHeight: coverHeight ?? this.coverHeight,
      attachments: attachments ?? this.attachments,
      authorAvatar: authorAvatar ?? this.authorAvatar,
      type: type ?? this.type,
      duration: duration ?? this.duration,
      price: price ?? this.price,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Post && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    return 'Post(id: $id, title: $title, postUsername: $postUsername)';
  }

  // ==================== PostCardData 接口实现 ====================

  @override
  String get postId => id;

  @override
  String get postTitle => title;

  @override
  String get postAuthorName => postUsername;

  @override
  String? get postAuthorUsername => authorUsername;

  @override
  String? get postCoverImagePath => coverImage.isNotEmpty ? coverImage : null;

  @override
  String? get postStorageUuid => storageUuid;

  @override
  double get postCoverAspectRatio => coverAspectRatio;

  @override
  int get postViews => views;

  @override
  int get postLikes => likes;

  @override
  int get postAttachmentCost => attachmentCost;

  @override
  int? get postPrice => price;

  @override
  String? get postDuration => duration;

  @override
  List<PostAttachmentBrief> get postAttachments => attachments;

  @override
  String? get postAuthorAvatar => authorAvatar;

  @override
  bool get isPublicPost => false;

  @override
  bool get hasCoverImage =>
      coverImage.isNotEmpty &&
      storageUuid != null &&
      storageUuid!.isNotEmpty;

  // ==================== 详情页所需字段 ====================

  @override
  String get postContent => content;

  @override
  List<String> get postTags => tags;

  @override
  String? get postLocationName => postPosition;

  @override
  DateTime get postCreatedAt => createdAt;

  @override
  int? get postCoverWidth => coverWidth;

  @override
  int? get postCoverHeight => coverHeight;
}
