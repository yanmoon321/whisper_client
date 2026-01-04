import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../../core/theme/app_colors.dart';
import '../../models/post_attachment.dart';

/// 封面预览组件
///
/// 满足需求:
/// - 5.3: 居中大图预览
/// - 5.4: 设置封面按钮
/// - 5.5: 显示文件名和格式/大小信息
class CoverPreview extends StatelessWidget {
  /// 封面媒体
  final PostAttachment? coverMedia;

  /// 点击设置封面回调
  final VoidCallback onSetCoverTap;

  const CoverPreview({super.key, this.coverMedia, required this.onSetCoverTap});

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    return GestureDetector(
      onTap: onSetCoverTap,
      child: Container(
        width: double.infinity,
        height: 400.h,
        decoration: BoxDecoration(
          color: appColors?.cardBackground ?? Colors.grey[100],
          borderRadius: BorderRadius.circular(24.r),
          border: Border.all(
            color: appColors?.dividerColor ?? Colors.grey[300]!,
            width: 2,
          ),
        ),
        child: coverMedia != null
            ? _buildCoverContent(context, appColors)
            : _buildEmptyState(context, appColors),
      ),
    );
  }

  /// 构建封面内容
  Widget _buildCoverContent(BuildContext context, AppColors? appColors) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // 封面图片/视频预览
        ClipRRect(
          borderRadius: BorderRadius.circular(24.r),
          child: _buildMediaPreview(appColors),
        ),
        // 设置封面按钮覆盖层
        Positioned(
          bottom: 24.h,
          right: 24.w,
          child: _buildSetCoverButton(appColors),
        ),
        // 文件信息
        Positioned(bottom: 24.h, left: 24.w, child: _buildFileInfo(appColors)),
        // 媒体类型指示器
        if (coverMedia!.mediaType == MediaType.video)
          Positioned(
            top: 24.h,
            right: 24.w,
            child: _buildVideoIndicator(appColors),
          ),
      ],
    );
  }

  /// 构建媒体预览
  Widget _buildMediaPreview(AppColors? appColors) {
    final media = coverMedia!;

    switch (media.mediaType) {
      case MediaType.image:
        return _buildImagePreview(media, appColors);
      case MediaType.video:
        return _buildVideoPreview(media, appColors);
      case MediaType.audio:
        return _buildAudioPreview(media, appColors);
      case MediaType.document:
        return _buildDocumentPreview(media, appColors);
    }
  }

  /// 构建图片预览
  Widget _buildImagePreview(PostAttachment media, AppColors? appColors) {
    final fullPath = media.fullPath;

    // 判断是网络图片还是本地图片
    if (fullPath.startsWith('http://') || fullPath.startsWith('https://')) {
      return CachedNetworkImage(
        imageUrl: fullPath,
        fit: BoxFit.cover,
        placeholder: (context, url) => Container(
          color: appColors?.cardBackground,
          child: Center(
            child: CircularProgressIndicator(
              strokeWidth: 4,
              color: appColors?.primaryBlue,
            ),
          ),
        ),
        errorWidget: (context, url, error) => _buildErrorPlaceholder(appColors),
      );
    } else {
      // 本地文件路径，显示占位图
      return Container(
        color: appColors?.cardBackground,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.image,
                size: 96.r,
                color: appColors?.secondaryIconColor,
              ),
              SizedBox(height: 16.h),
              Text(
                media.fileName,
                style: TextStyle(
                  fontSize: 24.sp,
                  color: appColors?.explainTextColor,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      );
    }
  }

  /// 构建视频预览
  Widget _buildVideoPreview(PostAttachment media, AppColors? appColors) {
    return Container(
      color: Colors.black87,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.play_circle_outline, size: 128.r, color: Colors.white70),
            SizedBox(height: 16.h),
            Text(
              media.fileName,
              style: TextStyle(fontSize: 24.sp, color: Colors.white70),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  /// 构建音频预览
  Widget _buildAudioPreview(PostAttachment media, AppColors? appColors) {
    return Container(
      color: appColors?.cardBackground,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.audiotrack, size: 96.r, color: appColors?.primaryBlue),
            SizedBox(height: 16.h),
            Text(
              media.fileName,
              style: TextStyle(
                fontSize: 24.sp,
                color: appColors?.explainTextColor,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  /// 构建文档预览
  Widget _buildDocumentPreview(PostAttachment media, AppColors? appColors) {
    return Container(
      color: appColors?.cardBackground,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              _getDocumentIcon(media.fileType),
              size: 96.r,
              color: _getDocumentColor(media.fileType),
            ),
            SizedBox(height: 16.h),
            Text(
              media.fileName,
              style: TextStyle(
                fontSize: 24.sp,
                color: appColors?.explainTextColor,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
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

  /// 构建错误占位图
  Widget _buildErrorPlaceholder(AppColors? appColors) {
    return Container(
      color: appColors?.cardBackground,
      child: Center(
        child: Icon(Icons.broken_image, size: 96.r, color: appColors?.hintText),
      ),
    );
  }

  /// 构建设置封面按钮
  Widget _buildSetCoverButton(AppColors? appColors) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 12.h),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(32.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.image, size: 32.r, color: Colors.white),
          SizedBox(width: 8.w),
          Text(
            '设置封面',
            style: TextStyle(fontSize: 24.sp, color: Colors.white),
          ),
        ],
      ),
    );
  }

  /// 构建文件信息
  /// 满足需求 5.5
  Widget _buildFileInfo(AppColors? appColors) {
    final media = coverMedia!;
    final fileInfo = _getFileInfo(media);

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(8.r),
      ),
      child: Text(
        fileInfo,
        style: TextStyle(fontSize: 20.sp, color: Colors.white),
      ),
    );
  }

  /// 获取文件信息字符串
  String _getFileInfo(PostAttachment media) {
    final extension = _getFileExtension(media.fileName);
    return '$extension · ${media.fileName}';
  }

  /// 获取文件扩展名
  String _getFileExtension(String fileName) {
    final dotIndex = fileName.lastIndexOf('.');
    if (dotIndex != -1 && dotIndex < fileName.length - 1) {
      return fileName.substring(dotIndex + 1).toUpperCase();
    }
    return 'FILE';
  }

  /// 构建视频指示器
  Widget _buildVideoIndicator(AppColors? appColors) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(8.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.videocam, size: 28.r, color: Colors.white),
          SizedBox(width: 8.w),
          Text(
            '视频',
            style: TextStyle(fontSize: 20.sp, color: Colors.white),
          ),
        ],
      ),
    );
  }

  /// 构建空状态
  Widget _buildEmptyState(BuildContext context, AppColors? appColors) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.add_photo_alternate_outlined,
            size: 96.r,
            color: appColors?.hintText,
          ),
          SizedBox(height: 24.h),
          Text(
            '点击添加封面',
            style: TextStyle(fontSize: 28.sp, color: appColors?.hintText),
          ),
          SizedBox(height: 8.h),
          Text(
            '支持图片、视频、音频、文档',
            style: TextStyle(
              fontSize: 24.sp,
              color: appColors?.hintText?.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }
}
