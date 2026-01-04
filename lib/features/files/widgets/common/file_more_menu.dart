import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../models/file_node.dart';

/// 文件/文件夹更多操作菜单
class FileMoreMenu {
  static Future<void> show(
    BuildContext context,
    FileNode node, {
    VoidCallback? onDetails,
    VoidCallback? onRename,
    VoidCallback? onCopy,
    VoidCallback? onMove,
    VoidCallback? onDelete,
  }) {
    return showModalBottomSheet(
      context: context,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16.r)),
      ),
      builder: (ctx) => _FileMoreMenuContent(
        node: node,
        onDetails: onDetails,
        onRename: onRename,
        onCopy: onCopy,
        onMove: onMove,
        onDelete: onDelete,
      ),
    );
  }
}

class _FileMoreMenuContent extends StatelessWidget {
  final FileNode node;
  final VoidCallback? onDetails;
  final VoidCallback? onRename;
  final VoidCallback? onCopy;
  final VoidCallback? onMove;
  final VoidCallback? onDelete;

  const _FileMoreMenuContent({
    required this.node,
    this.onDetails,
    this.onRename,
    this.onCopy,
    this.onMove,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: EdgeInsets.symmetric(vertical: 16.h, horizontal: 20.w),
            width: double.infinity,
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: Theme.of(context).dividerColor,
                  width: 0.5,
                ),
              ),
            ),
            child: Text(
              node.name,
              style: TextStyle(fontSize: 28.sp, fontWeight: FontWeight.w600),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
          ),
          _MenuListTile(
            icon: Icons.info_outline,
            title: '详情',
            onTap: onDetails != null
                ? () {
                    Navigator.pop(context);
                    onDetails!();
                  }
                : null,
          ),
          _MenuListTile(
            icon: Icons.edit_outlined,
            title: '重命名',
            onTap: onRename != null
                ? () {
                    Navigator.pop(context);
                    onRename!();
                  }
                : null,
          ),
          _MenuListTile(
            icon: Icons.content_copy_outlined,
            title: '复制',
            onTap: onCopy != null
                ? () {
                    Navigator.pop(context);
                    onCopy!();
                  }
                : null,
          ),
          _MenuListTile(
            icon: Icons.drive_file_move_outlined,
            title: '移动',
            onTap: onMove != null
                ? () {
                    Navigator.pop(context);
                    onMove!();
                  }
                : null,
          ),
          _MenuListTile(
            icon: Icons.delete_outline,
            title: '删除',
            isDestructive: true,
            onTap: onDelete != null
                ? () {
                    Navigator.pop(context);
                    onDelete!();
                  }
                : null,
          ),
          SizedBox(height: 8.h),
        ],
      ),
    );
  }
}

class _MenuListTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback? onTap;
  final bool isDestructive;

  const _MenuListTile({
    required this.icon,
    required this.title,
    this.onTap,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = isDestructive ? Colors.red : null;
    final isEnabled = onTap != null;
    final effectiveColor = isEnabled
        ? color
        : (color ?? Theme.of(context).iconTheme.color)?.withValues(alpha: 0.4);

    return ListTile(
      leading: Icon(icon, color: effectiveColor),
      title: Text(
        title,
        style: TextStyle(color: effectiveColor, fontSize: 28.sp),
      ),
      onTap: onTap,
      enabled: isEnabled,
    );
  }
}
