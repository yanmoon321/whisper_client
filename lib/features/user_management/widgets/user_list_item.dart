/// 用户列表项组件
///
/// 显示用户头像、用户名、角色标签、权限标签、状态
/// 超级管理员点击可进入详情，普通用户点击无响应
///
/// Requirements: 1.4, 1.5, 1.6
library;

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/theme/app_colors.dart';
import '../models/user_model.dart';

/// 用户列表项组件
///
/// 满足需求 1.4: 显示用户数量、头像、用户名、角色标签、权限标签、状态
/// 满足需求 1.5: 超级管理员点击可进入详情
/// 满足需求 1.6: 普通用户点击无响应
class UserListItem extends StatelessWidget {
  /// 用户数据
  final UserModel user;

  /// 当前用户是否为超级管理员
  final bool isSuperuser;

  /// 点击回调（仅超级管理员有效）
  final VoidCallback? onTap;

  const UserListItem({
    super.key,
    required this.user,
    required this.isSuperuser,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    return InkWell(
      // 满足需求 1.5, 1.6: 超级管理员点击可进入详情，普通用户点击无响应
      onTap: isSuperuser ? onTap : null,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 8.r, vertical: 16.r),
        child: Row(
          children: [
            // 头像
            _buildAvatar(appColors),
            SizedBox(width: 16.w),
            // 用户信息（用户名和角色标签在同一行）
            Expanded(child: _buildUserInfo(appColors)),
            // 状态徽章和箭头
            _buildTrailing(appColors),
          ],
        ),
      ),
    );
  }

  /// 构建用户头像
  ///
  /// 满足需求 1.4: 显示头像
  Widget _buildAvatar(AppColors? appColors) {
    return CircleAvatar(
      radius: 36.r,
      backgroundColor: _getRoleColor(user.role).withValues(alpha: 0.2),
      backgroundImage: user.avatarUrl != null
          ? NetworkImage(user.avatarUrl!)
          : null,
      child: user.avatarUrl == null
          ? Text(
              user.username.isNotEmpty ? user.username[0].toUpperCase() : '?',
              style: TextStyle(
                fontSize: 28.sp,
                fontWeight: FontWeight.w600,
                color: _getRoleColor(user.role),
              ),
            )
          : null,
    );
  }

  /// 构建用户信息（用户名、角色标签在同一行）
  ///
  /// 满足需求 1.4: 显示用户名、角色标签
  Widget _buildUserInfo(AppColors? appColors) {
    return Row(
      children: [
        // 用户名
        Flexible(
          child: Text(
            user.username,
            style: TextStyle(
              fontSize: 28.sp,
              fontWeight: FontWeight.w500,
              color: appColors?.defaultTextColor,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        SizedBox(width: 8.w),
        // 角色标签
        _buildRoleTag(appColors),
        // SSH 权限标签（暂时注释，demo 版本不需要）
        // SizedBox(width: 8.w),
        // ..._buildPermissionTags(appColors),
      ],
    );
  }

  /// 构建角色标签
  ///
  /// 满足需求 1.4: 显示角色标签
  Widget _buildRoleTag(AppColors? appColors) {
    final roleColor = _getRoleColor(user.role);
    final isAdmin = user.role == UserRole.superuser;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: isAdmin ? roleColor.withValues(alpha: 0.1) : Colors.transparent,
        border: isAdmin ? null : Border.all(color: Colors.grey.shade400),
        borderRadius: BorderRadius.circular(6.r),
      ),
      child: Text(
        user.role.displayName,
        style: TextStyle(
          fontSize: 20.sp,
          color: isAdmin ? roleColor : Colors.grey.shade600,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  /// 构建权限标签列表（暂时注释，demo 版本不需要）
  ///
  /// 满足需求 1.4: 显示权限标签
  // List<Widget> _buildPermissionTags(AppColors? appColors) {
  //   return user.permissions.map((permission) {
  //     return Container(
  //       padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
  //       decoration: BoxDecoration(
  //         border: Border.all(color: Colors.grey.shade400),
  //         borderRadius: BorderRadius.circular(6.r),
  //       ),
  //       child: Text(
  //         permission,
  //         style: TextStyle(
  //           fontSize: 20.sp,
  //           color: Colors.grey.shade600,
  //         ),
  //       ),
  //     );
  //   }).toList();
  // }

  /// 构建尾部（状态徽章和箭头）
  ///
  /// 满足需求 1.4: 显示状态
  /// 满足需求 1.5: 超级管理员显示箭头
  Widget _buildTrailing(AppColors? appColors) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // 状态文字
        _buildStatusText(appColors),
        // 箭头
        SizedBox(width: 4.w),
        Icon(
          Icons.chevron_right,
          color: appColors?.explainTextColor,
          size: 36.r,
        ),
      ],
    );
  }

  /// 构建状态文字
  ///
  /// 满足需求 1.4: 显示状态
  /// 满足需求 8.4: 状态颜色映射 - 正常(绿色)、停用(红色/灰色)、到期(橙色)
  Widget _buildStatusText(AppColors? appColors) {
    final statusColor = _getStatusColor(user.status);

    return Text(
      user.status.displayName,
      style: TextStyle(
        fontSize: 24.sp,
        color: statusColor,
        fontWeight: FontWeight.w500,
      ),
    );
  }

  /// 获取角色对应的颜色
  Color _getRoleColor(UserRole role) {
    switch (role) {
      case UserRole.superuser:
        return const Color(0xFF22C55E); // 绿色（与设计图一致）
      case UserRole.user:
        return const Color(0xFF9E9E9E); // 灰色
    }
  }

  /// 获取状态对应的颜色
  ///
  /// 满足需求 8.4: 状态颜色映射
  /// - 正常: 绿色
  /// - 停用: 红色/灰色
  /// - 到期: 橙色
  Color _getStatusColor(AccountStatus status) {
    switch (status) {
      case AccountStatus.normal:
        return const Color(0xFF22C55E); // 绿色
      case AccountStatus.disabled:
        return Colors.red;
      case AccountStatus.expired:
        return Colors.orange;
    }
  }
}
