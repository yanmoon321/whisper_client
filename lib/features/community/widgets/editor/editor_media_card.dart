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

  /// 卡片尺寸
  final double size;

  const EditorMediaCard({
    super.key,
    required this.media,
    this.isCover = false,
    this.onTap,
    this.onDeleteTap,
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
            // 视频播放图标（上传中不显示）
            if (media.mediaType == MediaType.video && !media.isUploading)
              _buildVideoOverlay(),
            // 删除按钮（上传中不显示）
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
      return _buildUploadingContent(key: const ValueKey('uploading'));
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

    // 如果是本地文件且有路径，直接显示文件
    if (media.localFilePath != null && media.localFilePath!.isNotEmpty) {
      // 视频类型显示视频占位图
      if (media.mediaType == MediaType.video) {
        return _buildVideoPlaceholder(key: const ValueKey('video_local'));
      }
      // 图片类型尝试显示本地文件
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

    // 视频类型且上传完成，显示视频占位图
    if (media.mediaType == MediaType.video) {
      return _buildVideoPlaceholder(key: const ValueKey('video'));
    }

    // 其他情况显示加载中（保持和上传中相同的样式，避免闪烁）
    return _buildUploadingContent(key: const ValueKey('loading'));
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
