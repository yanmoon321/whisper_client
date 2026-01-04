import 'package:flutter/material.dart';
import 'dart:io';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/theme/app_colors.dart';
import '../../models/transfer_task.dart';

class UploadTaskItem extends StatelessWidget {
  final TransferTask task;
  final VoidCallback? onCancel;
  final VoidCallback? onRetry;
  final VoidCallback? onPause;
  final VoidCallback? onResume;

  const UploadTaskItem({
    super.key,
    required this.task,
    this.onCancel,
    this.onRetry,
    this.onPause,
    this.onResume,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isImage = _isImageFile(task.fileName);
    final file = File(task.filePath);
    final fileExists = file.existsSync();

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 24.h),
      decoration: BoxDecoration(
        color: appColors?.cardBackground,
        border: Border(
          bottom: BorderSide(
            color: appColors?.dividerColor ?? const Color(0xFFF5F5F5),
            width: 1,
          ),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // 缩略图
          _buildThumbnail(context, isImage, fileExists),
          SizedBox(width: 24.w),

          // 内容区域
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // 文件名
                Text(
                  task.fileName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 28.sp,
                    fontWeight: FontWeight.w500,
                    color: appColors?.defaultTextColor,
                  ),
                ),

                // 进度条（仅上传中显示）
                if (task.status == TransferStatus.uploading ||
                    task.status == TransferStatus.pending) ...[
                  SizedBox(height: 16.h),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4.r),
                    child: LinearProgressIndicator(
                      value: task.progress,
                      backgroundColor: isDark
                          ? const Color(0xFF3B4046)
                          : const Color(0xFFE8E8E8),
                      color: const Color(0xFF52C41A), // 绿色进度条
                      minHeight: 6.h,
                    ),
                  ),
                ],

                SizedBox(height: 12.h),

                // 元信息行
                _buildMetaRow(context),

                // 错误信息（仅失败时显示）
                if (task.status == TransferStatus.failed) ...[
                  SizedBox(height: 8.h),
                  Text(
                    task.message.isNotEmpty ? task.message : '本地文件不存在或未授权',
                    style: TextStyle(
                      fontSize: 24.sp,
                      color: const Color(0xFFFF4D4F),
                    ),
                  ),
                ],
              ],
            ),
          ),

          SizedBox(width: 24.w),

          // 操作按钮
          _buildActionButton(context),
        ],
      ),
    );
  }

  /// 构建缩略图
  Widget _buildThumbnail(BuildContext context, bool isImage, bool fileExists) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: 96.r,
      height: 96.r,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF3B4046) : const Color(0xFFF5F5F5),
        borderRadius: BorderRadius.circular(12.r),
      ),
      clipBehavior: Clip.antiAlias,
      child: isImage && fileExists
          ? Image.file(
              File(task.filePath),
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _buildFileIcon(context),
            )
          : _buildFileIcon(context),
    );
  }

  /// 构建文件图标
  Widget _buildFileIcon(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Center(
      child: Icon(
        Icons.insert_drive_file_outlined,
        color: isDark ? const Color(0xFF6C737E) : const Color(0xFFBFBFBF),
        size: 40.r,
      ),
    );
  }

  /// 构建元信息行
  Widget _buildMetaRow(BuildContext context) {
    final appColors = AppColors.of(context);
    final sizeStr = _formatSize(task.fileSize);

    if (task.status == TransferStatus.uploading ||
        task.status == TransferStatus.pending) {
      // 上传中：显示大小、预计时间、目标位置
      final estimatedTime = _estimateTime();
      return Row(
        children: [
          Text(
            sizeStr,
            style: TextStyle(fontSize: 22.sp, color: appColors?.hintText),
          ),
          SizedBox(width: 16.w),
          Text(
            estimatedTime,
            style: TextStyle(fontSize: 22.sp, color: appColors?.hintText),
          ),
          SizedBox(width: 16.w),
          Expanded(
            child: Text(
              '上传到：${task.storageName}',
              style: TextStyle(fontSize: 22.sp, color: appColors?.hintText),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      );
    } else if (task.status == TransferStatus.failed) {
      // 失败：显示大小和目标位置（保持在正在上传区域）
      return Row(
        children: [
          Text(
            sizeStr,
            style: TextStyle(fontSize: 22.sp, color: appColors?.hintText),
          ),
          SizedBox(width: 16.w),
          Expanded(
            child: Text(
              '上传到：${task.storageName}',
              style: TextStyle(fontSize: 22.sp, color: appColors?.hintText),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      );
    } else {
      // 完成：显示大小和目标位置
      return Row(
        children: [
          Text(
            sizeStr,
            style: TextStyle(fontSize: 22.sp, color: appColors?.hintText),
          ),
          SizedBox(width: 16.w),
          Expanded(
            child: Text(
              '上传到：${task.storageName}',
              style: TextStyle(fontSize: 22.sp, color: appColors?.hintText),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      );
    }
  }

  /// 构建操作按钮
  Widget _buildActionButton(BuildContext context) {
    if (task.status == TransferStatus.uploading) {
      // 上传中：暂停按钮
      return _buildCircleButton(
        context,
        icon: Icons.pause,
        onTap: onPause ?? onCancel,
      );
    }

    if (task.status == TransferStatus.pending) {
      // 等待中：播放按钮
      return _buildCircleButton(
        context,
        icon: Icons.play_arrow,
        onTap: onResume,
      );
    }

    if (task.status == TransferStatus.failed) {
      // 失败：重试按钮
      return _buildCircleButton(context, icon: Icons.refresh, onTap: onRetry);
    }

    if (task.status == TransferStatus.completed) {
      // 完成：播放/查看按钮
      return _buildCircleButton(context, icon: Icons.play_arrow, onTap: null);
    }

    return const SizedBox.shrink();
  }

  /// 构建圆形按钮
  Widget _buildCircleButton(
    BuildContext context, {
    required IconData icon,
    VoidCallback? onTap,
  }) {
    final appColors = AppColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 64.r,
        height: 64.r,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E3A5F) : const Color(0xFFE8F3FF),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 32.r, color: appColors?.primaryBlue),
      ),
    );
  }

  /// 判断是否为图片文件
  bool _isImageFile(String fileName) {
    final ext = fileName.toLowerCase();
    return ext.endsWith('.jpg') ||
        ext.endsWith('.jpeg') ||
        ext.endsWith('.png') ||
        ext.endsWith('.gif') ||
        ext.endsWith('.webp') ||
        ext.endsWith('.bmp');
  }

  /// 格式化文件大小
  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)}KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / 1024 / 1024).toStringAsFixed(0)}MB';
    }
    return '${(bytes / 1024 / 1024 / 1024).toStringAsFixed(1)}GB';
  }

  /// 估算剩余时间
  String _estimateTime() {
    if (task.progress <= 0) return '计算中...';
    // 简单估算，实际应该基于传输速度
    final remaining = (1 - task.progress) * 100;
    if (remaining < 60) return '约 ${remaining.toInt()} 秒';
    return '约 ${(remaining / 60).toInt()} 分钟';
  }
}
