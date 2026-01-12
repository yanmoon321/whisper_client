import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../files/utils/file_format_utils.dart';
import '../../models/post_attachment.dart';

/// 附件列表组件
///
/// 显示帖子的文件附件，支持所有格式（图片/视频/文档/音频）
/// UI 样式：图标 + 文件名 + 下载图标
/// 复用 FileFormatUtils 获取文件图标，保持与文件管理模块风格一致
class AttachmentList extends StatelessWidget {
  /// 附件列表
  final List<PostAttachment> attachments;

  /// 点击附件回调
  final Function(PostAttachment)? onTap;

  const AttachmentList({super.key, required this.attachments, this.onTap});

  @override
  Widget build(BuildContext context) {
    if (attachments.isEmpty) return const SizedBox.shrink();

    final appColors = AppColors.of(context);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 16.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: attachments.map((attachment) {
          return _buildAttachmentItem(context, attachment, appColors);
        }).toList(),
      ),
    );
  }

  Widget _buildAttachmentItem(
    BuildContext context,
    PostAttachment attachment,
    AppColors? appColors,
  ) {
    // 使用 FileFormatUtils 获取文件图标和颜色
    final (iconData, iconColor) = FileFormatUtils.getFileIcon(
      attachment.fileName,
    );

    return InkWell(
      onTap: () => onTap?.call(attachment),
      borderRadius: BorderRadius.circular(8.r),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 16.h),
        child: Row(
          children: [
            // 文件类型图标（圆角方块背景 + Material Icon）
            Container(
              width: 56.r,
              height: 56.r,
              decoration: BoxDecoration(
                color: iconColor.withOpacity(0.15),
                borderRadius: BorderRadius.circular(8.r),
              ),
              child: Center(
                child: Icon(iconData, size: 32.r, color: iconColor),
              ),
            ),
            SizedBox(width: 20.w),
            // 文件名
            Expanded(
              child: Text(
                attachment.fileName,
                style: TextStyle(
                  fontSize: 28.sp,
                  color: appColors?.defaultTextColor,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            SizedBox(width: 16.w),
            // 下载图标
            Icon(
              Icons.download_outlined,
              size: 36.r,
              color: appColors?.hintText,
            ),
          ],
        ),
      ),
    );
  }
}
