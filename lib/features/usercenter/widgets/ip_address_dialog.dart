import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/services/toast/app_toast.dart';

/// 连接信息弹窗组件
/// 显示局域网IP地址或中继PeerID，支持复制到剪贴板
class IpAddressDialog extends StatelessWidget {
  /// 弹窗标题
  final String title;

  /// 说明文字
  final String description;

  /// 用于显示的地址（可能是IP或PeerID的缩略形式）
  final String displayAddress;

  /// 完整地址，用于复制
  final String fullAddress;

  const IpAddressDialog({
    super.key,
    required this.title,
    required this.description,
    required this.displayAddress,
    required this.fullAddress,
  });

  /// 显示局域网IP地址弹窗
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

    showDialog(
      context: context,
      builder: (context) => IpAddressDialog(
        title: '局域网地址',
        description: '当前通过IPv4地址局域网连接到设备。',
        displayAddress: ipPort,
        fullAddress: ipPort,
      ),
    );
  }

  /// 显示中继连接PeerID弹窗
  ///
  /// [context] BuildContext
  /// [peerId] NAS的PeerID
  static void showRelay(BuildContext context, {required String peerId}) {
    // PeerID 太长，只显示前 12 位
    String shortPeerId = peerId.length > 12
        ? '${peerId.substring(0, 12)}...'
        : peerId;

    showDialog(
      context: context,
      builder: (context) => IpAddressDialog(
        title: '中继连接',
        description: '当前通过P2P中继服务器连接到设备。',
        displayAddress: shortPeerId,
        fullAddress: peerId,
      ),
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
              title,
              style: TextStyle(
                fontSize: 36.sp,
                fontWeight: FontWeight.w600,
                color: appColors?.defaultTextColor ?? const Color(0xFF1F2329),
              ),
            ),
            SizedBox(height: 16.h),
            // 说明文字
            Text(
              description,
              style: TextStyle(
                fontSize: 26.sp,
                color: appColors?.explainTextColor ?? const Color(0xFF6C737E),
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 40.h),
            // 地址显示和复制按钮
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
                  Flexible(
                    child: Text(
                      displayAddress,
                      style: TextStyle(
                        fontSize: 40.sp,
                        fontWeight: FontWeight.w600,
                        color:
                            appColors?.defaultTextColor ??
                            const Color(0xFF1F2329),
                      ),
                      overflow: TextOverflow.ellipsis,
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
