import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../theme/app_colors.dart';

/// 通用：加号弹出菜单项
class AddMenuItem {
  final IconData? icon;
  final String? svgPath;
  final String label;
  final VoidCallback onTap;
  const AddMenuItem({
    this.icon,
    this.svgPath,
    required this.label,
    required this.onTap,
  });
}

/// 通用：显示加号菜单（在 AppBar 右上角附近弹出）
Future<void> showAddActionMenu(
  BuildContext context, {
  required List<AddMenuItem> items,
}) async {
  final double topOffset =
      MediaQuery.of(context).viewPadding.top + kToolbarHeight + 8.h;
  // 弹出dialog
  await showGeneralDialog(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'AddActionMenu',
    barrierColor: Colors.black.withValues(alpha: 0.3),
    transitionDuration: const Duration(milliseconds: 200),
    pageBuilder: (ctx, anim1, anim2) {
      return Stack(
        children: [
          Positioned(
            right: 32.w,
            top: topOffset,
            child: _AddActionCard(items: items),
          ),
        ],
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

class _AddActionCard extends StatelessWidget {
  final List<AddMenuItem> items;
  const _AddActionCard({required this.items});

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    return Material(
      color: Colors.transparent,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32.r),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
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
                // 循环渲染每个选项
                for (int i = 0; i < items.length; i++)
                  _buildMenuItem(
                    context,
                    item: items[i],
                    appColors: appColors,
                    isFirst: i == 0,
                    isLast: i == items.length - 1,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMenuItem(
    BuildContext context, {
    required AddMenuItem item,
    required AppColors? appColors,
    bool isFirst = false,
    bool isLast = false,
  }) {
    return InkWell(
      onTap: () {
        Navigator.of(context).pop();
        item.onTap();
      },
      borderRadius: BorderRadius.vertical(
        top: isFirst ? Radius.circular(32.r) : Radius.zero,
        bottom: isLast ? Radius.circular(32.r) : Radius.zero,
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 40.w, vertical: 20.h),
        child: Row(
          children: [
            // 支持 SVG 图标或 IconData
            if (item.svgPath != null)
              SvgPicture.asset(
                item.svgPath!,
                width: 48.r,
                height: 48.r,
                colorFilter: ColorFilter.mode(
                  appColors?.defaultTextColor ?? const Color(0xFF1F2329),
                  BlendMode.srcIn,
                ),
              )
            else if (item.icon != null)
              Icon(
                item.icon,
                size: 48.r,
                color: appColors?.defaultTextColor ?? const Color(0xFF1F2329),
              ),
            SizedBox(width: 20.w),
            Expanded(
              child: Text(
                item.label,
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
