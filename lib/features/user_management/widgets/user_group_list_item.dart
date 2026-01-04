/// 用户组列表项组件
///
/// 显示用户组头像、名称
/// 超级管理员点击可进入详情
///
/// Requirements: 5.1
library;

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/theme/app_colors.dart';
import '../models/user_group_model.dart';

/// 用户组列表项组件
///
/// 满足需求 5.1: 显示用户组头像、名称
class UserGroupListItem extends StatelessWidget {
  /// 用户组数据
  final UserGroupModel group;

  /// 当前用户是否为超级管理员
  final bool isSuperuser;

  /// 点击回调（仅超级管理员有效）
  final VoidCallback? onTap;

  const UserGroupListItem({
    super.key,
    required this.group,
    required this.isSuperuser,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    return Card(
      margin: EdgeInsets.only(bottom: 16.h),
      color: appColors?.cardBackground,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.r)),
      child: InkWell(
        // 超级管理员点击可进入详情
        onTap: isSuperuser ? onTap : null,
        borderRadius: BorderRadius.circular(16.r),
        child: Padding(
          padding: EdgeInsets.all(24.r),
          child: Row(
            children: [
              // 用户组头像
              _buildAvatar(appColors),
              SizedBox(width: 24.w),
              // 用户组信息
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 用户组名称
                    _buildName(appColors),
                    SizedBox(height: 8.h),
                    // 成员数量
                    _buildMemberCount(appColors),
                  ],
                ),
              ),
              // 箭头（仅超级管理员可见）
              if (isSuperuser) _buildTrailing(appColors),
            ],
          ),
        ),
      ),
    );
  }

  /// 构建用户组头像
  ///
  /// 满足需求 5.1: 显示用户组头像
  Widget _buildAvatar(AppColors? appColors) {
    return CircleAvatar(
      radius: 48.r,
      backgroundColor: appColors?.primaryBlue?.withValues(alpha: 0.2),
      backgroundImage: group.avatarUrl != null
          ? NetworkImage(group.avatarUrl!)
          : null,
      child: group.avatarUrl == null
          ? Icon(Icons.group, size: 48.r, color: appColors?.primaryBlue)
          : null,
    );
  }

  /// 构建用户组名称
  ///
  /// 满足需求 5.1: 显示用户组名称
  Widget _buildName(AppColors? appColors) {
    return Text(
      group.name,
      style: TextStyle(
        fontSize: 30.sp,
        fontWeight: FontWeight.w600,
        color: appColors?.defaultTextColor,
      ),
      overflow: TextOverflow.ellipsis,
    );
  }

  /// 构建成员数量显示
  Widget _buildMemberCount(AppColors? appColors) {
    return Text(
      '${group.memberCount} 个成员',
      style: TextStyle(fontSize: 24.sp, color: appColors?.explainTextColor),
    );
  }

  /// 构建尾部箭头
  Widget _buildTrailing(AppColors? appColors) {
    return Icon(
      Icons.chevron_right,
      color: appColors?.explainTextColor,
      size: 40.r,
    );
  }
}
