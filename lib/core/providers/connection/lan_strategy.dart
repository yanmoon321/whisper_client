// LAN 连接策略
//
// 局域网直连策略，优先尝试缓存 IP，支持 mDNS 发现

import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:nsd/nsd.dart' as nsd_service;
import '../../services/nas/nas_api.dart';
import 'connection_strategy.dart';
import 'network_context.dart';
import 'path_metrics.dart';

/// LAN 连接策略
/// 通过缓存 IP 或 mDNS 发现连接到 NAS
class LanStrategy implements ConnectionStrategy {
  final FlutterSecureStorage _storage;

  /// 当前连接的 BaseUrl（用于验证）
  String? _currentBaseUrl;

  /// API 客户端（用于 HTTP 验证）
  Api? _api;

  /// mDNS 发现实例
  nsd_service.Discovery? _discovery;

  /// 发现的服务列表
  final List<nsd_service.Service> _foundServices = [];

  // 存储键名常量
  static const _kNasIpKey = 'nas_last_ip';
  static const _kNasPortKey = 'nas_last_port';

  // mDNS 服务类型
  static const _serviceType = '_http._tcp';

  LanStrategy({FlutterSecureStorage? storage, Api? api})
    : _storage = storage ?? const FlutterSecureStorage(),
      _api = api;

  /// 设置 API 客户端（延迟注入）
  set api(Api? value) => _api = value;

  @override
  String get name => 'LAN';

  @override
  int get priority => 1; // 最高优先级

  @override
  bool canUse(NetworkContext context) {
    // return false;
    return context.isWifi && !context.isMobile;
  }

  @override
  Future<StrategyResult> tryConnect({bool forceReconnect = false}) async {
    debugPrint('[LanStrategy] 尝试 LAN 连接...');

    // 记录最后一次失败结果，用于汇总返回
    StrategyResult? lastFailure;

    // 1. 尝试缓存的 IP
    final result = await _tryDirectConnection();
    if (result.success) {
      _currentBaseUrl = result.baseUrl;
      return result;
    }
    lastFailure = result;

    // 2. 尝试 mDNS 发现
    final mdnsResult = await _tryMdnsDiscovery();
    if (mdnsResult.success) {
      _currentBaseUrl = mdnsResult.baseUrl;
      return mdnsResult;
    }
    lastFailure = mdnsResult;

    // 返回最后一次失败的 reason 和 detail
    return StrategyResult.failure(
      error: 'LAN 连接失败: ${lastFailure.error}',
      reason: lastFailure.reason ?? ConnectionFailureReason.lanUnreachable,
      detail: lastFailure.detail,
    );
  }

  @override
  Future<bool> verify() async {
    debugPrint('[LanStrategy] verify() 开始...');

    if (_currentBaseUrl == null) {
      debugPrint('[LanStrategy] _currentBaseUrl 为空，返回 false');
      return false;
    }

    try {
      final sw = Stopwatch()..start();
      final uri = Uri.parse(_currentBaseUrl!);

      // 1. 先做 TCP ping 快速检查
      final tcpOk = await _ping(uri.host, uri.port);
      if (!tcpOk) {
        debugPrint('[LanStrategy] TCP ping 失败');
        sw.stop();
        pathMetrics.recordVerifyMs('direct_lan', sw.elapsedMilliseconds);
        return false;
      }

      // 2. 如果有 API 客户端，做 HTTP 验证确保 NAS 服务正常
      if (_api != null) {
        try {
          final hostHeader = '${uri.host}:${uri.port}';
          debugPrint('[LanStrategy] 发送 HTTP 验证请求，Host: $hostHeader');

          final resp = await _api!
              .checkSuper(host: hostHeader, skipConnectionCheck: true)
              .timeout(
                const Duration(seconds: 5),
                onTimeout: () {
                  debugPrint('[LanStrategy] HTTP 验证超时');
                  throw TimeoutException('HTTP 验证超时');
                },
              );

          debugPrint('[LanStrategy] HTTP 验证响应状态码: ${resp.statusCode}');

          // 检查响应是否正常
          if (resp.statusCode != null &&
              resp.statusCode! >= 200 &&
              resp.statusCode! < 500) {
            debugPrint('[LanStrategy] 验证成功');
            sw.stop();
            pathMetrics.recordVerifyMs('direct_lan', sw.elapsedMilliseconds);
            return true;
          }

          debugPrint('[LanStrategy] HTTP 验证失败，状态码: ${resp.statusCode}');
          sw.stop();
          pathMetrics.recordVerifyMs('direct_lan', sw.elapsedMilliseconds);
          return false;
        } catch (e) {
          debugPrint('[LanStrategy] HTTP 验证异常: $e');
          sw.stop();
          pathMetrics.recordVerifyMs('direct_lan', sw.elapsedMilliseconds);
          return false;
        }
      }

      // 没有 API 客户端时，仅依赖 TCP ping 结果
      debugPrint('[LanStrategy] 没有 API 实例，仅依赖 TCP ping 结果');
      pathMetrics.recordVerifyMs('direct_lan', 0);
      return true;
    } catch (e) {
      debugPrint('[LanStrategy] 验证失败: $e');
      return false;
    }
  }

  @override
  Future<void> disconnect() async {
    _currentBaseUrl = null;
    await _stopMdnsDiscovery();
    debugPrint('[LanStrategy] 已断开');
  }

  /// 停止 mDNS 发现
  Future<void> _stopMdnsDiscovery() async {
    if (_discovery != null) {
      try {
        await nsd_service.stopDiscovery(_discovery!);
      } catch (e) {
        debugPrint('[LanStrategy] 停止 mDNS 发现失败: $e');
      }
      _discovery = null;
    }
    _foundServices.clear();
  }

  /// 尝试 mDNS 发现 NAS 设备
  /// 返回精确的失败原因：
  /// - lanUnreachable + mdns_timeout: mDNS 发现超时
  /// - lanUnreachable + mdns_empty: mDNS 结果为空（未发现 NAS 设备）
  Future<StrategyResult> _tryMdnsDiscovery() async {
    debugPrint('[LanStrategy] 开始 mDNS 发现...');

    // 先停止之前的发现
    await _stopMdnsDiscovery();
    _foundServices.clear();

    try {
      // 启动 mDNS 发现
      _discovery = await nsd_service.startDiscovery(_serviceType);

      // 使用 Completer 等待发现结果
      final completer = Completer<StrategyResult>();
      Timer? timeoutTimer;

      // 设置超时（1秒，与原始代码一致）
      timeoutTimer = Timer(const Duration(seconds: 1), () {
        if (!completer.isCompleted) {
          debugPrint('[LanStrategy] mDNS 发现超时');
          // 检查是否发现了服务但未能连接
          if (_foundServices.isEmpty) {
            // 没有发现任何服务 - 超时
            completer.complete(
              StrategyResult.failure(
                error: 'mDNS 发现超时',
                reason: ConnectionFailureReason.lanUnreachable,
                detail: 'mdns_timeout',
              ),
            );
          } else {
            // 发现了服务但连接失败 - 视为空结果（无可用 NAS）
            completer.complete(
              StrategyResult.failure(
                error: 'mDNS 发现的设备不可达',
                reason: ConnectionFailureReason.lanUnreachable,
                detail: 'mdns_empty',
              ),
            );
          }
        }
      });

      // 监听发现的服务
      _discovery!.addServiceListener((service, status) async {
        if (status == nsd_service.ServiceStatus.found) {
          // 只处理名称包含 WXBNAS 的设备
          if (service.name != null && service.name!.contains('WXBNAS')) {
            debugPrint('[LanStrategy] 发现 NAS 设备: ${service.name}');
            _foundServices.add(service);

            // 解析服务获取 IP 和端口
            final resolvedService = await _resolveService(service);
            if (resolvedService != null) {
              final ip = resolvedService.host;
              final port = resolvedService.port;

              if (ip != null && port != null) {
                debugPrint('[LanStrategy] 解析到地址: $ip:$port');

                // 验证连接
                if (await _ping(ip, port)) {
                  // 保存到缓存
                  await _storage.write(key: _kNasIpKey, value: ip);
                  await _storage.write(
                    key: _kNasPortKey,
                    value: port.toString(),
                  );

                  final baseUrl = 'http://$ip:$port';
                  final hostHeader = '$ip:$port';

                  timeoutTimer?.cancel();
                  if (!completer.isCompleted) {
                    completer.complete(
                      StrategyResult.success(
                        baseUrl: baseUrl,
                        hostHeader: hostHeader,
                      ),
                    );
                  }
                }
              }
            }
          }
        }
      });

      return await completer.future;
    } catch (e) {
      debugPrint('[LanStrategy] mDNS 发现异常: $e');
      // mDNS 异常也视为超时/不可达
      return StrategyResult.failure(
        error: 'mDNS 发现异常: $e',
        reason: ConnectionFailureReason.lanUnreachable,
        detail: 'mdns_timeout',
      );
    } finally {
      // 发现完成后停止
      await _stopMdnsDiscovery();
    }
  }

  /// 解析 mDNS 服务获取详细信息
  Future<nsd_service.Service?> _resolveService(
    nsd_service.Service service,
  ) async {
    try {
      final resolved = await nsd_service.resolve(service);
      return resolved;
    } catch (e) {
      debugPrint('[LanStrategy] 解析服务失败: $e');
      return null;
    }
  }

  /// 尝试直连缓存的 IP
  /// 返回精确的失败原因：
  /// - lanUnreachable + no_cached_ip: 缓存 IP 不存在
  /// - lanUnreachable + ping_failed: 缓存 IP 不可达
  Future<StrategyResult> _tryDirectConnection() async {
    // 读取缓存的 IP 和端口
    final ip = await _storage.read(key: _kNasIpKey);
    final portStr = await _storage.read(key: _kNasPortKey);

    // 缓存 IP 不存在
    if (ip == null || portStr == null) {
      debugPrint('[LanStrategy] 没有缓存的 IP');
      return StrategyResult.failure(
        error: '没有缓存的 IP',
        reason: ConnectionFailureReason.lanUnreachable,
        detail: 'no_cached_ip',
      );
    }

    final port = int.tryParse(portStr);
    if (port == null) {
      return StrategyResult.failure(
        error: '端口格式错误',
        reason: ConnectionFailureReason.lanUnreachable,
        detail: 'no_cached_ip',
      );
    }

    debugPrint('[LanStrategy] 尝试连接缓存 IP: $ip:$port');

    if (await _ping(ip, port)) {
      final baseUrl = 'http://$ip:$port';
      final hostHeader = '$ip:$port';
      debugPrint('[LanStrategy] 连接成功: $baseUrl');
      return StrategyResult.success(baseUrl: baseUrl, hostHeader: hostHeader);
    }

    // 缓存 IP 不可达（ping 失败）
    return StrategyResult.failure(
      error: '缓存 IP 不可达',
      reason: ConnectionFailureReason.lanUnreachable,
      detail: 'ping_failed',
    );
  }

  /// 尝试连接指定 IP（供外部调用，如注册页面）
  /// 返回精确的失败原因：
  /// - lanUnreachable + ping_failed: 指定地址不可达
  Future<StrategyResult> tryConnectTo(String ip, int port) async {
    debugPrint('[LanStrategy] 尝试连接指定地址: $ip:$port');

    if (await _ping(ip, port)) {
      // 保存到缓存
      await _storage.write(key: _kNasIpKey, value: ip);
      await _storage.write(key: _kNasPortKey, value: port.toString());

      final baseUrl = 'http://$ip:$port';
      final hostHeader = '$ip:$port';
      _currentBaseUrl = baseUrl;

      debugPrint('[LanStrategy] 连接成功并缓存: $baseUrl');
      return StrategyResult.success(baseUrl: baseUrl, hostHeader: hostHeader);
    }

    return StrategyResult.failure(
      error: '指定地址不可达',
      reason: ConnectionFailureReason.lanUnreachable,
      detail: 'ping_failed',
    );
  }

  /// TCP 握手验证
  Future<bool> _ping(String ip, int port) async {
    try {
      debugPrint('[LanStrategy] TCP connecting to $ip:$port...');
      final socket = await Socket.connect(
        ip,
        port,
        timeout: const Duration(seconds: 3),
      );
      socket.destroy();
      debugPrint('[LanStrategy] TCP 连接成功');
      return true;
    } catch (e) {
      debugPrint('[LanStrategy] TCP 连接失败: $e');
      return false;
    }
  }

  /// 更新缓存的连接信息
  Future<void> updateCache(String ip, int port) async {
    await _storage.write(key: _kNasIpKey, value: ip);
    await _storage.write(key: _kNasPortKey, value: port.toString());
    _currentBaseUrl = 'http://$ip:$port';
  }

  /// 获取当前 BaseUrl
  String? get currentBaseUrl => _currentBaseUrl;

  /// 设置当前 BaseUrl（用于恢复状态）
  set currentBaseUrl(String? url) => _currentBaseUrl = url;
}
