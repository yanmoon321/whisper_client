import '../models/post_card_data.dart';
import '../models/post_attachment.dart';
import '../models/comment.dart';

/// 帖子详情状态
///
/// 包含帖子详情、评论列表、互动状态等
/// 使用 copyWith 模式保证不可变性
/// 满足需求 12.1, 14.1, 15.1, 16.1
class PostDetailState {
  /// 帖子数据（支持 Post 和 PublicPost）
  final PostCardData? post;

  /// 帖子附件列表
  final List<PostAttachment> attachments;

  /// 评论列表
  final List<Comment> comments;

  /// 是否正在加载帖子
  final bool isLoading;

  /// 是否正在加载评论
  final bool isLoadingComments;

  /// 是否正在加载更多评论
  final bool isLoadingMoreComments;

  /// 是否还有更多评论
  final bool hasMoreComments;

  /// 是否已点赞
  final bool isLiked;

  /// 点赞数
  final int likeCount;

  /// 评论数
  final int commentCount;

  /// 下载数
  final int downloadCount;

  /// 错误信息
  final String? error;

  /// 下载进度（0.0 - 1.0）
  final double? downloadProgress;

  /// 是否正在下载
  final bool isDownloading;

  /// 是否正在发送评论
  final bool isSendingComment;

  /// 当前评论页码
  final int commentPage;

  /// 评论总数
  final int commentTotal;

  /// 已点赞的评论ID集合
  final Set<String> likedCommentIds;

  /// 当前媒体轮播索引
  final int currentMediaIndex;

  const PostDetailState({
    this.post,
    this.attachments = const [],
    this.comments = const [],
    this.isLoading = false,
    this.isLoadingComments = false,
    this.isLoadingMoreComments = false,
    this.hasMoreComments = true,
    this.isLiked = false,
    this.likeCount = 0,
    this.commentCount = 0,
    this.downloadCount = 0,
    this.error,
    this.downloadProgress,
    this.isDownloading = false,
    this.isSendingComment = false,
    this.commentPage = 1,
    this.commentTotal = 0,
    this.likedCommentIds = const {},
    this.currentMediaIndex = 0,
  });

  /// 创建新实例，使用 copyWith 模式保证不可变性
  PostDetailState copyWith({
    PostCardData? post,
    List<PostAttachment>? attachments,
    List<Comment>? comments,
    bool? isLoading,
    bool? isLoadingComments,
    bool? isLoadingMoreComments,
    bool? hasMoreComments,
    bool? isLiked,
    int? likeCount,
    int? commentCount,
    int? downloadCount,
    String? error,
    bool clearError = false,
    double? downloadProgress,
    bool clearDownloadProgress = false,
    bool? isDownloading,
    bool? isSendingComment,
    int? commentPage,
    int? commentTotal,
    Set<String>? likedCommentIds,
    int? currentMediaIndex,
  }) {
    return PostDetailState(
      post: post ?? this.post,
      attachments: attachments ?? this.attachments,
      comments: comments ?? this.comments,
      isLoading: isLoading ?? this.isLoading,
      isLoadingComments: isLoadingComments ?? this.isLoadingComments,
      isLoadingMoreComments:
          isLoadingMoreComments ?? this.isLoadingMoreComments,
      hasMoreComments: hasMoreComments ?? this.hasMoreComments,
      isLiked: isLiked ?? this.isLiked,
      likeCount: likeCount ?? this.likeCount,
      commentCount: commentCount ?? this.commentCount,
      downloadCount: downloadCount ?? this.downloadCount,
      error: clearError ? null : (error ?? this.error),
      downloadProgress: clearDownloadProgress
          ? null
          : (downloadProgress ?? this.downloadProgress),
      isDownloading: isDownloading ?? this.isDownloading,
      isSendingComment: isSendingComment ?? this.isSendingComment,
      commentPage: commentPage ?? this.commentPage,
      commentTotal: commentTotal ?? this.commentTotal,
      likedCommentIds: likedCommentIds ?? this.likedCommentIds,
      currentMediaIndex: currentMediaIndex ?? this.currentMediaIndex,
    );
  }

  /// 是否有帖子数据
  bool get hasPost => post != null;

  /// 是否有附件
  bool get hasAttachments => attachments.isNotEmpty;

  /// 是否有评论
  bool get hasComments => comments.isNotEmpty;

  /// 是否有错误
  bool get hasError => error != null && error!.isNotEmpty;

  /// 获取图片附件
  List<PostAttachment> get imageAttachments =>
      attachments.where((a) => a.mediaType == MediaType.image).toList();

  /// 获取视频附件
  List<PostAttachment> get videoAttachments =>
      attachments.where((a) => a.mediaType == MediaType.video).toList();

  /// 获取文档附件
  List<PostAttachment> get documentAttachments =>
      attachments.where((a) => a.mediaType == MediaType.document).toList();

  /// 获取轮播图附件（仅 carousel 类型，图片/视频）
  /// 用于 MediaCarousel 组件显示
  List<PostAttachment> get carouselAttachments => attachments
      .where((a) => a.usage == AttachmentUsageType.carousel)
      .toList();

  /// 获取文件附件列表（attach 类型，所有格式）
  /// 用于附件列表显示，包括图片/视频/文档/音频
  List<PostAttachment> get fileAttachments =>
      attachments.where((a) => a.usage == AttachmentUsageType.attach).toList();

  /// 获取当前媒体附件
  PostAttachment? get currentAttachment {
    if (currentMediaIndex >= 0 && currentMediaIndex < attachments.length) {
      return attachments[currentMediaIndex];
    }
    return null;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PostDetailState &&
        other.post == post &&
        other.isLoading == isLoading &&
        other.isLoadingComments == isLoadingComments &&
        other.isLoadingMoreComments == isLoadingMoreComments &&
        other.hasMoreComments == hasMoreComments &&
        other.isLiked == isLiked &&
        other.likeCount == likeCount &&
        other.commentCount == commentCount &&
        other.downloadCount == downloadCount &&
        other.error == error &&
        other.downloadProgress == downloadProgress &&
        other.isDownloading == isDownloading &&
        other.isSendingComment == isSendingComment &&
        other.commentPage == commentPage &&
        other.commentTotal == commentTotal &&
        other.currentMediaIndex == currentMediaIndex &&
        _listEquals(other.attachments, attachments) &&
        _listEquals(other.comments, comments) &&
        _setEquals(other.likedCommentIds, likedCommentIds);
  }

  @override
  int get hashCode {
    return Object.hash(
      post,
      isLoading,
      isLoadingComments,
      isLoadingMoreComments,
      hasMoreComments,
      isLiked,
      likeCount,
      commentCount,
      downloadCount,
      error,
      downloadProgress,
      isDownloading,
      isSendingComment,
      commentPage,
      commentTotal,
      currentMediaIndex,
      Object.hashAll(attachments),
      Object.hashAll(comments),
      Object.hashAll(likedCommentIds),
    );
  }

  @override
  String toString() {
    return 'PostDetailState(post: ${post?.postId}, attachments: ${attachments.length}, comments: ${comments.length}, isLiked: $isLiked)';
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

/// 集合相等性比较
bool _setEquals<T>(Set<T> a, Set<T> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  return a.containsAll(b);
}
