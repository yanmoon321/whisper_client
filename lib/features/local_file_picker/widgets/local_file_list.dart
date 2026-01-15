import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../core/theme/app_colors.dart';
import '../models/models.dart';

/// 本地文件列表组件
class LocalFileList extends StatelessWidget {
  final List<LocalFile> files;
  final Set<String> selectedPaths;
  final ValueChanged<LocalFile> onFileTap;
  final ValueChanged<LocalFile> onFolderTap;

  /// 获取选择序号（从 1 开始，未选中返回 null）
  final int? Function(String path)? getSelectionNumber;

  /// 是否禁用选择（已达到最大数量）
  final bool isSelectionDisabled;

  const LocalFileList({
    super.key,
    required this.files,
    required this.selectedPaths,
    required this.onFileTap,
    required this.onFolderTap,
    this.getSelectionNumber,
    this.isSelectionDisabled = false,
  });

  @override
  Widget build(BuildContext context) {
    if (files.isEmpty) {
      return _buildEmptyState(context);
    }

    return ListView.builder(
      itemCount: files.length,
      itemBuilder: (context, index) {
        final file = files[index];
        final isSelected = selectedPaths.contains(file.path);
        final selectionNumber = getSelectionNumber?.call(file.path);
        // 未选中且已达到最大数量时禁用
        final isDisabled = !isSelected && isSelectionDisabled;

        return _LocalFileListItem(
          file: file,
          isSelected: isSelected,
          selectionNumber: selectionNumber,
          isDisabled: isDisabled,
          onTap: () {
            if (file.isDirectory) {
              onFolderTap(file);
            } else {
              onFileTap(file);
            }
          },
        );
      },
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final appColors = AppColors.of(context);
    final hintColor = appColors?.hintText ?? const Color(0xFF9AA2AE);

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.folder_open, size: 64.r, color: hintColor),
          SizedBox(height: 16.h),
          Text(
            '此文件夹为空',
            style: TextStyle(fontSize: 28.sp, color: hintColor),
          ),
        ],
      ),
    );
  }
}

class _LocalFileListItem extends StatelessWidget {
  final LocalFile file;
  final bool isSelected;
  final int? selectionNumber;
  final bool isDisabled;
  final VoidCallback onTap;

  const _LocalFileListItem({
    required this.file,
    required this.isSelected,
    this.selectionNumber,
    this.isDisabled = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final textColor = appColors?.defaultTextColor ?? const Color(0xFF1F2329);
    final hintColor = appColors?.hintText ?? const Color(0xFF9AA2AE);
    final primaryBlue = appColors?.primaryBlue ?? const Color(0xFF317EF9);
    final dividerColor = appColors?.dividerColor ?? const Color(0xFFE5E6EB);

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
        // decoration: BoxDecoration(
        //   border: Border(bottom: BorderSide(color: dividerColor, width: 0.5)),
        // ),
        child: Row(
          children: [
            // 文件图标
            _buildFileIcon(context),
            SizedBox(width: 16.w),

            // 文件信息
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    file.name,
                    style: TextStyle(
                      fontSize: 28.sp,
                      fontWeight: FontWeight.w500,
                      color: textColor,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    _formatFileInfo(),
                    style: TextStyle(fontSize: 20.sp, color: hintColor),
                  ),
                ],
              ),
            ),

            // 选择指示器或箭头
            if (file.isDirectory)
              Icon(Icons.chevron_right, size: 40.r, color: hintColor)
            else
              Container(
                width: 40.r,
                height: 40.r,
                decoration: BoxDecoration(
                  color: isSelected ? primaryBlue : Colors.transparent,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isSelected
                        ? primaryBlue
                        : (isDisabled ? Colors.grey[300]! : hintColor),
                    width: 1.5,
                  ),
                ),
                child: isSelected && selectionNumber != null
                    ? Center(
                        child: Text(
                          '$selectionNumber',
                          style: TextStyle(
                            fontSize: 20.sp,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      )
                    : null,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildFileIcon(BuildContext context) {
    final appColors = AppColors.of(context);
    final iconBg = appColors?.cardBackground ?? const Color(0xFFF5F5F7);

    if (file.isDirectory) {
      return Container(
        width: 80.r,
        height: 80.r,
        decoration: BoxDecoration(
          color: iconBg,
          borderRadius: BorderRadius.circular(8.r),
        ),
        child: Center(
          child: SvgPicture.asset(
            'assets/icons/folder_icon.svg',
            width: 48.r,
            height: 48.r,
          ),
        ),
      );
    }

    return Container(
      width: 80.r,
      height: 80.r,
      decoration: BoxDecoration(
        color: iconBg,
        borderRadius: BorderRadius.circular(8.r),
      ),
      child: Center(
        child: Icon(
          _getFileIcon(),
          size: 40.r,
          color: _getFileIconColor(context),
        ),
      ),
    );
  }

  IconData _getFileIcon() {
    if (file.isImage) return Icons.image;
    if (file.isVideo) return Icons.videocam;
    if (file.isAudio) return Icons.audiotrack;
    if (file.isDocument) return Icons.description;
    if (file.isArchive) return Icons.folder_zip;
    return Icons.insert_drive_file;
  }

  Color _getFileIconColor(BuildContext context) {
    final appColors = AppColors.of(context);
    final primaryBlue = appColors?.primaryBlue ?? const Color(0xFF317EF9);
    final hintColor = appColors?.hintText ?? const Color(0xFF9AA2AE);

    if (file.isImage) return const Color(0xFF52C41A);
    if (file.isVideo) return const Color(0xFFFA541C);
    if (file.isAudio) return const Color(0xFF722ED1);
    if (file.isDocument) return primaryBlue;
    if (file.isArchive) return const Color(0xFFFAAD14);
    return hintColor;
  }

  String _formatFileInfo() {
    final parts = <String>[];

    // 文件显示大小
    if (!file.isDirectory && file.size > 0) {
      parts.add(_formatSize(file.size));
    }

    // 显示修改时间
    if (file.modifiedTime != null) {
      parts.add(_formatDate(file.modifiedTime!));
    }

    // 文件显示扩展名
    if (!file.isDirectory && parts.isEmpty && file.extension.isNotEmpty) {
      parts.add(file.extension.toUpperCase());
    }

    return parts.isNotEmpty ? parts.join('   ') : '';
  }

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / 1024 / 1024).toStringAsFixed(1)} MB';
    }
    return '${(bytes / 1024 / 1024 / 1024).toStringAsFixed(1)} GB';
  }

  //日期格式
  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    final time = '$hour:$minute';

    if (date.year == now.year) {
      // 今年：12/23 14:30
      return '${date.month}/${date.day} $time';
    } else {
      // 往年：2023/12/23 14:30
      return '${date.year}/${date.month}/${date.day} $time';
    }
  }
}
