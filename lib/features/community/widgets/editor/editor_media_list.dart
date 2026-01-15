import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:dotted_border/dotted_border.dart';
import '../../../../core/theme/app_colors.dart';
import '../../models/post_attachment.dart';
import 'editor_media_card.dart';

/// 编辑器媒体列表组件
///
/// 用于编辑帖子页面的横向滚动媒体列表
/// - 横向滚动展示所有图片/视频
/// - 点击卡片打开全屏查看器
/// - 末尾显示虚线框添加按钮
/// - 无媒体时仅显示添加按钮
/// - 上传中的卡片显示加载指示器，完成后原地过渡为图片
class EditorMediaList extends StatelessWidget {
  /// 媒体项列表（仅图片和视频，包含上传中的项）
  final List<PostAttachment> items;

  /// 当前封面索引
  final int? coverIndex;

  /// 点击卡片回调（打开查看器）
  final Function(int index) onItemTap;

  /// 点击删除回调
  final Function(int index) onDeleteTap;

  /// 点击重试下载预览回调
  final Function(int index)? onRetryTap;

  /// 点击添加按钮回调
  final VoidCallback onAddTap;

  /// 卡片尺寸
  final double cardSize;

  const EditorMediaList({
    super.key,
    required this.items,
    this.coverIndex,
    required this.onItemTap,
    required this.onDeleteTap,
    this.onRetryTap,
    required this.onAddTap,
    this.cardSize = 240,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    // 计算列表项数量：媒体项 + 添加按钮
    final itemCount = items.length + 1;

    return SizedBox(
      height: cardSize.w,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: 32.w),
        itemCount: itemCount,
        separatorBuilder: (context, index) => SizedBox(width: 16.w),
        itemBuilder: (context, index) {
          // 媒体项（包含上传中的项）
          if (index < items.length) {
            final item = items[index];
            // 上传中或失败时不能点击查看
            final canTap = !item.isUploading && !item.hasUploadError;
            // 上传中不能删除，失败时可以删除
            final canDelete = !item.isUploading;
            return EditorMediaCard(
              key: ValueKey(item.localFilePath ?? item.fileUuidName ?? index),
              media: item,
              isCover: coverIndex == index,
              size: cardSize,
              onTap: canTap ? () => onItemTap(index) : null,
              onDeleteTap: canDelete ? () => onDeleteTap(index) : null,
              onRetryTap: onRetryTap != null ? () => onRetryTap!(index) : null,
            );
          }
          // 添加按钮
          return _buildAddButton(appColors);
        },
      ),
    );
  }

  /// 构建添加按钮（虚线框样式）
  Widget _buildAddButton(AppColors? appColors) {
    return GestureDetector(
      onTap: onAddTap,
      child: DottedBorder(
        color: appColors?.dividerColor ?? Colors.grey[300]!,
        strokeWidth: 2,
        dashPattern: const [8, 4],
        borderType: BorderType.RRect,
        radius: Radius.circular(24.r),
        child: Container(
          width: cardSize.w - 4,
          height: cardSize.w - 4,
          decoration: BoxDecoration(
            color: appColors?.cardBackground ?? Colors.grey[50],
            borderRadius: BorderRadius.circular(22.r),
          ),
          child: Center(
            child: Icon(
              Icons.add,
              size: 64.r,
              color: appColors?.hintText ?? Colors.grey[400],
            ),
          ),
        ),
      ),
    );
  }
}
