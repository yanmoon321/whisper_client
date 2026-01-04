import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../theme/app_colors.dart';

/// 通用：加号弹出菜单项
class AddMenuItem {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const AddMenuItem({
    required this.icon,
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
    barrierColor: const Color.fromRGBO(0, 0, 0, 0.1),
    transitionDuration: const Duration(milliseconds: 200),
    pageBuilder: (ctx, anim1, anim2) {
      return Stack(
        children: [
          Positioned(
            right: 12.w,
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
          scale: Tween<double>(begin: 0.65, end: 1.0).animate(curved),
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
    // 对卡片总体的样式设置如宽度 颜色
    return Material(
      color: Colors.transparent,
      child: Container(
        width: 400.w,
        decoration: BoxDecoration(
          color: appColors?.cardBackground,
          borderRadius: BorderRadius.circular(20.r),
          boxShadow: [
            BoxShadow(
              color: Theme.of(context).brightness == Brightness.dark
                  ? const Color(0x3F000000)
                  : const Color(0x1F000000),
              blurRadius: 20,
              offset: const Offset(0, 8),
              spreadRadius: -4,
            ),
          ],
        ),
        padding: EdgeInsets.symmetric(vertical: 16.h, horizontal: 24.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 循环渲染每个选项
            for (int i = 0; i < items.length; i++) ...[
              InkWell(
                // 点击事件
                onTap: () {
                  Navigator.of(context).pop();
                  items[i].onTap();
                },
                child: Padding(
                  // 垂直内边距
                  padding: EdgeInsets.symmetric(vertical: 14.h),
                  //水平排列
                  child: Row(
                    //传入的图标和功能名字
                    children: [
                      Icon(
                        items[i].icon,
                        size: 30.w,
                        color: appColors?.iconColor,
                      ),
                      SizedBox(width: 12.w),
                      Text(
                        items[i].label,
                        style: TextStyle(
                          fontSize: 24.sp,
                          color: appColors?.defaultTextColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // 暂时不要白线分隔
              // if (i != items.length - 1) const Divider(height: 1),
            ],
          ],
        ),
      ),
    );
  }
}
