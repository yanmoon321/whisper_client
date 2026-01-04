import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class FileToolbar extends StatelessWidget {
  final bool isGridMode;
  final ValueChanged<bool> onModeChange; // true=grid, false=list
  final VoidCallback onSelectTap;

  const FileToolbar({
    super.key,
    required this.isGridMode,
    required this.onModeChange,
    required this.onSelectTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            // 单个切换按钮：显示当前模式的图标，点击切换到另一模式
            _modeButton(
              context,
              icon: isGridMode ? Icons.view_list : Icons.grid_view,
              selected: true,
              onTap: () => onModeChange(!isGridMode),
            ),
            SizedBox(width: 12.w),
            _modeButton(
              context,
              icon: Icons.check_circle_outline,
              selected: false,
              onTap: onSelectTap,
            ),
          ],
        ),
        // 右侧可扩展的占位（例如更多操作）
        SizedBox(width: 1.w),
      ],
    );
  }

  Widget _modeButton(
    BuildContext context, {
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(12.r),
      onTap: onTap,
      child: Container(
        width: 64.w,
        height: 64.h,
        decoration: BoxDecoration(
          // color: selected ? const Color(0xFFEAEFF6) : const Color(0xFFF2F3F5),
          borderRadius: BorderRadius.circular(12.r),
          // border: Border.all(   //列表/图表  选项背景色
          //   color: selected ? const Color(0xFF1F7AF9) : const Color(0xFFE5E6EB),
          //   width: selected ? 2 : 1,
          // ),
        ),
        alignment: Alignment.center,
        child: Icon(
          icon,
          size: 40.w,
          color: selected ? const Color(0xFF1F7AF9) : Colors.black87,
        ),
      ),
    );
  }
}
