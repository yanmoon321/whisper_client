import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 前台传输服务
/// 用于在 App 进入后台时保持文件传输继续进行
class ForegroundTransferService {
  static final ForegroundTransferService _instance =
      ForegroundTransferService._internal();
  factory ForegroundTransferService() => _instance;
  ForegroundTransferService._internal();

  bool _isRunning = false;
  bool get isRunning => _isRunning;

  // 当前活跃的传输任务数
  int _activeTaskCount = 0;

  // 通知权限请求标记 key
  static const _kNotificationPermissionRequested =
      'notification_permission_requested';

  /// 初始化前台服务配置
  Future<void> init() async {
    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: 'nas_transfer_channel',
        channelName: 'NAS 文件传输',
        channelDescription: '显示文件传输进度',
        channelImportance: NotificationChannelImportance.LOW,
        priority: NotificationPriority.LOW,
      ),
      iosNotificationOptions: const IOSNotificationOptions(
        showNotification: true,
        playSound: false,
      ),
      foregroundTaskOptions: ForegroundTaskOptions(
        eventAction: ForegroundTaskEventAction.repeat(5000), // 每5秒更新一次
        autoRunOnBoot: false,
        autoRunOnMyPackageReplaced: false,
        allowWakeLock: true,
        allowWifiLock: true,
      ),
    );
  }

  /// App 启动时请求通知权限
  /// 与 _requestNotificationPermission 不同，此方法不检查"已请求"标记
  /// 用于在 App 启动时提前请求权限，让用户了解需要此权限
  Future<void> requestNotificationPermissionOnStartup() async {
    // 检查当前权限状态
    final permission =
        await FlutterForegroundTask.checkNotificationPermission();
    if (permission == NotificationPermission.granted) {
      debugPrint('[ForegroundTransferService] 通知权限已授予');
      return;
    }

    // 请求权限
    debugPrint('[ForegroundTransferService] App 启动时请求通知权限...');
    await FlutterForegroundTask.requestNotificationPermission();

    // 标记已请求，避免后续重复弹窗
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kNotificationPermissionRequested, true);

    // 检查结果
    final newPermission =
        await FlutterForegroundTask.checkNotificationPermission();
    debugPrint(
      '[ForegroundTransferService] 通知权限请求结果: ${newPermission == NotificationPermission.granted ? "已授予" : "已拒绝"}',
    );
  }

  /// 请求通知权限（只请求一次，拒绝后不再询问）
  Future<bool> _requestNotificationPermission() async {
    final prefs = await SharedPreferences.getInstance();
    final alreadyRequested =
        prefs.getBool(_kNotificationPermissionRequested) ?? false;

    // 检查当前权限状态
    final permission =
        await FlutterForegroundTask.checkNotificationPermission();
    if (permission == NotificationPermission.granted) {
      return true;
    }

    // 如果已经请求过且被拒绝，不再询问
    if (alreadyRequested) {
      debugPrint('[ForegroundTransferService] 通知权限已被拒绝，不再询问');
      return false;
    }

    // 首次请求
    debugPrint('[ForegroundTransferService] 首次请求通知权限...');
    await FlutterForegroundTask.requestNotificationPermission();
    await prefs.setBool(_kNotificationPermissionRequested, true);

    // 再次检查权限状态
    final newPermission =
        await FlutterForegroundTask.checkNotificationPermission();
    return newPermission == NotificationPermission.granted;
  }

  /// 开始前台服务（当有传输任务时调用）
  Future<bool> startService({
    required String title,
    required String text,
  }) async {
    if (_isRunning) {
      // 已经在运行，只更新通知
      await updateNotification(title: title, text: text);
      return true;
    }

    // 请求通知权限（只请求一次，拒绝后不再询问）
    final hasPermission = await _requestNotificationPermission();
    if (!hasPermission) {
      debugPrint('[ForegroundTransferService] 无通知权限，跳过前台服务');
      return false;
    }

    // 启动前台服务
    final result = await FlutterForegroundTask.startService(
      notificationTitle: title,
      notificationText: text,
      callback: _startCallback,
    );

    // 检查结果是否成功（通过字符串比较兼容不同版本）
    _isRunning = result.toString().toLowerCase().contains('success');
    debugPrint(
      '[ForegroundTransferService] 启动前台服务: $_isRunning, result: $result',
    );
    return _isRunning;
  }

  /// 停止前台服务（当所有传输完成时调用）
  Future<bool> stopService() async {
    if (!_isRunning) return true;

    final result = await FlutterForegroundTask.stopService();
    final stopped = result.toString().toLowerCase().contains('success');
    if (stopped) _isRunning = false;
    debugPrint('[ForegroundTransferService] 停止前台服务: ${!_isRunning}');
    return !_isRunning;
  }

  /// 更新通知内容
  Future<void> updateNotification({
    required String title,
    required String text,
  }) async {
    if (!_isRunning) return;
    await FlutterForegroundTask.updateService(
      notificationTitle: title,
      notificationText: text,
    );
  }

  /// 注册传输任务开始
  Future<void> onTransferStarted() async {
    _activeTaskCount++;
    if (_activeTaskCount == 1) {
      // 第一个任务，启动前台服务
      await startService(title: 'NAS 文件传输', text: '正在传输文件...');
    }
  }

  /// 注册传输任务完成/失败
  Future<void> onTransferFinished() async {
    _activeTaskCount = (_activeTaskCount - 1).clamp(0, 999);
    if (_activeTaskCount == 0) {
      // 所有任务完成，停止前台服务
      await stopService();
    }
  }

  /// 更新传输进度
  Future<void> updateProgress({
    required int completedTasks,
    required int totalTasks,
    required String currentFileName,
    required double progress,
  }) async {
    if (!_isRunning) return;

    final progressPercent = (progress * 100).toStringAsFixed(0);
    await updateNotification(
      title: '正在传输 ($completedTasks/$totalTasks)',
      text: '$currentFileName - $progressPercent%',
    );
  }
}

/// 前台任务回调（在独立 Isolate 中运行）
@pragma('vm:entry-point')
void _startCallback() {
  FlutterForegroundTask.setTaskHandler(_TransferTaskHandler());
}

/// 前台任务处理器
class _TransferTaskHandler extends TaskHandler {
  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {
    debugPrint('[TransferTaskHandler] 前台任务启动');
  }

  @override
  void onRepeatEvent(DateTime timestamp) {
    // 定期事件，可用于心跳检测或状态同步
    // 当前实现中，主要逻辑在主 Isolate 中处理
  }

  @override
  Future<void> onDestroy(DateTime timestamp, bool isTimeout) async {
    debugPrint('[TransferTaskHandler] 前台任务销毁, isTimeout: $isTimeout');
  }

  @override
  void onNotificationButtonPressed(String id) {
    // 处理通知按钮点击
    debugPrint('[TransferTaskHandler] 通知按钮点击: $id');
  }

  @override
  void onNotificationPressed() {
    // 处理通知点击，打开 App
    FlutterForegroundTask.launchApp();
  }
}
