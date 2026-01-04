import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/common/primary_action_button.dart';

/// 底部上传栏组件
///
/// 显示上传路径和上传按钮
/// 满足需求 8.1, 8.3, 8.6
class UploadBottomBar extends StatelessWidget {
  /// 上传目标路径
  final String uploadPath;

  /// 已选中的数量
  final int selectedCount;

  /// 上传按钮点击回调
  final VoidCallback onUpload;

  /// 路径点击回调（预留未来功能）
  final VoidCallback? onPathTap;

  const UploadBottomBar({
    super.key,
    required this.uploadPath,
    required this.selectedCount,
    required this.onUpload,
    this.onPathTap,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final surfaceBg = appColors?.surfaceBackground ?? Colors.white;
    final hintColor = appColors?.hintText ?? const Color(0xFF9AA2AE);

    final isEnabled = selectedCount > 0;
    final bottomPadding = MediaQuery.of(context).viewPadding.bottom;

    return Container(
      decoration: BoxDecoration(
        color: surfaceBg,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      padding: EdgeInsets.only(
        left: 16.w,
        right: 16.w,
        top: 12.h,
        bottom: 12.h + bottomPadding,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 上传路径
          GestureDetector(
            onTap: onPathTap,
            behavior: HitTestBehavior.opaque,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.folder_outlined, size: 28.r, color: hintColor),
                SizedBox(width: 8.w),
                Flexible(
                  child: Text(
                    '上传至: $uploadPath',
                    style: TextStyle(fontSize: 24.sp, color: hintColor),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (onPathTap != null) ...[
                  SizedBox(width: 4.w),
                  Icon(Icons.chevron_right, size: 24.r, color: hintColor),
                ],
              ],
            ),
          ),
          SizedBox(height: 12.h),
          // 上传按钮（使用通用按钮组件）
          PrimaryActionButton(
            text: isEnabled ? '上传 ($selectedCount)' : '上传',
            onPressed: isEnabled ? onUpload : null,
            width: double.infinity,
            height: 110.h,
            showArrow: false,
            centerText: true,
          ),
        ],
      ),
    );
  }
}
