import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/theme/app_colors.dart';
import '../../models/file_node.dart';
import '../../utils/file_format_utils.dart';
import '../common/file_cached_image.dart';
import '../common/frosted_folder_icon.dart';

/// 文件网格视图
class FileGrid extends StatelessWidget {
  final List<FileNode> files;
  final ValueChanged<FileNode>? onOpen;
  final bool isSelectionMode;
  final Set<int> selectedIds;
  final ValueChanged<FileNode>? onSelectionChanged;
  final VoidCallback? onSelectionModeExit;
  final ValueChanged<FileNode>? onLongPress;
  final ValueChanged<FileNode>? onMoreTap;
  final bool shrinkWrap;
  final ScrollPhysics? physics;
  final EdgeInsetsGeometry? padding;

  const FileGrid({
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
    final bottomPadding = 150.h + MediaQuery.of(context).viewPadding.bottom;
    final gridDelegate = SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: 3,
      mainAxisSpacing: 1.h,
      crossAxisSpacing: 12.w,
      childAspectRatio: 0.85,
    );
    final resolvedPadding = padding ?? EdgeInsets.only(bottom: bottomPadding);

    return GridView.builder(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      physics: physics ?? const ClampingScrollPhysics(),
      shrinkWrap: shrinkWrap,
      cacheExtent: 250,
      padding: resolvedPadding,
      gridDelegate: gridDelegate,
      addRepaintBoundaries: true,
      itemCount: files.length,
      itemBuilder: (context, index) {
        final item = files[index];
        final isSelected = selectedIds.contains(item.nodeid);

        return _FileGridItem(
          key: ValueKey(item.nodeid),
          item: item,
          isSelected: isSelected,
          isSelectionMode: isSelectionMode,
          appColors: appColors,
          onTap: () {
            if (isSelectionMode) {
              onSelectionChanged?.call(item);
            } else {
              onOpen?.call(item);
            }
          },
          onLongPress: () => onLongPress?.call(item),
          onMoreTap: () => onMoreTap?.call(item),
          onSelectionTap: () => onSelectionChanged?.call(item),
        );
      },
    );
  }
}

/// 单个文件/文件夹网格项
class _FileGridItem extends StatelessWidget {
  final FileNode item;
  final bool isSelected;
  final bool isSelectionMode;
  final AppColors? appColors;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onMoreTap;
  final VoidCallback? onSelectionTap;

  const _FileGridItem({
    super.key,
    required this.item,
    required this.isSelected,
    required this.isSelectionMode,
    required this.appColors,
    this.onTap,
    this.onLongPress,
    this.onMoreTap,
    this.onSelectionTap,
  });

  @override
  Widget build(BuildContext context) {
    final selectedBgColor =
        appColors?.selectedBackground ?? const Color(0xFFE3F2FD);
    final normalBgColor = appColors?.cardBackground ?? Colors.white;
    final textColor = appColors?.defaultTextColor ?? const Color(0xFF1D2129);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        AspectRatio(
          aspectRatio: 235 / 176,
          child: GestureDetector(
            onTap: onTap,
            onLongPress: onLongPress,
            child: Stack(
              children: [
                Container(
                  width: double.infinity,
                  height: double.infinity,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? selectedBgColor
                        : (item.isDirectory
                              ? Colors.transparent
                              : normalBgColor),
                    borderRadius: BorderRadius.circular(32.r),
                  ),
                  child: Center(
                    child: item.isDirectory
                        ? _buildFolderIcon()
                        : _buildFileIcon(),
                  ),
                ),
                Positioned(
                  top: 0,
                  right: 0,
                  child: isSelectionMode
                      ? _buildSelectionCheckbox()
                      : _buildMoreButton(),
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: 4.h),
        Text(
          item.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 28.sp,
            fontWeight: FontWeight.w500,
            color: textColor,
          ),
        ),
      ],
    );
  }

  Widget _buildFolderIcon() {
    final size = 150.r;
    return AppFolderIcon(size: size);
  }

  Widget _buildFileIcon() {
    if (item.type == FileType.image) {
      return SizedBox(
        width: double.infinity,
        height: double.infinity,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(32.r),
          child: FileCachedImage(
            file: item,
            thumbnail: true,
            fit: BoxFit.cover,
            placeholder: Center(child: _buildDefaultFileIcon()),
            errorWidget: Center(child: _buildDefaultFileIcon()),
          ),
        ),
      );
    }
    return Center(child: _buildDefaultFileIcon());
  }

  Widget _buildDefaultFileIcon() {
    final (iconData, iconColor) = FileFormatUtils.getFileIcon(item.name);
    return Icon(iconData, size: 56.r, color: iconColor);
  }

  Widget _buildMoreButton() {
    final iconColor = appColors?.explainTextColor ?? const Color(0xFF86909C);
    return GestureDetector(
      onTap: onMoreTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: EdgeInsets.all(16.r),
        child: Icon(Icons.more_horiz, size: 32.r, color: iconColor),
      ),
    );
  }

  Widget _buildSelectionCheckbox() {
    final primaryBlue = appColors?.primaryBlue ?? Colors.blue;
    final cardBg = appColors?.cardBackground ?? Colors.white;
    final borderColor = appColors?.hintText ?? const Color(0xFFD9D9D9);

    return GestureDetector(
      onTap: onSelectionTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: EdgeInsets.all(10.r),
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
              ? Icon(Icons.check, size: 28.r, color: cardBg)
              : null,
        ),
      ),
    );
  }
}
