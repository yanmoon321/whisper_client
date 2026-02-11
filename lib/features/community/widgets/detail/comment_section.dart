import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/common/app_avatar.dart';
import '../../models/comment.dart';
import '../../models/sub_comment.dart';

/// 评论区组件
/// 显示评论总数、评论列表、二级评论
/// 满足需求 15.1, 15.2, 15.3, 15.4, 15.5, 15.6
class CommentSection extends ConsumerWidget {
  /// 评论列表
  final List<Comment> comments;

  /// 评论总数
  final int totalCount;

  /// 是否正在加载
  final bool isLoading;

  /// 是否正在加载更多
  final bool isLoadingMore;

  /// 是否还有更多评论
  final bool hasMore;

  /// 已点赞的评论ID集合
  final Set<String> likedCommentIds;

  /// 点击回复一级评论回调
  final Function(Comment comment)? onReplyTap;

  /// 点击回复二级评论回调（传入一级评论ID和被回复的用户名）
  final Function(String commentId, String replyToUsername)?
  onReplySubCommentTap;

  /// 点击点赞回调
  final Function(Comment comment)? onLikeTap;

  /// 点击用户头像回调
  final Function(Comment comment)? onUserTap;

  /// 加载更多回调
  final VoidCallback? onLoadMore;

  /// 展开/折叠二级评论回调
  final Function(String commentId)? onToggleSubComments;

  /// 是否为只读模式（公共帖子不允许评论）
  final bool isReadOnly;

  const CommentSection({
    super.key,
    required this.comments,
    this.totalCount = 0,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.hasMore = false,
    this.likedCommentIds = const {},
    this.onReplyTap,
    this.onReplySubCommentTap,
    this.onLikeTap,
    this.onUserTap,
    this.onLoadMore,
    this.onToggleSubComments,
    this.isReadOnly = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appColors = AppColors.of(context);
    final authUsername = ref.watch(authProvider.select((s) => s.username));
    final authNickname = ref.watch(authProvider.select((s) => s.nickname));
    final authAvatarPath = ref.watch(authProvider.select((s) => s.avatarPath));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 评论标题
        _buildHeader(appColors),
        // 评论列表
        if (isLoading)
          _buildLoadingState(appColors)
        else if (comments.isEmpty)
          _buildEmptyState(appColors)
        else
          _buildCommentList(
            appColors,
            authUsername: authUsername,
            authNickname: authNickname,
            authAvatarPath: authAvatarPath,
          ),
      ],
    );
  }

  Widget _buildHeader(AppColors? appColors) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 24.h),
      child: Text(
        '共 $totalCount 条评论',
        style: TextStyle(
          fontSize: 28.sp,
          fontWeight: FontWeight.w500,
          color: appColors?.defaultTextColor,
        ),
      ),
    );
  }

  Widget _buildLoadingState(AppColors? appColors) {
    return Padding(
      padding: EdgeInsets.all(64.w),
      child: Center(
        child: CircularProgressIndicator(
          strokeWidth: 4,
          color: appColors?.primaryBlue,
        ),
      ),
    );
  }

  Widget _buildEmptyState(AppColors? appColors) {
    return Padding(
      padding: EdgeInsets.all(64.w),
      child: Center(
        child: Column(
          children: [
            Icon(
              Icons.chat_bubble_outline,
              size: 96.r,
              color: appColors?.secondaryIconColor,
            ),
            SizedBox(height: 24.h),
            Text(
              '暂无评论，快来抢沙发吧~',
              style: TextStyle(fontSize: 28.sp, color: appColors?.hintText),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCommentList(
    AppColors? appColors, {
    required String? authUsername,
    required String? authNickname,
    required String? authAvatarPath,
  }) {
    return Column(
      children: [
        ...comments.map(
          (comment) => _buildCommentWithSubComments(
            comment,
            appColors,
            authUsername: authUsername,
            authNickname: authNickname,
            authAvatarPath: authAvatarPath,
          ),
        ),
        if (hasMore) _buildLoadMoreButton(appColors),
        if (isLoadingMore) _buildLoadingMoreIndicator(appColors),
      ],
    );
  }

  /// 构建一级评论及其二级评论
  Widget _buildCommentWithSubComments(
    Comment comment,
    AppColors? appColors, {
    required String? authUsername,
    required String? authNickname,
    required String? authAvatarPath,
  }) {
    final hasSubComments = comment.subCommentTotal > 0;
    final commentId = comment.id;

    debugPrint(
      '[CommentSection] 构建评论: id=$commentId, hasSubComments=$hasSubComments, isExpanded=${comment.isExpanded}, isLoadingSubComments=${comment.isLoadingSubComments}, subComments.length=${comment.subComments.length}',
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 一级评论
        _buildCommentItem(
          comment,
          appColors,
          authUsername: authUsername,
          authNickname: authNickname,
          authAvatarPath: authAvatarPath,
        ),
        // 查看回复按钮 / 二级评论列表（仅当有二级评论且 commentId 有效时显示）
        if (hasSubComments && commentId != null) ...[
          if (comment.isLoadingSubComments) ...[
            _buildSubCommentsLoading(appColors),
          ] else if (comment.isExpanded && comment.subComments.isNotEmpty) ...[
            _buildSubCommentsList(
              comment,
              appColors,
              authUsername: authUsername,
              authNickname: authNickname,
              authAvatarPath: authAvatarPath,
            ),
          ] else ...[
            _buildViewRepliesButton(comment, appColors),
          ],
        ],
      ],
    );
  }

  /// 构建"查看 x 条回复"按钮
  Widget _buildViewRepliesButton(Comment comment, AppColors? appColors) {
    final commentId = comment.id;
    if (commentId == null) return const SizedBox.shrink();

    return Padding(
      padding: EdgeInsets.only(left: 96.w, bottom: 8.h),
      child: GestureDetector(
        onTap: () {
          debugPrint('[CommentSection] 点击查看回复: commentId=$commentId');
          onToggleSubComments?.call(commentId);
        },
        behavior: HitTestBehavior.opaque,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48.w,
              height: 1,
              color: appColors?.hintText?.withValues(alpha: 0.3),
            ),
            SizedBox(width: 16.w),
            Text(
              '查看 ${comment.subCommentTotal} 条回复',
              style: TextStyle(fontSize: 24.sp, color: appColors?.primaryBlue),
            ),
            Icon(
              Icons.keyboard_arrow_down,
              size: 32.r,
              color: appColors?.primaryBlue,
            ),
          ],
        ),
      ),
    );
  }

  /// 构建二级评论加载中状态
  Widget _buildSubCommentsLoading(AppColors? appColors) {
    return Padding(
      padding: EdgeInsets.only(left: 96.w, top: 4.h, bottom: 8.h),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 32.r,
            height: 32.r,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: appColors?.primaryBlue,
            ),
          ),
          SizedBox(width: 16.w),
          Text(
            '加载中...',
            style: TextStyle(fontSize: 24.sp, color: appColors?.hintText),
          ),
        ],
      ),
    );
  }

  /// 构建二级评论列表
  Widget _buildSubCommentsList(
    Comment parentComment,
    AppColors? appColors, {
    required String? authUsername,
    required String? authNickname,
    required String? authAvatarPath,
  }) {
    final commentId = parentComment.id;
    if (commentId == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 二级评论列表（缩进显示）
        ...parentComment.subComments.map(
          (subComment) => _buildSubCommentItem(
            parentComment,
            subComment,
            appColors,
            authUsername: authUsername,
            authNickname: authNickname,
            authAvatarPath: authAvatarPath,
          ),
        ),
        // 收起按钮
        Padding(
          padding: EdgeInsets.only(left: 96.w, bottom: 8.h),
          child: GestureDetector(
            onTap: () {
              debugPrint('[CommentSection] 点击收起: commentId=$commentId');
              onToggleSubComments?.call(commentId);
            },
            behavior: HitTestBehavior.opaque,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 48.w,
                  height: 1,
                  color: appColors?.hintText?.withValues(alpha: 0.3),
                ),
                SizedBox(width: 16.w),
                Text(
                  '收起',
                  style: TextStyle(
                    fontSize: 24.sp,
                    color: appColors?.primaryBlue,
                  ),
                ),
                Icon(
                  Icons.keyboard_arrow_up,
                  size: 32.r,
                  color: appColors?.primaryBlue,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// 构建单条二级评论
  Widget _buildSubCommentItem(
    Comment parentComment,
    SubComment subComment,
    AppColors? appColors, {
    required String? authUsername,
    required String? authNickname,
    required String? authAvatarPath,
  }) {
    final isMe =
        authUsername != null && authUsername == subComment.commentUsername;
    final resolvedAvatar = isMe ? authAvatarPath : null;
    final resolvedName = isMe
        ? ((authNickname?.trim().isNotEmpty == true)
              ? authNickname!.trim()
              : subComment.commentUsername)
        : subComment.commentUsername;

    return Container(
      padding: EdgeInsets.only(
        left: 96.w, // 缩进，与一级评论头像对齐
        right: 32.w,
        top: 8.h,
        bottom: 8.h,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 用户头像（小一点）
          AppAvatar(avatar: resolvedAvatar, size: 56.r),
          SizedBox(width: 16.w),
          // 评论内容区域
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 用户名
                Text(
                  resolvedName,
                  style: TextStyle(
                    fontSize: 26.sp,
                    fontWeight: FontWeight.w500,
                    color: appColors?.defaultTextColor,
                  ),
                ),
                SizedBox(height: 6.h),
                // 评论内容（可能包含 @用户名）
                _buildSubCommentContent(subComment.content, appColors),
                SizedBox(height: 8.h),
                // 底部信息：时间 - 回复
                Row(
                  children: [
                    // 时间
                    Text(
                      _formatTime(subComment.createdAt),
                      style: TextStyle(
                        fontSize: 22.sp,
                        color: appColors?.hintText,
                      ),
                    ),
                    // 回复按钮（纯文字，无图标）
                    SizedBox(width: 24.w),
                    GestureDetector(
                      onTap: () => onReplySubCommentTap?.call(
                        parentComment.id!,
                        subComment.commentUsername,
                      ),
                      behavior: HitTestBehavior.opaque,
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 8.w,
                          vertical: 4.h,
                        ),
                        child: Text(
                          '回复',
                          style: TextStyle(
                            fontSize: 22.sp,
                            color: appColors?.hintText,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // 右侧：点赞按钮（竖直布局：图标在上，数字在下）
          GestureDetector(
            onTap: () {
              // TODO: 实现二级评论点赞
            },
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: EdgeInsets.only(left: 16.w),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.thumb_up_outlined,
                    size: 28.sp,
                    color: appColors?.hintText,
                  ),
                  if (subComment.likes > 0) ...[
                    SizedBox(height: 2.h),
                    Text(
                      _formatCount(subComment.likes),
                      style: TextStyle(
                        fontSize: 18.sp,
                        color: appColors?.hintText,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 构建二级评论内容（处理 @用户名 高亮）
  Widget _buildSubCommentContent(String content, AppColors? appColors) {
    // 检查是否以 @用户名 开头
    final atPattern = RegExp(r'^@(\S+)\s');
    final match = atPattern.firstMatch(content);

    if (match != null) {
      final username = match.group(1)!;
      final restContent = content.substring(match.end);
      return RichText(
        text: TextSpan(
          children: [
            TextSpan(
              text: '@$username ',
              style: TextStyle(
                fontSize: 26.sp,
                color: appColors?.primaryBlue,
                height: 1.4,
              ),
            ),
            TextSpan(
              text: restContent,
              style: TextStyle(
                fontSize: 26.sp,
                color: appColors?.defaultTextColor,
                height: 1.4,
              ),
            ),
          ],
        ),
      );
    }

    return Text(
      content,
      style: TextStyle(
        fontSize: 26.sp,
        color: appColors?.defaultTextColor,
        height: 1.4,
      ),
    );
  }

  Widget _buildCommentItem(
    Comment comment,
    AppColors? appColors, {
    required String? authUsername,
    required String? authNickname,
    required String? authAvatarPath,
  }) {
    final isLiked = comment.id != null && likedCommentIds.contains(comment.id);
    final isMe =
        authUsername != null && authUsername == comment.commentUsername;
    final resolvedAvatar = isMe ? authAvatarPath : comment.userAvatar;
    final resolvedName = isMe
        ? ((authNickname?.trim().isNotEmpty == true)
              ? authNickname!.trim()
              : comment.commentUsername)
        : comment.commentUsername;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 12.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 用户头像
          GestureDetector(
            onTap: () => onUserTap?.call(comment),
            child: AppAvatar(avatar: resolvedAvatar, size: 72.r),
          ),
          SizedBox(width: 24.w),
          // 评论内容区域
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 用户名
                Text(
                  resolvedName,
                  style: TextStyle(
                    fontSize: 28.sp,
                    fontWeight: FontWeight.w500,
                    color: appColors?.defaultTextColor,
                  ),
                ),
                SizedBox(height: 8.h),
                // 评论内容
                Text(
                  comment.content,
                  style: TextStyle(
                    fontSize: 28.sp,
                    color: appColors?.defaultTextColor,
                    height: 1.5,
                  ),
                ),
                SizedBox(height: 12.h),
                // 底部信息：时间 - 位置 - 回复
                Row(
                  children: [
                    // 时间
                    Text(
                      _formatTime(comment.createdAt),
                      style: TextStyle(
                        fontSize: 24.sp,
                        color: appColors?.hintText,
                      ),
                    ),
                    // 地区
                    if (comment.region != null &&
                        comment.region!.isNotEmpty) ...[
                      SizedBox(width: 16.w),
                      Text(
                        comment.region!,
                        style: TextStyle(
                          fontSize: 24.sp,
                          color: appColors?.hintText,
                        ),
                      ),
                    ],
                    // 回复按钮（纯文字，无图标）
                    SizedBox(width: 24.w),
                    GestureDetector(
                      onTap: () => onReplyTap?.call(comment),
                      behavior: HitTestBehavior.opaque,
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 8.w,
                          vertical: 4.h,
                        ),
                        child: Text(
                          '回复',
                          style: TextStyle(
                            fontSize: 24.sp,
                            color: appColors?.hintText,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // 右侧：点赞按钮（竖直布局：图标在上，数字在下）
          GestureDetector(
            onTap: () => onLikeTap?.call(comment),
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: EdgeInsets.only(left: 16.w),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isLiked ? Icons.thumb_up : Icons.thumb_up_outlined,
                    size: 32.sp,
                    color: isLiked
                        ? appColors?.primaryBlue
                        : appColors?.hintText,
                  ),
                  if (comment.likes > 0) ...[
                    SizedBox(height: 2.h),
                    Text(
                      _formatCount(comment.likes),
                      style: TextStyle(
                        fontSize: 20.sp,
                        color: isLiked
                            ? appColors?.primaryBlue
                            : appColors?.hintText,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadMoreButton(AppColors? appColors) {
    return GestureDetector(
      onTap: onLoadMore,
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 32.h),
        child: Center(
          child: Text(
            '查看更多评论',
            style: TextStyle(fontSize: 28.sp, color: appColors?.primaryBlue),
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingMoreIndicator(AppColors? appColors) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 32.h),
      child: Center(
        child: SizedBox(
          width: 40.r,
          height: 40.r,
          child: CircularProgressIndicator(
            strokeWidth: 4,
            color: appColors?.primaryBlue,
          ),
        ),
      ),
    );
  }

  String _formatTime(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inDays == 0) {
      if (diff.inHours == 0) {
        if (diff.inMinutes == 0) {
          return '刚刚';
        }
        return '${diff.inMinutes}分钟前';
      }
      return '${diff.inHours}小时前';
    } else if (diff.inDays == 1) {
      return '昨天';
    } else if (diff.inDays < 7) {
      return '${diff.inDays}天前';
    } else if (diff.inDays < 365) {
      return '${date.month}-${date.day}';
    } else {
      return '${date.year}-${date.month}-${date.day}';
    }
  }

  String _formatCount(int count) {
    if (count >= 10000) {
      return '${(count / 10000).toStringAsFixed(1)}万';
    } else if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}k';
    }
    return count.toString();
  }
}
