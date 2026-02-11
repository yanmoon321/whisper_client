import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/theme/app_colors.dart';

/// 文件夹空状态组件
///
/// 当文件夹内容为空时显示，提供快捷操作入口
class FolderEmptyState extends StatelessWidget {
  final VoidCallback? onUploadMedia;

  /// 上传文件回调
  final VoidCallback? onUploadFile;

  /// 新建文件夹回调
  final VoidCallback? onCreateFolder;

  const FolderEmptyState({
    super.key,
    this.onUploadMedia,
    this.onUploadFile,
    this.onCreateFolder,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    return Padding(
      // 整体向上偏移
      padding: EdgeInsets.only(bottom: 200.h),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 标题
            Text(
              '什么都没有，你可以',
              style: TextStyle(
                fontSize: 40.sp,
                fontWeight: FontWeight.w600,
                color: appColors?.defaultTextColor,
              ),
            ),
            SizedBox(height: 56.h),
            // 操作列表（整体居中，内部左对齐）
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildActionItem(
                  context: context,
                  iconWidget: _buildAssetIcon(
                    'assets/icons/upload_image_icon.png',
                  ),
                  label: '上传媒体',
                  onTap: onUploadMedia,
                ),
                SizedBox(height: 40.h),
                _buildActionItem(
                  context: context,
                  iconWidget: _buildAssetIcon(
                    'assets/icons/upload_document_icon.png',
                  ),
                  label: '上传文件',
                  onTap: onUploadFile,
                ),
                SizedBox(height: 40.h),
                _buildActionItem(
                  context: context,
                  iconWidget: _buildAssetIcon(
                    'assets/icons/create_folder_icon.png',
                  ),
                  label: '新建文件夹',
                  onTap: onCreateFolder,
                ),
              ],
            ),
          ],
        ),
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
          SizedBox(width: 96.w, height: 96.h, child: iconWidget),
          SizedBox(width: 28.w),
          Text(
            label,
            style: TextStyle(
              fontSize: 36.sp,
              color: appColors?.defaultTextColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAssetIcon(String asset) {
    return Image.asset(
      asset,
      width: 96.w,
      height: 96.h,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
    );
  }
}
