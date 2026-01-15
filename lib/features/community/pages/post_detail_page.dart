import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/services/toast/app_toast.dart';
import '../models/post.dart';
import '../models/post_attachment.dart';
import '../models/comment.dart';
import '../providers/post_detail_provider.dart';
import '../providers/post_detail_state.dart';
import '../providers/community_provider.dart';
import '../widgets/detail/attachment_list.dart';
import '../widgets/detail/media_carousel.dart';
import '../widgets/detail/post_content_section.dart';
import '../widgets/detail/comment_section.dart';
import '../widgets/detail/interaction_bar.dart';
import '../widgets/detail/fullscreen_image_viewer.dart';

/// 帖子详情页面
///
/// 显示帖子完整内容、媒体轮播、评论区和互动栏
/// 满足需求 12.1, 12.2, 12.3, 12.4, 12.5, 12.6
class PostDetailPage extends ConsumerStatefulWidget {
  final Post post;

  const PostDetailPage({super.key, required this.post});

  @override
  ConsumerState<PostDetailPage> createState() => _PostDetailPageState();
}

class _PostDetailPageState extends ConsumerState<PostDetailPage> {
  final TextEditingController _commentController = TextEditingController();
  final FocusNode _commentFocusNode = FocusNode();

  /// 回复目标用户名（用于显示提示）
  String? _replyToUser;

  /// 回复的一级评论ID（如果是回复二级评论，需要传给后端）
  String? _replyToCommentId;

  /// 缓存的底部安全区域高度（避免键盘弹出时变化）
  double? _cachedBottomPadding;

  @override
  void initState() {
    super.initState();
    Future(() {
      if (!mounted) return;
      ref.read(postDetailProvider.notifier).setPost(widget.post);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 只在第一次时缓存底部安全区域高度
    _cachedBottomPadding ??= MediaQuery.of(context).padding.bottom;
  }

  @override
  void dispose() {
    _commentController.dispose();
    _commentFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final state = ref.watch(postDetailProvider);
    final post = state.post ?? widget.post;

    return Scaffold(
      backgroundColor: appColors?.scaffoldBackground,
      // 禁止 Scaffold 响应键盘弹出调整布局
      // 这样弹出评论弹窗时，底部栏不会因键盘而移动
      resizeToAvoidBottomInset: false,
      body: Column(
        children: [
          // 顶部导航栏
          _buildAppBar(context, post, appColors),
          // 内容区域
          Expanded(child: _buildContent(context, post, state, appColors)),
          // 底部互动栏
          _buildBottomBar(context, state, appColors),
        ],
      ),
    );
  }

  /// 构建顶部导航栏
  Widget _buildAppBar(BuildContext context, Post post, AppColors? appColors) {
    // 获取当前登录用户名
    final currentUsername = ref.watch(authProvider).username;
    // 判断是否是当前用户发布的帖子
    final isOwnPost =
        currentUsername != null && currentUsername == post.postUsername;

    return Container(
      padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top),
      color: appColors?.scaffoldBackground,
      child: SizedBox(
        height: 112.h,
        child: Row(
          children: [
            // 返回按钮
            IconButton(
              icon: Icon(Icons.arrow_back, color: appColors?.iconColor),
              onPressed: () => Navigator.pop(context),
            ),
            // 作者信息
            Expanded(
              child: GestureDetector(
                onTap: () => _navigateToUserProfile(post.postUsername),
                behavior: HitTestBehavior.opaque,
                child: Row(
                  children: [
                    ClipOval(
                      child: SizedBox(
                        width: 64.r,
                        height: 64.r,
                        child: Container(
                          color: appColors?.cardBackground,
                          child: Icon(
                            Icons.person,
                            size: 32.r,
                            color: appColors?.secondaryIconColor,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 16.w),
                    Expanded(
                      child: Text(
                        post.postUsername,
                        style: TextStyle(
                          fontSize: 28.sp,
                          fontWeight: FontWeight.w500,
                          color: appColors?.defaultTextColor,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // 关注按钮
            TextButton(
              onPressed: _handleFollow,
              style: TextButton.styleFrom(
                padding: EdgeInsets.symmetric(horizontal: 24.w),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                '关注',
                style: TextStyle(
                  fontSize: 28.sp,
                  color: appColors?.primaryBlue,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            // 分享按钮
            IconButton(
              icon: Icon(
                Icons.share_outlined,
                color: appColors?.iconColor,
                size: 44.r,
              ),
              onPressed: _handleShare,
            ),
            // 删除按钮（仅当前用户发布的帖子显示）
            if (isOwnPost)
              IconButton(
                icon: Icon(
                  Icons.delete_outline,
                  color: appColors?.iconColor,
                  size: 44.r,
                ),
                onPressed: () => _handleDelete(context, post, appColors),
              ),
          ],
        ),
      ),
    );
  }

  /// 构建内容区域
  Widget _buildContent(
    BuildContext context,
    Post post,
    PostDetailState state,
    AppColors? appColors,
  ) {
    return RefreshIndicator(
      onRefresh: () => ref.read(postDetailProvider.notifier).refresh(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. 媒体轮播区域（仅图片/视频）
            _buildMediaSection(post, state, appColors),
            // 2. 标题
            SizedBox(height: 24.h),
            PostTitle(title: post.title),
            // 3. 正文内容
            if (post.content.isNotEmpty) ...[
              SizedBox(height: 16.h),
              PostContent(content: post.content),
            ],
            // 4. 附件列表（所有格式）
            if (state.fileAttachments.isNotEmpty) ...[
              SizedBox(height: 24.h),
              AttachmentList(
                attachments: state.fileAttachments,
                onTap: (attachment) => _handleAttachmentTap(attachment),
              ),
            ],
            // 5. 话题标签
            if (post.tags.isNotEmpty) ...[
              SizedBox(height: 24.h),
              PostTags(tags: post.tags, onTagTap: _handleTagTap),
            ],
            // 6. 日期+位置
            SizedBox(height: 24.h),
            PostPublishInfo(
              createdAt: post.createdAt,
              location: post.postPosition,
            ),
            // 评论区
            SizedBox(height: 32.h),
            CommentSection(
              comments: state.comments,
              totalCount: state.commentTotal,
              isLoading: state.isLoadingComments,
              isLoadingMore: state.isLoadingMoreComments,
              hasMore: state.hasMoreComments,
              likedCommentIds: state.likedCommentIds,
              onReplyTap: _handleReplyTap,
              onReplySubCommentTap: _handleReplySubCommentTap,
              onLikeTap: _handleCommentLikeTap,
              onUserTap: (comment) =>
                  _navigateToUserProfile(comment.commentUsername),
              onLoadMore: () =>
                  ref.read(postDetailProvider.notifier).loadMoreComments(),
              onToggleSubComments: (commentId) => ref
                  .read(postDetailProvider.notifier)
                  .toggleSubComments(commentId),
            ),
            // 底部安全区域
            SizedBox(height: 32.h),
          ],
        ),
      ),
    );
  }

  /// 处理附件点击
  void _handleAttachmentTap(PostAttachment attachment) {
    // TODO: 实现附件下载/预览
    AppToast.info('附件下载功能开发中');
  }

  /// 构建媒体区域（独立处理加载状态）
  /// 仅显示轮播图附件（图片/视频）
  Widget _buildMediaSection(
    Post post,
    PostDetailState state,
    AppColors? appColors,
  ) {
    // 检查 state 中的附件是否属于当前帖子
    // 如果 state.post 为空或 ID 不匹配，说明附件数据是旧的，需要显示 loading
    final isCurrentPost = state.post?.id == post.id;
    final carousels = state.carouselAttachments;
    final hasValidCarousels = isCurrentPost && carousels.isNotEmpty;

    // 计算动态高度：最小 30%，最大 60% 屏幕高度
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;
    final minHeight = screenHeight * 0.3;
    final maxHeight = screenHeight * 0.6;

    // 根据封面图比例计算高度（如果有的话）
    double mediaHeight = screenHeight * 0.5; // 默认 50%
    final coverWidth = post.coverWidth;
    final coverHeight = post.coverHeight;
    if (coverWidth != null &&
        coverHeight != null &&
        coverWidth > 0 &&
        coverHeight > 0) {
      // 按图片原始比例计算高度
      final aspectRatio = coverWidth / coverHeight;
      mediaHeight = screenWidth / aspectRatio;
      // 限制在 30%-70% 之间
      mediaHeight = mediaHeight.clamp(minHeight, maxHeight);
    }

    // 正在加载或附件数据不属于当前帖子
    if (state.isLoading || !isCurrentPost) {
      // 如果帖子有封面图，说明有媒体内容，显示加载占位
      if (post.coverImage.isNotEmpty) {
        return Container(
          height: mediaHeight,
          color: appColors?.cardBackground,
          child: Center(
            child: SizedBox(
              width: 64.r,
              height: 64.r,
              child: CircularProgressIndicator(
                strokeWidth: 4,
                color: appColors?.primaryBlue,
              ),
            ),
          ),
        );
      }
      // 没有封面图，可能没有媒体，不显示占位
      return const SizedBox.shrink();
    }

    // 有轮播图附件时显示媒体轮播
    if (hasValidCarousels) {
      return SizedBox(
        height: mediaHeight,
        child: MediaCarousel(
          items: carousels,
          postUsername: post.postUsername,
          storageUuid: post.storageUuid,
          currentIndex: state.currentMediaIndex,
          onIndexChanged: (index) {
            ref.read(postDetailProvider.notifier).setCurrentMediaIndex(index);
          },
          onItemTap: (index, item) =>
              _handleMediaTap(context, carousels, index, item),
        ),
      );
    }

    // 没有轮播图附件，不显示媒体区域
    return const SizedBox.shrink();
  }

  /// 构建底部互动栏
  Widget _buildBottomBar(
    BuildContext context,
    PostDetailState state,
    AppColors? appColors,
  ) {
    return InteractionBar(
      downloadCount: state.downloadCount,
      commentCount: state.commentCount,
      likeCount: state.likeCount,
      isLiked: state.isLiked,
      isDownloading: state.isDownloading,
      downloadProgress: state.downloadProgress,
      hintText: _replyToUser != null ? '回复 @$_replyToUser' : '写个评论',
      // 传入缓存的底部安全区域高度，避免键盘弹出时变化
      fixedBottomPadding: _cachedBottomPadding,
      onCommentTap: () => _showCommentInput(context, appColors),
      onDownloadTap: () =>
          ref.read(postDetailProvider.notifier).downloadMedia(),
      onLikeTap: () => ref.read(postDetailProvider.notifier).toggleLike(),
    );
  }

  /// 显示评论输入框
  void _showCommentInput(BuildContext context, AppColors? appColors) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      // 不使用 useRootNavigator，让弹窗在当前页面的 Scaffold 上显示
      // 这样 resizeToAvoidBottomInset: false 才能生效
      useRootNavigator: false,
      // 设置遮罩层为半透明黑色
      barrierColor: Colors.black54,
      // 禁用拖拽关闭，减少动画复杂度
      enableDrag: false,
      backgroundColor: appColors?.scaffoldBackground,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32.r)),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
          ),
          child: Container(
            padding: EdgeInsets.all(32.w),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // 输入框
                TextField(
                  controller: _commentController,
                  focusNode: _commentFocusNode,
                  autofocus: true, // 自动聚焦弹出键盘
                  maxLines: 4,
                  minLines: 1,
                  decoration: InputDecoration(
                    hintText: _replyToUser != null
                        ? '回复 @$_replyToUser'
                        : '写个评论...',
                    hintStyle: TextStyle(
                      color: appColors?.hintText,
                      fontSize: 28.sp,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24.r),
                      borderSide: BorderSide(
                        color: appColors?.dividerColor ?? Colors.grey[300]!,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24.r),
                      borderSide: BorderSide(
                        color: appColors?.dividerColor ?? Colors.grey[300]!,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24.r),
                      borderSide: BorderSide(
                        color: appColors?.primaryBlue ?? Colors.blue,
                      ),
                    ),
                    contentPadding: EdgeInsets.all(24.w),
                  ),
                  style: TextStyle(
                    fontSize: 28.sp,
                    color: appColors?.defaultTextColor,
                  ),
                ),
                SizedBox(height: 24.h),
                // 发送按钮
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (_replyToUser != null)
                      TextButton(
                        onPressed: () {
                          setState(() {
                            _replyToUser = null;
                            _replyToCommentId = null;
                          });
                          Navigator.pop(sheetContext);
                        },
                        child: Text(
                          '取消回复',
                          style: TextStyle(
                            fontSize: 28.sp,
                            color: appColors?.hintText,
                          ),
                        ),
                      ),
                    SizedBox(width: 16.w),
                    ElevatedButton(
                      onPressed: () => _submitComment(sheetContext),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: appColors?.primaryBlue,
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.symmetric(
                          horizontal: 48.w,
                          vertical: 20.h,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(40.r),
                        ),
                      ),
                      child: Text('发送', style: TextStyle(fontSize: 28.sp)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    ).then((_) {
      // 关闭时清除回复状态
      if (mounted) {
        setState(() {
          _replyToUser = null;
          _replyToCommentId = null;
        });
      }
    });
  }

  /// 提交评论
  Future<void> _submitComment(BuildContext context) async {
    final content = _commentController.text.trim();
    if (content.isEmpty) {
      AppToast.warning('评论内容不能为空');
      return;
    }

    // 保存当前回复状态（用于后续逻辑）
    final isReplyToComment = _replyToCommentId != null && _replyToUser != null;
    final targetCommentId = _replyToCommentId;

    bool success;

    if (isReplyToComment) {
      // 回复评论（二级评论）
      success = await ref
          .read(postDetailProvider.notifier)
          .replyToComment(
            commentId: _replyToCommentId!,
            replyToUsername: _replyToUser!,
            content: content,
          );
    } else {
      // 回复帖子（一级评论）
      success = await ref.read(postDetailProvider.notifier).addComment(content);
    }

    if (mounted) {
      if (success) {
        _commentController.clear();
        setState(() {
          _replyToUser = null;
          _replyToCommentId = null;
        });
        Navigator.pop(this.context);
        AppToast.success(isReplyToComment ? '回复发送成功' : '评论发送成功');

        // 如果是回复评论，自动展开该评论的二级评论列表
        if (isReplyToComment && targetCommentId != null) {
          ref
              .read(postDetailProvider.notifier)
              .loadSubComments(targetCommentId);
        }
      } else {
        final error = ref.read(postDetailProvider).error;
        AppToast.error(error ?? '发送失败');
      }
    }
  }

  /// 处理媒体点击
  void _handleMediaTap(
    BuildContext context,
    List<PostAttachment> attachments,
    int index,
    PostAttachment item,
  ) {
    if (item.mediaType == MediaType.image) {
      // 过滤出所有图片
      final images = attachments
          .where((a) => a.mediaType == MediaType.image)
          .toList();
      final imageIndex = images.indexOf(item);
      final post = ref.read(postDetailProvider).post ?? widget.post;
      FullscreenImageViewer.show(
        context,
        images: images,
        postUsername: post.postUsername,
        storageUuid: post.storageUuid,
        initialIndex: imageIndex >= 0 ? imageIndex : 0,
      );
    } else if (item.mediaType == MediaType.video) {
      AppToast.info('视频播放功能开发中');
    } else {
      AppToast.info('文档预览功能开发中');
    }
  }

  /// 处理话题标签点击
  void _handleTagTap(String tag) {
    AppToast.info('搜索话题: #$tag');
  }

  /// 处理回复一级评论点击
  void _handleReplyTap(Comment comment) {
    setState(() {
      _replyToUser = comment.commentUsername;
      _replyToCommentId = comment.id;
    });
    _showCommentInput(context, AppColors.of(context));
  }

  /// 处理回复二级评论点击
  void _handleReplySubCommentTap(String commentId, String replyToUsername) {
    setState(() {
      _replyToUser = replyToUsername;
      _replyToCommentId = commentId;
    });
    _showCommentInput(context, AppColors.of(context));
  }

  /// 处理评论点赞
  void _handleCommentLikeTap(Comment comment) {
    if (comment.id != null) {
      ref.read(postDetailProvider.notifier).likeComment(comment.id!);
    }
  }

  /// 处理关注
  void _handleFollow() {
    AppToast.info('关注功能开发中');
  }

  /// 处理分享
  void _handleShare() {
    AppToast.info('分享功能开发中');
  }

  /// 处理删除帖子
  Future<void> _handleDelete(
    BuildContext context,
    Post post,
    AppColors? appColors,
  ) async {
    // 显示确认对话框
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: appColors?.scaffoldBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24.r),
        ),
        title: Text(
          '删除帖子',
          style: TextStyle(
            fontSize: 32.sp,
            fontWeight: FontWeight.w600,
            color: appColors?.defaultTextColor,
          ),
        ),
        content: Text(
          '确定要删除这篇帖子吗？删除后无法恢复。',
          style: TextStyle(fontSize: 28.sp, color: appColors?.explainTextColor),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(
              '取消',
              style: TextStyle(fontSize: 28.sp, color: appColors?.hintText),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              '删除',
              style: TextStyle(
                fontSize: 28.sp,
                color: Colors.red,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    // 调用删除接口（Authorization 由 Dio 拦截器统一添加）
    final repository = ref.read(communityRepositoryProvider);
    final result = await repository.removePosts(postIds: [post.id]);

    if (!mounted) return;

    if (result.success) {
      // 删除成功，刷新社区列表并返回
      ref.read(communityProvider.notifier).refreshPosts();
      AppToast.success('帖子已删除');
      Navigator.pop(this.context);
    } else {
      // 删除失败，显示错误信息
      AppToast.error(result.message.isNotEmpty ? result.message : '删除失败');
    }
  }

  /// 导航到用户主页
  void _navigateToUserProfile(String username) {
    context.push('/user_profile/$username');
  }
}
