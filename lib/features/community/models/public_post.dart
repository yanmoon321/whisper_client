import 'post.dart';
import 'post_card_data.dart';
import 'public_post_attachment.dart';

/// 公共帖子模型 - 来自 P2P 网络广播的帖子
///
/// 与本地帖子 [Post] 不同，公共帖子数据结构更简化，
/// 图片通过 localPath + imagenames 拼接路径下载
class PublicPost implements PostCardData {
  /// 帖子ID
  final String id;

  /// 作者用户名
  final String author;

  /// 标题
  final String title;

  /// 正文内容
  final String content;

  /// 点赞数
  final int likes;

  /// 浏览量
  final int views;

  /// 发送者 PeerID（暂不使用，保留字段）
  final String? sender;

  /// 本地存储路径（直接使用，不需要加前缀）
  final String localPath;

  /// 图片文件名列表（第一个为封面）
  final List<String> imageNames;

  /// 封面宽度
  final int? coverWidth;

  /// 封面高度
  final int? coverHeight;

  /// 接收时间
  final DateTime receivedAt;

  /// 附件列表（从 firstPagePostsAtts 接口获取，仅展示用）
  final List<PublicPostAttachment> attachments;

  /// 评论总数（从 firstPagePostsComments 接口获取）
  final int commentCount;

  const PublicPost({
    required this.id,
    required this.author,
    required this.title,
    this.content = '',
    this.likes = 0,
    this.views = 0,
    this.sender,
    required this.localPath,
    this.imageNames = const [],
    this.coverWidth,
    this.coverHeight,
    required this.receivedAt,
    this.attachments = const [],
    this.commentCount = 0,
  });

  /// 封面图文件名（第一张图片）
  String? get coverImageName => imageNames.isNotEmpty ? imageNames.first : null;

  /// 获取封面图的完整下载路径
  /// 格式: localPath/imagename（不加前导 /）
  String? get coverImagePath {
    if (coverImageName == null) return null;
    // 移除 localPath 开头的 / （如果有）
    final cleanPath = localPath.startsWith('/')
        ? localPath.substring(1)
        : localPath;
    if (cleanPath.endsWith('/')) {
      return '$cleanPath$coverImageName';
    }
    return '$cleanPath/$coverImageName';
  }

  /// 获取指定图片的完整下载路径
  String getImagePath(String imageName) {
    // 移除 localPath 开头的 / （如果有）
    final cleanPath = localPath.startsWith('/')
        ? localPath.substring(1)
        : localPath;
    if (cleanPath.endsWith('/')) {
      return '$cleanPath$imageName';
    }
    return '$cleanPath/$imageName';
  }

  /// 获取所有图片的完整下载路径列表
  List<String> get allImagePaths {
    return imageNames.map((name) => getImagePath(name)).toList();
  }

  /// 计算封面图宽高比（用于瀑布流布局）
  /// 返回 height/width，如果没有宽高信息则返回默认比例 1.25 (4:5)
  double get coverAspectRatio {
    if (coverWidth != null && coverHeight != null && coverWidth! > 0) {
      final ratio = coverHeight! / coverWidth!;
      return ratio.clamp(0.75, 1.5);
    }
    return 1.25;
  }

  /// 是否有图片
  bool get hasImages => imageNames.isNotEmpty;

  factory PublicPost.fromJson(Map<String, dynamic> json) {
    return PublicPost(
      id: json['postId']?.toString() ?? '',
      author: json['author']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      content: json['textcontent']?.toString() ?? '',
      likes: json['likes'] is int
          ? json['likes']
          : int.tryParse(json['likes']?.toString() ?? '0') ?? 0,
      views: json['views'] is int
          ? json['views']
          : int.tryParse(json['views']?.toString() ?? '0') ?? 0,
      sender: json['sender']?.toString(),
      localPath: json['localPath']?.toString() ?? '',
      imageNames: _parseImageNames(json['imagenames']),
      coverWidth: json['coverW'] is int
          ? json['coverW']
          : int.tryParse(json['coverW']?.toString() ?? ''),
      coverHeight: json['coverH'] is int
          ? json['coverH']
          : int.tryParse(json['coverH']?.toString() ?? ''),
      receivedAt: json['received_at'] != null
          ? DateTime.tryParse(json['received_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  static List<String> _parseImageNames(dynamic imageNames) {
    if (imageNames == null) return [];
    if (imageNames is List) {
      return imageNames.map((e) => e.toString()).toList();
    }
    return [];
  }

  Map<String, dynamic> toJson() {
    return {
      'postId': id,
      'author': author,
      'title': title,
      'textcontent': content,
      'likes': likes,
      'views': views,
      'sender': sender,
      'localPath': localPath,
      'imagenames': imageNames,
      'coverW': coverWidth,
      'coverH': coverHeight,
      'received_at': receivedAt.toIso8601String(),
    };
  }

  PublicPost copyWith({
    String? id,
    String? author,
    String? title,
    String? content,
    int? likes,
    int? views,
    String? sender,
    String? localPath,
    List<String>? imageNames,
    int? coverWidth,
    int? coverHeight,
    DateTime? receivedAt,
    List<PublicPostAttachment>? attachments,
    int? commentCount,
  }) {
    return PublicPost(
      id: id ?? this.id,
      author: author ?? this.author,
      title: title ?? this.title,
      content: content ?? this.content,
      likes: likes ?? this.likes,
      views: views ?? this.views,
      sender: sender ?? this.sender,
      localPath: localPath ?? this.localPath,
      imageNames: imageNames ?? this.imageNames,
      coverWidth: coverWidth ?? this.coverWidth,
      coverHeight: coverHeight ?? this.coverHeight,
      receivedAt: receivedAt ?? this.receivedAt,
      attachments: attachments ?? this.attachments,
      commentCount: commentCount ?? this.commentCount,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PublicPost && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    return 'PublicPost(id: $id, title: $title, author: $author)';
  }

  // ==================== PostCardData 接口实现 ====================

  @override
  String get postId => id;

  @override
  String get postTitle => title;

  @override
  String get postAuthorName => author;

  @override
  String? get postAuthorUsername => null;

  @override
  String? get postCoverImagePath => coverImagePath;

  @override
  String? get postStorageUuid => null; // 公共帖子没有 storageUuid

  @override
  double get postCoverAspectRatio => coverAspectRatio;

  @override
  int get postViews => views;

  @override
  int get postLikes => likes;

  @override
  int get postAttachmentCost => 0; // 公共帖子暂不支持积分

  @override
  int? get postPrice => null; // 公共帖子暂不支持价格

  @override
  String? get postDuration => null; // 公共帖子暂不支持视频

  @override
  List<PostAttachmentBrief> get postAttachments => attachments
      .map((a) => PostAttachmentBrief(name: a.filename, type: a.filetype))
      .toList();

  @override
  String? get postAuthorAvatar => null; // 公共帖子暂无头像

  @override
  bool get isPublicPost => true;

  @override
  bool get hasCoverImage => imageNames.isNotEmpty;

  // ==================== 详情页所需字段 ====================

  @override
  String get postContent => content;

  @override
  List<String> get postTags => const []; // 公共帖子暂无标签

  @override
  String? get postLocationName => null; // 公共帖子暂无位置

  @override
  DateTime get postCreatedAt => receivedAt;

  @override
  int? get postCoverWidth => coverWidth;

  @override
  int? get postCoverHeight => coverHeight;
}
