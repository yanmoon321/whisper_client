import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../core/theme/app_colors.dart';
import '../models/quick_action_item.dart';

/// 快捷操作组件，以水平行的形式显示快捷操作项
///
/// 每个操作项渲染为 SVG 图标和下方的标签。
/// 点击操作项会调用其 [QuickActionItem.onTap] 回调。
///
/// Requirements: 3.1, 3.2, 3.3
class QuickActions extends StatefulWidget {
  /// 要显示的快捷操作项列表
  final List<QuickActionItem> actions;

  const QuickActions({super.key, required this.actions});

  @override
  State<QuickActions> createState() => _QuickActionsState();
}

class _QuickActionsState extends State<QuickActions> {
  /// 防抖标记，防止重复点击
  bool _isNavigating = false;

  /// 带防抖的点击处理
  void _handleTap(VoidCallback? onTap) {
    if (_isNavigating || onTap == null) return;
    _isNavigating = true;
    onTap();
    // 500ms 后重置，允许下次点击
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        _isNavigating = false;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: widget.actions.map((item) {
        return GestureDetector(
          onTap: () => _handleTap(item.onTap),
          child: Column(
            children: [
              SvgPicture.asset(item.svgPath, width: 80.w, height: 80.w),
              SizedBox(height: 12.h),
              Text(
                item.label,
                style: TextStyle(
                  fontSize: 24.sp,
                  color: appColors?.explainTextColor ?? const Color(0xFF6C737E),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
