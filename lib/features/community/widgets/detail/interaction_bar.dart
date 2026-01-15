import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/theme/app_colors.dart';

/// 底部互动栏组件
/// 显示评论输入框、下载数、评论数、点赞数
/// 满足需求 16.1, 16.2, 16.3, 16.4, 16.5, 16.6, 16.7
class InteractionBar extends StatelessWidget {
  /// 下载数
  final int downloadCount;

  /// 评论数
  final int commentCount;

  /// 点赞数
  final int likeCount;

  /// 是否已点赞
  final bool isLiked;

  /// 是否正在下载
  final bool isDownloading;

  /// 下载进度 (0.0 - 1.0)
  final double? downloadProgress;

  /// 点击评论输入框回调
  final VoidCallback? onCommentTap;

  /// 点击下载回调
  final VoidCallback? onDownloadTap;

  /// 点击点赞回调
  final VoidCallback? onLikeTap;

  /// 评论输入框提示文字
  final String hintText;

  /// 固定的底部安全区域高度（由父组件缓存传入，避免键盘弹出时变化）
  final double? fixedBottomPadding;

  const InteractionBar({
    super.key,
    this.downloadCount = 0,
    this.commentCount = 0,
    this.likeCount = 0,
    this.isLiked = false,
    this.isDownloading = false,
    this.downloadProgress,
    this.onCommentTap,
    this.onDownloadTap,
    this.onLikeTap,
    this.hintText = '写个评论',
    this.fixedBottomPadding,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    // 优先使用父组件传入的固定值，否则使用当前 MediaQuery 的值
    final bottomPadding =
        fixedBottomPadding ?? MediaQuery.of(context).padding.bottom;

    return Container(
      padding: EdgeInsets.only(
        left: 32.w,
        right: 32.w,
        top: 16.h,
        // 始终保持底部安全区域 padding
        bottom: 16.h + bottomPadding,
      ),
      decoration: BoxDecoration(
        color: appColors?.scaffoldBackground,
        border: Border(
          top: BorderSide(color: appColors?.dividerColor ?? Colors.grey[200]!),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        children: [
          // 评论输入框
          Expanded(child: _buildCommentInput(appColors)),
          SizedBox(width: 24.w),
          // 下载按钮
          _buildActionButton(
            icon: Icons.download_outlined,
            count: downloadCount,
            isActive: false,
            isLoading: isDownloading,
            progress: downloadProgress,
            onTap: onDownloadTap,
            appColors: appColors,
          ),
          SizedBox(width: 24.w),
          // 评论按钮
          _buildActionButton(
            icon: Icons.chat_bubble_outline,
            count: commentCount,
            isActive: false,
            onTap: onCommentTap,
            appColors: appColors,
          ),
          SizedBox(width: 24.w),
          // 点赞按钮
          _buildActionButton(
            icon: isLiked ? Icons.favorite : Icons.favorite_border,
            count: likeCount,
            isActive: isLiked,
            activeColor: Colors.red,
            onTap: onLikeTap,
            appColors: appColors,
          ),
        ],
      ),
    );
  }

  Widget _buildCommentInput(AppColors? appColors) {
    return GestureDetector(
      onTap: onCommentTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 20.h),
        decoration: BoxDecoration(
          color: appColors?.cardBackground,
          borderRadius: BorderRadius.circular(40.r),
        ),
        child: Row(
          children: [
            Icon(Icons.edit_outlined, size: 32.sp, color: appColors?.hintText),
            SizedBox(width: 16.w),
            Expanded(
              child: Text(
                hintText,
                style: TextStyle(fontSize: 28.sp, color: appColors?.hintText),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required int count,
    required bool isActive,
    Color? activeColor,
    bool isLoading = false,
    double? progress,
    VoidCallback? onTap,
    AppColors? appColors,
  }) {
    final color = isActive
        ? (activeColor ?? appColors?.primaryBlue)
        : appColors?.secondaryIconColor;

    return GestureDetector(
      onTap: isLoading ? null : onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 8.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isLoading && progress != null)
              SizedBox(
                width: 44.r,
                height: 44.r,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CircularProgressIndicator(
                      value: progress,
                      strokeWidth: 4,
                      color: appColors?.primaryBlue,
                      backgroundColor: appColors?.dividerColor,
                    ),
                    Text(
                      '${(progress * 100).toInt()}',
                      style: TextStyle(
                        fontSize: 16.sp,
                        color: appColors?.primaryBlue,
                      ),
                    ),
                  ],
                ),
              )
            else if (isLoading)
              SizedBox(
                width: 44.r,
                height: 44.r,
                child: CircularProgressIndicator(
                  strokeWidth: 4,
                  color: appColors?.primaryBlue,
                ),
              )
            else
              Icon(icon, size: 44.r, color: color),
            SizedBox(height: 4.h),
            Text(
              _formatCount(count),
              style: TextStyle(fontSize: 20.sp, color: color),
            ),
          ],
        ),
      ),
    );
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
