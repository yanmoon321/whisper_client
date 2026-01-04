import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/theme/app_colors.dart';
import '../../models/post_attachment.dart';

/// 媒体缩略图列表组件
///
/// 满足需求:
/// - 6.1: 支持图片上传
/// - 6.5: 文档显示文件类型图标
/// - 6.6: 显示删除按钮
/// - 6.7: 点击删除按钮移除媒体
/// - 6.8: 显示添加按钮
/// - 6.9: 点击添加按钮打开文件选择器
class MediaThumbnailList extends StatelessWidget {
  /// 媒体项列表
  final List<PostAttachment> items;

  /// 当前选中的索引（封面）
  final int? selectedIndex;

  /// 删除回调
  final Function(int) onDeleteTap;

  /// 添加回调
  final VoidCallback onAddTap;

  /// 点击项回调（设置封面）
  final Function(int) onItemTap;

  const MediaThumbnailList({
    super.key,
    required this.items,
    this.selectedIndex,
    required this.onDeleteTap,
    required this.onAddTap,
    required this.onItemTap,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    // 如果没有媒体项，不显示列表
    if (items.isEmpty) {
      return const SizedBox.shrink();
    }

    return SizedBox(
      height: 160.h,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: items.length + 1, // +1 for add button
        separatorBuilder: (context, index) => SizedBox(width: 16.w),
        itemBuilder: (context, index) {
          if (index == items.length) {
            // 添加按钮
            return _buildAddButton(appColors);
          }
          // 媒体缩略图
          return _buildThumbnailItem(
            context,
            appColors,
            items[index],
            index,
            isSelected: selectedIndex == index,
          );
        },
      ),
    );
  }

  /// 构建缩略图项
  Widget _buildThumbnailItem(
    BuildContext context,
    AppColors? appColors,
    PostAttachment item,
    int index, {
    bool isSelected = false,
  }) {
    return GestureDetector(
      onTap: () => onItemTap(index),
      child: Stack(
        children: [
          // 缩略图容器
          Container(
            width: 160.w,
            height: 160.h,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16.r),
              border: Border.all(
                color: isSelected
                    ? (appColors?.primaryBlue ?? Colors.blue)
                    : (appColors?.dividerColor ?? Colors.grey[300]!),
                width: isSelected ? 4 : 2,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14.r),
              child: _buildThumbnailContent(item, appColors),
            ),
          ),
          // 删除按钮
          Positioned(
            top: 8.h,
            right: 8.w,
            child: _buildDeleteButton(appColors, index),
          ),
          // 封面标识
          if (isSelected)
            Positioned(
              bottom: 8.h,
              left: 8.w,
              child: _buildCoverBadge(appColors),
            ),
          // 媒体类型指示器
          if (item.mediaType == MediaType.video)
            Positioned(
              bottom: 8.h,
              right: 8.w,
              child: _buildVideoIndicator(appColors),
            ),
          if (item.mediaType == MediaType.audio)
            Positioned(
              bottom: 8.h,
              right: 8.w,
              child: _buildAudioIndicator(appColors),
            ),
        ],
      ),
    );
  }

  /// 构建缩略图内容
  Widget _buildThumbnailContent(PostAttachment item, AppColors? appColors) {
    switch (item.mediaType) {
      case MediaType.image:
        return _buildImageThumbnail(item, appColors);
      case MediaType.video:
        return _buildVideoThumbnail(item, appColors);
      case MediaType.audio:
        return _buildAudioThumbnail(item, appColors);
      case MediaType.document:
        return _buildDocumentThumbnail(item, appColors);
    }
  }

  /// 构建图片缩略图
  ///
  /// 优先使用已下载的 thumbnailData 显示原图
  Widget _buildImageThumbnail(PostAttachment item, AppColors? appColors) {
    // 优先使用已下载的图片数据
    if (item.thumbnailData != null && item.thumbnailData!.isNotEmpty) {
      return Image.memory(
        Uint8List.fromList(item.thumbnailData!),
        fit: BoxFit.cover,
        cacheWidth: 320,
        cacheHeight: 320,
        errorBuilder: (context, error, stackTrace) {
          return _buildErrorThumbnail(appColors);
        },
      );
    }

    // 如果没有下载的数据，显示加载中状态
    return Container(
      color: appColors?.cardBackground,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 32.r,
              height: 32.r,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                color: appColors?.primaryBlue,
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              '加载中...',
              style: TextStyle(fontSize: 12.sp, color: appColors?.hintText),
            ),
          ],
        ),
      ),
    );
  }

  /// 构建视频缩略图
  Widget _buildVideoThumbnail(PostAttachment item, AppColors? appColors) {
    return Container(
      color: Colors.black87,
      child: Center(
        child: Icon(
          Icons.play_circle_outline,
          size: 64.r,
          color: Colors.white70,
        ),
      ),
    );
  }

  /// 构建音频缩略图
  Widget _buildAudioThumbnail(PostAttachment item, AppColors? appColors) {
    return Container(
      color: appColors?.cardBackground,
      child: Center(
        child: Icon(
          Icons.audiotrack,
          size: 64.r,
          color: appColors?.primaryBlue,
        ),
      ),
    );
  }

  /// 构建文档缩略图
  /// 满足需求 6.5
  Widget _buildDocumentThumbnail(PostAttachment item, AppColors? appColors) {
    return Container(
      color: appColors?.cardBackground,
      child: Center(
        child: Icon(
          _getDocumentIcon(item.fileType),
          size: 64.r,
          color: _getDocumentColor(item.fileType),
        ),
      ),
    );
  }

  /// 获取文档图标
  IconData _getDocumentIcon(String fileType) {
    final type = fileType.toLowerCase();
    if (type.contains('pdf')) {
      return Icons.picture_as_pdf;
    } else if (type.contains('word') || type.contains('doc')) {
      return Icons.description;
    } else if (type.contains('excel') || type.contains('xls')) {
      return Icons.table_chart;
    } else if (type.contains('ppt') || type.contains('powerpoint')) {
      return Icons.slideshow;
    } else if (type.contains('txt') || type.contains('text')) {
      return Icons.article;
    } else if (type.contains('zip') ||
        type.contains('rar') ||
        type.contains('7z')) {
      return Icons.folder_zip;
    }
    return Icons.insert_drive_file;
  }

  /// 获取文档颜色
  Color _getDocumentColor(String fileType) {
    final type = fileType.toLowerCase();
    if (type.contains('pdf')) {
      return Colors.red;
    } else if (type.contains('word') || type.contains('doc')) {
      return Colors.blue;
    } else if (type.contains('excel') || type.contains('xls')) {
      return Colors.green;
    } else if (type.contains('ppt') || type.contains('powerpoint')) {
      return Colors.orange;
    }
    return Colors.grey;
  }

  /// 构建错误缩略图
  Widget _buildErrorThumbnail(AppColors? appColors) {
    return Container(
      color: appColors?.cardBackground,
      child: Center(
        child: Icon(Icons.broken_image, size: 48.r, color: appColors?.hintText),
      ),
    );
  }

  /// 构建删除按钮
  /// 满足需求 6.6, 6.7
  Widget _buildDeleteButton(AppColors? appColors, int index) {
    return GestureDetector(
      onTap: () => onDeleteTap(index),
      child: Container(
        width: 40.r,
        height: 40.r,
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.6),
          shape: BoxShape.circle,
        ),
        child: Icon(Icons.close, size: 28.r, color: Colors.white),
      ),
    );
  }

  /// 构建封面标识
  Widget _buildCoverBadge(AppColors? appColors) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: appColors?.primaryBlue ?? Colors.blue,
        borderRadius: BorderRadius.circular(8.r),
      ),
      child: Text(
        '封面',
        style: TextStyle(
          fontSize: 16.sp,
          color: Colors.white,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  /// 构建视频指示器
  Widget _buildVideoIndicator(AppColors? appColors) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(8.r),
      ),
      child: Icon(Icons.videocam, size: 24.r, color: Colors.white),
    );
  }

  /// 构建音频指示器
  Widget _buildAudioIndicator(AppColors? appColors) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(8.r),
      ),
      child: Icon(Icons.music_note, size: 24.r, color: Colors.white),
    );
  }

  /// 构建添加按钮
  /// 满足需求 6.8, 6.9
  Widget _buildAddButton(AppColors? appColors) {
    return GestureDetector(
      onTap: onAddTap,
      child: Container(
        width: 160.w,
        height: 160.h,
        decoration: BoxDecoration(
          color: appColors?.cardBackground ?? Colors.grey[100],
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(
            color: appColors?.dividerColor ?? Colors.grey[300]!,
            style: BorderStyle.solid,
          ),
        ),
        child: Center(
          child: Icon(Icons.add, size: 64.r, color: appColors?.hintText),
        ),
      ),
    );
  }
}
