import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/theme/app_colors.dart';

/// 加号菜单弹窗
/// 包含发布帖子、创建群聊空间选项
/// 点击外部关闭菜单
class AddMenuDialog extends StatelessWidget {
  /// 点击发布帖子回调
  final VoidCallback onPublishPostTap;

  /// 点击创建群聊回调
  final VoidCallback onCreateGroupTap;

  const AddMenuDialog({
    super.key,
    required this.onPublishPostTap,
    required this.onCreateGroupTap,
  });

  /// 显示菜单弹窗
  static Future<void> show(
    BuildContext context, {
    required VoidCallback onPublishPostTap,
    required VoidCallback onCreateGroupTap,
  }) {
    return showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.3),
      builder: (context) => AddMenuDialog(
        onPublishPostTap: () {
          Navigator.pop(context);
          onPublishPostTap();
        },
        onCreateGroupTap: () {
          Navigator.pop(context);
          onCreateGroupTap();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    return GestureDetector(
      // 点击外部关闭菜单
      onTap: () => Navigator.pop(context),
      behavior: HitTestBehavior.opaque,
      child: Material(
        color: Colors.transparent,
        child: Stack(
          children: [
            // 菜单定位在右上角
            Positioned(
              top: MediaQuery.of(context).padding.top + 112.h,
              right: 32.w,
              child: GestureDetector(
                // 阻止点击菜单时关闭
                onTap: () {},
                child: _buildMenuContent(context, appColors),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 构建菜单内容
  Widget _buildMenuContent(BuildContext context, AppColors? appColors) {
    return Container(
      width: 320.w,
      decoration: BoxDecoration(
        color: appColors?.elevatedCardBackground ?? Colors.white,
        borderRadius: BorderRadius.circular(24.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 32,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 发布帖子选项
          _buildMenuItem(
            context,
            icon: Icons.send_outlined,
            label: '发布帖子',
            onTap: onPublishPostTap,
            appColors: appColors,
          ),
          // 分隔线
          Divider(
            height: 1,
            color: appColors?.dividerColor,
            indent: 32.w,
            endIndent: 32.w,
          ),
          // 创建群聊空间选项
          _buildMenuItem(
            context,
            icon: Icons.group_add_outlined,
            label: '创建群聊空间',
            onTap: onCreateGroupTap,
            appColors: appColors,
          ),
        ],
      ),
    );
  }

  /// 构建菜单项
  Widget _buildMenuItem(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    required AppColors? appColors,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24.r),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 28.h),
        child: Row(
          children: [
            Icon(icon, size: 40.r, color: appColors?.iconColor),
            SizedBox(width: 24.w),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 28.sp,
                  color: appColors?.defaultTextColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 加号菜单下拉组件（另一种实现方式）
/// 可以作为PopupMenuButton的替代方案
class AddMenuPopup extends StatelessWidget {
  /// 点击发布帖子回调
  final VoidCallback onPublishPostTap;

  /// 点击创建群聊回调
  final VoidCallback onCreateGroupTap;

  /// 子组件（触发按钮）
  final Widget child;

  const AddMenuPopup({
    super.key,
    required this.onPublishPostTap,
    required this.onCreateGroupTap,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    return PopupMenuButton<String>(
      offset: Offset(0, 16.h),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24.r)),
      color: appColors?.elevatedCardBackground ?? Colors.white,
      elevation: 8,
      onSelected: (value) {
        switch (value) {
          case 'publish':
            onPublishPostTap();
            break;
          case 'group':
            onCreateGroupTap();
            break;
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem<String>(
          value: 'publish',
          child: Row(
            children: [
              Icon(
                Icons.send_outlined,
                size: 40.r,
                color: appColors?.iconColor,
              ),
              SizedBox(width: 24.w),
              Text(
                '发布帖子',
                style: TextStyle(
                  fontSize: 28.sp,
                  color: appColors?.defaultTextColor,
                ),
              ),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'group',
          child: Row(
            children: [
              Icon(
                Icons.group_add_outlined,
                size: 40.r,
                color: appColors?.iconColor,
              ),
              SizedBox(width: 24.w),
              Text(
                '创建群聊空间',
                style: TextStyle(
                  fontSize: 28.sp,
                  color: appColors?.defaultTextColor,
                ),
              ),
            ],
          ),
        ),
      ],
      child: child,
    );
  }
}
