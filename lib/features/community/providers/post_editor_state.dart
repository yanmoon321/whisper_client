import '../models/post.dart';
import '../models/post_attachment.dart';
import '../models/tag.dart';

/// 帖子编辑器状态
///
/// 包含帖子编辑相关的所有状态信息
/// 使用 copyWith 模式保证不可变性
/// 满足需求 5.1, 6.6, 7.1, 8.1, 9.1
///
/// 轮播图和附件彻底分离：
/// - carouselItems: 轮播图列表（仅图片/视频，用于展示）
/// - attachmentItems: 附件列表（所有格式，用于下载）
class PostEditorState {
  /// 帖子标题
  final String title;

  /// 帖子内容
  final String content;

  /// 轮播图列表（仅图片/视频）
  final List<PostAttachment> carouselItems;

  /// 附件列表（所有格式，包括图片/视频/文档等）
  final List<PostAttachment> attachmentItems;

  /// 封面索引（在 carouselItems 中的索引）
  final int? coverIndex;

  /// 可见性设置
  final PostVisibility visibility;

  /// 可见好友ID列表（当 visibility 为 friends 时使用）
  final List<String> visibleFriendIds;

  /// 位置信息
  final String? location;

  /// 积分设置
  final int? points;

  /// 是否正在发布
  final bool isPublishing;

  /// 是否正在上传轮播图
  final bool isUploadingCarousel;

  /// 是否正在上传附件
  final bool isUploadingAttachment;

  /// 是否正在保存草稿
  final bool isSavingDraft;

  /// 错误信息
  final String? error;

  /// 临时帖子ID（用于附件关联）
  final String? tempPostId;

  /// 已创建的附件ID列表（attach 类型）
  final List<int> attachmentIds;

  /// 已创建的轮播图ID列表（carousel 类型）
  final List<int> carouselIds;

  /// 内容光标位置（用于插入话题标签）
  final int cursorPosition;

  /// 是否有未保存的更改
  final bool hasUnsavedChanges;

  /// 推荐话题列表（从后端获取）
  final List<Tag> suggestedTags;

  /// 是否正在加载话题
  final bool isLoadingTags;

  const PostEditorState({
    this.title = '',
    this.content = '',
    this.carouselItems = const [],
    this.attachmentItems = const [],
    this.coverIndex,
    this.visibility = PostVisibility.public,
    this.visibleFriendIds = const [],
    this.location,
    this.points,
    this.isPublishing = false,
    this.isUploadingCarousel = false,
    this.isUploadingAttachment = false,
    this.isSavingDraft = false,
    this.error,
    this.tempPostId,
    this.attachmentIds = const [],
    this.carouselIds = const [],
    this.cursorPosition = 0,
    this.hasUnsavedChanges = false,
    this.suggestedTags = const [],
    this.isLoadingTags = false,
  });

  /// 创建新实例，使用 copyWith 模式保证不可变性
  PostEditorState copyWith({
    String? title,
    String? content,
    List<PostAttachment>? carouselItems,
    List<PostAttachment>? attachmentItems,
    int? coverIndex,
    bool clearCoverIndex = false,
    PostVisibility? visibility,
    List<String>? visibleFriendIds,
    String? location,
    bool clearLocation = false,
    int? points,
    bool clearPoints = false,
    bool? isPublishing,
    bool? isUploadingCarousel,
    bool? isUploadingAttachment,
    bool? isSavingDraft,
    String? error,
    bool clearError = false,
    String? tempPostId,
    List<int>? attachmentIds,
    List<int>? carouselIds,
    int? cursorPosition,
    bool? hasUnsavedChanges,
    List<Tag>? suggestedTags,
    bool? isLoadingTags,
  }) {
    return PostEditorState(
      title: title ?? this.title,
      content: content ?? this.content,
      carouselItems: carouselItems ?? this.carouselItems,
      attachmentItems: attachmentItems ?? this.attachmentItems,
      coverIndex: clearCoverIndex ? null : (coverIndex ?? this.coverIndex),
      visibility: visibility ?? this.visibility,
      visibleFriendIds: visibleFriendIds ?? this.visibleFriendIds,
      location: clearLocation ? null : (location ?? this.location),
      points: clearPoints ? null : (points ?? this.points),
      isPublishing: isPublishing ?? this.isPublishing,
      isUploadingCarousel: isUploadingCarousel ?? this.isUploadingCarousel,
      isUploadingAttachment:
          isUploadingAttachment ?? this.isUploadingAttachment,
      isSavingDraft: isSavingDraft ?? this.isSavingDraft,
      error: clearError ? null : (error ?? this.error),
      tempPostId: tempPostId ?? this.tempPostId,
      attachmentIds: attachmentIds ?? this.attachmentIds,
      carouselIds: carouselIds ?? this.carouselIds,
      cursorPosition: cursorPosition ?? this.cursorPosition,
      hasUnsavedChanges: hasUnsavedChanges ?? this.hasUnsavedChanges,
      suggestedTags: suggestedTags ?? this.suggestedTags,
      isLoadingTags: isLoadingTags ?? this.isLoadingTags,
    );
  }

  /// 获取封面附件（从轮播图列表中获取）
  PostAttachment? get coverMedia {
    if (coverIndex != null && coverIndex! < carouselItems.length) {
      return carouselItems[coverIndex!];
    }
    return carouselItems.isNotEmpty ? carouselItems.first : null;
  }

  /// 从正文中解析出的标签列表（实时解析）
  ///
  /// 匹配 #后面紧跟中文/英文/数字/下划线 的格式
  /// 例如: #美食 #travel #test123
  List<String> get contentTags {
    final regex = RegExp(r'#([\u4e00-\u9fa5\w]+)');
    return regex
        .allMatches(content)
        .map((m) => m.group(1)!)
        .toSet() // 去重
        .toList();
  }

  /// 是否可以发布（有轮播图和标题）
  bool get canPublish =>
      carouselItems.isNotEmpty &&
      title.trim().isNotEmpty &&
      !carouselItems.any((e) => e.isUploading || e.hasUploadError) &&
      !attachmentItems.any((e) => e.isUploading || e.hasUploadError) &&
      carouselIds.length == carouselItems.length &&
      (attachmentItems.isEmpty ||
          attachmentIds.length == attachmentItems.length);

  /// 是否为空（没有任何内容）
  bool get isEmpty =>
      title.isEmpty &&
      content.isEmpty &&
      carouselItems.isEmpty &&
      attachmentItems.isEmpty &&
      location == null &&
      points == null;

  /// 是否有错误
  bool get hasError => error != null && error!.isNotEmpty;

  /// 是否正在上传（轮播图或附件）
  bool get isUploading => isUploadingCarousel || isUploadingAttachment;

  /// 获取可见性显示文本
  String get visibilityText {
    switch (visibility) {
      case PostVisibility.public:
        return '公开可见';
      case PostVisibility.private:
        return '私密';
      case PostVisibility.friends:
        return '部分好友可见 (${visibleFriendIds.length})';
    }
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PostEditorState &&
        other.title == title &&
        other.content == content &&
        other.coverIndex == coverIndex &&
        other.visibility == visibility &&
        other.location == location &&
        other.points == points &&
        other.isPublishing == isPublishing &&
        other.isUploadingCarousel == isUploadingCarousel &&
        other.isUploadingAttachment == isUploadingAttachment &&
        other.isSavingDraft == isSavingDraft &&
        other.error == error &&
        other.tempPostId == tempPostId &&
        other.cursorPosition == cursorPosition &&
        other.hasUnsavedChanges == hasUnsavedChanges &&
        other.isLoadingTags == isLoadingTags &&
        _listEquals(other.carouselItems, carouselItems) &&
        _listEquals(other.attachmentItems, attachmentItems) &&
        _listEquals(other.visibleFriendIds, visibleFriendIds) &&
        _listEquals(other.attachmentIds, attachmentIds) &&
        _listEquals(other.carouselIds, carouselIds) &&
        _listEquals(other.suggestedTags, suggestedTags);
  }

  @override
  int get hashCode {
    // Object.hash 最多支持 20 个参数，所以分组计算
    final hash1 = Object.hash(
      title,
      content,
      coverIndex,
      visibility,
      location,
      points,
      isPublishing,
      isUploadingCarousel,
      isUploadingAttachment,
      isSavingDraft,
      error,
      tempPostId,
      cursorPosition,
      hasUnsavedChanges,
      isLoadingTags,
    );
    final hash2 = Object.hash(
      Object.hashAll(carouselItems),
      Object.hashAll(attachmentItems),
      Object.hashAll(visibleFriendIds),
      Object.hashAll(attachmentIds),
      Object.hashAll(carouselIds),
      Object.hashAll(suggestedTags),
    );
    return Object.hash(hash1, hash2);
  }

  @override
  String toString() {
    return 'PostEditorState(title: $title, carouselItems: ${carouselItems.length}, attachmentItems: ${attachmentItems.length}, visibility: $visibility, canPublish: $canPublish)';
  }
}

/// 列表相等性比较
bool _listEquals<T>(List<T> a, List<T> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (int i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
