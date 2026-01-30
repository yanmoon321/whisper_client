import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/theme/app_colors.dart';

/// 话题标签栏组件
///
/// 功能：
/// - 显示正文中已有的标签（蓝框 + 删除按钮）
/// - 显示推荐话题（灰框，点击添加到正文）
/// - 新建按钮（点击在正文末尾插入 # 并聚焦）
///
/// 标签状态完全由正文内容决定（单一数据源）
class TopicTagBar extends StatelessWidget {
  /// 推荐的话题列表（从后端获取）
  final List<String> suggestedTopics;

  /// 正文中已有的标签列表（实时解析）
  final List<String> contentTags;

  /// 点击推荐话题回调（插入到正文）
  final Function(String) onTagSelected;

  /// 删除标签回调（从正文移除）
  final Function(String) onTagRemoved;

  /// 点击新建按钮回调（在正文插入 # 并聚焦）
  final VoidCallback onNewTagTap;

  /// 是否正在加载话题
  final bool isLoading;

  const TopicTagBar({
    super.key,
    required this.suggestedTopics,
    required this.contentTags,
    required this.onTagSelected,
    required this.onTagRemoved,
    required this.onNewTagTap,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final fixedHeight = 60.h;

    // 如果正在加载，显示加载指示器
    if (isLoading) {
      return SizedBox(
        height: fixedHeight,
        child: Center(
          child: SizedBox(
            width: 24.r,
            height: 24.r,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: appColors?.primaryBlue,
            ),
          ),
        ),
      );
    }

    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: fixedHeight),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            // 1. 已选标签（正文中存在的，蓝框 + 删除按钮）
            ...contentTags.map((tag) {
              return Padding(
                padding: EdgeInsets.only(right: 12.w),
                child: _buildSelectedChip(context, appColors, tag),
              );
            }),
            // 2. 新建按钮
            _buildAddButton(context, appColors),
            // 3. 推荐标签（过滤掉已在正文中的）
            ...suggestedTopics.where((t) => !contentTags.contains(t)).map((
              topic,
            ) {
              return Padding(
                padding: EdgeInsets.only(right: 12.w),
                child: _buildSuggestedChip(context, appColors, topic),
              );
            }),
          ],
        ),
      ),
    );
  }

  /// 构建已选标签（蓝框 + 删除按钮）
  Widget _buildSelectedChip(
    BuildContext context,
    AppColors? appColors,
    String tag,
  ) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
      decoration: BoxDecoration(
        color:
            appColors?.primaryBlue?.withValues(alpha: 0.1) ??
            Colors.blue.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(32.r),
        border: Border.all(
          color: appColors?.primaryBlue ?? Colors.blue,
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '#',
            style: TextStyle(
              fontSize: 26.sp,
              fontWeight: FontWeight.w600,
              color: appColors?.primaryBlue,
            ),
          ),
          SizedBox(width: 4.w),
          Text(
            tag,
            style: TextStyle(fontSize: 26.sp, color: appColors?.primaryBlue),
          ),
          SizedBox(width: 8.w),
          GestureDetector(
            onTap: () => onTagRemoved(tag),
            child: Icon(Icons.close, size: 28.r, color: appColors?.primaryBlue),
          ),
        ],
      ),
    );
  }

  /// 构建推荐标签（灰框）
  Widget _buildSuggestedChip(
    BuildContext context,
    AppColors? appColors,
    String topic,
  ) {
    return GestureDetector(
      onTap: () => onTagSelected(topic),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 12.h),
        decoration: BoxDecoration(
          color: appColors?.cardBackground ?? Colors.grey[100],
          borderRadius: BorderRadius.circular(32.r),
          border: Border.all(
            color: appColors?.dividerColor ?? Colors.grey[300]!,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '#',
              style: TextStyle(
                fontSize: 26.sp,
                fontWeight: FontWeight.w600,
                color: appColors?.hintText,
              ),
            ),
            SizedBox(width: 4.w),
            Text(
              topic,
              style: TextStyle(
                fontSize: 26.sp,
                color: appColors?.defaultTextColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 构建新建按钮
  Widget _buildAddButton(BuildContext context, AppColors? appColors) {
    return Padding(
      padding: EdgeInsets.only(right: 12.w),
      child: GestureDetector(
        onTap: onNewTagTap,
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 12.h),
          decoration: BoxDecoration(
            color: appColors?.cardBackground ?? Colors.grey[100],
            borderRadius: BorderRadius.circular(32.r),
            border: Border.all(
              color: appColors?.dividerColor ?? Colors.grey[300]!,
              style: BorderStyle.solid,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.add, size: 28.r, color: appColors?.hintText),
              SizedBox(width: 4.w),
              Text(
                '新建',
                style: TextStyle(fontSize: 26.sp, color: appColors?.hintText),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
