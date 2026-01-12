import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../models/file_node.dart';

//详情
class FileDetailSheet extends StatelessWidget {
  final FileNode node;
  const FileDetailSheet({super.key, required this.node});

  static Future<void> show(BuildContext context, FileNode node) async {
    await showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: FileDetailSheet(node: node),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  node.isDirectory ? Icons.folder : Icons.insert_drive_file,
                  color: node.isDirectory
                      ? const Color(0xFFFFB74D)
                      : const Color(0xFF90CAF9),
                ),
                SizedBox(width: 8.w),
                Expanded(
                  child: Text(
                    node.name,
                    style: TextStyle(
                      fontSize: 28.sp,
                      fontWeight: FontWeight.w700,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            SizedBox(height: 12.h),
            _detailRow('类型', _typeLabel(node)),
            if (node.documentKind != null)
              _detailRow('文档类型', _docKindLabel(node.documentKind)),
            _detailRow('大小', _formatBytes(node.sizeBytes)),
            _detailRow('修改时间', _formatDateTime(node.modifiedAt)),
            _detailRow('创建时间', _formatDateTime(node.createdAt)),
            _detailRow('MIME', node.fileType ?? '—'),
            _detailRow('扩展名', node.extension ?? '—'),
            _detailRow('路径', node.path),
            SizedBox(height: 8.h),
            Divider(color: Theme.of(context).dividerColor),
            SizedBox(height: 8.h),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {},
                    icon: const Icon(Icons.file_open),
                    label: const Text('打开'),
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {},
                    icon: const Icon(Icons.download),
                    label: const Text('下载'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 6.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120.w,
            child: Text(
              label,
              style: TextStyle(fontSize: 24.sp, color: Colors.black54),
            ),
          ),
          Expanded(
            child: Text(value, style: TextStyle(fontSize: 24.sp)),
          ),
        ],
      ),
    );
  }

  String _typeLabel(FileNode n) {
    switch (n.type) {
      case FileType.folder:
        return '文件夹';
      case FileType.image:
        return '图片';
      case FileType.video:
        return '视频';
      case FileType.audio:
        return '音频';
      case FileType.document:
        return '文档';
      case FileType.archive:
        return '压缩包';
      case FileType.code:
        return '代码';
      case FileType.text:
        return '文本';
      case FileType.other:
        return '其他';
    }
  }

  String _docKindLabel(DocumentKind? kind) {
    switch (kind) {
      case DocumentKind.word:
        return 'Word';
      case DocumentKind.excel:
        return 'Excel';
      case DocumentKind.powerpoint:
        return 'PPT';
      case DocumentKind.pdf:
        return 'PDF';
      case DocumentKind.other:
        return '其他';
      default:
        return '—';
    }
  }

  String _formatBytes(int? bytes) {
    if (bytes == null) return '—';
    const units = ['B', 'KB', 'MB', 'GB', 'TB'];
    double v = bytes.toDouble();
    int i = 0;
    while (v >= 1024 && i < units.length - 1) {
      v /= 1024;
      i++;
    }
    return '${v.toStringAsFixed(v >= 100 ? 0 : 1)} ${units[i]}';
  }

  String _formatDateTime(DateTime? dt) {
    if (dt == null) return '—';
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$y-$m-$d $hh:$mm';
  }
}
