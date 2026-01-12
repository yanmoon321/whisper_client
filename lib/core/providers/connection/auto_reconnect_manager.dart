// 自动重连管理器
//
// 封装自动重连逻辑，支持指数退避策略
// 支持基于失败原因的智能重连策略（满足需求 8.1, 8.2, 8.3）

import 'dart:async';
import 'package:flutter/foundation.dart';
import 'connection_strategy.dart';

/// 自动重连管理器
/// 封装自动重连的定时器和指数退避逻辑
/// 支持基于 ConnectionFailureReason 的智能重连策略
class AutoReconnectManager {
  /// 自动重连定时器
  Timer? _timer;

  /// 当前重连延迟（秒）
  int _delaySec;

  /// 最小重连延迟（秒）
  final int minDelaySec;

  /// 最大重连延迟（秒）
  final int maxDelaySec;

  /// 最大重试次数（可选），为 null 表示不限制
  final int? maxAttempts;

  /// 已经尝试的次数
  int _attemptCount = 0;

  /// 调试标签
  final String debugLabel;

  /// 当前暂停原因（用于网络恢复时判断是否恢复重连）
  /// 满足需求 8.1, 8.2
  ConnectionFailureReason? _pausedForReason;

  AutoReconnectManager({
    this.minDelaySec = 3,
    this.maxDelaySec = 60,
    this.debugLabel = 'AutoReconnect',
    this.maxAttempts,
  }) : _delaySec = minDelaySec;

  /// 当前延迟秒数
  int get currentDelay => _delaySec;

  /// 是否正在运行
  bool get isRunning => _timer?.isActive == true;

  /// 是否因为特定原因暂停
  bool get isPaused => _pausedForReason != null;

  /// 获取暂停原因
  ConnectionFailureReason? get pausedForReason => _pausedForReason;

  /// 判断是否应该为指定的失败原因暂停重连
  /// 满足需求 8.1
  ///
  /// | failureReason       | 行为                    |
  /// |---------------------|------------------------|
  /// | noNetwork           | 暂停重连，等待网络恢复    |
  /// | lanUnreachable      | 不暂停（静默降级到 Relay）|
  /// | relayConnectFailed  | 不暂停（使用退避策略重试）|
  /// | relayVerifyFailed   | 不暂停（使用退避策略重试）|
  /// | proxyNotRunning     | 不暂停（使用退避策略重试）|
  /// | nasOffline          | 不暂停（使用退避策略重试）|
  /// | unknown             | 不暂停（使用退避策略重试）|
  bool shouldPauseForReason(ConnectionFailureReason? reason) {
    if (reason == null) return false;

    switch (reason) {
      case ConnectionFailureReason.noNetwork:
        // 无网络时暂停重连，等待网络恢复
        return true;
      case ConnectionFailureReason.lanUnreachable:
      case ConnectionFailureReason.relayConnectFailed:
      case ConnectionFailureReason.relayVerifyFailed:
      case ConnectionFailureReason.proxyNotRunning:
      case ConnectionFailureReason.nasOffline:
      case ConnectionFailureReason.unknown:
        // 其他原因使用退避策略重试
        return false;
    }
  }

  /// 启动自动重连
  /// [onReconnect] 重连回调，返回 (success, failureReason)
  /// [shouldSkip] 可选的跳过检查回调，返回 true 时跳过本次重连
  /// [failureReason] 可选的失败原因，用于决定重试策略（满足需求 8.1, 8.3）
  void start({
    required Future<(bool, ConnectionFailureReason?)> Function() onReconnect,
    bool Function()? shouldSkip,
    ConnectionFailureReason? failureReason,
  }) {
    // 检查是否应该为此失败原因暂停重连（满足需求 8.1）
    if (shouldPauseForReason(failureReason)) {
      pause(failureReason!);
      return;
    }

    // 清除暂停状态（如果之前是暂停的）
    _pausedForReason = null;

    // 取消之前的定时器
    stop();

    debugPrint('[$debugLabel] 启动自动重连，延迟 $_delaySec 秒');

    _timer = Timer(Duration(seconds: _delaySec), () async {
      if (maxAttempts != null && _attemptCount >= maxAttempts!) {
        debugPrint('[$debugLabel] 已达到最大重连次数，停止自动重连');
        return;
      }

      _attemptCount++;
      // 检查是否应该跳过
      if (shouldSkip?.call() == true) {
        debugPrint('[$debugLabel] 跳过本次重连');
        return;
      }

      debugPrint('[$debugLabel] 触发重连...');
      final (success, newFailureReason) = await onReconnect();

      if (success) {
        debugPrint('[$debugLabel] 重连成功');
        reset();
      } else {
        // 检查新的失败原因是否需要暂停重连（满足需求 8.1）
        if (shouldPauseForReason(newFailureReason)) {
          pause(newFailureReason!);
          return;
        }

        // 连接失败，增加延迟（指数退避）
        _increaseDelay();
        debugPrint('[$debugLabel] 重连失败，下次延迟 $_delaySec 秒');
        // 继续调度下一次重连，传入新的失败原因
        start(
          onReconnect: onReconnect,
          shouldSkip: shouldSkip,
          failureReason: newFailureReason,
        );
      }
    });
  }

  /// 暂停自动重连
  /// 用于 noNetwork 等需要等待外部条件恢复的场景
  /// 满足需求 8.1
  void pause(ConnectionFailureReason reason) {
    stop();
    _pausedForReason = reason;
    debugPrint('[$debugLabel] 暂停自动重连，原因: $reason');
  }

  /// 如果因为指定原因暂停，则恢复自动重连
  /// 用于网络恢复时恢复重连
  /// 满足需求 8.2
  ///
  /// [reason] 要检查的暂停原因
  /// [onReconnect] 重连回调，返回 (success, failureReason)
  /// [shouldSkip] 跳过检查回调
  /// 返回 true 表示已恢复重连，false 表示未暂停或暂停原因不匹配
  bool resumeIfPausedFor(
    ConnectionFailureReason reason, {
    required Future<(bool, ConnectionFailureReason?)> Function() onReconnect,
    bool Function()? shouldSkip,
  }) {
    if (_pausedForReason != reason) {
      return false;
    }

    debugPrint('[$debugLabel] 恢复自动重连，之前暂停原因: $reason');
    _pausedForReason = null;

    // 重置延迟并启动重连
    _delaySec = minDelaySec;
    start(onReconnect: onReconnect, shouldSkip: shouldSkip);
    return true;
  }

  /// 停止自动重连
  void stop() {
    _timer?.cancel();
    _timer = null;
    debugPrint('[$debugLabel] 停止自动重连');
  }

  /// 重置延迟并停止定时器
  void reset() {
    _delaySec = minDelaySec;
    _pausedForReason = null;
    _attemptCount = 0;
    stop();
  }

  /// 增加延迟（指数退避）
  void _increaseDelay() {
    _delaySec = (_delaySec * 2).clamp(minDelaySec, maxDelaySec);
  }

  /// 释放资源
  void dispose() {
    stop();
  }
}
