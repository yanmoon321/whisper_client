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
  final String? primaryPath;
  final int availablePathMask;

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
    this.primaryPath,
    this.availablePathMask = 0,
    this.failureReason,
    this.failureDetail,
  });

  factory ConnectionManagerResult.success(
    ConnectionManagerStatus status, {
    String? baseUrl,
    String? hostHeader,
    String? primaryPath,
    int availablePathMask = 0,
  }) {
    return ConnectionManagerResult(
      success: true,
      status: status,
      baseUrl: baseUrl,
      hostHeader: hostHeader,
      primaryPath: primaryPath,
      availablePathMask: availablePathMask,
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
  static const int _pathDirectLan = 1;
  static const int _pathRelay = 4;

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

  String? _primaryPath;
  int _availablePathMask = 0;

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

  String? get primaryPath => _primaryPath;

  int get availablePathMask => _availablePathMask;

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
      // 关键策略修正：
      // 如果当前是 Relay 策略（即使是打洞直连），但网络环境变成了支持 LAN（WiFi），
      // 我们不能直接通过 verify() 复用旧连接，而应该强制进入下方的策略循环，
      // 从而让 LanStrategy 有机会优先执行。
      // 这样能保证用户回家后，一定会从 Libp2p 切换到纯 TCP LAN。
      bool shouldSkipVerifyAndForceSwitch = false;
      if (_currentStrategy is RelayStrategy && context.isWifi) {
        debugPrint(
          '[ConnectionManager] 当前是 Relay/打洞连接，但检测到 WiFi，跳过复用，强制尝试 LAN',
        );
        shouldSkipVerifyAndForceSwitch = true;
      }

      if (!shouldSkipVerifyAndForceSwitch &&
          _currentStrategy!.canUse(context)) {
        final swVerify = Stopwatch()..start();
        final stillValid = await _currentStrategy!.verify();
        swVerify.stop();
        if (stillValid) {
          debugPrint('[ConnectionManager] 当前连接仍有效: ${_currentStrategy!.name}');
          debugPrint(
            '[ConnectionManager] connect 完成（复用连接）: ${swTotal.elapsedMilliseconds}ms, verify=${swVerify.elapsedMilliseconds}ms',
          );

          await _printConnectionReport(_currentStrategy!); // 打印报告

          return ConnectionManagerResult.success(
            _status,
            baseUrl: _currentBaseUrl,
            hostHeader: _currentHostHeader,
            primaryPath: _primaryPath,
            availablePathMask: _availablePathMask,
          );
        }
        debugPrint('[ConnectionManager] 当前连接已失效，重新连接');
      } else {
        debugPrint('[ConnectionManager] 当前策略不适用当前网络，需要切换');
        // 当前策略不适用当前网络（如 WiFi→移动，LAN 不可用）
        // 但不要立即断开，先尝试建立新连接（make-before-break）
      }
    }

    // 处理网络类型切换场景（WiFi ↔ 移动网络）
    // 关键：先建立新连接，再断开旧连接（make-before-break）
    final wasLanPrimary =
        _currentStrategy is LanStrategy &&
        _status == ConnectionManagerStatus.connectedLan;

    final wasRelayPrimary =
        _currentStrategy is RelayStrategy &&
        _status == ConnectionManagerStatus.connectedRelay &&
        relayStrategy.isConnected;

    // 场景 1: WiFi → 移动网络（LAN → Relay 切换主路径）
    // 关键：Relay 是常驻的备用路径，只需要切换主路径，不需要重新连接
    if (context.isMobile && wasLanPrimary) {
      debugPrint('[ConnectionManager] 移动网络环境，从 LAN 切换到 Relay（主路径）');

      // 检查 Relay 是否已连接（应该是常驻的备用路径）
      // 修复：如果强制重连（网络变化），不能复用旧连接
      if (relayStrategy.isConnected && !forceReconnect) {
        // Relay 已连接，直接切换主路径
        await lanStrategy.disconnect();
        _currentStrategy = relayStrategy;
        // Relay 使用本地代理，BaseUrl 固定
        _currentBaseUrl = 'http://127.0.0.1:12231/';
        _currentHostHeader = null; // Relay 模式下 Host Header 由 Go 层管理
        _status = ConnectionManagerStatus.connectedRelay;
        _primaryPath = 'relay';
        _availablePathMask = _pathRelay;
        debugPrint(
          '[ConnectionManager] 切换到 Relay 主路径成功（复用常驻连接）, total=${swTotal.elapsedMilliseconds}ms',
        );

        await _printConnectionReport(relayStrategy); // 打印报告

        return ConnectionManagerResult.success(
          _status,
          baseUrl: _currentBaseUrl,
          hostHeader: _currentHostHeader,
          primaryPath: _primaryPath,
          availablePathMask: _availablePathMask,
        );
      } else {
        // Relay 未连接（异常情况），尝试建立连接
        debugPrint('[ConnectionManager] Relay 未连接（异常），尝试建立连接');
        final swSwitch = Stopwatch()..start();
        final relayResult = await relayStrategy.tryConnect(
          forceReconnect: forceReconnect,
        );
        swSwitch.stop();

        if (relayResult.success) {
          await lanStrategy.disconnect();
          _currentStrategy = relayStrategy;
          _currentBaseUrl = relayResult.baseUrl;
          _currentHostHeader = relayResult.hostHeader;
          _status = ConnectionManagerStatus.connectedRelay;
          _primaryPath = 'relay';
          _availablePathMask = _pathRelay;
          debugPrint(
            '[ConnectionManager] Relay 连接成功, cost=${swSwitch.elapsedMilliseconds}ms, total=${swTotal.elapsedMilliseconds}ms',
          );

          await _printConnectionReport(relayStrategy); // 打印报告

          return ConnectionManagerResult.success(
            _status,
            baseUrl: relayResult.baseUrl,
            hostHeader: relayResult.hostHeader,
            primaryPath: _primaryPath,
            availablePathMask: _availablePathMask,
          );
        } else {
          // Relay 连接失败，返回失败
          debugPrint(
            '[ConnectionManager] Relay 连接失败, total=${swTotal.elapsedMilliseconds}ms',
          );
          return ConnectionManagerResult.failure(
            error: 'Relay 连接失败',
            reason:
                relayResult.reason ??
                ConnectionFailureReason.relayConnectFailed,
            detail: relayResult.detail,
          );
        }
      }
    }

    // 场景 2: 移动网络 → WiFi（Relay → LAN 升级）
    if (context.isWifi && wasRelayPrimary) {
      debugPrint('[ConnectionManager] WiFi 环境，尝试在不中断 Relay 的情况下升级到 LAN');
      final swUpgrade = Stopwatch()..start();
      final lanResult = await lanStrategy.tryConnect(
        forceReconnect: forceReconnect,
      );
      swUpgrade.stop();
      if (lanResult.success) {
        _currentStrategy = lanStrategy;
        _currentBaseUrl = lanResult.baseUrl;
        _currentHostHeader = lanResult.hostHeader;
        _status = ConnectionManagerStatus.connectedLan;
        _primaryPath = 'direct_lan';
        _availablePathMask = _pathDirectLan | _pathRelay;
        debugPrint(
          '[ConnectionManager] LAN 升级成功（保留 Relay 作为备用）, cost=${swUpgrade.elapsedMilliseconds}ms, total=${swTotal.elapsedMilliseconds}ms',
        );

        // 关键修复：LAN 升级成功后，必须在后台确保 Relay 连接作为备用
        // 网络切换（Mobile -> WiFi）会导致原有的 Relay 连接断开
        Future(() async {
          final ok = await relayStrategy.ensureConnectedAsBackup(
            forceReconnect: true,
          );
          if (ok) {
            _availablePathMask = _pathDirectLan | _pathRelay;
            debugPrint('[ConnectionManager] Relay 备用路径已就绪（升级场景）');
          }
        });

        await _printConnectionReport(lanStrategy); // 打印报告

        return ConnectionManagerResult.success(
          _status,
          baseUrl: lanResult.baseUrl,
          hostHeader: lanResult.hostHeader,
          primaryPath: _primaryPath,
          availablePathMask: _availablePathMask,
        );
      }

      // LAN 升级失败，验证 Relay 是否仍然有效
      final relayStillValid = await relayStrategy.verify();
      if (relayStillValid) {
        _currentStrategy = relayStrategy;
        _status = ConnectionManagerStatus.connectedRelay;
        _primaryPath = 'relay';
        _availablePathMask = _pathRelay;
        debugPrint(
          '[ConnectionManager] LAN 升级失败，继续保持 Relay, total=${swTotal.elapsedMilliseconds}ms',
        );

        await _printConnectionReport(relayStrategy); // 打印报告

        return ConnectionManagerResult.success(
          _status,
          baseUrl: _currentBaseUrl,
          hostHeader: _currentHostHeader,
          primaryPath: _primaryPath,
          availablePathMask: _availablePathMask,
        );
      }

      // Relay 验证失败，但不要立即断开，保持连接并返回成功
      // 让心跳检测或后续的连接检查来处理真正的断开
      debugPrint(
        '[ConnectionManager] LAN 升级失败且 Relay 验证失败，但保持 Relay 连接不中断, total=${swTotal.elapsedMilliseconds}ms',
      );

      await _printConnectionReport(_currentStrategy!); // 打印报告

      return ConnectionManagerResult.success(
        _status,
        baseUrl: _currentBaseUrl,
        hostHeader: _currentHostHeader,
        primaryPath: _primaryPath,
        availablePathMask: _availablePathMask,
      );
    }

    if (_currentStrategy is LanStrategy) {
      await lanStrategy.disconnect();
    }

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
        if (strategy is LanStrategy) {
          _primaryPath = 'direct_lan';
          _availablePathMask =
              _pathDirectLan | (relayStrategy.isConnected ? _pathRelay : 0);
          Future(() async {
            final ok = await relayStrategy.ensureConnectedAsBackup(
              forceReconnect: false,
            );
            if (ok) {
              _availablePathMask = _pathDirectLan | _pathRelay;
              debugPrint('[ConnectionManager] Relay 备用路径已就绪（自动连接场景）');
            }
          });
        } else if (strategy is RelayStrategy) {
          _primaryPath = 'relay';
          _availablePathMask = _pathRelay;
        } else {
          _primaryPath = null;
          _availablePathMask = 0;
        }

        debugPrint(
          '[ConnectionManager] 连接成功: ${strategy.name}, cost=${swAttempt.elapsedMilliseconds}ms, total=${swTotal.elapsedMilliseconds}ms',
        );

        // 打印全景连接报告
        await _printConnectionReport(strategy);

        return ConnectionManagerResult.success(
          _status,
          baseUrl: result.baseUrl,
          hostHeader: result.hostHeader,
          primaryPath: _primaryPath,
          availablePathMask: _availablePathMask,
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
    _currentStrategy = null;
    _currentBaseUrl = null;
    _currentHostHeader = null;
    _primaryPath = null;
    _availablePathMask = 0;
    debugPrint(
      '[ConnectionManager] 所有策略都失败, lastReason=$lastFailureReason, total=${swTotal.elapsedMilliseconds}ms',
    );
    return ConnectionManagerResult.failure(
      error: lastFailureError ?? '无法连接到 NAS 设备',
      reason: lastFailureReason ?? ConnectionFailureReason.unknown,
      detail: lastFailureDetail,
    );
  }

  /// 打印全景连接状态报告
  Future<void> _printConnectionReport(ConnectionStrategy strategy) async {
    final usingLan = strategy is LanStrategy;

    // 获取实时 Libp2p 信息
    final p2pInfo = await NasBridge.getConnectionInfo();
    final libp2pType = p2pInfo?.type ?? 'unknown';
    final libp2pAddr = (p2pInfo?.remoteAddr ?? '').isEmpty
        ? 'unknown'
        : p2pInfo!.remoteAddr;
    final mask = _availablePathMask; // from global field

    final report = StringBuffer();
    report.writeln('\n════════════════════ 连接状态报告 ════════════════════');
    report.writeln('【应用层决策 (App Decision)】');
    report.writeln(
      '  • 当前策略: ${strategy.name} ${usingLan ? "(🚀 极速原生 LAN)" : "(🌐 Libp2p 代理)"}',
    );
    report.writeln('  • 实际请求地址: $_currentBaseUrl');

    report.writeln('\n【Libp2p 底层状态 (Underlying P2P)】');
    report.writeln('  • 主连接类型: $libp2pType');
    report.writeln('  • 远端地址: $libp2pAddr');
    report.writeln(
      '  • 可用路径掩码: $mask (LAN=${mask & 1 != 0}, Holepunch=${mask & 2 != 0}, Relay=${mask & 4 != 0})',
    );

    if (usingLan && libp2pType == 'direct_holepunch') {
      report.writeln('\n📢 [提示] 虽然 Libp2p 正在使用打洞连接，但 App 只有效利用了更快的原生 LAN 通道。');
    }
    report.writeln('══════════════════════════════════════════════════════');
    debugPrint(report.toString());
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
      _primaryPath = 'direct_lan';
      _availablePathMask =
          _pathDirectLan | (relayStrategy.isConnected ? _pathRelay : 0);

      debugPrint('[ConnectionManager] 显式连接成功');
      // 在 LAN 为主的同时，后台确保 Relay 作为备用已连接（不中断主路径）
      // 不切换 BaseUrl，仅保持中继热备以便快速故障切换
      Future(() async {
        final ok = await relayStrategy.ensureConnectedAsBackup();
        if (ok) {
          _availablePathMask = _pathDirectLan | _pathRelay;
          debugPrint('[ConnectionManager] Relay 备用路径已就绪（显式连接场景）');
        } else {
          debugPrint('[ConnectionManager] Relay 备用路径就绪失败（显式连接场景）');
        }
      });

      return ConnectionManagerResult.success(
        _status,
        baseUrl: result.baseUrl,
        hostHeader: result.hostHeader,
        primaryPath: _primaryPath,
        availablePathMask: _availablePathMask,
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
      _currentStrategy = lanStrategy;
      _currentBaseUrl = result.baseUrl;
      _currentHostHeader = result.hostHeader;
      _status = ConnectionManagerStatus.connectedLan;
      _primaryPath = 'direct_lan';
      _availablePathMask =
          _pathDirectLan | (relayStrategy.isConnected ? _pathRelay : 0);

      debugPrint('[ConnectionManager] 升级到 LAN 成功');
      return ConnectionManagerResult.success(
        _status,
        baseUrl: result.baseUrl,
        hostHeader: result.hostHeader,
        primaryPath: _primaryPath,
        availablePathMask: _availablePathMask,
      );
    }

    debugPrint('[ConnectionManager] 升级失败，保持 Relay 连接');
    return null;
  }

  /// 断开当前连接
  Future<void> disconnect() async {
    await lanStrategy.disconnect();
    await relayStrategy.disconnect();
    _currentStrategy = null;
    _currentBaseUrl = null;
    _currentHostHeader = null;
    _primaryPath = null;
    _availablePathMask = 0;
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
    _primaryPath = 'direct_lan';
    _availablePathMask =
        _pathDirectLan | (relayStrategy.isConnected ? _pathRelay : 0);
  }

  /// 断开当前策略
  Future<void> _disconnectCurrent() async {
    if (_currentStrategy != null) {
      await _currentStrategy!.disconnect();
      _currentStrategy = null;
      _currentBaseUrl = null;
      _currentHostHeader = null;
      _primaryPath = null;
      _availablePathMask = 0;
    }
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
