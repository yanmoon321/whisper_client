// Relay 连接策略
//
// 通过 libp2p 中继服务器连接到 NAS

import 'dart:async';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../services/nas/nas_bridge.dart';
import '../../services/nas/nas_api.dart';
import '../../services/network/dio_factory.dart';
import 'connection_strategy.dart';
import 'network_context.dart';
import 'path_metrics.dart';

/// 中继流验证结果
/// 用于区分不同的验证失败原因
class _VerifyResult {
  final bool success;
  final ConnectionFailureReason? reason;
  final String? detail;

  const _VerifyResult({required this.success, this.reason, this.detail});

  factory _VerifyResult.ok() => const _VerifyResult(success: true);

  factory _VerifyResult.failure({
    required ConnectionFailureReason reason,
    String? detail,
  }) => _VerifyResult(success: false, reason: reason, detail: detail);
}

/// Relay 连接策略
/// 通过 libp2p 中继服务器连接到 NAS
class RelayStrategy implements ConnectionStrategy {
  final FlutterSecureStorage _storage;

  /// API 客户端（用于验证连接）
  Api? _api;

  /// NAS 设备的 PeerID
  String? _nasPeerId;

  /// 是否已连接
  bool _isConnected = false;

  // 存储键名常量
  static const _kNasPeerIdKey = 'nas_peer_id';

  RelayStrategy({FlutterSecureStorage? storage, Api? api})
    : _storage = storage ?? const FlutterSecureStorage(),
      _api = api;

  /// 设置 API 客户端（延迟注入）
  set api(Api? value) => _api = value;

  @override
  String get name => 'Relay';

  @override
  int get priority => 2; // 低于 LAN 优先级

  @override
  bool canUse(NetworkContext context) {
    // Relay 在任何网络环境下都可以使用
    return true;
  }

  @override
  Future<StrategyResult> tryConnect({bool forceReconnect = false}) async {
    debugPrint(
      '[RelayStrategy] 尝试 Relay 连接... (forceReconnect: $forceReconnect)',
    );

    // 获取 NAS PeerID
    final peerId = _nasPeerId ?? await _storage.read(key: _kNasPeerIdKey);
    if (peerId == null || peerId.isEmpty) {
      // 使用默认 PeerID
      final defaultPeerId = NasBridge.defaultNasPeerId;
      if (defaultPeerId.isEmpty) {
        return StrategyResult.failure(
          error: '没有可用的 NAS PeerID',
          reason: ConnectionFailureReason.relayConnectFailed,
          detail: 'no_peer_id',
        );
      }
      _nasPeerId = defaultPeerId;
    } else {
      _nasPeerId = peerId;
    }

    debugPrint('[RelayStrategy] 使用 PeerID: $_nasPeerId');

    // 启动本地代理
    // Requirements 4.3: startProxy 失败返回 proxyNotRunning + start_failed
    try {
      await NasBridge.startProxy(proxyPort: NasBridge.proxyPort);
    } catch (e) {
      debugPrint('[RelayStrategy] 启动代理失败: $e');
      return StrategyResult.failure(
        error: '启动代理失败: $e',
        reason: ConnectionFailureReason.proxyNotRunning,
        detail: 'start_failed',
      );
    }

    // 连接到中继（传递 forceReconnect 参数）
    // Requirements 4.1: connectToRelay 失败返回 relayConnectFailed + connect_failed
    final result = await NasBridge.connectToRelay(
      _nasPeerId!,
      relayAddr: null, // 使用默认中继地址
      forceReconnect: forceReconnect,
    );

    if (!result.success) {
      debugPrint('[RelayStrategy] 中继连接失败: ${result.message}');
      return StrategyResult.failure(
        error: result.message,
        reason: ConnectionFailureReason.relayConnectFailed,
        detail: 'connect_failed',
      );
    }

    // 准备连接信息
    final baseUrl = 'http://127.0.0.1:${NasBridge.proxyPort}';
    final hostHeader = NasBridge.currentNasHttpHost;

    // 重要：先更新 DioFactory.baseUrl，然后再验证
    // 这与原始代码的 _updateConnectionInfo 行为一致
    // DioFactory.setBaseUrl 会添加尾部斜杠，确保请求路径正确
    final oldBaseUrl = _api?.dio.options.baseUrl;
    DioFactory.setBaseUrl(baseUrl);

    // 验证中继流是否可用
    // 注意：验证时必须显式传入正确的 Host Header
    // 因为此时 ConnectionNotifier 的 state 还未更新
    // Requirements 4.2, 4.3, 4.4: 区分不同的验证失败原因
    final verifyResult = await _verifyRelayStream(hostHeader);

    if (!verifyResult.success) {
      // 验证失败，恢复旧的 BaseUrl
      if (oldBaseUrl != null) {
        DioFactory.setBaseUrl(oldBaseUrl);
      }
      debugPrint(
        '[RelayStrategy] 中继流验证失败: ${verifyResult.reason}, ${verifyResult.detail}',
      );
      return StrategyResult.failure(
        error: '中继流验证失败: ${verifyResult.detail}',
        reason:
            verifyResult.reason ?? ConnectionFailureReason.relayVerifyFailed,
        detail: verifyResult.detail,
      );
    }

    _isConnected = true;
    debugPrint('[RelayStrategy] 连接成功: $baseUrl');
    return StrategyResult.success(baseUrl: baseUrl, hostHeader: hostHeader);
  }

  /// 作为备用路径确保中继已连接（不切换 HTTP BaseUrl）
  /// 用于在 LAN 为主路径时，后台保持 Relay 热备
  Future<bool> ensureConnectedAsBackup({bool forceReconnect = false}) async {
    try {
      final peerId = _nasPeerId ?? await _storage.read(key: _kNasPeerIdKey);
      final targetPeerId = peerId ?? NasBridge.defaultNasPeerId;
      if (targetPeerId.isEmpty) {
        return false;
      }
      await NasBridge.startProxy(proxyPort: NasBridge.proxyPort);
      final result = await NasBridge.connectToRelay(
        targetPeerId,
        relayAddr: null,
        forceReconnect: forceReconnect,
      );
      if (!result.success) {
        return false;
      }
      _isConnected = true;
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> verify() async {
    debugPrint('[RelayStrategy] verify() 开始...');

    if (!_isConnected) {
      debugPrint('[RelayStrategy] _isConnected=false，返回 false');
      return false;
    }

    final sw = Stopwatch()..start();
    final libp2pConnected = await NasBridge.isConnectedToTarget();
    debugPrint('[RelayStrategy] libp2p 连接状态: $libp2pConnected');

    if (!libp2pConnected) {
      debugPrint('[RelayStrategy] libp2p 连接已断开');
      sw.stop();
      pathMetrics.recordVerifyMs('relay', sw.elapsedMilliseconds);
      return false;
    }

    final hostHeader = NasBridge.currentNasHttpHost;
    final verifyResult = await _verifyRelayStream(hostHeader);
    if (!verifyResult.success) {
      debugPrint(
        '[RelayStrategy] verify() 失败: reason=${verifyResult.reason}, detail=${verifyResult.detail}',
      );
      sw.stop();
      pathMetrics.recordVerifyMs('relay', sw.elapsedMilliseconds);
      return false;
    }

    debugPrint('[RelayStrategy] verify() 成功');
    sw.stop();
    pathMetrics.recordVerifyMs('relay', sw.elapsedMilliseconds);
    return true;
  }

  @override
  Future<void> disconnect() async {
    debugPrint('[RelayStrategy] 断开 Relay 连接...');
    try {
      await NasBridge.stopProxy();
    } catch (e) {
      debugPrint('[RelayStrategy] 停止 Proxy 失败: $e');
    }
    _isConnected = false;
    debugPrint('[RelayStrategy] 已断开');
  }

  /// 验证中继流是否可用
  /// [hostHeader] 必须传入正确的 Host Header (NasBridge.currentNasHttpHost)
  /// 因为此时 ConnectionNotifier 的 state 还未更新，hostProvider 可能返回旧的 LAN Host
  /// 返回 _VerifyResult，包含成功/失败状态和失败原因
  /// Requirements 4.2, 4.3, 4.4: 区分不同的验证失败原因
  Future<_VerifyResult> _verifyRelayStream(String hostHeader) async {
    if (_api == null) {
      debugPrint('[RelayStrategy] 没有 API 实例，跳过验证');
      return _VerifyResult.ok(); // 没有 API 时假设成功
    }

    try {
      debugPrint('[RelayStrategy] 验证中继流，使用 Host: $hostHeader');

      // 显式传入 host 参数，确保使用正确的 Host Header
      // 跳过连接检查，因为这是连接验证请求，此时连接状态还是 connecting
      final resp = await _api!.checkSuper(
        host: hostHeader,
        skipConnectionCheck: true,
      );
      final m = _api!.jsonOrNull<Map<String, dynamic>>(resp);
      if (resp.statusCode != null &&
          resp.statusCode! >= 200 &&
          resp.statusCode! < 300) {
        return _VerifyResult.ok();
      }

      // 检查是否是 NAS peer 不可达（502 Bad Gateway 等）
      // Requirements 4.4: NAS peer 不可达返回 nasOffline + peer_unreachable
      if (resp.statusCode == 502 ||
          resp.statusCode == 503 ||
          resp.statusCode == 504) {
        debugPrint('[RelayStrategy] NAS peer 不可达，状态码: ${resp.statusCode}');
        return _VerifyResult.failure(
          reason: ConnectionFailureReason.nasOffline,
          detail: 'peer_unreachable',
        );
      }

      // 其他 HTTP 错误视为验证失败
      // Requirements 4.2: HTTP 校验失败返回 relayVerifyFailed + verify_failed
      if (m == null) {
        return _VerifyResult.failure(
          reason: ConnectionFailureReason.relayVerifyFailed,
          detail: 'verify_failed',
        );
      }

      return _VerifyResult.ok();
    } on DioException catch (e) {
      debugPrint('[RelayStrategy] 验证失败 (DioException): $e');

      // 检查是否是连接被拒绝（代理未运行）
      // Requirements 4.3: 127.0.0.1 连接被拒绝返回 proxyNotRunning + connection_refused
      if (e.type == DioExceptionType.connectionError) {
        final innerError = e.error;
        if (innerError is SocketException) {
          // 连接被拒绝通常表示代理未运行
          if (innerError.osError?.errorCode ==
                  111 || // Linux: Connection refused
              innerError.osError?.errorCode ==
                  10061 || // Windows: WSAECONNREFUSED
              innerError.message.contains('Connection refused')) {
            debugPrint('[RelayStrategy] 代理连接被拒绝');
            return _VerifyResult.failure(
              reason: ConnectionFailureReason.proxyNotRunning,
              detail: 'connection_refused',
            );
          }
        }
      }

      // 检查是否是 NAS peer 不可达
      // Requirements 4.4: NAS peer 不可达返回 nasOffline + peer_unreachable
      if (e.response?.statusCode == 502 ||
          e.response?.statusCode == 503 ||
          e.response?.statusCode == 504) {
        debugPrint(
          '[RelayStrategy] NAS peer 不可达，状态码: ${e.response?.statusCode}',
        );
        return _VerifyResult.failure(
          reason: ConnectionFailureReason.nasOffline,
          detail: 'peer_unreachable',
        );
      }

      // 其他 Dio 异常视为验证失败
      // Requirements 4.2: HTTP 校验失败返回 relayVerifyFailed + verify_failed
      return _VerifyResult.failure(
        reason: ConnectionFailureReason.relayVerifyFailed,
        detail: 'verify_failed',
      );
    } on SocketException catch (e) {
      debugPrint('[RelayStrategy] 验证失败 (SocketException): $e');

      // 连接被拒绝通常表示代理未运行
      // Requirements 4.3: 127.0.0.1 连接被拒绝返回 proxyNotRunning + connection_refused
      if (e.osError?.errorCode == 111 || // Linux: Connection refused
          e.osError?.errorCode == 10061 || // Windows: WSAECONNREFUSED
          e.message.contains('Connection refused')) {
        return _VerifyResult.failure(
          reason: ConnectionFailureReason.proxyNotRunning,
          detail: 'connection_refused',
        );
      }

      // 其他 Socket 异常视为验证失败
      return _VerifyResult.failure(
        reason: ConnectionFailureReason.relayVerifyFailed,
        detail: 'verify_failed',
      );
    } catch (e) {
      debugPrint('[RelayStrategy] 验证失败: $e');
      // 未知异常视为验证失败
      return _VerifyResult.failure(
        reason: ConnectionFailureReason.relayVerifyFailed,
        detail: 'verify_failed',
      );
    }
  }

  /// 设置 NAS PeerID
  Future<void> setNasPeerId(String peerId) async {
    _nasPeerId = peerId;
    await _storage.write(key: _kNasPeerIdKey, value: peerId);
    debugPrint('[RelayStrategy] 设置 PeerID: $peerId');
  }

  /// 获取当前 PeerID
  String? get nasPeerId => _nasPeerId;

  /// 设置 PeerID（不保存到存储）
  set nasPeerId(String? value) => _nasPeerId = value;

  /// 加载缓存的 PeerID
  Future<void> loadCachedPeerId() async {
    _nasPeerId = await _storage.read(key: _kNasPeerIdKey);
    debugPrint('[RelayStrategy] 加载缓存 PeerID: $_nasPeerId');
  }

  /// 是否已连接
  bool get isConnected => _isConnected;
}
