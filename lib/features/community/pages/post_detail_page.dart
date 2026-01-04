import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../models/post.dart';
import '../models/post_attachment.dart';
import '../models/comment.dart';
import '../providers/post_detail_provider.dart';
import '../providers/post_detail_state.dart';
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
  String? _replyToUser;

  @override
  void initState() {
    super.initState();
    Future(() {
      if (!mounted) return;
      ref.read(postDetailProvider.notifier).setPost(widget.post);
    });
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
      body: Column(
        children: [
          // 顶部导航栏
          _buildAppBar(context, post, appColors),
          // 内容区域（不再依赖 isLoading 显示整页 loading，让各部分独立加载）
          Expanded(child: _buildContent(context, post, state, appColors)),
          // 底部互动栏
          _buildBottomBar(context, state, appColors),
        ],
      ),
    );
  }

  /// 构建顶部导航栏
  Widget _buildAppBar(BuildContext context, Post post, AppColors? appColors) {
    return Container(
      padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top),
      decoration: BoxDecoration(
        color: appColors?.scaffoldBackground,
        border: Border(
          bottom: BorderSide(
            color: appColors?.dividerColor ?? Colors.grey[200]!,
            width: 1,
          ),
        ),
      ),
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
                        child:
                            post.authorAvatar != null &&
                                post.authorAvatar!.isNotEmpty
                            ? CachedNetworkImage(
                                imageUrl: post.authorAvatar!,
                                fit: BoxFit.cover,
                                memCacheWidth: 128,
                                memCacheHeight: 128,
                                placeholder: (context, url) => Container(
                                  color: appColors?.cardBackground,
                                  child: Icon(
                                    Icons.person,
                                    size: 32.r,
                                    color: appColors?.secondaryIconColor,
                                  ),
                                ),
                                errorWidget: (context, url, error) => Container(
                                  color: appColors?.cardBackground,
                                  child: Icon(
                                    Icons.person,
                                    size: 32.r,
                                    color: appColors?.secondaryIconColor,
                                  ),
                                ),
                              )
                            : Container(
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
            // 媒体轮播区域
            _buildMediaSection(post, state, appColors),
            // 帖子内容区
            PostContentSection(post: post, onTagTap: _handleTagTap),
            // 分隔线
            Divider(
              color: appColors?.dividerColor,
              height: 16.h,
              thickness: 16.h,
            ),
            // 评论区
            CommentSection(
              comments: state.comments,
              totalCount: state.commentTotal,
              isLoading: state.isLoadingComments,
              isLoadingMore: state.isLoadingMoreComments,
              hasMore: state.hasMoreComments,
              likedCommentIds: state.likedCommentIds,
              onReplyTap: _handleReplyTap,
              onLikeTap: _handleCommentLikeTap,
              onUserTap: (comment) =>
                  _navigateToUserProfile(comment.commentUsername),
              onLoadMore: () =>
                  ref.read(postDetailProvider.notifier).loadMoreComments(),
            ),
            // 底部安全区域
            SizedBox(height: 32.h),
          ],
        ),
      ),
    );
  }

  /// 构建媒体区域（独立处理加载状态）
  Widget _buildMediaSection(
    Post post,
    PostDetailState state,
    AppColors? appColors,
  ) {
    // 检查 state 中的附件是否属于当前帖子
    // 如果 state.post 为空或 ID 不匹配，说明附件数据是旧的，需要显示 loading
    final isCurrentPost = state.post?.id == post.id;
    final hasValidAttachments = isCurrentPost && state.attachments.isNotEmpty;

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

    // 有附件时显示媒体轮播
    if (hasValidAttachments) {
      return SizedBox(
        height: mediaHeight,
        child: MediaCarousel(
          items: state.attachments,
          postUsername: post.postUsername,
          storageUuid: post.storageUuid,
          currentIndex: state.currentMediaIndex,
          onIndexChanged: (index) {
            ref.read(postDetailProvider.notifier).setCurrentMediaIndex(index);
          },
          onItemTap: (index, item) =>
              _handleMediaTap(context, state.attachments, index, item),
        ),
      );
    }

    // 没有附件，不显示媒体区域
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
      backgroundColor: appColors?.scaffoldBackground,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32.r)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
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
                  autofocus: true,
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
                          setState(() => _replyToUser = null);
                          Navigator.pop(context);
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
                      onPressed: () => _submitComment(context),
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
        setState(() => _replyToUser = null);
      }
    });
  }

  /// 提交评论
  Future<void> _submitComment(BuildContext context) async {
    final content = _commentController.text.trim();
    if (content.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('评论内容不能为空')));
      return;
    }

    // 如果是回复，添加@前缀
    final finalContent = _replyToUser != null
        ? '@$_replyToUser $content'
        : content;

    final success = await ref
        .read(postDetailProvider.notifier)
        .addComment(finalContent);

    if (success && mounted) {
      _commentController.clear();
      setState(() => _replyToUser = null);
      Navigator.pop(context);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('评论发送成功')));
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
      // TODO: 打开视频播放器
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('视频播放功能开发中')));
    } else {
      // TODO: 打开文档预览
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('文档预览功能开发中')));
    }
  }

  /// 处理话题标签点击
  void _handleTagTap(String tag) {
    // TODO: 导航到话题搜索结果页
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('搜索话题: #$tag')));
  }

  /// 处理回复点击
  void _handleReplyTap(Comment comment) {
    setState(() => _replyToUser = comment.commentUsername);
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
    // TODO: 实现关注功能
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('关注功能开发中')));
  }

  /// 处理分享
  void _handleShare() {
    // TODO: 实现分享功能
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('分享功能开发中')));
  }

  /// 导航到用户主页
  void _navigateToUserProfile(String username) {
    context.push('/user_profile/$username');
  }
}
