import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class FileToolbar extends StatelessWidget {
  final bool isGridMode;
  final ValueChanged<bool> onModeChange; // true=grid, false=list
  final bool isSelectionMode;
  final bool canSelect;
  final VoidCallback onSelectTap;

  const FileToolbar({
    super.key,
    required this.isGridMode,
    required this.onModeChange,
    required this.isSelectionMode,
    required this.canSelect,
    required this.onSelectTap,
  });

  @override
  Widget build(BuildContext context) {
    final selectionEnabled = isSelectionMode || canSelect;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            // 单个切换按钮：显示当前模式的图标，点击切换到另一模式
            _modeButton(
              context,
              icon: isGridMode
                  ? Icons.grid_on_rounded
                  : Icons.format_list_bulleted_rounded,
              selected: true,
              onTap: () => onModeChange(!isGridMode),
            ),
            SizedBox(width: 12.w),
            Opacity(
              opacity: selectionEnabled ? 1 : 0.4,
              child: Tooltip(
                message: isSelectionMode ? '退出选择' : '选择',
                child: Semantics(
                  button: true,
                  enabled: selectionEnabled,
                  label: isSelectionMode ? '退出选择模式' : '进入选择模式',
                  child: _modeButton(
                    context,
                    icon: isSelectionMode
                        ? Icons.close
                        : Icons.check_circle_outline,
                    selected: isSelectionMode,
                    onTap: selectionEnabled ? onSelectTap : null,
                  ),
                ),
              ),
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
    required VoidCallback? onTap,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        // 扩大点击热区，降低“点多次才触发”的概率
        width: 80.w,
        height: 80.h,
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
