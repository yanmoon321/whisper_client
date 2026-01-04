import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/theme/app_colors.dart';
import '../../models/post.dart';

/// 帖子内容区组件
/// 显示标题、积分、描述文本、话题标签、发布日期/时间/地区
/// 满足需求 14.1, 14.2, 14.3, 14.4, 14.5, 14.6
class PostContentSection extends StatelessWidget {
  /// 帖子数据
  final Post post;

  /// 点击话题标签回调
  final ValueChanged<String>? onTagTap;

  const PostContentSection({super.key, required this.post, this.onTagTap});

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    return Padding(
      padding: EdgeInsets.all(32.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 标题
          _buildTitle(appColors),
          SizedBox(height: 24.h),
          // 积分（如果有）
          if (post.attachmentCost > 0) ...[
            _buildPoints(appColors),
            SizedBox(height: 24.h),
          ],
          // 描述文本
          if (post.content.isNotEmpty) ...[
            _buildContent(appColors),
            SizedBox(height: 32.h),
          ],
          // 话题标签
          if (post.tags.isNotEmpty) ...[
            _buildTags(appColors),
            SizedBox(height: 32.h),
          ],
          // 发布信息
          _buildPublishInfo(appColors),
        ],
      ),
    );
  }

  /// 构建标题
  Widget _buildTitle(AppColors? appColors) {
    return Text(
      post.title,
      style: TextStyle(
        fontSize: 40.sp,
        fontWeight: FontWeight.bold,
        color: appColors?.defaultTextColor,
        height: 1.4,
      ),
    );
  }

  /// 构建积分显示
  Widget _buildPoints(AppColors? appColors) {
    return Row(
      children: [
        Icon(Icons.diamond_outlined, color: Colors.amber, size: 40.sp),
        SizedBox(width: 12.w),
        Text(
          '${post.attachmentCost}',
          style: TextStyle(
            color: Colors.amber,
            fontSize: 36.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(width: 16.w),
        Text(
          '积分',
          style: TextStyle(color: appColors?.hintText, fontSize: 28.sp),
        ),
      ],
    );
  }

  /// 构建内容文本
  Widget _buildContent(AppColors? appColors) {
    return Text(
      post.content,
      style: TextStyle(
        fontSize: 30.sp,
        color: appColors?.defaultTextColor,
        height: 1.7,
      ),
    );
  }

  /// 构建话题标签
  Widget _buildTags(AppColors? appColors) {
    return Wrap(
      spacing: 16.w,
      runSpacing: 16.h,
      children: post.tags.map((tag) {
        return GestureDetector(
          onTap: () => onTagTap?.call(tag),
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 12.h),
            decoration: BoxDecoration(
              color: appColors?.primaryBlue?.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(32.r),
            ),
            child: Text(
              '#$tag',
              style: TextStyle(
                fontSize: 26.sp,
                color: appColors?.primaryBlue,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  /// 构建发布信息
  Widget _buildPublishInfo(AppColors? appColors) {
    final dateStr = _formatDateTime(post.createdAt);
    final location = post.postPosition;

    return Row(
      children: [
        Icon(Icons.access_time, size: 28.sp, color: appColors?.hintText),
        SizedBox(width: 8.w),
        Text(
          dateStr,
          style: TextStyle(fontSize: 24.sp, color: appColors?.hintText),
        ),
        if (location != null && location.isNotEmpty) ...[
          SizedBox(width: 24.w),
          Icon(
            Icons.location_on_outlined,
            size: 28.sp,
            color: appColors?.hintText,
          ),
          SizedBox(width: 8.w),
          Expanded(
            child: Text(
              location,
              style: TextStyle(fontSize: 24.sp, color: appColors?.hintText),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ],
    );
  }

  String _formatDateTime(DateTime date) {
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
      return '昨天 ${_formatTime(date)}';
    } else if (diff.inDays < 7) {
      return '${diff.inDays}天前';
    } else {
      return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')} ${_formatTime(date)}';
    }
  }

  String _formatTime(DateTime date) {
    return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }
}
