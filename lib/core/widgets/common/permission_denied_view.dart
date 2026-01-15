import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../theme/app_colors.dart';
import '../../utils/permission_utils.dart';

// 导出 PermissionResult 供外部使用
export '../../utils/permission_utils.dart'
    show PermissionResult, AppPermissionStatus;

/// 权限类型
enum PermissionType {
  /// 媒体权限（相册访问）
  media,

  /// 存储权限（所有文件访问）
  storage,
}

/// 权限被拒绝时的统一 UI 组件
///
/// 提供一致的用户体验：
/// - 图标 + 提示文字
/// - "授予权限" 按钮（重新请求权限）
/// - "打开设置" 按钮（当权限被永久拒绝时显示）
///
/// 按钮显示逻辑：
/// - 未永久拒绝：只显示"授予权限"按钮
/// - 永久拒绝：只显示"打开设置"按钮
/// - 如果 showOpenSettings 强制为 true，则同时显示两个按钮
class PermissionDeniedView extends StatelessWidget {
  /// 权限类型
  final PermissionType permissionType;

  /// 权限请求结果
  final PermissionResult? permissionResult;

  /// 自定义提示文字（可选）
  final String? message;

  /// 自定义图标（可选）
  final IconData? icon;

  /// 点击"授予权限"按钮的回调
  final VoidCallback? onRequestPermission;

  /// 是否强制显示"打开设置"按钮
  /// 默认根据 permissionResult.needOpenSettings 自动判断
  final bool? showOpenSettings;

  const PermissionDeniedView({
    super.key,
    required this.permissionType,
    this.permissionResult,
    this.message,
    this.icon,
    this.onRequestPermission,
    this.showOpenSettings,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final hintColor = appColors?.hintText ?? const Color(0xFF9AA2AE);
    final primaryBlue = appColors?.primaryBlue ?? const Color(0xFF317EF9);

    // 根据权限类型确定默认图标和文字
    final defaultIcon = permissionType == PermissionType.media
        ? Icons.photo_library_outlined
        : Icons.folder_off_outlined;

    final defaultMessage = permissionType == PermissionType.media
        ? '需要相册访问权限'
        : '需要文件访问权限';

    // 判断是否永久拒绝
    final isPermanentlyDenied =
        permissionResult?.status == AppPermissionStatus.permanentlyDenied;

    // 按钮显示逻辑：
    // - 永久拒绝：只显示"打开设置"
    // - 未永久拒绝：显示"授予权限"，如果 showOpenSettings 为 true 也显示"打开设置"
    final shouldShowRequestButton =
        onRequestPermission != null && !isPermanentlyDenied;
    final shouldShowOpenSettings =
        showOpenSettings == true || isPermanentlyDenied;

    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 32.w),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // 图标
            Icon(icon ?? defaultIcon, size: 64.r, color: hintColor),
            SizedBox(height: 16.h),

            // 提示文字
            Text(
              message ?? defaultMessage,
              style: TextStyle(fontSize: 28.sp, color: hintColor),
              textAlign: TextAlign.center,
            ),

            // 部分授权提示
            if (permissionResult?.isLimited == true) ...[
              SizedBox(height: 8.h),
              Text(
                '当前仅授权访问部分照片',
                style: TextStyle(fontSize: 24.sp, color: hintColor),
                textAlign: TextAlign.center,
              ),
            ],

            SizedBox(height: 24.h),

            // 授予权限按钮（非永久拒绝时显示）
            if (shouldShowRequestButton)
              ElevatedButton(
                onPressed: onRequestPermission,
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryBlue,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(
                    horizontal: 32.w,
                    vertical: 12.h,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                ),
                child: const Text('授予权限'),
              ),

            // 打开设置按钮（永久拒绝或强制显示时）
            if (shouldShowOpenSettings) ...[
              SizedBox(height: 12.h),
              if (isPermanentlyDenied)
                // 永久拒绝时，"打开设置"作为主按钮
                ElevatedButton(
                  onPressed: () => PermissionUtils.openSettings(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryBlue,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(
                      horizontal: 32.w,
                      vertical: 12.h,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                  ),
                  child: const Text('打开设置'),
                )
              else
                // 非永久拒绝时，"打开设置"作为次要按钮
                TextButton(
                  onPressed: () => PermissionUtils.openSettings(),
                  child: Text('打开设置', style: TextStyle(color: primaryBlue)),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
