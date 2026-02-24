import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:whisper_client/features/files/widgets/common/file_cached_image.dart';
import '../common/frosted_folder_icon.dart';
import '../../../../core/theme/app_colors.dart';
import '../../models/file_node.dart';
import '../../utils/file_format_utils.dart';

/// 文件列表视图
///
/// 以列表形式展示文件和文件夹
/// - 左侧图标 + 文件名/大小/日期
/// - 右侧三个点菜单按钮
class FileList extends StatelessWidget {
  final List<FileNode> files;
  final ValueChanged<FileNode>? onOpen;
  final bool isSelectionMode;
  final Set<int> selectedIds;
  final ValueChanged<FileNode>? onSelectionChanged;
  final VoidCallback? onSelectionModeExit;
  final ValueChanged<FileNode>? onLongPress;
  final ValueChanged<FileNode>? onMoreTap; // 三个点菜单回调
  final bool shrinkWrap;
  final ScrollPhysics? physics;
  final EdgeInsetsGeometry? padding;

  const FileList({
    super.key,
    required this.files,
    this.onOpen,
    this.isSelectionMode = false,
    this.selectedIds = const {},
    this.onSelectionChanged,
    this.onSelectionModeExit,
    this.onLongPress,
    this.onMoreTap,
    this.shrinkWrap = false,
    this.physics,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final selectedBgColor =
        appColors?.selectedBackground ?? const Color(0xFFE3F2FD);
    final textColor = appColors?.defaultTextColor ?? const Color(0xFF1D2129);
    // 底部留白，避免被悬浮导航栏遮挡
    final bottomPadding = 150.h + MediaQuery.of(context).viewPadding.bottom;
    final resolvedPadding = padding ?? EdgeInsets.only(bottom: bottomPadding);

    return ListView.builder(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      physics: physics ?? const ClampingScrollPhysics(),
      shrinkWrap: shrinkWrap,
      padding: resolvedPadding,
      itemCount: files.length,
      itemBuilder: (context, index) {
        final item = files[index];
        final isSelected = selectedIds.contains(item.nodeid);

        return RepaintBoundary(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              if (isSelectionMode) {
                onSelectionChanged?.call(item);
              } else {
                onOpen?.call(item);
              }
            },
            onLongPress: () => onLongPress?.call(item),
            child: Container(
              padding: EdgeInsets.symmetric(vertical: 20.h, horizontal: 8.w),
              decoration: BoxDecoration(
                color: isSelected ? selectedBgColor : Colors.transparent,
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Row(
                children: [
                  // 左侧图标
                  _buildIcon(item, appColors),
                  SizedBox(width: 20.w),
                  // 中间文件信息
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          style: TextStyle(
                            fontSize: 28.sp,
                            fontWeight: FontWeight.w500,
                            color: textColor,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        SizedBox(height: 8.h),
                        Text(
                          _buildSubtitle(item),
                          style: TextStyle(
                            fontSize: 20.sp,
                            color:
                                appColors?.explainTextColor ??
                                const Color(0xFF86909C),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  // 右侧：选择模式下显示复选框，否则显示更多按钮
                  if (isSelectionMode)
                    _buildSelectionCheckbox(item, isSelected, appColors)
                  else
                    _buildMoreButton(item, appColors),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// 构建副标题（存储名称 + 日期）
  String _buildSubtitle(FileNode item) {
    // 优先使用 storageName 字段，如果没有则从路径提取
    final storageName = item.storageName ?? _extractStorageName(item.path);
    final date = FileFormatUtils.formatDate(item.modifiedAt);
    if (storageName.isNotEmpty) {
      return '$storageName    $date';
    }
    return date;
  }

  /// 从路径中提取存储名称（备用方案）
  String _extractStorageName(String path) {
    if (path.isEmpty) return '';
    final parts = path.split('/').where((p) => p.isNotEmpty).toList();
    if (parts.isNotEmpty) {
      return parts.first;
    }
    return '';
  }

  /// 构建文件/文件夹图标
  Widget _buildIcon(FileNode item, AppColors? appColors) {
    if (item.isDirectory) {
      return SizedBox(
        width: 72.w,
        height: 60.h,
        child: Center(child: AppFolderIcon(size: 48.r)),
      );
    }

    if (item.type == FileType.image) {
      return SizedBox(
        width: 72.w,
        height: 60.h,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8.r),
          child: FileCachedImage(
            file: item,
            thumbnail: true,
            fit: BoxFit.cover,
            placeholder: _buildDefaultFileIcon(item),
            errorWidget: _buildDefaultFileIcon(item),
          ),
        ),
      );
    }

    return SizedBox(
      width: 72.w,
      height: 60.h,
      child: Center(child: _buildDefaultFileIcon(item)),
    );
  }

  Widget _buildDefaultFileIcon(FileNode item) {
    final (iconData, iconColor) = FileFormatUtils.getFileIcon(item.name);
    return Icon(iconData, size: 48.r, color: iconColor);
  }

  /// 构建三个点菜单按钮
  Widget _buildMoreButton(FileNode item, AppColors? appColors) {
    final iconColor = appColors?.explainTextColor ?? const Color(0xFF86909C);
    return GestureDetector(
      onTap: () => onMoreTap?.call(item),
      child: SizedBox(
        width: 64.w,
        height: 64.h,
        child: Center(
          child: Icon(Icons.more_horiz, size: 40.r, color: iconColor),
        ),
      ),
    );
  }

  /// 构建选择模式下的复选框
  Widget _buildSelectionCheckbox(
    FileNode item,
    bool isSelected,
    AppColors? appColors,
  ) {
    final primaryBlue = appColors?.primaryBlue ?? Colors.blue;
    final cardBg = appColors?.cardBackground ?? Colors.white;
    final borderColor = appColors?.hintText ?? const Color(0xFFD9D9D9);

    return GestureDetector(
      onTap: () => onSelectionChanged?.call(item),
      child: SizedBox(
        width: 64.w,
        height: 64.h,
        child: Center(
          child: Container(
            width: 40.r,
            height: 40.r,
            decoration: BoxDecoration(
              color: isSelected ? primaryBlue : cardBg,
              shape: BoxShape.circle,
              border: Border.all(
                color: isSelected ? primaryBlue : borderColor,
                width: 1,
              ),
            ),
            child: isSelected
                ? Icon(Icons.check, size: 24.r, color: cardBg)
                : null,
          ),
        ),
      ),
    );
  }
}
