import '../models/post.dart';
import '../models/post_attachment.dart';

/// 帖子编辑器状态
///
/// 包含帖子编辑相关的所有状态信息
/// 使用 copyWith 模式保证不可变性
/// 满足需求 5.1, 6.6, 7.1, 8.1, 9.1
class PostEditorState {
  /// 帖子标题
  final String title;

  /// 帖子内容
  final String content;

  /// 媒体附件列表
  final List<PostAttachment> mediaItems;

  /// 封面索引（在 mediaItems 中的索引）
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

  /// 是否正在上传附件
  final bool isUploadingAttachment;

  /// 是否正在保存草稿
  final bool isSavingDraft;

  /// 错误信息
  final String? error;

  /// 临时帖子ID（用于附件关联）
  final String? tempPostId;

  /// 已创建的附件ID列表
  final List<int> attachmentIds;

  /// 内容光标位置（用于插入话题标签）
  final int cursorPosition;

  /// 是否有未保存的更改
  final bool hasUnsavedChanges;

  const PostEditorState({
    this.title = '',
    this.content = '',
    this.mediaItems = const [],
    this.coverIndex,
    this.visibility = PostVisibility.public,
    this.visibleFriendIds = const [],
    this.location,
    this.points,
    this.isPublishing = false,
    this.isUploadingAttachment = false,
    this.isSavingDraft = false,
    this.error,
    this.tempPostId,
    this.attachmentIds = const [],
    this.cursorPosition = 0,
    this.hasUnsavedChanges = false,
  });

  /// 创建新实例，使用 copyWith 模式保证不可变性
  PostEditorState copyWith({
    String? title,
    String? content,
    List<PostAttachment>? mediaItems,
    int? coverIndex,
    bool clearCoverIndex = false,
    PostVisibility? visibility,
    List<String>? visibleFriendIds,
    String? location,
    bool clearLocation = false,
    int? points,
    bool clearPoints = false,
    bool? isPublishing,
    bool? isUploadingAttachment,
    bool? isSavingDraft,
    String? error,
    bool clearError = false,
    String? tempPostId,
    List<int>? attachmentIds,
    int? cursorPosition,
    bool? hasUnsavedChanges,
  }) {
    return PostEditorState(
      title: title ?? this.title,
      content: content ?? this.content,
      mediaItems: mediaItems ?? this.mediaItems,
      coverIndex: clearCoverIndex ? null : (coverIndex ?? this.coverIndex),
      visibility: visibility ?? this.visibility,
      visibleFriendIds: visibleFriendIds ?? this.visibleFriendIds,
      location: clearLocation ? null : (location ?? this.location),
      points: clearPoints ? null : (points ?? this.points),
      isPublishing: isPublishing ?? this.isPublishing,
      isUploadingAttachment:
          isUploadingAttachment ?? this.isUploadingAttachment,
      isSavingDraft: isSavingDraft ?? this.isSavingDraft,
      error: clearError ? null : (error ?? this.error),
      tempPostId: tempPostId ?? this.tempPostId,
      attachmentIds: attachmentIds ?? this.attachmentIds,
      cursorPosition: cursorPosition ?? this.cursorPosition,
      hasUnsavedChanges: hasUnsavedChanges ?? this.hasUnsavedChanges,
    );
  }

  /// 获取封面附件
  PostAttachment? get coverMedia {
    if (coverIndex != null && coverIndex! < mediaItems.length) {
      return mediaItems[coverIndex!];
    }
    return mediaItems.isNotEmpty ? mediaItems.first : null;
  }

  /// 是否可以发布（有媒体和标题）
  bool get canPublish => mediaItems.isNotEmpty && title.trim().isNotEmpty;

  /// 是否为空（没有任何内容）
  bool get isEmpty =>
      title.isEmpty &&
      content.isEmpty &&
      mediaItems.isEmpty &&
      location == null &&
      points == null;

  /// 是否有错误
  bool get hasError => error != null && error!.isNotEmpty;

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
        other.isUploadingAttachment == isUploadingAttachment &&
        other.isSavingDraft == isSavingDraft &&
        other.error == error &&
        other.tempPostId == tempPostId &&
        other.cursorPosition == cursorPosition &&
        other.hasUnsavedChanges == hasUnsavedChanges &&
        _listEquals(other.mediaItems, mediaItems) &&
        _listEquals(other.visibleFriendIds, visibleFriendIds) &&
        _listEquals(other.attachmentIds, attachmentIds);
  }

  @override
  int get hashCode {
    return Object.hash(
      title,
      content,
      coverIndex,
      visibility,
      location,
      points,
      isPublishing,
      isUploadingAttachment,
      isSavingDraft,
      error,
      tempPostId,
      cursorPosition,
      hasUnsavedChanges,
      Object.hashAll(mediaItems),
      Object.hashAll(visibleFriendIds),
      Object.hashAll(attachmentIds),
    );
  }

  @override
  String toString() {
    return 'PostEditorState(title: $title, mediaItems: ${mediaItems.length}, visibility: $visibility, canPublish: $canPublish)';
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
