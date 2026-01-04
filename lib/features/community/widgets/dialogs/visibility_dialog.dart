import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/theme/app_colors.dart';
import '../../models/post.dart';

/// 可见范围选择弹窗
///
/// 满足需求:
/// - 8.1.1: 显示可见性选项
/// - 8.1.2: 选择公开可见
/// - 8.1.3: 选择私密
/// - 8.1.4: 选择部分好友可见
/// - 8.1.5: 高亮当前选中项
/// - 8.1.6: 确认选择后关闭对话框
class VisibilityDialog extends StatefulWidget {
  /// 当前可见性
  final PostVisibility currentVisibility;

  /// 可见性选择回调
  final Function(PostVisibility) onVisibilitySelected;

  /// 选择好友回调
  final VoidCallback onSelectFriendsTap;

  const VisibilityDialog({
    super.key,
    required this.currentVisibility,
    required this.onVisibilitySelected,
    required this.onSelectFriendsTap,
  });

  /// 显示可见性选择弹窗
  static Future<void> show(
    BuildContext context, {
    required PostVisibility currentVisibility,
    required Function(PostVisibility) onVisibilitySelected,
    required VoidCallback onSelectFriendsTap,
  }) {
    return showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => VisibilityDialog(
        currentVisibility: currentVisibility,
        onVisibilitySelected: onVisibilitySelected,
        onSelectFriendsTap: onSelectFriendsTap,
      ),
    );
  }

  @override
  State<VisibilityDialog> createState() => _VisibilityDialogState();
}

class _VisibilityDialogState extends State<VisibilityDialog> {
  late PostVisibility _selectedVisibility;

  @override
  void initState() {
    super.initState();
    _selectedVisibility = widget.currentVisibility;
  }

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    return Container(
      decoration: BoxDecoration(
        color: appColors?.scaffoldBackground ?? Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32.r)),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 拖动指示器
            _buildDragHandle(appColors),
            // 标题
            _buildTitle(appColors),
            // 选项列表
            _buildOptionsList(appColors),
            // 底部间距
            SizedBox(height: 32.h),
          ],
        ),
      ),
    );
  }

  /// 构建拖动指示器
  Widget _buildDragHandle(AppColors? appColors) {
    return Container(
      margin: EdgeInsets.only(top: 24.h),
      width: 80.w,
      height: 8.h,
      decoration: BoxDecoration(
        color: appColors?.dividerColor ?? Colors.grey[300],
        borderRadius: BorderRadius.circular(4.r),
      ),
    );
  }

  /// 构建标题
  Widget _buildTitle(AppColors? appColors) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 32.h),
      child: Text(
        '谁可以看',
        style: TextStyle(
          fontSize: 36.sp,
          fontWeight: FontWeight.w600,
          color: appColors?.defaultTextColor,
        ),
      ),
    );
  }

  /// 构建选项列表
  Widget _buildOptionsList(AppColors? appColors) {
    return Column(
      children: [
        // 公开可见
        _buildOptionItem(
          appColors: appColors,
          icon: Icons.public,
          title: '公开可见',
          subtitle: '所有人都可以看到',
          visibility: PostVisibility.public,
        ),
        Divider(height: 1, color: appColors?.dividerColor, indent: 112.w),
        // 私密
        _buildOptionItem(
          appColors: appColors,
          icon: Icons.lock_outline,
          title: '私密',
          subtitle: '仅自己可见',
          visibility: PostVisibility.private,
        ),
        Divider(height: 1, color: appColors?.dividerColor, indent: 112.w),
        // 部分好友可见
        _buildOptionItem(
          appColors: appColors,
          icon: Icons.group_outlined,
          title: '部分好友可见',
          subtitle: '选择可以看到的好友',
          visibility: PostVisibility.friends,
          showArrow: true,
        ),
      ],
    );
  }

  /// 构建选项项
  Widget _buildOptionItem({
    required AppColors? appColors,
    required IconData icon,
    required String title,
    required String subtitle,
    required PostVisibility visibility,
    bool showArrow = false,
  }) {
    final isSelected = _selectedVisibility == visibility;

    return InkWell(
      onTap: () => _onOptionTap(visibility),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 32.h),
        color: isSelected
            ? (appColors?.selectedBackground ??
                  Colors.blue.withValues(alpha: 0.1))
            : Colors.transparent,
        child: Row(
          children: [
            // 图标
            Container(
              width: 80.r,
              height: 80.r,
              decoration: BoxDecoration(
                color: isSelected
                    ? (appColors?.primaryBlue ?? Colors.blue)
                    : (appColors?.cardBackground ?? Colors.grey[100]),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 40.r,
                color: isSelected
                    ? Colors.white
                    : (appColors?.secondaryIconColor ?? Colors.grey),
              ),
            ),
            SizedBox(width: 24.w),
            // 文字
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 32.sp,
                      fontWeight: isSelected
                          ? FontWeight.w600
                          : FontWeight.normal,
                      color: appColors?.defaultTextColor,
                    ),
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 24.sp,
                      color: appColors?.explainTextColor,
                    ),
                  ),
                ],
              ),
            ),
            // 选中指示器或箭头
            if (isSelected && !showArrow)
              Icon(
                Icons.check_circle,
                size: 48.r,
                color: appColors?.primaryBlue ?? Colors.blue,
              )
            else if (showArrow)
              Icon(
                Icons.chevron_right,
                size: 48.r,
                color: appColors?.secondaryIconColor,
              ),
          ],
        ),
      ),
    );
  }

  /// 选项点击处理
  void _onOptionTap(PostVisibility visibility) {
    setState(() {
      _selectedVisibility = visibility;
    });

    if (visibility == PostVisibility.friends) {
      // 选择部分好友可见时，打开好友选择器
      Navigator.pop(context);
      widget.onSelectFriendsTap();
    } else {
      // 其他选项直接应用
      widget.onVisibilitySelected(visibility);
      Navigator.pop(context);
    }
  }
}
