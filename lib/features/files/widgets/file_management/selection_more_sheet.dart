import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/theme/app_colors.dart';
import '../../models/file_node.dart';
import '../../utils/file_format_utils.dart';

/// 选择模式下"更多"操作的底部弹窗
class SelectionMoreSheet {
  static Future<void> show(
    BuildContext context, {
    required List<FileNode> selectedFiles,
    VoidCallback? onDownload,
    VoidCallback? onFavorite,
    VoidCallback? onCopy,
    VoidCallback? onShare,
    VoidCallback? onMove,
    VoidCallback? onRename,
    VoidCallback? onPermission,
    VoidCallback? onUnhide,
    VoidCallback? onCompress,
    VoidCallback? onDelete,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _SelectionMoreSheetContent(
        selectedFiles: selectedFiles,
        onDownload: onDownload,
        onFavorite: onFavorite,
        onCopy: onCopy,
        onShare: onShare,
        onMove: onMove,
        onRename: onRename,
        onPermission: onPermission,
        onUnhide: onUnhide,
        onCompress: onCompress,
        onDelete: onDelete,
      ),
    );
  }
}

class _SelectionMoreSheetContent extends StatelessWidget {
  final List<FileNode> selectedFiles;
  final VoidCallback? onDownload;
  final VoidCallback? onFavorite;
  final VoidCallback? onCopy;
  final VoidCallback? onShare;
  final VoidCallback? onMove;
  final VoidCallback? onRename;
  final VoidCallback? onPermission;
  final VoidCallback? onUnhide;
  final VoidCallback? onCompress;
  final VoidCallback? onDelete;

  const _SelectionMoreSheetContent({
    required this.selectedFiles,
    this.onDownload,
    this.onFavorite,
    this.onCopy,
    this.onShare,
    this.onMove,
    this.onRename,
    this.onPermission,
    this.onUnhide,
    this.onCompress,
    this.onDelete,
  });

  bool get _isSingleSelection => selectedFiles.length == 1;

  /// 计算选中文件的总大小
  int get _totalSize {
    int total = 0;
    for (final file in selectedFiles) {
      total += file.sizeBytes ?? 0;
    }
    return total;
  }

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    return Container(
      decoration: BoxDecoration(
        color: appColors?.surfaceBackground ?? Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      child: SafeArea(
        child: _isSingleSelection
            ? _buildSingleSelectionContent(context, appColors)
            : _buildMultiSelectionContent(context, appColors),
      ),
    );
  }

  /// 单选时的内容 - 显示文件名和完整操作列表
  Widget _buildSingleSelectionContent(
    BuildContext context,
    AppColors? appColors,
  ) {
    final file = selectedFiles.first;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // 顶部文件信息区域
        _buildFileHeader(context, appColors, file),
        // 圆形头像横向滚动列表
        _buildAvatarList(context, appColors),
        SizedBox(height: 32.h),
        // 快捷操作按钮行
        _buildQuickActions(context, appColors),
        SizedBox(height: 24.h),
        // 操作列表
        _buildMenuList(context, appColors, isSingle: true),
        SizedBox(height: 40.h),
      ],
    );
  }

  /// 多选时的内容 - 只显示选中数量和总大小
  Widget _buildMultiSelectionContent(
    BuildContext context,
    AppColors? appColors,
  ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // 顶部选中信息
        _buildMultiSelectionHeader(context, appColors),
        SizedBox(height: 32.h),
      ],
    );
  }

  /// 单选时的文件头部信息
  Widget _buildFileHeader(
    BuildContext context,
    AppColors? appColors,
    FileNode file,
  ) {
    return Container(
      padding: EdgeInsets.fromLTRB(32.w, 32.h, 32.w, 24.h),
      child: Row(
        children: [
          // 文件缩略图/图标 - 方形带圆角
          _buildFileThumbnail(file, appColors),
          SizedBox(width: 24.w),
          // 文件名和大小
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  file.name,
                  style: TextStyle(
                    fontSize: 34.sp,
                    fontWeight: FontWeight.w600,
                    color: appColors?.defaultTextColor,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                SizedBox(height: 8.h),
                Text(
                  FileFormatUtils.formatBytes(file.sizeBytes),
                  style: TextStyle(
                    fontSize: 26.sp,
                    color: appColors?.explainTextColor,
                  ),
                ),
              ],
            ),
          ),
          // 信息按钮 - 圆形边框
          Container(
            width: 44.w,
            height: 44.w,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: appColors?.explainTextColor ?? Colors.grey,
                width: 1.5,
              ),
            ),
            child: Center(
              child: Icon(
                Icons.info_outline,
                color: appColors?.explainTextColor,
                size: 24.sp,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 文件缩略图/图标 - 方形带圆角，蓝色背景
  Widget _buildFileThumbnail(FileNode file, AppColors? appColors) {
    return Container(
      width: 100.w,
      height: 100.w,
      decoration: BoxDecoration(
        color: const Color(0xFF4A90D9),
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Icon(Icons.image_outlined, color: Colors.white, size: 56.sp),
    );
  }

  /// 圆形头像横向滚动列表
  Widget _buildAvatarList(BuildContext context, AppColors? appColors) {
    // 模拟数据 - 实际应该从选中文件获取
    final avatarItems = [
      _AvatarItem(name: '卡类库迪'),
      _AvatarItem(name: '一阵风'),
      _AvatarItem(name: '微风'),
      _AvatarItem(name: '小雨不停下'),
      _AvatarItem(name: '言于十'),
    ];

    return SizedBox(
      height: 200.h,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: 32.w),
        itemCount: avatarItems.length,
        itemBuilder: (context, index) {
          final item = avatarItems[index];
          return Padding(
            padding: EdgeInsets.only(right: 40.w),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // 圆形头像占位图
                Container(
                  width: 140.w,
                  height: 140.w,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.grey.shade200,
                  ),
                  child: ClipOval(
                    child: Container(
                      color: Colors.grey.shade200,
                      child: Icon(
                        Icons.person,
                        size: 80.sp,
                        color: Colors.grey.shade400,
                      ),
                    ),
                  ),
                ),
                SizedBox(height: 12.h),
                // 名称
                SizedBox(
                  width: 140.w,
                  child: Text(
                    item.name,
                    style: TextStyle(
                      fontSize: 26.sp,
                      color: appColors?.defaultTextColor,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  /// 快捷操作按钮行 - 4个按钮
  Widget _buildQuickActions(BuildContext context, AppColors? appColors) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 32.w),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _QuickActionButton(
            icon: Icons.download_outlined,
            label: '下载',
            onTap: onDownload != null
                ? () {
                    Navigator.pop(context);
                    onDownload!();
                  }
                : null,
          ),
          _QuickActionButton(
            icon: Icons.star_border_rounded,
            label: '收藏',
            isHighlighted: true,
            onTap: onFavorite != null
                ? () {
                    Navigator.pop(context);
                    onFavorite!();
                  }
                : null,
          ),
          _QuickActionButton(
            icon: Icons.copy_rounded,
            label: '复制',
            onTap: onCopy != null
                ? () {
                    Navigator.pop(context);
                    onCopy!();
                  }
                : null,
          ),
          _QuickActionButton(
            icon: Icons.share_outlined,
            label: '共享',
            onTap: onShare != null
                ? () {
                    Navigator.pop(context);
                    onShare!();
                  }
                : null,
          ),
        ],
      ),
    );
  }

  /// 操作菜单列表
  Widget _buildMenuList(
    BuildContext context,
    AppColors? appColors, {
    required bool isSingle,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 32.w),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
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
          SizedBox(height: 16.h),
          if (isSingle) ...[
            _MenuListTile(
              icon: Icons.title_rounded,
              title: '重命名',
              onTap: onRename != null
                  ? () {
                      Navigator.pop(context);
                      onRename!();
                    }
                  : null,
            ),
            SizedBox(height: 16.h),
          ],
          _MenuListTile(
            icon: Icons.key_outlined,
            title: '权限',
            onTap: onPermission != null
                ? () {
                    Navigator.pop(context);
                    onPermission!();
                  }
                : null,
          ),
          SizedBox(height: 16.h),
          _MenuListTile(
            icon: Icons.visibility_outlined,
            title: '取消隐藏',
            onTap: onUnhide != null
                ? () {
                    Navigator.pop(context);
                    onUnhide!();
                  }
                : null,
          ),
          SizedBox(height: 16.h),
          _MenuListTile(
            icon: Icons.archive_outlined,
            title: '压缩',
            onTap: onCompress != null
                ? () {
                    Navigator.pop(context);
                    onCompress!();
                  }
                : null,
          ),
          SizedBox(height: 16.h),
          _MenuListTile(
            icon: Icons.delete_outline_rounded,
            title: '删除',
            isDestructive: true,
            onTap: onDelete != null
                ? () {
                    Navigator.pop(context);
                    onDelete!();
                  }
                : null,
          ),
        ],
      ),
    );
  }

  /// 多选时的头部信息
  Widget _buildMultiSelectionHeader(
    BuildContext context,
    AppColors? appColors,
  ) {
    return Container(
      padding: EdgeInsets.fromLTRB(32.w, 32.h, 32.w, 0),
      child: Row(
        children: [
          // 多文件图标 - 方形带圆角，蓝色背景
          Container(
            width: 100.w,
            height: 100.w,
            decoration: BoxDecoration(
              color: const Color(0xFF4A90D9),
              borderRadius: BorderRadius.circular(12.r),
            ),
            child: Icon(
              Icons.folder_copy_outlined,
              color: Colors.white,
              size: 56.sp,
            ),
          ),
          SizedBox(width: 24.w),
          // 选中信息
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '共选择${selectedFiles.length}个文件',
                  style: TextStyle(
                    fontSize: 34.sp,
                    fontWeight: FontWeight.w600,
                    color: appColors?.defaultTextColor,
                  ),
                ),
                SizedBox(height: 8.h),
                Text(
                  FileFormatUtils.formatBytes(_totalSize),
                  style: TextStyle(
                    fontSize: 26.sp,
                    color: appColors?.explainTextColor,
                  ),
                ),
              ],
            ),
          ),
          // 信息按钮 - 圆形边框
          Container(
            width: 44.w,
            height: 44.w,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: appColors?.explainTextColor ?? Colors.grey,
                width: 1.5,
              ),
            ),
            child: Center(
              child: Icon(
                Icons.info_outline,
                color: appColors?.explainTextColor,
                size: 24.sp,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 头像项数据
class _AvatarItem {
  final String name;

  _AvatarItem({required this.name});
}

/// 快捷操作按钮 - 方形带边框
class _QuickActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool isHighlighted;

  const _QuickActionButton({
    required this.icon,
    required this.label,
    this.onTap,
    this.isHighlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final isEnabled = onTap != null;
    final defaultColor = appColors?.iconColor ?? Colors.black87;
    final disabledColor = defaultColor.withValues(alpha: 0.4);
    final highlightColor = const Color(0xFFFFA726); // 橙黄色
    final backgroundColor =
        appColors?.scaffoldBackground ?? const Color(0xFFF5F5F7);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Material(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(20.r),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(20.r),
            child: Container(
              width: 150.w,
              padding: EdgeInsets.symmetric(vertical: 20.h),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    icon,
                    size: 52.sp,
                    color: isEnabled ? defaultColor : disabledColor,
                  ),
                  SizedBox(height: 12.h),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 26.sp,
                      color: isEnabled ? defaultColor : disabledColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        // 收藏按钮右上角的星星 - 在容器外面
        // if (isHighlighted && isEnabled)
        //   Positioned(
        //     top: -8.h,
        //     right: -8.w,
        //     child: Icon(Icons.star_rounded, size: 36.sp, color: highlightColor),
        //   ),
      ],
    );
  }
}

/// 菜单列表项 - 带背景色和圆角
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
    final appColors = AppColors.of(context);
    final color = isDestructive
        ? Colors.red
        : (appColors?.defaultTextColor ?? Colors.black87);
    final isEnabled = onTap != null;
    final effectiveColor = isEnabled ? color : color.withValues(alpha: 0.4);

    // 选项背景色：浅色模式 #F5F5F7，深色模式使用 scaffoldBackground
    final backgroundColor =
        appColors?.scaffoldBackground ?? const Color(0xFFF5F5F7);

    return Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(20.r),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20.r),
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(horizontal: 28.w, vertical: 32.h),
          child: Row(
            children: [
              Icon(icon, color: effectiveColor, size: 48.sp),
              SizedBox(width: 24.w),
              Text(
                title,
                style: TextStyle(
                  color: effectiveColor,
                  fontSize: 32.sp,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
