import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../../core/theme/app_colors.dart';

/// 文件夹空状态组件
///
/// 当文件夹内容为空时显示，提供快捷操作入口
class FolderEmptyState extends StatelessWidget {
  /// 上传图片回调
  final VoidCallback? onUploadPhoto;

  /// 上传视频回调
  final VoidCallback? onUploadVideo;

  /// 上传文件回调
  final VoidCallback? onUploadFile;

  /// 新建文件夹回调
  final VoidCallback? onCreateFolder;

  const FolderEmptyState({
    super.key,
    this.onUploadPhoto,
    this.onUploadVideo,
    this.onUploadFile,
    this.onCreateFolder,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 标题
          Text(
            '什么都没有，你可以',
            style: TextStyle(
              fontSize: 36.sp,
              fontWeight: FontWeight.w600,
              color: appColors?.defaultTextColor,
            ),
          ),
          SizedBox(height: 48.h),
          // 操作列表（整体居中，内部左对齐）
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildActionItem(
                context: context,
                iconWidget: _buildPhotoIcon(),
                label: '上传图片',
                onTap: onUploadPhoto,
              ),
              SizedBox(height: 32.h),
              _buildActionItem(
                context: context,
                iconWidget: _buildVideoIcon(),
                label: '上传视频',
                onTap: onUploadVideo,
              ),
              SizedBox(height: 32.h),
              _buildActionItem(
                context: context,
                iconWidget: _buildFileIcon(),
                label: '上传文件',
                onTap: onUploadFile,
              ),
              SizedBox(height: 32.h),
              _buildActionItem(
                context: context,
                iconWidget: _buildFolderIcon(),
                label: '新建文件夹',
                onTap: onCreateFolder,
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// 构建操作项
  Widget _buildActionItem({
    required BuildContext context,
    required Widget iconWidget,
    required String label,
    VoidCallback? onTap,
  }) {
    final appColors = AppColors.of(context);

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(width: 80.w, height: 80.h, child: iconWidget),
          SizedBox(width: 24.w),
          Text(
            label,
            style: TextStyle(
              fontSize: 32.sp,
              color: appColors?.defaultTextColor,
            ),
          ),
        ],
      ),
    );
  }

  /// 构建图片图标（蓝色山水图标）
  Widget _buildPhotoIcon() {
    return Container(
      width: 80.w,
      height: 80.h,
      decoration: BoxDecoration(
        color: const Color(0xFF4A90E2),
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Center(
        child: Icon(Icons.photo_outlined, size: 48.r, color: Colors.white),
      ),
    );
  }

  /// 构建视频图标（紫色播放图标）
  Widget _buildVideoIcon() {
    return Container(
      width: 80.w,
      height: 80.h,
      decoration: BoxDecoration(
        color: const Color(0xFF9C27B0),
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Center(
        child: Icon(Icons.videocam_outlined, size: 48.r, color: Colors.white),
      ),
    );
  }

  /// 构建文件图标（蓝色 W 文档图标）
  Widget _buildFileIcon() {
    return Container(
      width: 80.w,
      height: 80.h,
      decoration: BoxDecoration(
        color: const Color(0xFF2B7CD3),
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Center(
        child: Text(
          'W',
          style: TextStyle(
            fontSize: 40.sp,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  /// 构建文件夹图标
  Widget _buildFolderIcon() {
    return SvgPicture.asset(
      'assets/icons/folder_icon.svg',
      width: 80.w,
      height: 64.h,
    );
  }
}
