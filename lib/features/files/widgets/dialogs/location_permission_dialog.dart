import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

/// 定位权限请求对话框
/// 在 WiFi 环境下且没有缓存 IP 时显示，用于请求定位权限以发现局域网 NAS 设备
class LocationPermissionDialog extends StatelessWidget {
  const LocationPermissionDialog({super.key});

  /// 显示对话框并返回用户是否授权
  static Future<bool> show(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const LocationPermissionDialog(),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.wifi, color: Colors.blue),
          SizedBox(width: 8),
          Text('发现局域网设备'),
        ],
      ),
      content: const Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '检测到您正在使用 WiFi 网络',
            style: TextStyle(fontWeight: FontWeight.w500),
          ),
          SizedBox(height: 12),
          Text(
            '授予定位权限可以自动发现局域网内的 NAS 设备，获得更快的连接速度。',
            style: TextStyle(color: Colors.grey),
          ),
          SizedBox(height: 8),
          Text(
            '如果跳过，将使用中继服务器连接（速度较慢）。',
            style: TextStyle(color: Colors.grey, fontSize: 12),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('跳过'),
        ),
        ElevatedButton(
          onPressed: () => _requestPermission(context),
          child: const Text('授权'),
        ),
      ],
    );
  }

  Future<void> _requestPermission(BuildContext context) async {
    final status = await Permission.location.request();
    if (context.mounted) {
      Navigator.of(context).pop(status.isGranted);
    }
  }
}
