import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/common/app_avatar.dart';
import '../../../../core/widgets/common/app_bar_icon_button.dart';

/// 社区主页顶部导航栏
/// 包含用户头像+用户名，搜索/加号/通知按钮
class CommunityAppBar extends StatelessWidget implements PreferredSizeWidget {
  /// 用户名
  final String userName;

  /// 用户头像URL
  final String userAvatar;

  /// 点击头像或用户名回调
  final VoidCallback onAvatarTap;

  /// 点击搜索按钮回调
  final VoidCallback onSearchTap;

  /// 点击加号按钮回调
  final VoidCallback onAddTap;

  /// 点击通知按钮回调
  final VoidCallback onNotificationTap;

  const CommunityAppBar({
    super.key,
    required this.userName,
    required this.userAvatar,
    required this.onAvatarTap,
    required this.onSearchTap,
    required this.onAddTap,
    required this.onNotificationTap,
  });

  @override
  Size get preferredSize => Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    return AppBar(
      elevation: 0,
      backgroundColor: appColors?.scaffoldBackground,
      titleSpacing: 0,
      title: _buildUserInfo(context, appColors),
      actions: [
        AppBarActions(
          items: [
            AppBarActionItem(
              svgAsset: 'assets/icons/search_icon.svg',
              onTap: onSearchTap,
            ),
            AppBarActionItem(
              svgAsset: 'assets/icons/add_circle_icon.svg',
              onTap: onAddTap,
            ),
            // 通知图标当前按产品要求暂时隐藏，如需恢复可取消注释
            // AppBarActionItem(
            //   svgAsset: 'assets/icons/bell_icon.svg',
            //   onTap: onNotificationTap,
            // ),
          ],
        ),
      ],
    );
  }

  /// 构建用户信息区域（头像+用户名）
  Widget _buildUserInfo(BuildContext context, AppColors? appColors) {
    return Padding(
      padding: EdgeInsets.only(left: 32.w),
      child: GestureDetector(
        onTap: onAvatarTap,
        behavior: HitTestBehavior.opaque,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 用户头像
            AppAvatar(
              avatar: userAvatar,
              size: 64.r,
              showBorder: true,
              borderColor: Colors.grey.withValues(alpha: 0.2),
            ),
            SizedBox(width: 16.w),
            // 用户名
            Text(
              userName,
              style: TextStyle(
                fontSize: 32.sp,
                fontWeight: FontWeight.w600,
                color: appColors?.defaultTextColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
