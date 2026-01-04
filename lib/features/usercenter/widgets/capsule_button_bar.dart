import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/theme/app_colors.dart';

/// 胶囊按钮栏组件
///
/// 编辑模式下显示在页面底部，包含"重置"和"确认"两个按钮
/// 参考回收站页面的底部操作栏样式，以胶囊形状呈现，整体居中显示
/// 带有从底部向上浮出的动画效果
///
/// Requirements: 2.2
class CapsuleButtonBar extends StatelessWidget {
  /// 点击重置按钮的回调
  final VoidCallback onReset;

  /// 点击确认按钮的回调
  final VoidCallback onConfirm;

  /// 是否显示（用于控制动画）
  final bool isVisible;

  const CapsuleButtonBar({
    super.key,
    required this.onReset,
    required this.onConfirm,
    this.isVisible = true,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    return Positioned(
      bottom: 80.h,
      left: 0,
      right: 0,
      child: Center(
        child: AnimatedSlide(
          // offset (0, 3) 表示向下偏移 3 倍组件高度，确保完全隐藏在屏幕底部外
          offset: isVisible ? Offset.zero : const Offset(0, 2),
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          child: AnimatedOpacity(
            opacity: isVisible ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 200),
            child: Container(
              height: 110.h,
              padding: EdgeInsets.symmetric(horizontal: 68.w),
              decoration: BoxDecoration(
                color: appColors?.cardBackground ?? Colors.white,
                borderRadius: BorderRadius.circular(64),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x40000000),
                    blurRadius: 16,
                    offset: Offset(0, 8),
                    spreadRadius: -4,
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildAction(
                    appColors: appColors,
                    icon: Icons.refresh,
                    label: '重置',
                    onTap: onReset,
                  ),
                  SizedBox(width: 80.w),
                  _buildAction(
                    appColors: appColors,
                    icon: Icons.check,
                    label: '确认',
                    onTap: onConfirm,
                    color: appColors?.primaryBlue ?? const Color(0xFF317EF9),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// 构建操作按钮
  Widget _buildAction({
    required AppColors? appColors,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    Color? color,
  }) {
    final defaultColor = appColors?.iconColor ?? Colors.black87;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(64),
      child: SizedBox(
        height: 80.h,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.w),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 44.r, color: color ?? defaultColor),
              SizedBox(height: 4.h),
              Text(
                label,
                style: TextStyle(fontSize: 22.sp, color: color ?? defaultColor),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
