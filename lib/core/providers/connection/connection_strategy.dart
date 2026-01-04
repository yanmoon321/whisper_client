// 连接策略接口
//
// 定义连接策略的抽象接口，支持 LAN 和 Relay 两种连接方式
// 包含 ConnectionFailureReason 枚举用于精确标识连接失败原因

import 'dart:async';
import 'network_context.dart';

/// 连接失败原因枚举
/// 用于精确标识连接失败的具体原因，驱动 Toast 提示和重试策略
enum ConnectionFailureReason {
  /// 无网络连接（NetworkContext.isNone）
  /// 设备当前没有任何网络连接（WiFi 和移动网络都不可用）
  noNetwork,

  /// LAN 不可达（缓存 IP 不通、mDNS 超时）
  /// 局域网连接尝试失败，可能是 NAS 不在同一网络或 IP 已变更
  lanUnreachable,

  /// 中继连接失败（Go 层 dial/reserve 失败）
  /// 无法连接到 libp2p 中继服务器
  relayConnectFailed,

  /// 中继验证失败（Proxy 可连但 HTTP 校验失败）
  /// 中继连接已建立，但 HTTP 验证请求失败
  relayVerifyFailed,

  /// 代理未运行（127.0.0.1 连接拒绝）
  /// 本地代理服务未启动或启动失败
  proxyNotRunning,

  /// NAS 设备离线（中继可达但 NAS peer 不可达）
  /// 中继服务器可用，但目标 NAS 设备不在线
  nasOffline,

  /// 未知错误
  /// 无法归类的其他错误
  unknown,
}

/// 连接策略接口
/// 定义连接、验证、断开的标准接口
abstract class ConnectionStrategy {
  /// 策略名称（用于日志）
  String get name;

  /// 优先级（数字越小越优先）
  int get priority;

  /// 判断当前网络环境是否可以使用此策略
  bool canUse(NetworkContext context);

  /// 尝试连接
  /// 返回 StrategyResult，成功时包含 baseUrl 和 hostHeader
  /// [forceReconnect] 是否强制重新连接（网络切换时使用）
  Future<StrategyResult> tryConnect({bool forceReconnect = false});

  /// 验证连接是否仍然有效
  Future<bool> verify();

  /// 断开连接（清理资源）
  Future<void> disconnect();
}

/// 策略执行结果
class StrategyResult {
  final bool success;
  final String? baseUrl;
  final String? hostHeader;
  final String? error;

  /// 失败原因（失败时必填）
  final ConnectionFailureReason? reason;

  /// 失败详情（可选，用于区分同一 reason 下的不同场景）
  final String? detail;

  const StrategyResult({
    required this.success,
    this.baseUrl,
    this.hostHeader,
    this.error,
    this.reason,
    this.detail,
  });

  factory StrategyResult.success({
    required String baseUrl,
    required String hostHeader,
  }) {
    return StrategyResult(
      success: true,
      baseUrl: baseUrl,
      hostHeader: hostHeader,
    );
  }

  factory StrategyResult.failure({
    String? error,
    ConnectionFailureReason reason = ConnectionFailureReason.unknown,
    String? detail,
  }) {
    return StrategyResult(
      success: false,
      error: error,
      reason: reason,
      detail: detail,
    );
  }
}
