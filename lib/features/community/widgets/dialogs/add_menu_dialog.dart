import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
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
    return showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'AddMenuDialog',
      barrierColor: Colors.black.withValues(alpha: 0.3),
      transitionDuration: const Duration(milliseconds: 200),
      pageBuilder: (ctx, anim1, anim2) {
        return AddMenuDialog(
          onPublishPostTap: () {
            Navigator.pop(ctx);
            onPublishPostTap();
          },
          onCreateGroupTap: () {
            Navigator.pop(ctx);
            onCreateGroupTap();
          },
        );
      },
      // 动画设置
      transitionBuilder: (ctx, anim, _, child) {
        final curved = CurvedAnimation(
          parent: anim,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            // 缩小时的起始比例，0.9 表示缩小到 90%，移动距离更小
            scale: Tween<double>(begin: 0.9, end: 1.0).animate(curved),
            alignment: Alignment.topRight,
            child: child,
          ),
        );
      },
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
    return ClipRRect(
      borderRadius: BorderRadius.circular(32.r),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          width: 340.w,
          decoration: BoxDecoration(
            // 半透明白色背景，让毛玻璃效果更明显
            color: Colors.white.withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(32.r),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 24,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 发布帖子选项
              _buildMenuItem(
                context,
                svgPath: 'assets/community_icon/create_group_icon.svg',
                label: '发布帖子',
                onTap: onPublishPostTap,
                appColors: appColors,
                isFirst: true,
              ),
              // 创建群聊空间选项
              _buildMenuItem(
                context,
                svgPath: 'assets/community_icon/publish_icon.svg',
                label: '创建群聊空间',
                onTap: onCreateGroupTap,
                appColors: appColors,
                isLast: true,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 构建菜单项
  Widget _buildMenuItem(
    BuildContext context, {
    required String svgPath,
    required String label,
    required VoidCallback onTap,
    required AppColors? appColors,
    bool isFirst = false,
    bool isLast = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.vertical(
        top: isFirst ? Radius.circular(32.r) : Radius.zero,
        bottom: isLast ? Radius.circular(32.r) : Radius.zero,
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 40.w, vertical: 20.h),
        child: Row(
          children: [
            SvgPicture.asset(
              svgPath,
              width: 56.r,
              height: 56.r,
              colorFilter: ColorFilter.mode(
                appColors?.defaultTextColor ?? const Color(0xFF1F2329),
                BlendMode.srcIn,
              ),
            ),
            SizedBox(width: 20.w),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 28.sp,
                  fontWeight: FontWeight.w500,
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
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32.r)),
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
              SvgPicture.asset(
                'assets/icons/publish_post.svg',
                width: 48.r,
                height: 48.r,
                colorFilter: ColorFilter.mode(
                  appColors?.defaultTextColor ?? const Color(0xFF1F2329),
                  BlendMode.srcIn,
                ),
              ),
              SizedBox(width: 32.w),
              Text(
                '发布帖子',
                style: TextStyle(
                  fontSize: 32.sp,
                  fontWeight: FontWeight.w500,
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
              SvgPicture.asset(
                'assets/icons/create_group.svg',
                width: 48.r,
                height: 48.r,
                colorFilter: ColorFilter.mode(
                  appColors?.defaultTextColor ?? const Color(0xFF1F2329),
                  BlendMode.srcIn,
                ),
              ),
              SizedBox(width: 32.w),
              Text(
                '创建群聊空间',
                style: TextStyle(
                  fontSize: 32.sp,
                  fontWeight: FontWeight.w500,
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
