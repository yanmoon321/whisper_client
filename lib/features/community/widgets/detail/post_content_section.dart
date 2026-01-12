import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/theme/app_colors.dart';
import '../../models/post.dart';

/// 帖子标题组件
class PostTitle extends StatelessWidget {
  final String title;

  const PostTitle({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 32.w),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 40.sp,
          fontWeight: FontWeight.bold,
          color: appColors?.defaultTextColor,
          height: 1.4,
        ),
      ),
    );
  }
}

/// 帖子正文内容组件
class PostContent extends StatelessWidget {
  final String content;

  const PostContent({super.key, required this.content});

  @override
  Widget build(BuildContext context) {
    if (content.isEmpty) return const SizedBox.shrink();

    final appColors = AppColors.of(context);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 32.w),
      child: Text(
        content,
        style: TextStyle(
          fontSize: 30.sp,
          color: appColors?.defaultTextColor,
          height: 1.7,
        ),
      ),
    );
  }
}

/// 帖子话题标签组件
class PostTags extends StatelessWidget {
  final List<String> tags;
  final ValueChanged<String>? onTagTap;

  const PostTags({super.key, required this.tags, this.onTagTap});

  @override
  Widget build(BuildContext context) {
    if (tags.isEmpty) return const SizedBox.shrink();

    final appColors = AppColors.of(context);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 32.w),
      child: Wrap(
        spacing: 16.w,
        runSpacing: 16.h,
        children: tags.map((tag) {
          return GestureDetector(
            onTap: () => onTagTap?.call(tag),
            child: Text(
              '#$tag',
              style: TextStyle(
                fontSize: 26.sp,
                color: appColors?.primaryBlue,
                fontWeight: FontWeight.w500,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// 帖子发布信息组件（日期+位置）
class PostPublishInfo extends StatelessWidget {
  final DateTime createdAt;
  final String? location;

  const PostPublishInfo({super.key, required this.createdAt, this.location});

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final dateStr = _formatDateTime(createdAt);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 32.w),
      child: Text(
        location != null && location!.isNotEmpty
            ? '$dateStr    $location'
            : dateStr,
        style: TextStyle(fontSize: 24.sp, color: appColors?.hintText),
      ),
    );
  }

  String _formatDateTime(DateTime date) {
    // 格式：2025年4月13日 04:28:22
    return '${date.year}年${date.month}月${date.day}日 '
        '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}:'
        '${date.second.toString().padLeft(2, '0')}';
  }
}

/// 帖子积分显示组件
class PostPoints extends StatelessWidget {
  final int points;

  const PostPoints({super.key, required this.points});

  @override
  Widget build(BuildContext context) {
    if (points <= 0) return const SizedBox.shrink();

    final appColors = AppColors.of(context);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 32.w),
      child: Row(
        children: [
          Icon(Icons.diamond_outlined, color: Colors.amber, size: 40.sp),
          SizedBox(width: 12.w),
          Text(
            '$points',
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
      ),
    );
  }
}

/// 帖子内容区组件（组合所有子组件）
/// 显示标题、积分、描述文本、话题标签、发布日期/时间/地区
/// 满足需求 14.1, 14.2, 14.3, 14.4, 14.5, 14.6
///
/// 注意：此组件已拆分为多个独立组件，可在 post_detail_page.dart 中
/// 按设计图顺序自由组合：
/// - PostTitle: 标题
/// - PostContent: 正文
/// - PostTags: 话题标签
/// - PostPublishInfo: 发布信息（日期+位置）
/// - PostPoints: 积分显示
class PostContentSection extends StatelessWidget {
  /// 帖子数据
  final Post post;

  /// 点击话题标签回调
  final ValueChanged<String>? onTagTap;

  const PostContentSection({super.key, required this.post, this.onTagTap});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(height: 24.h),
        // 标题
        PostTitle(title: post.title),
        SizedBox(height: 16.h),
        // 正文内容
        if (post.content.isNotEmpty) ...[
          PostContent(content: post.content),
          SizedBox(height: 24.h),
        ],
      ],
    );
  }
}
