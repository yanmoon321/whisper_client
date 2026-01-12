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
class QuickActions extends StatelessWidget {
  final List<QuickActionItem> actions;

  const QuickActions({super.key, required this.actions});

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: actions
          .map((item) => _QuickActionItem(item: item, appColors: appColors))
          .toList(),
    );
  }
}

class _QuickActionItem extends StatefulWidget {
  final QuickActionItem item;
  final AppColors? appColors;

  const _QuickActionItem({required this.item, required this.appColors});

  @override
  State<_QuickActionItem> createState() => _QuickActionItemState();
}

class _QuickActionItemState extends State<_QuickActionItem> {
  bool _isNavigating = false;

  void _handleTap() {
    if (_isNavigating) return;
    _isNavigating = true;
    widget.item.onTap();
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        _isNavigating = false;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final appColors = widget.appColors;

    return GestureDetector(
      onTap: _handleTap,
      child: Column(
        children: [
          SvgPicture.asset(widget.item.svgPath, width: 80.w, height: 80.w),
          SizedBox(height: 12.h),
          Text(
            widget.item.label,
            style: TextStyle(
              fontSize: 24.sp,
              color: appColors?.explainTextColor ?? const Color(0xFF6C737E),
            ),
          ),
        ],
      ),
    );
  }
}
