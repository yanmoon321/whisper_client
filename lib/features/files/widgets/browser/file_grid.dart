import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../../core/theme/app_colors.dart';
import '../../models/file_node.dart';
import '../../utils/file_format_utils.dart';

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
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    // 底部留白，避免被悬浮导航栏遮挡
    final bottomPadding = 150.h + MediaQuery.of(context).viewPadding.bottom;

    return GridView.builder(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      cacheExtent: 500,
      padding: EdgeInsets.only(bottom: bottomPadding),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 1.h,
        crossAxisSpacing: 12.w,
        childAspectRatio: 0.85,
      ),
      itemCount: files.length,
      itemBuilder: (context, index) {
        final item = files[index];
        final isSelected = selectedIds.contains(item.nodeid);

        return RepaintBoundary(
          child: _FileGridItem(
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
          ),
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
    required this.item,
    required this.isSelected,
    required this.isSelectionMode,
    this.appColors,
    this.onTap,
    this.onLongPress,
    this.onMoreTap,
    this.onSelectionTap,
  });

  @override
  Widget build(BuildContext context) {
    final selectedBgColor =
        appColors?.selectedBackground ?? const Color(0xFFE3F2FD);
    // 文件网格项背景：统一使用主题的卡片背景色
    final normalBgColor = appColors?.cardBackground ?? Colors.white;
    final textColor = appColors?.defaultTextColor ?? const Color(0xFF1D2129);
    final primaryBlue = appColors?.primaryBlue ?? Colors.blue;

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
                  decoration: BoxDecoration(
                    color: isSelected ? selectedBgColor : normalBgColor,
                    borderRadius: BorderRadius.circular(32.r),
                    border: isSelected
                        ? Border.all(color: primaryBlue, width: 1)
                        : null,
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
        SizedBox(height: 8.h),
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
    return SvgPicture.asset(
      'assets/icons/folder_icon.svg',
      width: 130.w,
      height: 130.h,
    );
  }

  Widget _buildFileIcon() {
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
