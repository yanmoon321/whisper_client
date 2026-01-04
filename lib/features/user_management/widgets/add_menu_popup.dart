/// 新增菜单弹出组件
///
/// 显示"新增用户"和"新增分组"选项
/// 仅超级管理员可见
///
/// Requirements: 2.1, 5.2
library;

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/theme/app_colors.dart';

/// 新增菜单弹出组件
///
/// 满足需求 2.1: 超级管理员点击加号按钮显示"新增用户"选项
/// 满足需求 5.2: 超级管理员点击加号按钮显示"新增分组"选项
class AddMenuPopup extends StatelessWidget {
  /// 新增用户回调
  final VoidCallback? onAddUser;

  /// 新增分组回调
  final VoidCallback? onAddGroup;

  const AddMenuPopup({super.key, this.onAddUser, this.onAddGroup});

  /// 显示弹出菜单
  ///
  /// [context] 上下文
  /// [position] 弹出位置（通常是加号按钮的位置）
  /// [onAddUser] 新增用户回调
  /// [onAddGroup] 新增分组回调
  static Future<void> show({
    required BuildContext context,
    required RelativeRect position,
    VoidCallback? onAddUser,
    VoidCallback? onAddGroup,
  }) async {
    final appColors = AppColors.of(context);

    final result = await showMenu<_MenuAction>(
      context: context,
      position: position,
      color: appColors?.cardBackground,
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
      items: [
        // 新增用户选项
        // 满足需求 2.1
        PopupMenuItem<_MenuAction>(
          value: _MenuAction.addUser,
          child: _MenuItemContent(
            icon: Icons.person_add_outlined,
            label: '新增用户',
            appColors: appColors,
          ),
        ),
        // 新增分组选项
        // 满足需求 5.2
        PopupMenuItem<_MenuAction>(
          value: _MenuAction.addGroup,
          child: _MenuItemContent(
            icon: Icons.group_add_outlined,
            label: '新增分组',
            appColors: appColors,
          ),
        ),
      ],
    );

    // 处理选择结果
    if (result != null) {
      switch (result) {
        case _MenuAction.addUser:
          onAddUser?.call();
          break;
        case _MenuAction.addGroup:
          onAddGroup?.call();
          break;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // 此组件主要通过静态方法 show() 使用
    // build 方法提供一个预览用的 UI
    final appColors = AppColors.of(context);

    return Container(
      decoration: BoxDecoration(
        color: appColors?.cardBackground,
        borderRadius: BorderRadius.circular(12.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 新增用户选项
          _buildMenuItem(
            context: context,
            icon: Icons.person_add_outlined,
            label: '新增用户',
            onTap: onAddUser,
            appColors: appColors,
          ),
          Divider(height: 1, color: appColors?.dividerColor),
          // 新增分组选项
          _buildMenuItem(
            context: context,
            icon: Icons.group_add_outlined,
            label: '新增分组',
            onTap: onAddGroup,
            appColors: appColors,
          ),
        ],
      ),
    );
  }

  /// 构建菜单项
  Widget _buildMenuItem({
    required BuildContext context,
    required IconData icon,
    required String label,
    VoidCallback? onTap,
    AppColors? appColors,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12.r),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 20.h),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40.r, color: appColors?.primaryBlue),
            SizedBox(width: 16.w),
            Text(
              label,
              style: TextStyle(
                fontSize: 28.sp,
                color: appColors?.defaultTextColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 菜单项内容组件
///
/// 用于 PopupMenuItem 的子组件
class _MenuItemContent extends StatelessWidget {
  final IconData icon;
  final String label;
  final AppColors? appColors;

  const _MenuItemContent({
    required this.icon,
    required this.label,
    this.appColors,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 40.r, color: appColors?.primaryBlue),
        SizedBox(width: 16.w),
        Text(
          label,
          style: TextStyle(fontSize: 28.sp, color: appColors?.defaultTextColor),
        ),
      ],
    );
  }
}

/// 菜单操作枚举
enum _MenuAction { addUser, addGroup }
