import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/theme/app_colors.dart';
import '../../models/comment.dart';

/// 评论区组件
/// 显示评论总数、评论列表
/// 满足需求 15.1, 15.2, 15.3, 15.4, 15.5, 15.6
class CommentSection extends StatelessWidget {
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

  /// 点击回复回调
  final Function(Comment comment)? onReplyTap;

  /// 点击点赞回调
  final Function(Comment comment)? onLikeTap;

  /// 点击用户头像回调
  final Function(Comment comment)? onUserTap;

  /// 加载更多回调
  final VoidCallback? onLoadMore;

  const CommentSection({
    super.key,
    required this.comments,
    this.totalCount = 0,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.hasMore = false,
    this.likedCommentIds = const {},
    this.onReplyTap,
    this.onLikeTap,
    this.onUserTap,
    this.onLoadMore,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 评论标题
        _buildHeader(appColors),
        // 分隔线
        Divider(color: appColors?.dividerColor, height: 1),
        // 评论列表
        if (isLoading)
          _buildLoadingState(appColors)
        else if (comments.isEmpty)
          _buildEmptyState(appColors)
        else
          _buildCommentList(appColors),
      ],
    );
  }

  Widget _buildHeader(AppColors? appColors) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 24.h),
      child: Row(
        children: [
          Text(
            '评论',
            style: TextStyle(
              fontSize: 32.sp,
              fontWeight: FontWeight.w600,
              color: appColors?.defaultTextColor,
            ),
          ),
          SizedBox(width: 16.w),
          Text(
            '($totalCount)',
            style: TextStyle(fontSize: 28.sp, color: appColors?.hintText),
          ),
        ],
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

  Widget _buildCommentList(AppColors? appColors) {
    return Column(
      children: [
        ...comments.map((comment) => _buildCommentItem(comment, appColors)),
        if (hasMore) _buildLoadMoreButton(appColors),
        if (isLoadingMore) _buildLoadingMoreIndicator(appColors),
      ],
    );
  }

  Widget _buildCommentItem(Comment comment, AppColors? appColors) {
    final isLiked = comment.id != null && likedCommentIds.contains(comment.id);

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 24.h),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: appColors?.dividerColor ?? Colors.grey[200]!,
            width: 1,
          ),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 用户头像
          GestureDetector(
            onTap: () => onUserTap?.call(comment),
            child: CircleAvatar(
              radius: 36.r,
              backgroundColor: appColors?.cardBackground,
              backgroundImage:
                  comment.userAvatar != null && comment.userAvatar!.isNotEmpty
                  ? NetworkImage(comment.userAvatar!)
                  : null,
              child: comment.userAvatar == null || comment.userAvatar!.isEmpty
                  ? Icon(
                      Icons.person,
                      size: 36.r,
                      color: appColors?.secondaryIconColor,
                    )
                  : null,
            ),
          ),
          SizedBox(width: 24.w),
          // 评论内容
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 用户名
                Text(
                  comment.commentUsername,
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
                SizedBox(height: 16.h),
                // 底部信息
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
                    const Spacer(),
                    // 回复按钮
                    GestureDetector(
                      onTap: () => onReplyTap?.call(comment),
                      behavior: HitTestBehavior.opaque,
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 16.w,
                          vertical: 8.h,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.chat_bubble_outline,
                              size: 32.sp,
                              color: appColors?.hintText,
                            ),
                            SizedBox(width: 8.w),
                            Text(
                              '回复',
                              style: TextStyle(
                                fontSize: 24.sp,
                                color: appColors?.hintText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(width: 32.w),
                    // 点赞按钮
                    GestureDetector(
                      onTap: () => onLikeTap?.call(comment),
                      behavior: HitTestBehavior.opaque,
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 16.w,
                          vertical: 8.h,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isLiked ? Icons.favorite : Icons.favorite_border,
                              size: 32.sp,
                              color: isLiked ? Colors.red : appColors?.hintText,
                            ),
                            SizedBox(width: 8.w),
                            Text(
                              comment.likes > 0
                                  ? _formatCount(comment.likes)
                                  : '赞',
                              style: TextStyle(
                                fontSize: 24.sp,
                                color: isLiked
                                    ? Colors.red
                                    : appColors?.hintText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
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
