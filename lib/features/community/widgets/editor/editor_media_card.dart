import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../models/post_attachment.dart';

/// 编辑器媒体卡片组件
///
/// 用于编辑帖子页面的横向媒体列表
/// - 正方形大圆角卡片
/// - 图片/视频缩略图展示
/// - 视频显示播放图标叠加
/// - 右上角删除按钮
/// - 上传中显示加载指示器，完成后原地过渡为图片
class EditorMediaCard extends StatelessWidget {
  /// 媒体附件
  final PostAttachment media;

  /// 是否为封面
  final bool isCover;

  /// 点击卡片回调
  final VoidCallback? onTap;

  /// 点击删除回调
  final VoidCallback? onDeleteTap;

  /// 点击重试下载预览回调（预览失败时显示）
  final VoidCallback? onRetryTap;

  /// 卡片尺寸
  final double size;

  const EditorMediaCard({
    super.key,
    required this.media,
    this.isCover = false,
    this.onTap,
    this.onDeleteTap,
    this.onRetryTap,
    this.size = 240,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: size.w,
        height: size.w,
        child: Stack(
          children: [
            // 媒体内容
            Positioned.fill(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24.r),
                child: _buildMediaContent(),
              ),
            ),
            // 视频播放图标（上传中或失败时不显示）
            if (media.mediaType == MediaType.video &&
                !media.isUploading &&
                !media.hasUploadError)
              _buildVideoOverlay(),
            // 删除按钮（上传中不显示，失败时显示）
            if (onDeleteTap != null && !media.isUploading)
              Positioned(top: 12.h, right: 12.w, child: _buildDeleteButton()),
          ],
        ),
      ),
    );
  }

  /// 构建媒体内容
  Widget _buildMediaContent() {
    // 使用 AnimatedSwitcher 实现平滑过渡
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: _buildContentByState(),
    );
  }

  /// 根据状态构建内容
  Widget _buildContentByState() {
    // 如果正在上传，显示加载中状态
    if (media.isUploading) {
      // 本地图片可以显示预览 + 上传中遮罩
      if (media.localFilePath != null && media.localFilePath!.isNotEmpty) {
        if (media.mediaType == MediaType.video) {
          return _buildVideoUploadingPlaceholder(
            key: const ValueKey('video_uploading'),
          );
        }
        return Stack(
          key: const ValueKey('file_uploading'),
          fit: StackFit.expand,
          children: [
            Image.file(
              File(media.localFilePath!),
              fit: BoxFit.cover,
              gaplessPlayback: true,
              errorBuilder: (context, error, stackTrace) => _buildPlaceholder(),
            ),
            _buildUploadingOverlay(),
          ],
        );
      }
      // 没有本地文件路径，显示纯加载状态
      return _buildUploadingContent(key: const ValueKey('uploading'));
    }

    // 上传失败状态
    if (media.hasUploadError) {
      // 本地文件上传失败
      if (media.source == AttachmentSourceType.local) {
        return _buildLocalUploadFailedPlaceholder(
          key: const ValueKey('local_upload_failed'),
        );
      }
      // NAS 文件上传失败（createAttachment 失败等情况）
      // 如果有预览图，显示半透明预览图 + 失败遮罩
      return _buildNasUploadFailedPlaceholder(
        key: const ValueKey('nas_upload_failed'),
      );
    }

    // 优先检查本地文件路径（本地图片上传完成后显示预览）
    if (media.localFilePath != null && media.localFilePath!.isNotEmpty) {
      // 视频类型显示视频占位图
      if (media.mediaType == MediaType.video) {
        return _buildVideoPlaceholder(key: const ValueKey('video_local'));
      }
      // 图片类型：显示本地文件预览
      return SizedBox.expand(
        key: const ValueKey('file'),
        child: Image.file(
          File(media.localFilePath!),
          fit: BoxFit.cover,
          gaplessPlayback: true,
          errorBuilder: (context, error, stackTrace) => _buildPlaceholder(),
        ),
      );
    }

    final data = media.thumbnailData;

    // 有缩略图数据，显示图片
    if (data != null && data.isNotEmpty) {
      return SizedBox.expand(
        key: const ValueKey('image'),
        child: Image.memory(
          data,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          errorBuilder: (context, error, stackTrace) => _buildPlaceholder(),
        ),
      );
    }

    // 视频类型且上传完成，显示视频占位图
    if (media.mediaType == MediaType.video) {
      return _buildVideoPlaceholder(key: const ValueKey('video'));
    }

    // NAS 图片没有预览数据时，显示文件名占位图
    // 这种情况发生在 NAS 图片下载预览失败时
    return _buildNasImagePlaceholder(key: const ValueKey('nas_placeholder'));
  }

  /// 构建 NAS 图片占位图（预览或创建失败时显示）
  Widget _buildNasImagePlaceholder({Key? key}) {
    return Container(
      key: key,
      color: Colors.grey[200],
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.image_not_supported_outlined,
              size: 36.r,
              color: Colors.grey[400],
            ),
            SizedBox(height: 4.h),
            Text(
              media.hasUploadError ? '添加失败' : '预览失败',
              style: TextStyle(fontSize: 18.sp, color: Colors.grey[500]),
            ),
            SizedBox(height: 8.h),
            // 重试按钮
            if (onRetryTap != null)
              GestureDetector(
                onTap: onRetryTap,
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 16.w,
                    vertical: 8.h,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.blue.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(16.r),
                    border: Border.all(
                      color: Colors.blue.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.refresh, size: 20.r, color: Colors.blue),
                      SizedBox(width: 4.w),
                      Text(
                        '重试',
                        style: TextStyle(fontSize: 20.sp, color: Colors.blue),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// 构建 NAS 文件上传失败占位图（有预览图时显示半透明效果）
  Widget _buildNasUploadFailedPlaceholder({Key? key}) {
    final data = media.thumbnailData;

    // 如果有缩略图数据，显示半透明预览 + 失败遮罩
    if (data != null && data.isNotEmpty) {
      return Stack(
        key: key,
        fit: StackFit.expand,
        children: [
          // 背景图片（半透明）
          Opacity(
            opacity: 0.5,
            child: Image.memory(
              data,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              errorBuilder: (context, error, stackTrace) =>
                  Container(color: Colors.grey[300]),
            ),
          ),
          // 失败提示 + 重试按钮
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.cloud_off, size: 36.r, color: Colors.red[400]),
                SizedBox(height: 4.h),
                Text(
                  '添加失败',
                  style: TextStyle(
                    fontSize: 18.sp,
                    color: Colors.red[400],
                    fontWeight: FontWeight.w500,
                  ),
                ),
                SizedBox(height: 8.h),
                if (onRetryTap != null)
                  GestureDetector(
                    onTap: onRetryTap,
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 16.w,
                        vertical: 8.h,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.blue.withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(16.r),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.refresh, size: 20.r, color: Colors.white),
                          SizedBox(width: 4.w),
                          Text(
                            '重试',
                            style: TextStyle(
                              fontSize: 20.sp,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      );
    }

    // 没有缩略图数据，使用默认的 NAS 占位图
    return _buildNasImagePlaceholder(key: key);
  }

  /// 构建本地文件上传失败占位图
  Widget _buildLocalUploadFailedPlaceholder({Key? key}) {
    // 如果有本地文件路径，显示图片 + 失败遮罩
    if (media.localFilePath != null && media.localFilePath!.isNotEmpty) {
      return Stack(
        key: key,
        fit: StackFit.expand,
        children: [
          // 背景图片（半透明）
          if (media.mediaType != MediaType.video)
            Opacity(
              opacity: 0.5,
              child: Image.file(
                File(media.localFilePath!),
                fit: BoxFit.cover,
                gaplessPlayback: true,
                errorBuilder: (context, error, stackTrace) =>
                    Container(color: Colors.grey[300]),
              ),
            )
          else
            Container(color: Colors.grey[800]?.withValues(alpha: 0.5)),
          // 失败提示 + 重试按钮
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.cloud_off, size: 36.r, color: Colors.red[400]),
                SizedBox(height: 4.h),
                Text(
                  '上传失败',
                  style: TextStyle(
                    fontSize: 18.sp,
                    color: Colors.red[400],
                    fontWeight: FontWeight.w500,
                  ),
                ),
                SizedBox(height: 8.h),
                if (onRetryTap != null)
                  GestureDetector(
                    onTap: onRetryTap,
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 16.w,
                        vertical: 8.h,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.blue.withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(16.r),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.refresh, size: 20.r, color: Colors.white),
                          SizedBox(width: 4.w),
                          Text(
                            '重试',
                            style: TextStyle(
                              fontSize: 20.sp,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      );
    }

    // 没有本地文件路径，显示纯失败状态
    return Container(
      key: key,
      color: Colors.grey[200],
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off, size: 36.r, color: Colors.red[400]),
            SizedBox(height: 4.h),
            Text(
              '上传失败',
              style: TextStyle(
                fontSize: 18.sp,
                color: Colors.red[400],
                fontWeight: FontWeight.w500,
              ),
            ),
            SizedBox(height: 8.h),
            if (onRetryTap != null)
              GestureDetector(
                onTap: onRetryTap,
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 16.w,
                    vertical: 8.h,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.blue.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(16.r),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.refresh, size: 20.r, color: Colors.white),
                      SizedBox(width: 4.w),
                      Text(
                        '重试',
                        style: TextStyle(fontSize: 20.sp, color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// 构建上传中的遮罩层（半透明 + 小加载指示器）
  Widget _buildUploadingOverlay() {
    return Container(
      color: Colors.black.withValues(alpha: 0.3),
      child: Center(
        child: SizedBox(
          width: 32.r,
          height: 32.r,
          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
        ),
      ),
    );
  }

  /// 构建视频上传中占位图
  Widget _buildVideoUploadingPlaceholder({Key? key}) {
    return Container(
      key: key,
      color: Colors.grey[800],
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.videocam, size: 48.r, color: Colors.white70),
            SizedBox(height: 8.h),
            SizedBox(
              width: 24.r,
              height: 24.r,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white70,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 构建视频占位图（上传完成但没有缩略图时显示）
  Widget _buildVideoPlaceholder({Key? key}) {
    return Container(
      key: key,
      color: Colors.grey[800],
      child: Center(
        child: Icon(Icons.videocam, size: 64.r, color: Colors.white70),
      ),
    );
  }

  /// 构建上传中/加载中内容（带转圈和文字）
  Widget _buildUploadingContent({Key? key}) {
    return Container(
      key: key,
      color: Colors.grey[100],
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 48.r,
              height: 48.r,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                color: Colors.blue,
              ),
            ),
            SizedBox(height: 16.h),
            Text(
              '上传中...',
              style: TextStyle(fontSize: 24.sp, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  /// 构建视频播放图标叠加层
  Widget _buildVideoOverlay() {
    return Positioned.fill(
      child: Container(
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.3),
          borderRadius: BorderRadius.circular(24.r),
        ),
        child: Center(
          child: Container(
            width: 64.r,
            height: 64.r,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.9),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.play_arrow, size: 40.r, color: Colors.black87),
          ),
        ),
      ),
    );
  }

  /// 构建删除按钮
  Widget _buildDeleteButton() {
    return GestureDetector(
      onTap: onDeleteTap,
      child: Container(
        width: 40.r,
        height: 40.r,
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.6),
          shape: BoxShape.circle,
        ),
        child: Icon(Icons.close, size: 24.r, color: Colors.white),
      ),
    );
  }

  /// 构建占位图
  Widget _buildPlaceholder() {
    return Container(
      color: Colors.grey[200],
      child: Center(
        child: Icon(Icons.broken_image, size: 48.r, color: Colors.grey[400]),
      ),
    );
  }
}
