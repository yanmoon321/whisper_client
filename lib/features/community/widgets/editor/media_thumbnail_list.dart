import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:dotted_border/dotted_border.dart';
import '../../../../core/theme/app_colors.dart';
import '../../models/post_attachment.dart';

/// 媒体缩略图列表组件
///
/// 满足需求:
/// - 6.1: 支持图片上传
/// - 6.5: 文档显示文件类型图标
/// - 6.6: 显示删除按钮
/// - 6.7: 点击删除按钮移除媒体
/// - 6.8: 显示添加按钮（虚线样式，常驻）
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

    // 始终显示列表（至少有添加按钮）
    return SizedBox(
      height: 160.h,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: items.length + 1, // +1 for add button
        separatorBuilder: (context, index) => SizedBox(width: 16.w),
        itemBuilder: (context, index) {
          if (index == items.length) {
            // 添加按钮（虚线样式）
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
  ///
  /// 使用 fullPath 作为 key，确保删除/添加时不会导致其他项重建闪烁
  /// 使用 RepaintBoundary 隔离重绘，避免列表变化时所有项都重绘
  Widget _buildThumbnailItem(
    BuildContext context,
    AppColors? appColors,
    PostAttachment item,
    int index, {
    bool isSelected = false,
  }) {
    return RepaintBoundary(
      key: ValueKey('thumbnail_${item.fullPath}'),
      child: GestureDetector(
        onTap: () => onItemTap(index),
        child: SizedBox(
          width: 160.w,
          height: 160.h,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // 图片容器（固定大小）
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16.r),
                  child: _buildThumbnailContent(item, appColors),
                ),
              ),
              // 选中边框（覆盖在图片上方，使用 IgnorePointer 不影响点击）
              // 边框圆角 = 图片圆角 + 边框偏移量，确保边框角和图片角贴合
              if (isSelected)
                Positioned(
                  left: -2,
                  top: -2,
                  right: -2,
                  bottom: -2,
                  child: IgnorePointer(
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16.r + 2),
                        border: Border.all(
                          color: appColors?.primaryBlue ?? Colors.blue,
                          width: 1,
                        ),
                      ),
                    ),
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
        ),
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
  /// 显示优先级：
  /// 1. 本地文件路径（localFilePath）- 本地上传的图片直接从文件读取
  /// 2. 已下载的 thumbnailData - NAS 图片下载后的缓存
  /// 3. 加载中状态
  Widget _buildImageThumbnail(PostAttachment item, AppColors? appColors) {
    // 1. 本地图片：直接从文件路径显示
    final localPath = item.localFilePath;
    if (localPath != null && localPath.isNotEmpty) {
      return Image.file(
        File(localPath),
        key: ValueKey('local_${item.localFilePath}'),
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        gaplessPlayback: true,
        cacheWidth: 320, // 缓存较小尺寸，减少内存占用
        errorBuilder: (context, error, stackTrace) {
          return _buildErrorThumbnail(appColors);
        },
      );
    }

    // 2. NAS 图片：使用已下载的图片数据
    final data = item.thumbnailData;
    if (data != null && data.isNotEmpty) {
      return Image.memory(
        data,
        key: ValueKey('img_${item.fullPath}'),
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        gaplessPlayback: true,
        cacheWidth: 320, // 缓存较小尺寸，减少内存占用
        errorBuilder: (context, error, stackTrace) {
          return _buildErrorThumbnail(appColors);
        },
      );
    }

    // 3. 如果没有数据，显示加载中状态
    return Container(
      key: ValueKey('loading_${item.fullPath}'),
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

  /// 构建添加按钮（虚线样式）
  /// 满足需求 6.8, 6.9
  Widget _buildAddButton(AppColors? appColors) {
    return GestureDetector(
      onTap: onAddTap,
      child: DottedBorder(
        color: appColors?.dividerColor ?? Colors.grey[300]!,
        strokeWidth: 2,
        dashPattern: const [6, 3],
        borderType: BorderType.RRect,
        radius: Radius.circular(16.r),
        child: Container(
          width: 156.w,
          height: 156.h,
          decoration: BoxDecoration(
            color: appColors?.cardBackground ?? Colors.grey[100],
            borderRadius: BorderRadius.circular(16.r),
          ),
          child: Center(
            child: Icon(Icons.add, size: 64.r, color: appColors?.hintText),
          ),
        ),
      ),
    );
  }
}
