import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../../core/theme/app_colors.dart';

/// 弹窗：需要创建存储空间
class CreateStoragePromptDialog {
  static Future<bool?> show(BuildContext context) {
    return showDialog<bool>(
      context: context,
      useRootNavigator: true,
      barrierDismissible: true,
      builder: (ctx) {
        final appColors = AppColors.of(ctx);
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24.r),
          ),
          insetPadding: EdgeInsets.symmetric(horizontal: 40.w),
          child: Padding(
            padding: EdgeInsets.fromLTRB(32.w, 56.h, 32.w, 32.h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // 存储空间图标
                SvgPicture.asset(
                  'assets/icons/storage_create_icon.svg',
                  width: 160.w,
                  height: 160.h,
                ),
                SizedBox(height: 36.h),
                // 标题
                Text(
                  '需要创建存储空间',
                  style: TextStyle(
                    fontSize: 36.sp,
                    fontWeight: FontWeight.w600,
                    color:
                        appColors?.defaultTextColor ?? const Color(0xFF1D2129),
                  ),
                ),
                SizedBox(height: 16.h),
                // 副标题
                Text(
                  '用于存储文件和安装应用',
                  style: TextStyle(
                    fontSize: 28.sp,
                    color:
                        appColors?.explainTextColor ?? const Color(0xFF86909C),
                  ),
                ),
                SizedBox(height: 48.h),
                // 按钮行
                Row(
                  children: [
                    // 取消按钮
                    Expanded(
                      child: SizedBox(
                        height: 88.h,
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(ctx).pop(false),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(
                              color:
                                  appColors?.dividerColor ??
                                  const Color(0xFFE5E6EB),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(44.r),
                            ),
                            backgroundColor:
                                appColors?.inputBackground ??
                                const Color(0xFFF7F8FA),
                          ),
                          child: Text(
                            '取消',
                            style: TextStyle(
                              fontSize: 28.sp,
                              fontWeight: FontWeight.w500,
                              color:
                                  appColors?.explainTextColor ??
                                  const Color(0xFF4E5969),
                            ),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 16.w),
                    // 去创建按钮
                    Expanded(
                      child: SizedBox(
                        height: 88.h,
                        child: ElevatedButton(
                          onPressed: () => Navigator.of(ctx).pop(true),
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                                appColors?.primaryBlue ??
                                const Color(0xFF1F7AF9),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(44.r),
                            ),
                          ),
                          child: Text(
                            '去创建',
                            style: TextStyle(
                              fontSize: 28.sp,
                              fontWeight: FontWeight.w500,
                              color: appColors?.cardBackground ?? Colors.white,
                            ),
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
      },
    );
  }
}
