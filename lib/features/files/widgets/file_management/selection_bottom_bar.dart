import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../models/file_node.dart';
import 'selection_more_sheet.dart';

class SelectionBottomBar extends StatelessWidget {
  final int selectedCount;
  final List<FileNode> selectedFiles;
  final VoidCallback? onCopy;
  final VoidCallback? onMove;
  final VoidCallback? onDelete;
  final VoidCallback? onDownload;
  final VoidCallback? onMore;

  final bool isSelectionMode;

  const SelectionBottomBar({
    super.key,
    required this.isSelectionMode,
    required this.selectedCount,
    this.selectedFiles = const [],
    this.onCopy,
    this.onMove,
    this.onDelete,
    this.onDownload,
    this.onMore,
  });

  @override
  Widget build(BuildContext context) {
    if (!isSelectionMode && selectedCount == 0) {
      return const SizedBox.shrink();
    }

    final appColors = AppColors.of(context);
    final hasSelection = selectedCount > 0;
    // 底部安全区
    final double bottomPadding = MediaQuery.of(context).viewPadding.bottom;
    final double height = 70 + bottomPadding;

    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      height: height,
      child: AnimatedSlide(
        offset: isSelectionMode ? Offset.zero : const Offset(0, 1),
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        child: Container(
          decoration: BoxDecoration(
            color: appColors?.surfaceBackground,
            boxShadow: [
              BoxShadow(
                color: (appColors?.iconColor ?? Colors.black).withValues(
                  alpha: 0.12,
                ),
                offset: const Offset(0, -3), // 向上偏移，仅顶部阴影
                blurRadius: 10,
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: Container(
              // 高度 = 内容高度 + 底部安全区 + 顶部padding
              // 移除 ScreenUtil，使用固定高度适配
              height: height,
              padding: EdgeInsets.only(top: 10, bottom: bottomPadding),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildBottomAction(
                    context: context,
                    icon: Icons.file_copy_outlined,
                    label: '复制',
                    onTap: hasSelection ? onCopy : null,
                  ),
                  _buildBottomAction(
                    context: context,
                    icon: Icons.drive_file_move_outline,
                    label: '移动',
                    onTap: hasSelection ? onMove : null,
                  ),
                  _buildBottomAction(
                    context: context,
                    icon: Icons.delete_outline,
                    label: '删除',
                    onTap: hasSelection ? onDelete : null,
                    color: Colors.red,
                  ),
                  _buildBottomAction(
                    context: context,
                    icon: Icons.download_outlined,
                    label: '下载',
                    onTap: hasSelection ? onDownload : null,
                  ),
                  _buildBottomAction(
                    context: context,
                    icon: Icons.more_horiz,
                    label: '更多',
                    onTap: hasSelection ? () => _showMoreSheet(context) : null,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showMoreSheet(BuildContext context) {
    SelectionMoreSheet.show(
      context,
      selectedFiles: selectedFiles,
      // TODO: 实现下载功能
      onDownload: onDownload ?? () {},
      // TODO: 实现收藏功能
      onFavorite: () {},
      // TODO: 实现复制功能
      onCopy: onCopy ?? () {},
      // TODO: 实现共享功能
      onShare: () {},
      // TODO: 实现移动功能
      onMove: onMove ?? () {},
      // TODO: 实现重命名功能
      onRename: () {},
      // TODO: 实现权限功能
      onPermission: () {},
      // TODO: 实现取消隐藏功能
      onUnhide: () {},
      // TODO: 实现压缩功能
      onCompress: () {},
      // 删除功能已实现
      onDelete: onDelete,
    );
  }

  Widget _buildBottomAction({
    required BuildContext context,
    required IconData icon,
    required String label,
    required VoidCallback? onTap,
    Color? color,
  }) {
    final appColors = AppColors.of(context);
    final enabled = onTap != null;
    final defaultColor = appColors?.iconColor ?? Colors.black87;
    final disabledColor =
        appColors?.hintText?.withValues(alpha: 0.5) ??
        Colors.grey.withValues(alpha: 0.5);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 24,
              color: enabled ? (color ?? defaultColor) : disabledColor,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: enabled ? (color ?? defaultColor) : disabledColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
