import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/services/toast/app_toast.dart';

/// IP地址弹窗组件
/// 显示局域网连接地址，支持复制到剪贴板
class IpAddressDialog extends StatelessWidget {
  /// 用于显示的IP地址（不含端口）
  final String ipAddress;

  /// 完整地址（IP:Port），用于复制
  final String fullAddress;

  const IpAddressDialog({
    super.key,
    required this.ipAddress,
    required this.fullAddress,
  });

  /// 显示IP地址弹窗
  ///
  /// [context] BuildContext
  /// [baseUrl] 完整的URL地址，例如 http://192.168.0.113:8080
  static void show(BuildContext context, {required String baseUrl}) {
    // 从 baseUrl 提取 IP:Port (例如 http://192.168.0.113:8080 -> 192.168.0.113:8080)
    String ipPort = baseUrl;
    try {
      final uri = Uri.parse(baseUrl);
      ipPort = '${uri.host}:${uri.port}';
    } catch (_) {}

    // 只显示IP部分用于展示
    String ipOnly = ipPort.split(':').first;

    showDialog(
      context: context,
      builder: (context) =>
          IpAddressDialog(ipAddress: ipOnly, fullAddress: ipPort),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24.r)),
      child: Padding(
        padding: EdgeInsets.all(40.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 关闭按钮
            Align(
              alignment: Alignment.topRight,
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: 48.w,
                  height: 48.w,
                  decoration: BoxDecoration(
                    color:
                        appColors?.inputBackground ?? const Color(0xFFF5F5F5),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.close,
                    size: 28.w,
                    color:
                        appColors?.explainTextColor ?? const Color(0xFF6C737E),
                  ),
                ),
              ),
            ),
            SizedBox(height: 16.h),
            // 标题
            Text(
              '局域网地址',
              style: TextStyle(
                fontSize: 36.sp,
                fontWeight: FontWeight.w600,
                color: appColors?.defaultTextColor ?? const Color(0xFF1F2329),
              ),
            ),
            SizedBox(height: 16.h),
            // 说明文字
            Text(
              '当前通过IPv4地址局域网连接到设备。',
              style: TextStyle(
                fontSize: 26.sp,
                color: appColors?.explainTextColor ?? const Color(0xFF6C737E),
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 40.h),
            // IP地址显示和复制按钮
            Container(
              padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 24.h),
              decoration: BoxDecoration(
                color: appColors?.scaffoldBackground ?? const Color(0xFFF5F7FA),
                borderRadius: BorderRadius.circular(16.r),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    ipAddress,
                    style: TextStyle(
                      fontSize: 40.sp,
                      fontWeight: FontWeight.w600,
                      color:
                          appColors?.defaultTextColor ??
                          const Color(0xFF1F2329),
                    ),
                  ),
                  SizedBox(width: 20.w),
                  GestureDetector(
                    onTap: () => _copyToClipboard(context),
                    child: Icon(
                      Icons.copy,
                      size: 40.w,
                      color:
                          appColors?.explainTextColor ??
                          const Color(0xFF6C737E),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 20.h),
          ],
        ),
      ),
    );
  }

  /// 复制完整地址到剪贴板并显示提示
  void _copyToClipboard(BuildContext context) {
    Clipboard.setData(ClipboardData(text: fullAddress));
    AppToast.success('已复制: $fullAddress', context: context);
  }
}
