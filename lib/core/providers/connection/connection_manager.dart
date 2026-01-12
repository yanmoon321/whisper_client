// 连接管理器
//
// 协调 LAN 和 Relay 策略，按优先级尝试连接

import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../services/nas/nas_api.dart';
import '../../services/nas/nas_bridge.dart';
import 'connection_strategy.dart';
import 'lan_strategy.dart';
import 'relay_strategy.dart';
import 'network_context.dart';

/// 连接状态枚举
enum ConnectionManagerStatus {
  disconnected,
  connecting,
  connectedLan,
  connectedRelay,
}

/// 连接结果
class ConnectionManagerResult {
  final bool success;
  final String? error;
  final ConnectionManagerStatus status;
  final String? baseUrl;
  final String? hostHeader;

  /// 失败原因（失败时必填）
  final ConnectionFailureReason? failureReason;

  /// 失败详情（可选，用于区分同一 reason 下的不同场景）
  final String? failureDetail;

  const ConnectionManagerResult({
    required this.success,
    this.error,
    required this.status,
    this.baseUrl,
    this.hostHeader,
    this.failureReason,
    this.failureDetail,
  });

  factory ConnectionManagerResult.success(
    ConnectionManagerStatus status, {
    String? baseUrl,
    String? hostHeader,
  }) {
    return ConnectionManagerResult(
      success: true,
      status: status,
      baseUrl: baseUrl,
      hostHeader: hostHeader,
    );
  }

  factory ConnectionManagerResult.failure({
    required String error,
    required ConnectionFailureReason reason,
    String? detail,
  }) {
    return ConnectionManagerResult(
      success: false,
      error: error,
      status: ConnectionManagerStatus.disconnected,
      failureReason: reason,
      failureDetail: detail,
    );
  }
}

/// 连接管理器
/// 协调多个连接策略，按优先级尝试连接
class ConnectionManager {
  final LanStrategy lanStrategy;
  final RelayStrategy relayStrategy;

  /// 当前使用的策略
  ConnectionStrategy? _currentStrategy;

  /// 当前连接状态
  ConnectionManagerStatus _status = ConnectionManagerStatus.disconnected;

  /// 当前 BaseUrl
  String? _currentBaseUrl;

  /// 当前 Host Header
  String? _currentHostHeader;

  ConnectionManager({LanStrategy? lanStrategy, RelayStrategy? relayStrategy})
    : lanStrategy = lanStrategy ?? LanStrategy(),
      relayStrategy = relayStrategy ?? RelayStrategy();

  /// 设置 API 客户端（用于 LAN 和 Relay 验证）
  set api(Api? value) {
    lanStrategy.api = value;
    relayStrategy.api = value;
  }

  /// 设置 NAS PeerID
  Future<void> setNasPeerId(String peerId) async {
    await relayStrategy.setNasPeerId(peerId);
  }

  /// 获取 NAS PeerID
  String? get nasPeerId => relayStrategy.nasPeerId;

  /// 设置 PeerID（不保存到存储）
  set nasPeerId(String? value) => relayStrategy.nasPeerId = value;

  /// 获取所有策略（按优先级排序）
  List<ConnectionStrategy> get _strategies =>
      [lanStrategy, relayStrategy]
        ..sort((a, b) => a.priority.compareTo(b.priority));

  /// 当前连接状态
  ConnectionManagerStatus get status => _status;

  /// 当前 BaseUrl
  String? get currentBaseUrl => _currentBaseUrl;

  /// 当前 Host Header
  String? get currentHostHeader => _currentHostHeader;

  /// 当前使用的策略名称
  String? get currentStrategyName => _currentStrategy?.name;

  /// 尝试连接（按优先级尝试各策略）
  Future<ConnectionManagerResult> connect({
    required NetworkContext context,
    bool forceReconnect = false,
  }) async {
    final swTotal = Stopwatch()..start();
    debugPrint('[ConnectionManager] 开始连接，网络: $context, 强制: $forceReconnect');

    // 入口处检查网络状态，无网络时直接返回 noNetwork
    if (context.isNone) {
      debugPrint('[ConnectionManager] 无网络连接，直接返回 noNetwork');
      _status = ConnectionManagerStatus.disconnected;
      return ConnectionManagerResult.failure(
        error: '当前无网络连接',
        reason: ConnectionFailureReason.noNetwork,
        detail: 'network_none',
      );
    }

    // 如果已连接且不强制重连，验证当前连接
    if (!forceReconnect && _currentStrategy != null) {
      if (_currentStrategy!.canUse(context)) {
        final swVerify = Stopwatch()..start();
        final stillValid = await _currentStrategy!.verify();
        swVerify.stop();
        if (stillValid) {
          debugPrint('[ConnectionManager] 当前连接仍有效: ${_currentStrategy!.name}');
          debugPrint(
            '[ConnectionManager] connect 完成（复用连接）: ${swTotal.elapsedMilliseconds}ms, verify=${swVerify.elapsedMilliseconds}ms',
          );
          return ConnectionManagerResult.success(_status);
        }
        debugPrint('[ConnectionManager] 当前连接已失效，重新连接');
      } else {
        debugPrint('[ConnectionManager] 当前策略不适用当前网络，需要切换');
      }
    }

    // 判断是否需要停止 Proxy
    // 只有从 Relay 切换到 LAN 时才需要停止 Proxy
    // 从 LAN 切换到 Relay 时不需要停止（Proxy 本来就没运行或需要启动）
    final wasRelay = _currentStrategy is RelayStrategy;
    final willTryLan = context.isWifi; // WiFi 环境下会先尝试 LAN

    if (wasRelay && willTryLan) {
      await _stopProxySafe();
    }

    // 断开旧连接（但不停止 Proxy，因为上面已经处理了）
    await _disconnectCurrentWithoutProxy();

    _status = ConnectionManagerStatus.connecting;

    // 记录最后一次失败的原因（用于汇总）
    ConnectionFailureReason? lastFailureReason;
    String? lastFailureDetail;
    String? lastFailureError;

    // 按优先级尝试各策略
    for (final strategy in _strategies) {
      if (!strategy.canUse(context)) {
        debugPrint('[ConnectionManager] 跳过策略 ${strategy.name}（不适用当前网络）');
        continue;
      }

      debugPrint('[ConnectionManager] 尝试策略: ${strategy.name}');
      // 传递 forceReconnect 参数给策略
      final swAttempt = Stopwatch()..start();
      final result = await strategy.tryConnect(forceReconnect: forceReconnect);
      swAttempt.stop();

      if (result.success) {
        _currentStrategy = strategy;
        _currentBaseUrl = result.baseUrl;
        _currentHostHeader = result.hostHeader;
        _status = _getStatusForStrategy(strategy);

        debugPrint(
          '[ConnectionManager] 连接成功: ${strategy.name}, cost=${swAttempt.elapsedMilliseconds}ms, total=${swTotal.elapsedMilliseconds}ms',
        );
        return ConnectionManagerResult.success(
          _status,
          baseUrl: result.baseUrl,
          hostHeader: result.hostHeader,
        );
      }

      // 记录失败原因（保留最后一次失败的原因）
      lastFailureReason = result.reason ?? ConnectionFailureReason.unknown;
      lastFailureDetail = result.detail;
      lastFailureError = result.error;

      debugPrint(
        '[ConnectionManager] 策略 ${strategy.name} 失败: ${result.error}, reason=${result.reason}, detail=${result.detail}, cost=${swAttempt.elapsedMilliseconds}ms',
      );
    }

    // 所有策略都失败，返回最后一次失败的原因
    _status = ConnectionManagerStatus.disconnected;
    debugPrint(
      '[ConnectionManager] 所有策略都失败, lastReason=$lastFailureReason, total=${swTotal.elapsedMilliseconds}ms',
    );
    return ConnectionManagerResult.failure(
      error: lastFailureError ?? '无法连接到 NAS 设备',
      reason: lastFailureReason ?? ConnectionFailureReason.unknown,
      detail: lastFailureDetail,
    );
  }

  /// 尝试显式连接到指定地址（用于登录/注册）
  Future<ConnectionManagerResult> connectExplicit({
    required String ip,
    required int port,
  }) async {
    debugPrint('[ConnectionManager] 显式连接: $ip:$port');

    await _disconnectCurrent();
    _status = ConnectionManagerStatus.connecting;

    final result = await lanStrategy.tryConnectTo(ip, port);
    if (result.success) {
      _currentStrategy = lanStrategy;
      _currentBaseUrl = result.baseUrl;
      _currentHostHeader = result.hostHeader;
      _status = ConnectionManagerStatus.connectedLan;

      debugPrint('[ConnectionManager] 显式连接成功');
      return ConnectionManagerResult.success(
        _status,
        baseUrl: result.baseUrl,
        hostHeader: result.hostHeader,
      );
    }

    _status = ConnectionManagerStatus.disconnected;
    return ConnectionManagerResult.failure(
      error: '无法连接到指定地址',
      reason: ConnectionFailureReason.lanUnreachable,
      detail: 'explicit_connect_failed',
    );
  }

  /// 尝试升级到更优的连接（如从 Relay 升级到 LAN）
  Future<ConnectionManagerResult?> tryUpgrade(NetworkContext context) async {
    // 只有当前是 Relay 且网络是 WiFi 时才尝试升级
    if (_status != ConnectionManagerStatus.connectedRelay || context.isMobile) {
      return null;
    }

    debugPrint('[ConnectionManager] 尝试升级到 LAN...');

    // 尝试 LAN 连接
    final result = await lanStrategy.tryConnect();
    if (result.success) {
      // 断开 Relay
      await relayStrategy.disconnect();

      _currentStrategy = lanStrategy;
      _currentBaseUrl = result.baseUrl;
      _currentHostHeader = result.hostHeader;
      _status = ConnectionManagerStatus.connectedLan;

      debugPrint('[ConnectionManager] 升级到 LAN 成功');
      return ConnectionManagerResult.success(
        _status,
        baseUrl: result.baseUrl,
        hostHeader: result.hostHeader,
      );
    }

    debugPrint('[ConnectionManager] 升级失败，保持 Relay 连接');
    return null;
  }

  /// 断开当前连接
  Future<void> disconnect() async {
    await _disconnectCurrent();
    _status = ConnectionManagerStatus.disconnected;
    debugPrint('[ConnectionManager] 已断开所有连接');
  }

  Future<bool> verifyCurrent() async {
    if (_currentStrategy == null) return false;
    return await _currentStrategy!.verify();
  }

  /// 验证当前连接是否有效
  Future<bool> verify() async {
    return verifyCurrent();
  }

  /// 设置 LAN 连接信息（供外部调用）
  void setLanConnection(String baseUrl, String hostHeader) {
    _currentStrategy = lanStrategy;
    _currentBaseUrl = baseUrl;
    _currentHostHeader = hostHeader;
    _status = ConnectionManagerStatus.connectedLan;
    lanStrategy.currentBaseUrl = baseUrl;
  }

  /// 断开当前策略
  Future<void> _disconnectCurrent() async {
    if (_currentStrategy != null) {
      await _currentStrategy!.disconnect();
      _currentStrategy = null;
      _currentBaseUrl = null;
      _currentHostHeader = null;
    }
  }

  /// 断开当前策略（不停止 Proxy）
  /// 用于从 LAN 切换到 Relay 时，避免不必要的 Proxy 停止/启动
  Future<void> _disconnectCurrentWithoutProxy() async {
    if (_currentStrategy != null) {
      // 如果是 LAN 策略，直接清理状态（LAN 不使用 Proxy）
      if (_currentStrategy is LanStrategy) {
        (_currentStrategy as LanStrategy).currentBaseUrl = null;
        debugPrint('[ConnectionManager] LAN 策略已清理');
      }
      // 如果是 Relay 策略，不调用 disconnect（避免停止 Proxy）
      // Relay 的 disconnect 会停止 Proxy，但我们可能马上又要启动
      _currentStrategy = null;
      _currentBaseUrl = null;
      _currentHostHeader = null;
    }
  }

  /// 安全停止 Proxy（忽略异常）
  Future<void> _stopProxySafe() async {
    try {
      await NasBridge.stopProxy();
      debugPrint('[ConnectionManager] 已停止旧的 Proxy');
    } catch (_) {}
  }

  /// 根据策略获取连接状态
  ConnectionManagerStatus _getStatusForStrategy(ConnectionStrategy strategy) {
    if (strategy is LanStrategy) {
      return ConnectionManagerStatus.connectedLan;
    } else if (strategy is RelayStrategy) {
      return ConnectionManagerStatus.connectedRelay;
    }
    return ConnectionManagerStatus.disconnected;
  }
}
