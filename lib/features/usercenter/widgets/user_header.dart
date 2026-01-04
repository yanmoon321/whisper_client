import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/theme/app_colors.dart';

/// 用户头部信息组件
///
/// 显示用户头像、用户名和菜单按钮
///
/// **Validates: Requirements 1.1, 1.2, 1.3, 1.4**
class UserHeader extends StatelessWidget {
  /// 用户头像URL，为null时显示占位图标
  final String? avatarUrl;

  /// 用户名
  final String username;

  /// 菜单按钮点击回调
  final VoidCallback onMenuTap;

  const UserHeader({
    super.key,
    this.avatarUrl,
    required this.username,
    required this.onMenuTap,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    return Row(
      children: [
        // 用户头像 - Requirements 1.1, 1.4
        _buildAvatar(appColors),
        SizedBox(width: 24.w),
        // 用户名 - Requirements 1.2
        Text(
          username,
          style: TextStyle(
            fontSize: 36.sp,
            fontWeight: FontWeight.w600,
            color: appColors?.defaultTextColor ?? const Color(0xFF1F2329),
          ),
        ),
        const Spacer(),
        // 菜单按钮 - Requirements 1.3
        IconButton(
          onPressed: onMenuTap,
          icon: Icon(
            Icons.menu,
            size: 48.w,
            color: appColors?.defaultTextColor ?? const Color(0xFF1F2329),
          ),
        ),
      ],
    );
  }

  /// 构建用户头像
  ///
  /// 圆形头像带白色边框和阴影效果
  /// 图片加载失败时显示占位图标
  Widget _buildAvatar(AppColors? appColors) {
    return Container(
      width: 88.w,
      height: 88.w,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: appColors?.cardBackground ?? Colors.white,
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: (appColors?.iconColor ?? Colors.black).withValues(
              alpha: 0.1,
            ),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipOval(
        child: avatarUrl != null && avatarUrl!.isNotEmpty
            ? Image.network(
                avatarUrl!,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    _buildPlaceholder(appColors),
              )
            : _buildPlaceholder(appColors),
      ),
    );
  }

  /// 构建头像占位图标
  ///
  /// 当头像URL为空或加载失败时显示
  Widget _buildPlaceholder(AppColors? appColors) {
    return Container(
      color: appColors?.dividerColor ?? const Color(0xFFE8E8E8),
      child: Icon(
        Icons.person,
        size: 44.w,
        color: appColors?.hintText ?? Colors.grey,
      ),
    );
  }
}
