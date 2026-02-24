import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/common/app_bar_icon_button.dart';
import '../../../core/widgets/common/app_avatar.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/services/toast/app_toast.dart';
import '../models/post_card_data.dart';
import '../models/post_attachment.dart';
import '../models/comment.dart';
import '../providers/post_detail_provider.dart';
import '../providers/post_detail_state.dart';
import '../providers/community_provider.dart';
import '../providers/user_profile_provider.dart';
import '../widgets/detail/attachment_list.dart';
import '../widgets/detail/media_carousel.dart';
import '../widgets/detail/post_content_section.dart';
import '../widgets/detail/comment_section.dart';
import '../widgets/detail/interaction_bar.dart';
import '../widgets/detail/fullscreen_image_viewer.dart';

/// 帖子详情页面
///
/// 显示帖子完整内容、媒体轮播、评论区和互动栏
/// 支持本地帖子 (Post) 和公共帖子 (PublicPost)
/// 满足需求 12.1, 12.2, 12.3, 12.4, 12.5, 12.6
class PostDetailPage extends ConsumerStatefulWidget {
  final PostCardData post;

  /// 路由注入的主页归属用户名（可选）。
  ///
  /// 说明：当前后端帖子结构未稳定提供统一作者身份字段，
  /// 这里先通过路由上下文传递“从哪个主页进入详情页”的信息，
  /// 避免在查看自己的帖子时误显示关注按钮。
  final String? ownerUsername;

  const PostDetailPage({
    super.key,
    required this.post,
    this.ownerUsername,
  });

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
    final uiState = ref.watch(
      postDetailProvider.select((s) => s.copyWith(currentMediaIndex: 0)),
    );
    final post = uiState.post?.postId == widget.post.postId
        ? uiState.post!
        : widget.post;

    return WillPopScope(
      onWillPop: () async {
        ref.read(postDetailProvider.notifier).resetCurrentMediaIndex();
        return true;
      },
      child: Scaffold(
        backgroundColor: appColors?.scaffoldBackground,
        // 禁止 Scaffold 响应键盘弹出调整布局
        // 这样弹出评论弹窗时，底部栏不会因键盘而移动
        resizeToAvoidBottomInset: false,
        appBar: _buildAppBar(context, post, appColors),
        body: Column(
          children: [
            // 内容区域
            Expanded(child: _buildContent(context, post, uiState, appColors)),
            // 底部互动栏
            _buildBottomBar(context, uiState, appColors),
          ],
        ),
      ),
    );
  }

  /// 构建顶部导航栏
  PreferredSizeWidget _buildAppBar(
    BuildContext context,
    PostCardData post,
    AppColors? appColors,
  ) {
    // 获取当前登录用户名
    final currentUsername = ref.watch(authProvider).username;
    final currentNickname = ref.watch(authProvider).nickname;
    final currentAvatarPath = ref.watch(authProvider).avatarPath;
    final authorUsername = post.postAuthorUsername;
    final routeOwnerUsername = widget.ownerUsername?.trim();

    // 判断是否是当前用户发布的帖子：
    // 优先使用路由注入的 ownerUsername（个人主页入口更可靠）；
    // 其他入口（如公共社区）再回退到帖子内作者字段。
    final isOwnPost =
        (routeOwnerUsername != null && routeOwnerUsername.isNotEmpty)
        ? (currentUsername != null && currentUsername == routeOwnerUsername)
        : (currentUsername != null &&
              authorUsername != null &&
              currentUsername == authorUsername);
    final resolvedAvatar = isOwnPost
        ? currentAvatarPath
        : post.postAuthorAvatar;
    final resolvedName = isOwnPost
        ? ((currentNickname?.trim().isNotEmpty == true)
              ? currentNickname!.trim()
              : post.postAuthorName)
        : post.postAuthorName;

    return AppBar(
      backgroundColor: appColors?.scaffoldBackground,
      elevation: 0,
      toolbarHeight: 112.h,
      leadingWidth: 72.w,
      leading: Padding(
        padding: EdgeInsets.only(left: 20.w),
        //返回按钮
        child: CommonBackButton(
          onPressed: () => Navigator.pop(context),
          color: appColors?.iconColor,
          size: 46.r,
          padding: EdgeInsets.zero,
        ),
      ),
      titleSpacing: 0,
      title: GestureDetector(
        // 仅在有稳定 username 时允许跳转，避免公共帖子按昵称跳到错误主页。
        onTap: () => _navigateToUserProfile(post.postAuthorUsername),
        behavior: HitTestBehavior.opaque,
        child: Row(
          children: [
            SizedBox(width: 16.w),
            // 头像
            AppAvatar(avatar: resolvedAvatar, size: 64.r),
            SizedBox(width: 16.w),
            Expanded(
              child: Text(
                resolvedName,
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
      actions: [
        // 自己的帖子不显示关注按钮；仅他人帖子显示。
        if (!isOwnPost) _buildFollowButton(appColors),
        // 公共/本地帖子都显示“更多”，删除项在弹窗内按权限控制。
        IconButton(
          icon: Icon(
            Icons.more_horiz,
            color: appColors?.iconColor,
            size: 44.r,
          ),
          onPressed: () =>
              _showMoreActions(context, post, isOwnPost, appColors),
        ),
      ],
    );
  }

  /// 构建内容区域
  Widget _buildContent(
    BuildContext context,
    PostCardData post,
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
            _buildMediaSectionWithIndicator(context, post, appColors),
            // 2. 标题
            SizedBox(height: 24.h),
            PostTitle(title: post.postTitle),
            // 3. 正文内容
            if (post.postContent.isNotEmpty) ...[
              SizedBox(height: 16.h),
              PostContent(content: post.postContent),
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
            if (post.postTags.isNotEmpty) ...[
              SizedBox(height: 24.h),
              PostTags(tags: post.postTags, onTagTap: _handleTagTap),
            ],
            // 6. 日期+位置
            SizedBox(height: 24.h),
            PostPublishInfo(
              createdAt: post.postCreatedAt,
              location: post.postLocationName,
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
              // 公共帖子禁用评论功能
              isReadOnly: post.isPublicPost,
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

  /// 构建媒体区域（独立处理加载状态），仅显示轮播图附件并包含指示器
  Widget _buildMediaSectionWithIndicator(
    BuildContext context,
    PostCardData post,
    AppColors? appColors,
  ) {
    return Consumer(
      builder: (context, ref, _) {
        final mediaState = ref.watch(
          postDetailProvider.select(
            (s) => (
              isLoading: s.isLoading,
              postId: s.post?.postId,
              attachments: s.carouselAttachments,
              currentIndex: s.currentMediaIndex,
            ),
          ),
        );

        final isCurrentPost = mediaState.postId == post.postId;
        final carousels = mediaState.attachments;
        final hasValidCarousels = isCurrentPost && carousels.isNotEmpty;

        final screenHeight = MediaQuery.of(context).size.height;
        final screenWidth = MediaQuery.of(context).size.width;
        final minHeight = screenHeight * 0.2;
        final maxHeight = screenHeight * 0.7;

        double mediaHeight = screenHeight * 0.7;
        final coverWidth = post.postCoverWidth;
        final coverHeight = post.postCoverHeight;
        if (coverWidth != null &&
            coverHeight != null &&
            coverWidth > 0 &&
            coverHeight > 0) {
          final aspectRatio = coverWidth / coverHeight;
          mediaHeight = screenWidth / aspectRatio;
          mediaHeight = mediaHeight.clamp(minHeight, maxHeight);
        }

        if (mediaState.isLoading || !isCurrentPost) {
          return SizedBox(
            height: mediaHeight,
            child: Container(color: appColors?.cardBackground ?? Colors.black),
          );
        }

        if (!hasValidCarousels) {
          return const SizedBox.shrink();
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: mediaHeight,
              child: MediaCarousel(
                items: carousels,
                postUsername: post.postAuthorUsername ?? '',
                storageUuid: post.postStorageUuid,
                currentIndex: mediaState.currentIndex,
                showIndicator: false,
                onIndexChanged: (index) {
                  ref
                      .read(postDetailProvider.notifier)
                      .setCurrentMediaIndex(index);
                },
                onItemTap: (index, item) =>
                    _handleMediaTap(context, carousels, index, item),
              ),
            ),
            if (carousels.length > 1) ...[
              SizedBox(height: 16.h),
              MediaCarousel.buildIndicator(
                itemCount: carousels.length,
                currentIndex: mediaState.currentIndex,
                activeColor: appColors?.primaryBlue,
                inactiveColor: appColors?.hintText?.withValues(alpha: 0.3),
              ),
            ],
          ],
        );
      },
    );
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
        postUsername: post.postAuthorUsername ?? '',
        storageUuid: post.postStorageUuid,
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

  /// 构建关注按钮
  ///
  /// 未关注：蓝色圆角边框 + "关注" 文字
  /// 已关注：蓝色圆形对钩图标 + "已关注" 文字（无边框）
  Widget _buildFollowButton(AppColors? appColors) {
    // TODO: 从状态获取是否已关注
    final isFollowed = false;

    if (isFollowed) {
      // 已关注状态
      return Padding(
        padding: EdgeInsets.only(right: 8.w),
        child: GestureDetector(
          onTap: _handleFollow,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 32.r,
                height: 32.r,
                decoration: BoxDecoration(
                  color: appColors?.primaryBlue ?? Colors.blue,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.check, size: 20.r, color: Colors.white),
              ),
              SizedBox(width: 8.w),
              Text(
                '已关注',
                style: TextStyle(
                  fontSize: 28.sp,
                  color: appColors?.primaryBlue,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      );
    } else {
      // 未关注状态：蓝色边框 + 蓝色文字
      return Padding(
        padding: EdgeInsets.only(right: 8.w),
        child: GestureDetector(
          onTap: _handleFollow,
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 8.h),
            decoration: BoxDecoration(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(32.r),
              border: Border.all(
                color: appColors?.primaryBlue ?? Colors.blue,
                width: 1,
              ),
            ),
            child: Text(
              '关注',
              style: TextStyle(
                fontSize: 26.sp,
                color: appColors?.primaryBlue,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      );
    }
  }

  void _showMoreActions(
    BuildContext context,
    PostCardData post,
    bool isOwnPost,
    AppColors? appColors,
  ) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: appColors?.scaffoldBackground,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 16.h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: Icon(
                    Icons.share_outlined,
                    color: appColors?.iconColor,
                  ),
                  title: Text(
                    '分享',
                    style: TextStyle(
                      fontSize: 28.sp,
                      color: appColors?.defaultTextColor,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _handleShare();
                  },
                ),
                // 只有本地帖子且是自己的帖子才能删除
                if (isOwnPost && !post.isPublicPost)
                  ListTile(
                    leading: const Icon(
                      Icons.delete_outline,
                      color: Colors.red,
                    ),
                    title: Text(
                      '删除',
                      style: TextStyle(fontSize: 28.sp, color: Colors.red),
                    ),
                    onTap: () {
                      Navigator.pop(sheetContext);
                      _handleDelete(context, post, appColors);
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// 处理分享
  void _handleShare() {
    AppToast.info('分享功能开发中');
  }

  /// 处理删除帖子
  Future<void> _handleDelete(
    BuildContext context,
    PostCardData post,
    AppColors? appColors,
  ) async {
    // 公共帖子不能删除
    if (post.isPublicPost) {
      AppToast.warning('公共帖子无法删除');
      return;
    }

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
    final result = await repository.removePosts(postIds: [post.postId]);

    if (!mounted) return;

    if (result.success) {
      // 删除成功，从列表中移除帖子（不刷新整个列表，保持滚动位置）
      ref.read(communityProvider.notifier).removePost(post.postId);
      // 同时从个人主页列表中移除（如果用户在个人主页删除的）
      ref.read(userProfileProvider.notifier).removePost(post.postId);
      AppToast.success('帖子已删除');
      Navigator.pop(this.context);
    } else {
      // 删除失败，显示错误信息
      AppToast.error(result.message.isNotEmpty ? result.message : '删除失败');
    }
  }

  /// 导航到用户主页
  void _navigateToUserProfile(String? username) {
    if (username == null || username.trim().isEmpty) {
      AppToast.info('暂不支持查看其他用户主页');
      return;
    }
    final currentUsername = ref.read(authProvider).username;
    if (currentUsername == null || currentUsername.trim().isEmpty) {
      AppToast.info('暂不支持查看其他用户主页');
      return;
    }
    if (username != currentUsername) {
      AppToast.info('暂不支持查看其他用户主页');
      return;
    }
    context.push('/user_profile/$username');
  }
}


