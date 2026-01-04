import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/theme/app_colors.dart';

/// 未保存更改操作枚举
enum UnsavedChangesAction {
  /// 保存更改
  save,

  /// 放弃更改
  discard,
}

/// 未保存更改对话框
///
/// 当用户在编辑模式下有未保存的更改并尝试离开页面时显示
/// 提供"保存"和"不保存"两个选项
///
/// Requirements: 7.1, 7.2
class UnsavedChangesDialog extends StatelessWidget {
  const UnsavedChangesDialog({super.key});

  /// 显示未保存更改对话框
  ///
  /// 返回用户选择的操作，如果用户点击对话框外部关闭则返回 null
  static Future<UnsavedChangesAction?> show(BuildContext context) {
    return showDialog<UnsavedChangesAction>(
      context: context,
      barrierDismissible: true,
      builder: (context) => const UnsavedChangesDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final primaryColor = appColors?.primaryBlue ?? const Color(0xFF317EF9);
    final textColor = appColors?.defaultTextColor ?? const Color(0xFF1F2329);
    final secondaryTextColor =
        appColors?.explainTextColor ?? const Color(0xFF6C737E);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24.r)),
      child: Container(
        padding: EdgeInsets.all(32.w),
        decoration: BoxDecoration(
          color: appColors?.cardBackground ?? Colors.white,
          borderRadius: BorderRadius.circular(24.r),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 标题
            Text(
              '未保存的更改',
              style: TextStyle(
                fontSize: 32.sp,
                fontWeight: FontWeight.w600,
                color: textColor,
              ),
            ),
            SizedBox(height: 16.h),
            // 描述
            Text(
              '您有未保存的快捷功能配置更改，是否保存？',
              style: TextStyle(fontSize: 26.sp, color: secondaryTextColor),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 32.h),
            // 按钮行
            Row(
              children: [
                // 不保存按钮
                Expanded(
                  child: GestureDetector(
                    onTap: () =>
                        Navigator.of(context).pop(UnsavedChangesAction.discard),
                    child: Container(
                      padding: EdgeInsets.symmetric(vertical: 20.h),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(40.r),
                        border: Border.all(
                          color:
                              appColors?.dividerColor ??
                              const Color(0xFFE5E6EB),
                          width: 1,
                        ),
                      ),
                      child: Text(
                        '不保存',
                        style: TextStyle(
                          fontSize: 28.sp,
                          fontWeight: FontWeight.w500,
                          color: textColor,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 24.w),
                // 保存按钮
                Expanded(
                  child: GestureDetector(
                    onTap: () =>
                        Navigator.of(context).pop(UnsavedChangesAction.save),
                    child: Container(
                      padding: EdgeInsets.symmetric(vertical: 20.h),
                      decoration: BoxDecoration(
                        color: primaryColor,
                        borderRadius: BorderRadius.circular(40.r),
                      ),
                      child: Text(
                        '保存',
                        style: TextStyle(
                          fontSize: 28.sp,
                          fontWeight: FontWeight.w500,
                          color: Colors.white,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
