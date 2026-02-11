import 'post.dart';

/// 帖子卡片显示所需的数据接口
///
/// 定义了 PostCard 组件渲染所需的最小数据集
/// Post 和 PublicPost 都实现此接口，实现 UI 组件与数据模型解耦
abstract class PostCardData {
  /// 帖子唯一标识
  String get postId;

  /// 标题
  String get postTitle;

  /// 作者用户名
  String get postAuthorName;

  /// 作者身份用户名（用于路径拼接/权限判断）
  ///
  /// 本地帖子：应为真实 username（可与显示 nickname 不同）
  /// 公共帖子：通常为 null
  String? get postAuthorUsername;

  /// 封面图完整下载路径（用于构建缓存 key）
  /// 本地帖子: storageUuid/username/path
  /// 公共帖子: /home/wxbnas/runtime/localPath/imagename
  String? get postCoverImagePath;

  /// 存储空间 UUID（公共帖子为 null）
  String? get postStorageUuid;

  /// 封面图宽高比（height/width，用于瀑布流布局）
  double get postCoverAspectRatio;

  /// 浏览量
  int get postViews;

  /// 点赞数
  int get postLikes;

  /// 附件积分（公共帖子为 0）
  int get postAttachmentCost;

  /// 价格（公共帖子为 null）
  int? get postPrice;

  /// 视频时长（公共帖子为 null）
  String? get postDuration;

  /// 附件简要信息列表（公共帖子为空列表）
  List<PostAttachmentBrief> get postAttachments;

  /// 作者头像路径（公共帖子为 null）
  String? get postAuthorAvatar;

  /// 是否为公共帖子（来自 P2P 网络）
  bool get isPublicPost;

  /// 是否有封面图
  bool get hasCoverImage;

  // ==================== 详情页所需字段 ====================

  /// 正文内容
  String get postContent;

  /// 话题标签列表
  List<String> get postTags;

  /// 发布位置名称
  String? get postLocationName;

  /// 创建时间
  DateTime get postCreatedAt;

  /// 封面图宽度（像素）
  int? get postCoverWidth;

  /// 封面图高度（像素）
  int? get postCoverHeight;
}
