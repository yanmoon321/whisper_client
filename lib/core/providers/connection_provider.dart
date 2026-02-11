// ConnectionProvider - Riverpod Provider for connection state management
//
// This file contains:
// - ConnectionStatus enum: Connection state enumeration
// - ConnectType enum: Connection type enumeration
// - ConnectionResult class: Connection operation result
// - ConnectionState class: Immutable connection state (Requirements 6.1, 6.2, 6.3)
// - ConnectionNotifier class: State manager (Requirements 1.1, 1.2)
// - connectionProvider: Riverpod Provider definition

import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../services/nas/nas_bridge.dart';
import '../services/nas/nas_api.dart';
import '../services/network/dio_factory.dart';
import '../services/toast/app_toast.dart';
import 'auth_provider.dart';
import 'connection/connection_helpers.dart';
import 'connection/path_metrics.dart';

// ============================================================================
// 枚举和结果类（从 connection_service.dart 复制）
// ============================================================================

/// 连接状态
/// disconnected: 未连接
/// connecting: 连接中
/// connectedLan: 局域网连接
/// connectedRelay: 中继连接
enum ConnectionStatus { disconnected, connecting, connectedLan, connectedRelay }

/// 连接类型枚举
/// auto: 自动连接（网络变化触发）
/// explicit: 显式连接（用户操作触发，如登录/注册）
enum ConnectType { auto, explicit }

/// 连接结果
/// 用于返回连接操作的结果，包含成功状态、错误信息和连接状态
class ConnectionResult {
  final bool success;
  final String? error;
  final ConnectionStatus status;

  const ConnectionResult({
    required this.success,
    this.error,
    required this.status,
  });

  /// 创建成功结果
  factory ConnectionResult.success(ConnectionStatus status) {
    return ConnectionResult(success: true, status: status);
  }

  /// 创建失败结果
  factory ConnectionResult.failure(String error) {
    return ConnectionResult(
      success: false,
      error: error,
      status: ConnectionStatus.disconnected,
    );
  }
}

// ============================================================================
// ConnectionState 不可变状态类
// ============================================================================

/// 不可变连接状态
///
/// 包含连接相关的所有状态信息，使用 copyWith 模式创建新实例
/// 满足需求 6.1, 6.2, 6.3, 7.1, 7.2
class ConnectionState {
  static const int pathDirectLan = 1;
  static const int pathDirectHolepunch = 2;
  static const int pathRelay = 4;

  /// 当前连接状态
  final ConnectionStatus status;

  /// 当前 API 基础 URL
  final String? currentBaseUrl;

  /// 当前 Host Header
  final String? currentHostHeader;

  /// NAS 设备 PeerID
  final String? nasPeerId;

  /// 最近一次错误信息
  final String? error;

  /// 是否已完成初始化
  final bool isInitialized;

  /// 最近一次失败原因
  /// 满足需求 7.1
  final ConnectionFailureReason? failureReason;

  /// 最近一次失败详情
  /// 满足需求 7.2
  final String? failureDetail;

  final String? primaryPath;

  final int availablePathMask;

  const ConnectionState({
    this.status = ConnectionStatus.disconnected,
    this.currentBaseUrl,
    this.currentHostHeader,
    this.nasPeerId,
    this.error,
    this.isInitialized = false,
    this.failureReason,
    this.failureDetail,
    this.primaryPath,
    this.availablePathMask = 0,
  });

  /// 创建新实例，使用 copyWith 模式保证不可变性
  /// 满足需求 6.2
  ///
  /// 注意：failureReason 和 failureDetail 使用特殊的清除机制：
  /// - 传入 null 表示保持原值
  /// - 传入特定值表示更新
  /// - 使用 clearFailureReason: true 来清除失败原因
  ConnectionState copyWith({
    ConnectionStatus? status,
    String? currentBaseUrl,
    String? currentHostHeader,
    String? nasPeerId,
    String? error,
    bool? isInitialized,
    ConnectionFailureReason? failureReason,
    String? failureDetail,
    String? primaryPath,
    int? availablePathMask,
    bool clearFailureReason = false,
    bool clearPaths = false,
    bool clearConnectionInfo = false,
  }) {
    return ConnectionState(
      status: status ?? this.status,
      currentBaseUrl: clearConnectionInfo
          ? null
          : (currentBaseUrl ?? this.currentBaseUrl),
      currentHostHeader: clearConnectionInfo
          ? null
          : (currentHostHeader ?? this.currentHostHeader),
      nasPeerId: nasPeerId ?? this.nasPeerId,
      error: error ?? this.error,
      isInitialized: isInitialized ?? this.isInitialized,
      failureReason: clearFailureReason
          ? null
          : (failureReason ?? this.failureReason),
      failureDetail: clearFailureReason
          ? null
          : (failureDetail ?? this.failureDetail),
      primaryPath: clearPaths ? null : (primaryPath ?? this.primaryPath),
      availablePathMask: clearPaths
          ? 0
          : (availablePathMask ?? this.availablePathMask),
    );
  }

  /// 提供有意义的 toString 表示以便调试
  /// 满足需求 6.3
  @override
  String toString() {
    return 'ConnectionState(status: $status, baseUrl: $currentBaseUrl, peerId: $nasPeerId, initialized: $isInitialized, failureReason: $failureReason, primaryPath: $primaryPath, pathMask: $availablePathMask)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ConnectionState &&
        other.status == status &&
        other.currentBaseUrl == currentBaseUrl &&
        other.currentHostHeader == currentHostHeader &&
        other.nasPeerId == nasPeerId &&
        other.error == error &&
        other.isInitialized == isInitialized &&
        other.failureReason == failureReason &&
        other.failureDetail == failureDetail &&
        other.primaryPath == primaryPath &&
        other.availablePathMask == availablePathMask;
  }

  @override
  int get hashCode {
    return Object.hash(
      status,
      currentBaseUrl,
      currentHostHeader,
      nasPeerId,
      error,
      isInitialized,
      failureReason,
      failureDetail,
      primaryPath,
      availablePathMask,
    );
  }
}

// ============================================================================
// ConnectionNotifier 状态管理器
// ============================================================================

/// 连接状态 Provider
/// 满足需求 1.1, 1.2
final connectionProvider =
    NotifierProvider<ConnectionNotifier, ConnectionState>(() {
      return ConnectionNotifier();
    });

/// 401 未授权事件流 Provider
/// 用于向后兼容，新代码应使用 ConnectionProvider 直接调用 AuthProvider.handleUnauthorized()
/// @deprecated 使用 AuthProvider.handleUnauthorized() 代替
final unauthorizedStreamProvider = StreamProvider<void>((ref) {
  final notifier = ref.watch(connectionProvider.notifier);
  return notifier._unauthorizedController.stream;
});

/// ConnectionNotifier - 连接状态管理器
///
/// 继承 `Notifier<ConnectionState>`，使用不可变状态管理连接
/// 满足需求 1.1, 1.2
class ConnectionNotifier extends Notifier<ConnectionState> {
  // ============================================================================
  // 内部依赖声明
  // ============================================================================

  /// API 客户端
  late final Api _api;

  /// 网络连接状态变化的订阅器
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;

  /// 防抖定时器（用于网络变化处理）
  Timer? _debounceTimer;

  /// Toast 防抖定时器
  /// 用于延迟发送 Toast，避免状态快速变化时刷屏
  Timer? _toastTimer;

  /// 心跳检测定时器
  /// 定期检查连接是否仍然有效，及时发现 NAS/中继断开
  Timer? _heartbeatTimer;
  Timer? _pathPollTimer;

  /// 心跳检测间隔（默认 15 秒，更快检测断开）
  static const _heartbeatInterval = Duration(seconds: 15);
  static const _pathPollInterval = Duration(seconds: 10);

  /// 心跳检测超时时间
  static const _heartbeatTimeout = Duration(seconds: 8);

  /// 连续心跳失败次数
  int _heartbeatFailCount = 0;

  /// 心跳失败阈值（连续失败 1 次即判定为断开，更快响应）
  static const _heartbeatFailThreshold = 1;

  /// 断网提示抑制截止时间
  /// 在此时间之前不弹出断网提示，用于切网场景
  /// 切网时会短暂出现 disconnected 状态，但不应该提示用户
  DateTime? _suppressStatusToastUntil;

  /// 自动重连管理器
  late final AutoReconnectManager _autoReconnectManager;

  /// 连接管理器（策略模式）
  late final ConnectionManager _connectionManager;

  /// 连接进行中标志（用于去重）
  bool _isConnecting = false;

  /// 网络变化时需要立即重试的标志
  /// 当网络类型变化时设置为 true，当前连接完成后立即重试
  bool _pendingRetry = false;

  /// App 是否在后台
  bool _isInBackground = false;

  /// 最近一次网络状态上下文
  NetworkContext _networkContext = const NetworkContext();

  /// 401 未授权事件流控制器
  final _unauthorizedController = StreamController<void>.broadcast();

  Future<void> _initFuture = Future.value();

  // ============================================================================
  // Notifier 生命周期方法
  // ============================================================================

  @override
  ConnectionState build() {
    // 初始化内部依赖
    _api = Api(DioFactory.dio, hostProvider: () => _getHostHeader());

    // 初始化连接管理器
    _connectionManager = ConnectionManager();
    _connectionManager.api = _api;

    // 初始化自动重连管理器
    _autoReconnectManager = AutoReconnectManager(
      debugLabel: 'ConnectionNotifier',
      maxAttempts: 3,
    );

    // 配置 DioFactory
    _configureDio();

    // 启动异步初始化（必须早于 auth 事件监听，避免 listener 触发时 _initFuture 未就绪）
    _initFuture = _init();

    // 监听认证事件流（登录/登出）
    _listenAuthEvents();

    // 注册清理回调
    ref.onDispose(_dispose);

    // 返回初始状态
    return const ConnectionState();
  }

  /// 监听认证事件流
  void _listenAuthEvents() {
    ref.listen(authEventStreamProvider, (_, asyncValue) {
      asyncValue.whenData((event) {
        debugPrint('[ConnectionNotifier] 收到认证事件: ${event.type}');
        switch (event.type) {
          case AuthEventType.loginSuccess:
            _onLoginSuccess(event.username!);
            break;
          case AuthEventType.logout:
            _onLogoutEvent();
            break;
        }
      });
    });
  }

  /// 处理登录成功事件
  Future<void> _onLoginSuccess(String username) async {
    debugPrint('[ConnectionNotifier] 处理登录成功事件，用户: $username');

    // 1. 先尝试建立连接
    await checkConnection();

    // 2. 仅在已成功建立连接后再刷新目录树
    if (state.isConnected) {
      await refreshDirTree(username: username);
      await _refreshAuthUserProfileMeta(username: username);
    } else {
      debugPrint('[ConnectionNotifier] 登录后连接未成功，跳过刷新目录树（避免未连上 NAS 时打接口）');
    }
  }

  Future<void> _refreshAuthUserProfileMeta({required String username}) async {
    try {
      final res = await _api.getUserProfile(username: username);
      final data = res.data;
      if (data is! Map<String, dynamic>) return;
      if (data['success'] != true) return;
      final rawUserInfo = data['user_info'];
      if (rawUserInfo is! Map) return;
      final userInfo = rawUserInfo.cast<String, dynamic>();

      ref
          .read(authProvider.notifier)
          .updateUserProfileMeta(
            nickname: userInfo['nickname']?.toString(),
            avatarPath: userInfo['avatar_path']?.toString(),
            intro: userInfo['intro']?.toString(),
          );
    } catch (_) {}
  }

  /// 处理登出事件
  Future<void> _onLogoutEvent() async {
    debugPrint('[ConnectionNotifier] 处理登出事件');
    await onLogout();
  }

  // ============================================================================
  // 公共 API 方法（占位，将在后续任务中实现）
  // ============================================================================

  /// 获取 API 客户端
  Api get api => _api;

  /// 显式连接（用于登录/注册场景）
  /// 不检查认证状态，直接执行连接
  /// [targetIp] 可选的目标 IP 地址
  /// [targetPort] 可选的目标端口
  /// 满足需求 5.3
  Future<ConnectionResult> connectExplicit({
    String? targetIp,
    int? targetPort,
  }) async {
    debugPrint(
      '[ConnectionNotifier] 显式连接请求 - targetIp: $targetIp, targetPort: $targetPort',
    );
    return _doConnect(
      ConnectType.explicit,
      targetIp: targetIp,
      targetPort: targetPort,
    );
  }

  /// 自动连接检查（网络变化触发）
  /// 检查认证状态，未登录时跳过
  /// 满足需求 4.1, 4.2
  Future<void> checkConnection() async {
    // 认证状态检查（仅对自动连接生效）
    if (!_isAuthenticated()) {
      debugPrint('[ConnectionNotifier] 未登录，跳过自动连接');
      return;
    }

    // 已连接状态检查：如果已经连接且网络类型匹配，跳过连接检查
    // 避免 App 从后台恢复时不必要的连接检查导致 UI 闪烁
    if (state.isConnected) {
      // 检查当前连接是否与网络类型匹配
      final isOnOptimalPath =
          (_networkContext.isMobile && state.isRelay) ||
          (_networkContext.isWifi && state.isLan);
      if (isOnOptimalPath) {
        debugPrint('[ConnectionNotifier] 已在最优连接路径，跳过连接检查');
        return;
      }
    }

    await _doConnect(ConnectType.auto);
  }

  /// 设置 NAS PeerID
  /// 供注册页面调用：保存 PeerID
  /// 满足需求 5.1
  Future<void> setNasPeerId(String peerId) async {
    state = state.copyWith(nasPeerId: peerId);
    await _connectionManager.setNasPeerId(peerId);
    debugPrint('[ConnectionNotifier] setNasPeerId: $peerId');
  }

  /// 设置 LAN 连接
  /// 供注册页面调用：手动设置当前为 LAN 连接 (注册成功后)
  /// 满足需求 5.1
  Future<void> setLanConnection(String ip, int port) async {
    // 强制清洗 IP，只保留数字和点 (防止不可见字符)
    final cleanIp = ip.replaceAll(RegExp(r'[^0-9.]'), '');

    debugPrint('[ConnectionNotifier] Raw IP: "$ip" (len=${ip.length})');
    debugPrint(
      '[ConnectionNotifier] Clean IP: "$cleanIp" (len=${cleanIp.length})',
    );

    final baseUrl = 'http://$cleanIp:$port';
    final hostHeader = '$cleanIp:$port';

    _updateConnectionInfo(baseUrl, hostHeader);
    _connectionManager.setLanConnection(baseUrl, hostHeader);
    await _connectionManager.lanStrategy.updateCache(cleanIp, port);

    debugPrint(
      '[ConnectionNotifier] Set LAN connection: ${state.currentBaseUrl}',
    );
    _setStatus(ConnectionStatus.connectedLan);
  }

  /// 登出清理
  /// 在用户登出时调用，清理连接状态但保持 GoHost 运行
  /// 满足需求 5.2
  Future<void> onLogout() async {
    debugPrint('[ConnectionNotifier] 执行登出清理');

    // 1. 停止心跳检测
    _stopHeartbeat();

    // 2. 断开连接管理器
    await _connectionManager.disconnect();
    debugPrint('[ConnectionNotifier] 连接已断开');

    // 3. 清除目录树缓存（包括本地存储）
    await NasBridge.clearDirTreeCache();
    debugPrint('[ConnectionNotifier] 目录树缓存已清除');

    // 4. 重置连接状态（保留 currentHostHeader 供登录页回显设备 IP:Port）
    final savedHostHeader = state.currentHostHeader;
    state = state.copyWith(clearPaths: true, clearConnectionInfo: true);
    // 恢复 hostHeader，登出不应清除设备信息
    state = state.copyWith(currentHostHeader: savedHostHeader);
    _setStatus(ConnectionStatus.disconnected);
    DioFactory.setBaseUrl('http://127.0.0.1:${NasBridge.proxyPort}/');
    NasBridge.setCurrentNasHttpHost('');

    // 5. 取消防抖定时器
    _debounceTimer?.cancel();
    _debounceTimer = null;

    // 6. 停止自动重连并重置延迟
    _autoReconnectManager.reset();

    // 注意：保持 GoHost 运行（不调用 NasBridge.dispose()）
    debugPrint('[ConnectionNotifier] 登出清理完成，GoHost 保持运行');
  }

  /// 通知 App 进入后台
  /// 满足需求 5.2
  void onAppPaused() {
    _isInBackground = true;
    // 同步更新 DioFactory 的后台状态，禁止自动重试
    DioFactory.setBackgroundState(true);
    // 停止自动重连定时器
    _autoReconnectManager.stop();
    // 停止心跳检测（后台不需要检测）
    _stopHeartbeat();
    debugPrint('[ConnectionNotifier] App 进入后台，暂停自动连接、网络重试和心跳检测');
  }

  /// 通知 App 恢复前台
  /// 满足需求 5.2
  void onAppResumed() {
    _isInBackground = false;
    // 同步更新 DioFactory 的后台状态，恢复自动重试
    DioFactory.setBackgroundState(false);
    debugPrint('[ConnectionNotifier] App 恢复前台');

    // 如果当前已连接，恢复心跳检测
    if (state.isConnected) {
      _startHeartbeat();
    }

    // 如果当前未连接且已登录，立即尝试一次连接
    if (state.status == ConnectionStatus.disconnected && _isAuthenticated()) {
      debugPrint('[ConnectionNotifier] App 恢复前台，立即尝试连接');
      _doConnect(ConnectType.auto);
    }
  }

  /// 启动自动重连（指数退避）
  /// 当连接失败时调用，会在延迟后自动重试
  /// [failureReason] 失败原因，用于决定是否启动自动重连（满足需求 8.1, 8.3）
  void _startAutoReconnect({ConnectionFailureReason? failureReason}) {
    // 如果在后台或已连接，不启动自动重连
    if (_isInBackground) {
      debugPrint('[ConnectionNotifier] App 在后台，不启动自动重连');
      return;
    }

    if (state.isConnected) {
      debugPrint('[ConnectionNotifier] 已连接，不启动自动重连');
      return;
    }

    // 使用 AutoReconnectManager 的智能重连策略（满足需求 8.1, 8.3）
    // AutoReconnectManager.start() 会根据 failureReason 决定是否暂停重连
    // - noNetwork: 暂停重连，等待网络恢复
    // - 其他原因: 使用指数退避策略重试
    _autoReconnectManager.start(
      onReconnect: () async {
        final result = await _doConnect(ConnectType.auto);
        if (result.success) {
          DioFactory.resetRetryState();
        }
        // 返回 (success, failureReason)，让 AutoReconnectManager 判断是否暂停
        return (result.success, state.failureReason);
      },
      shouldSkip: () {
        // 跳过条件：后台、未登录、已连接
        return _isInBackground || !_isAuthenticated() || state.isConnected;
      },
      failureReason: failureReason,
    );
  }

  // ============================================================================
  // 内部方法
  // ============================================================================

  /// 获取 Host Header
  String _getHostHeader() {
    return state.currentHostHeader ??
        (state.currentBaseUrl != null
            ? Uri.parse(state.currentBaseUrl!).authority
            : null) ??
        NasBridge.currentNasHttpHost;
  }

  /// 配置 DioFactory
  /// 满足需求 1.1, 1.4
  void _configureDio() {
    DioFactory.configure(
      onUnauthorized: () {
        // 发送 401 事件到流（保持向后兼容）
        _unauthorizedController.add(null);
        // 同时直接调用 AuthProvider 的处理方法
        ref.read(authProvider.notifier).handleUnauthorized();
      },
      onConnectionError: (type) async {
        debugPrint('[ConnectionNotifier] onConnectionError: $type');
        if (state.isConnected) {
          state = state.copyWith(
            failureReason: ConnectionFailureReason.nasOffline,
            failureDetail: 'dio_error_$type',
          );
          _setStatus(ConnectionStatus.disconnected);
          _startAutoReconnect(
            failureReason: ConnectionFailureReason.nasOffline,
          );
        }
      },
      debugLabel: 'ConnectionNotifier:Dio',
    );

    // 注册连接状态检查器，供 DioFactory 在请求前检查
    // connecting 状态时也允许请求通过，避免 App 启动时的请求被拦截
    DioFactory.setConnectionChecker(
      () => state.isConnected || state.status == ConnectionStatus.connecting,
    );

    // 启动初始化窗口，App 启动时 5 秒内不拦截请求
    DioFactory.startInitWindow();

    // 设置默认 BaseUrl
    DioFactory.setBaseUrl('http://127.0.0.1:${NasBridge.proxyPort}/');
  }

  /// 异步初始化
  Future<void> _init() async {
    debugPrint('[ConnectionNotifier] 开始初始化...');

    try {
      const storage = FlutterSecureStorage();
      final ip = await storage.read(key: 'nas_last_ip');
      final portStr = await storage.read(key: 'nas_last_port');
      final port = portStr != null ? int.tryParse(portStr) : null;
      if (ip != null && ip.isNotEmpty && port != null && port > 0) {
        final hostHeader = '$ip:$port';
        NasBridge.setCurrentNasHttpHost(hostHeader);
        state = state.copyWith(currentHostHeader: hostHeader);
        debugPrint('[ConnectionNotifier] 启动恢复上次 NAS Host: $hostHeader');
      }
    } catch (e) {
      debugPrint('[ConnectionNotifier] 恢复上次 NAS Host 失败: $e');
    }

    // 加载缓存的 NAS PeerID
    await _connectionManager.relayStrategy.loadCachedPeerId();
    final nasPeerId = _connectionManager.nasPeerId;

    // 加载本地目录树缓存
    await NasBridge.loadDirTreeCache();

    // 获取当前网络状态
    try {
      final currentConnectivity = await Connectivity().checkConnectivity();
      _networkContext = NetworkContext(
        connectivity: currentConnectivity,
        lastWasMobile: currentConnectivity.contains(ConnectivityResult.mobile),
      );
      debugPrint('[ConnectionNotifier] 初始网络状态: $_networkContext');
    } catch (e) {
      debugPrint('[ConnectionNotifier] 获取初始网络状态失败: $e');
    }

    // 监听网络变化
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen((
      results,
    ) {
      _networkContext = NetworkContext(
        connectivity: results,
        lastWasMobile: _networkContext.isMobile,
      );
      _handleConnectivityChange(results);
    });

    // 更新状态为已初始化
    state = state.copyWith(nasPeerId: nasPeerId, isInitialized: true);

    debugPrint('[ConnectionNotifier] 初始化完成');
  }

  /// 处理网络变化
  /// 满足需求 4.3, 4.4
  Future<void> _handleConnectivityChange(
    List<ConnectivityResult> results,
  ) async {
    debugPrint('[ConnectionNotifier] 网络状态变化: $_networkContext');

    // 0. 后台状态检查：App 在后台时不处理网络变化
    if (_isInBackground) {
      debugPrint('[ConnectionNotifier] App 在后台，忽略网络变化');
      return;
    }

    // 1. 认证状态检查
    if (!_isAuthenticated()) {
      debugPrint('[ConnectionNotifier] 未登录，忽略网络变化');
      return;
    }

    // 2. 断网处理 - 使用防抖机制，避免网络切换时的短暂断网触发 Toast
    // 从 WiFi 切换到移动网络时，系统会先报告 none，然后才报告 mobile
    // 所以不要立即设置 disconnected，而是等待防抖后再处理
    if (_networkContext.isNone) {
      debugPrint('[ConnectionNotifier] 检测到断网，等待防抖后处理...');
      // 注意：这里不调用 _enterNetworkTransitionWindow()
      // 切网窗口只在网络类型变化时设置，不在检测到 none 时设置
      // 这样真正断网时（防抖后仍是 none）可以正常弹出断网提示
      _debounceTimer?.cancel();
      _debounceTimer = Timer(const Duration(milliseconds: 1000), () {
        // 再次检查网络状态，如果仍然是 none 才处理
        if (_networkContext.isNone) {
          debugPrint('[ConnectionNotifier] 确认断网，设置断开状态');
          // 清除切网抑制窗口，确保真正断网时一定弹出提示
          // 场景：WiFi→移动 切换过程中（已进入 2.5s 窗口），用户又关闭了移动网络
          _suppressStatusToastUntil = null;

          // 更新失败原因为 noNetwork
          state = state.copyWith(
            failureReason: ConnectionFailureReason.noNetwork,
            failureDetail: 'network_none',
            clearPaths: true,
          );

          // 如果状态已经是 disconnected，_setStatus 不会触发 Toast
          // 但之前的 Toast 可能被切网窗口抑制了，所以需要手动触发
          // 注意：如果 _toastTimer 正在运行，说明 _setStatus 已经安排了 Toast，不需要手动触发
          if (state.status == ConnectionStatus.disconnected &&
              _toastTimer?.isActive != true) {
            debugPrint('[ConnectionNotifier] 状态已是断开，手动触发断网提示');
            AppToast.error('当前无网络连接');
          } else if (state.status != ConnectionStatus.disconnected) {
            _setStatus(ConnectionStatus.disconnected);
          }
        } else {
          debugPrint('[ConnectionNotifier] 网络已恢复，跳过断网处理');
        }
      });
      return;
    }

    // 3. 检测网络类型是否发生变化（移动 <-> WiFi）
    // 判断是否需要强制重新评估连接路径
    bool shouldForceReconnect = false;

    // 3.1 网络恢复时，检查是否因为 noNetwork 而暂停了自动重连（满足需求 8.2）
    // 如果之前因为无网络而暂停，现在网络恢复了，应该恢复自动重连
    if (_autoReconnectManager.isPaused &&
        _autoReconnectManager.pausedForReason ==
            ConnectionFailureReason.noNetwork) {
      debugPrint('[ConnectionNotifier] 网络恢复，尝试恢复自动重连');
      // 清除 noNetwork 状态（满足需求 8.2）
      if (state.failureReason == ConnectionFailureReason.noNetwork) {
        state = state.copyWith(clearFailureReason: true);
      }
      // 恢复自动重连
      _autoReconnectManager.resumeIfPausedFor(
        ConnectionFailureReason.noNetwork,
        onReconnect: () async {
          final result = await _doConnect(ConnectType.auto);
          if (result.success) {
            DioFactory.resetRetryState();
          }
          // 返回 (success, failureReason)，让 AutoReconnectManager 判断是否暂停
          return (result.success, state.failureReason);
        },
        shouldSkip: () {
          return _isInBackground || !_isAuthenticated() || state.isConnected;
        },
      );
      // 不需要继续处理，自动重连会处理连接
      return;
    }

    if (_networkContext.lastWasMobile == null) {
      // 首次检测：如果当前是 WiFi 且已通过中继连接，应该尝试 LAN
      if (!_networkContext.isMobile && state.isRelay) {
        shouldForceReconnect = true;
        debugPrint('[ConnectionNotifier] 首次检测：WiFi + 中继连接，尝试切换到 LAN');
      }
    } else if (_networkContext.networkTypeChanged) {
      // 网络类型发生变化
      shouldForceReconnect = true;
      _enterNetworkTransitionWindow();
      debugPrint(
        '[ConnectionNotifier] 网络类型变化：${_networkContext.lastWasMobile} -> ${_networkContext.isMobile}',
      );
    }

    // 更新网络上下文（记录当前网络类型）
    _networkContext = _networkContext.withUpdatedLast();

    // 网络恢复或类型变化时，刷新 libp2p 监听地址
    // 这样 WiFi 断开重连后可以监听新的内网 IP，支持打洞
    // 关键：刷新后 identify 协议会自动广播新地址，触发 DCUtR 重新尝试打洞
    if (shouldForceReconnect || !_networkContext.isMobile) {
      debugPrint('[ConnectionNotifier] 刷新 libp2p 监听地址（触发地址广播）...');
      NasBridge.refreshListenAddrs();

      // 如果当前是 Relay 连接且切换到 WiFi，延迟尝试升级到 LAN
      // 给 DCUtR 一些时间自动尝试打洞
      if (state.isRelay &&
          !_networkContext.isMobile &&
          _networkContext.isWifi) {
        debugPrint('[ConnectionNotifier] 检测到 Relay + WiFi 环境，将在 3 秒后尝试升级到 LAN');
        Future.delayed(const Duration(seconds: 3), () {
          if (state.isRelay && _networkContext.isWifi) {
            debugPrint('[ConnectionNotifier] 延迟升级：尝试从 Relay 切换到 LAN');
            _checkConnectionWithNetworkChange(true);
          }
        });
      }
    }

    debugPrint(
      '[ConnectionNotifier] 网络类型检测: isMobile=${_networkContext.isMobile}, shouldForceReconnect=$shouldForceReconnect',
    );

    // 4. 如果正在连接且网络类型变化，设置待重试标志
    if (_isConnecting && shouldForceReconnect) {
      debugPrint('[ConnectionNotifier] 正在连接中，设置待重试标志');
      _pendingRetry = true;
      return; // 等当前连接完成后会自动重试
    }

    // 5. 防抖机制：取消之前的定时器，设置新的延迟
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 500), () {
      // 传递是否需要强制重连的标志
      _checkConnectionWithNetworkChange(shouldForceReconnect);
    });
  }

  /// 带网络类型变化标志的连接检查
  Future<void> _checkConnectionWithNetworkChange(
    bool networkTypeChanged,
  ) async {
    // 认证状态检查
    if (!_isAuthenticated()) {
      debugPrint('[ConnectionNotifier] 未登录，跳过自动连接');
      return;
    }

    await _doConnect(ConnectType.auto, forceReconnect: networkTypeChanged);
  }

  /// 检查是否已认证
  /// 使用 DioFactory.token 来检查认证状态，避免循环依赖
  /// 因为 AuthProvider 依赖 unauthorizedStreamProvider，
  /// 而 unauthorizedStreamProvider 依赖 connectionProvider，
  /// 如果在这里使用 ref.read(authProvider) 会导致循环依赖
  bool _isAuthenticated() {
    // 通过检查 DioFactory 中的 token 来判断是否已认证
    // 这是一个更安全的方式，避免了 Provider 之间的循环依赖
    final token = DioFactory.token;
    final isAuthenticated = token != null && token.isNotEmpty;
    return isAuthenticated;
  }

  /// 更新连接状态
  void _setStatus(ConnectionStatus status) {
    final oldStatus = state.status;
    if (oldStatus == status) return;

    state = state.copyWith(status: status);
    debugPrint('[ConnectionNotifier] 连接状态更新: $oldStatus -> $status');

    // 自动通知用户连接状态变化
    _notifyStatusChange(oldStatus, status);
  }

  /// 检查是否应该抑制断网 Toast
  ///
  /// 在切网窗口内（2500ms）不弹出断网提示，避免以下场景的误报：
  /// - WiFi -> 移动：切换过程中会短暂出现 disconnected
  /// - 移动 -> WiFi：切换过程中会短暂出现 disconnected
  ///
  /// 返回 true 表示应该抑制（不弹出），false 表示可以弹出
  bool _shouldSuppressDisconnectToast() {
    final until = _suppressStatusToastUntil;
    if (until == null) return false;
    return DateTime.now().isBefore(until);
  }

  /// 进入切网窗口
  ///
  /// 在检测到网络类型变化时调用，设置一个时间窗口（默认 2500ms），
  /// 在此窗口内不弹出断网提示。
  ///
  /// 注意：只在网络类型变化（WiFi <-> 移动）时调用，
  /// 不在检测到 isNone 时调用，这样真正断网时可以正常弹出提示。
  ///
  /// [duration] 窗口持续时间，默认 2500ms
  void _enterNetworkTransitionWindow([
    Duration duration = const Duration(milliseconds: 2500),
  ]) {
    _suppressStatusToastUntil = DateTime.now().add(duration);
  }

  /// 通知用户连接状态变化（Toast 防抖）
  ///
  /// 使用延迟机制避免状态快速变化时刷屏：
  /// - 断网提示：延迟 1200ms（给切网留出时间）
  /// - 连接成功：延迟 300ms（快速反馈）
  /// - 其他切换：延迟 600ms
  void _notifyStatusChange(
    ConnectionStatus oldStatus,
    ConnectionStatus newStatus,
  ) {
    // 取消之前的定时器，避免旧的 Toast 被发送
    _toastTimer?.cancel();

    // 记录计划发送的状态（用于定时器回调中检查）
    final scheduledOld = oldStatus;
    final scheduledNew = newStatus;

    // 根据状态类型设置不同的延迟时间
    Duration delay;
    if (scheduledNew == ConnectionStatus.disconnected) {
      // 断网提示延迟较长，给切网留出时间
      delay = const Duration(milliseconds: 1200);
    } else if (scheduledOld == ConnectionStatus.disconnected &&
        (scheduledNew == ConnectionStatus.connectedLan ||
            scheduledNew == ConnectionStatus.connectedRelay)) {
      // 从断开到连接成功，快速反馈
      delay = const Duration(milliseconds: 300);
    } else {
      // 其他切换（如 LAN <-> Relay）
      delay = const Duration(milliseconds: 600);
    }

    // 设置延迟发送 Toast
    _toastTimer = Timer(delay, () {
      // 检查当前状态是否仍然是计划发送的状态
      // 如果状态已经变化，说明是快速切换，不发送旧的 Toast
      if (state.status != scheduledNew) return;
      _emitStatusToast(scheduledOld, scheduledNew);
    });
  }

  /// 根据失败原因获取 Toast 文案
  ///
  /// 返回对应的 Toast 文案，如果返回 null 则不显示 Toast
  /// 满足需求 6.1, 6.2, 6.3, 6.4, 6.5
  ///
  /// | failureReason       | Toast 文案       |
  /// |---------------------|------------------|
  /// | noNetwork           | 当前无网络连接    |
  /// | relayConnectFailed  | 中继连接失败      |
  /// | proxyNotRunning     | 代理不可用        |
  /// | nasOffline          | NAS 不可达        |
  /// | relayVerifyFailed   | 连接验证失败      |
  /// | lanUnreachable      | null（不显示）    |
  /// | unknown             | 连接失败          |
  String? _getToastMessageForReason(ConnectionFailureReason? reason) {
    if (reason == null) return null;

    switch (reason) {
      case ConnectionFailureReason.noNetwork:
        return '当前无网络连接';
      case ConnectionFailureReason.relayConnectFailed:
        return '中继连接失败';
      case ConnectionFailureReason.proxyNotRunning:
        return '代理不可用';
      case ConnectionFailureReason.nasOffline:
        return 'NAS 不可达';
      case ConnectionFailureReason.relayVerifyFailed:
        return '连接验证失败';
      case ConnectionFailureReason.lanUnreachable:
        // LAN 不可达时静默降级到 Relay，不显示 Toast
        return null;
      case ConnectionFailureReason.unknown:
        return '连接失败';
    }
  }

  /// 实际发送状态变化 Toast
  ///
  /// 根据状态变化类型发送不同的 Toast：
  /// - 断网：错误提示（红色）
  /// - 连接成功：成功提示（绿色）
  /// - 切换连接方式：信息提示（蓝色）

  void _emitStatusToast(
    ConnectionStatus oldStatus,
    ConnectionStatus newStatus,
  ) {
    // 未登录状态下不显示连接状态 Toast
    // 登录/注册流程中用户还没登录，连接状态提示不合时宜
    if (!_isAuthenticated()) {
      debugPrint('[ConnectionNotifier] 未登录，跳过连接状态 Toast');
      return;
    }

    // 切网窗口内不弹出断网提示
    // 这是为了避免 WiFi <-> 移动 切换时的误报
    if (newStatus == ConnectionStatus.disconnected &&
        _shouldSuppressDisconnectToast()) {
      debugPrint('[ConnectionNotifier] 切网窗口内，跳过断网提示');
      return;
    }

    // 从断开到连接成功
    if (oldStatus == ConnectionStatus.disconnected &&
        (newStatus == ConnectionStatus.connectedLan ||
            newStatus == ConnectionStatus.connectedRelay)) {
      AppToast.success('网络已连接');
      return;
    }

    if ((oldStatus == ConnectionStatus.connectedLan ||
            oldStatus == ConnectionStatus.connectedRelay) &&
        newStatus == ConnectionStatus.disconnected) {
      // 使用 failureReason 获取精确的 Toast 文案（满足需求 6.1-6.5）
      final message = _getToastMessageForReason(state.failureReason);
      if (message != null) {
        AppToast.error(message);
      } else {
        // failureReason 为 null 或 lanUnreachable 时，使用默认文案
        // lanUnreachable 返回 null，表示静默降级，不显示 Toast
        // 但如果是从已连接状态断开，仍需要提示用户
        if (state.failureReason != ConnectionFailureReason.lanUnreachable) {
          AppToast.error('网络连接已断开');
        }
      }
      return;
    }

    // LAN -> Relay（通常是从 WiFi 切换到移动网络）
    if (oldStatus == ConnectionStatus.connectedLan &&
        newStatus == ConnectionStatus.connectedRelay) {
      AppToast.info('已切换到中继连接');
      return;
    }

    // Relay -> LAN（通常是从移动网络切换到 WiFi）
    if (oldStatus == ConnectionStatus.connectedRelay &&
        newStatus == ConnectionStatus.connectedLan) {
      AppToast.info('已切换到局域网连接');
      return;
    }
  }

  /// 更新连接信息
  void _updateConnectionInfo(String baseUrl, String hostHeader) {
    state = state.copyWith(
      currentBaseUrl: baseUrl,
      currentHostHeader: hostHeader,
    );
    DioFactory.setBaseUrl(baseUrl);

    // 同步更新 NasBridge 的 currentNasHttpHost（用于 Relay 模式的 Host Header）
    // 只有非 Proxy 地址才更新（Relay 模式下 baseUrl 是 127.0.0.1）
    if (!baseUrl.contains('127.0.0.1')) {
      NasBridge.setCurrentNasHttpHost(hostHeader);
    }

    debugPrint(
      '[ConnectionNotifier] 连接信息更新: BaseUrl=$baseUrl, Host=$hostHeader',
    );
  }

  // ============================================================================
  // 连接方法（从 ConnectionService 迁移）
  // 满足需求 4.1, 4.2, 5.1, 5.3
  // ============================================================================

  /// 内部连接实现（使用 ConnectionManager）
  /// [type] 连接类型（auto 或 explicit）
  /// [targetIp] 可选的目标 IP 地址（仅用于显式连接）
  /// [targetPort] 可选的目标端口（仅用于显式连接）
  /// [forceReconnect] 是否强制重新连接（网络类型变化时为 true）
  Future<ConnectionResult> _doConnect(
    ConnectType type, {
    String? targetIp,
    int? targetPort,
    bool forceReconnect = false,
  }) async {
    await _initFuture;
    final swTotal = Stopwatch()..start();
    debugPrint(
      '[ConnectionNotifier] _doConnect 开始 - type: $type, forceReconnect: $forceReconnect',
    );

    // 连接去重：如果已有连接在进行中，直接返回
    if (_isConnecting) {
      debugPrint('[ConnectionNotifier] 连接进行中（互斥锁），跳过重复请求');
      debugPrint(
        '[ConnectionNotifier] _doConnect 结束（跳过）: ${swTotal.elapsedMilliseconds}ms',
      );
      return ConnectionResult(
        success: false,
        error: '连接进行中',
        status: state.status,
      );
    }

    // 设置互斥锁
    _isConnecting = true;

    try {
      // 刷新网络状态（仅在非显式连接时）
      if (targetIp == null && targetPort == null) {
        try {
          final currentConnectivity = await Connectivity().checkConnectivity();
          _networkContext = NetworkContext(
            connectivity: currentConnectivity,
            lastWasMobile: _networkContext.lastWasMobile,
          );
          debugPrint('[ConnectionNotifier] 刷新网络状态用于连接: $_networkContext');
        } catch (e) {
          debugPrint('[ConnectionNotifier] 刷新网络状态失败: $e');
        }

        // 无网络时直接返回失败，不尝试连接
        if (_networkContext.isNone) {
          debugPrint('[ConnectionNotifier] 当前无网络，跳过连接尝试');
          debugPrint(
            '[ConnectionNotifier] _doConnect 结束（无网络）: ${swTotal.elapsedMilliseconds}ms',
          );
          // 更新 state 中的 failureReason（满足需求 7.3）
          state = state.copyWith(
            failureReason: ConnectionFailureReason.noNetwork,
            failureDetail: 'network_none',
          );
          // 更新连接状态为断开（修复：App 从后台恢复时 UI 仍显示旧状态的问题）
          // 只有当前状态不是 disconnected 时才更新，避免重复触发 Toast
          if (state.status != ConnectionStatus.disconnected) {
            // 只有在之前有网络记录的情况下才进入切网窗口（可能是 WiFi→移动 切换的短暂断网）
            // 从后台恢复时 lastWasMobile 可能为 null 或有值，但此时不是切网场景
            // 判断是否是切网场景：检查是否有待处理的网络变化（通过 _debounceTimer 判断）
            // 如果 _debounceTimer 正在运行，说明是网络变化触发的，应该进入切网窗口
            if (_debounceTimer?.isActive == true) {
              _enterNetworkTransitionWindow();
            }
            _setStatus(ConnectionStatus.disconnected);
          }
          return ConnectionResult.failure('无网络连接');
        }
      }

      if (!state.isConnected) {
        _setStatus(ConnectionStatus.connecting);
      }

      ConnectionManagerResult result;

      // 如果提供了目标 IP 和端口（显式连接场景），优先尝试直连
      if (targetIp != null && targetPort != null) {
        result = await _connectionManager.connectExplicit(
          ip: targetIp,
          port: targetPort,
        );
      } else {
        // 使用 ConnectionManager 按优先级尝试连接
        result = await _connectionManager.connect(
          context: _networkContext,
          forceReconnect: forceReconnect,
        );
      }

      if (result.success) {
        state = state.copyWith(
          primaryPath: result.primaryPath,
          availablePathMask: result.availablePathMask,
        );

        // 更新连接信息
        if (result.baseUrl != null && result.hostHeader != null) {
          _updateConnectionInfo(result.baseUrl!, result.hostHeader!);
        }
        final mapped = _mapStatus(result.status);
        debugPrint(
          '[ConnectionNotifier] _doConnect 结束（成功）: ${swTotal.elapsedMilliseconds}ms, status=$mapped',
        );
        return _onConnectionSuccess(mapped);
      } else {
        debugPrint(
          '[ConnectionNotifier] _doConnect 结束（失败）: ${swTotal.elapsedMilliseconds}ms, reason=${result.failureReason}',
        );
        // 传递失败原因给 _onConnectionFailure（满足需求 7.3）
        return _onConnectionFailure(
          type,
          failureReason: result.failureReason,
          failureDetail: result.failureDetail,
        );
      }
    } finally {
      // 释放互斥锁
      _isConnecting = false;

      // 检查是否有待重试的请求（网络类型变化时设置）
      if (_pendingRetry) {
        _pendingRetry = false;
        final context = _networkContext;

        // 检查是否已经在最优路径上，避免不必要的重连
        // - 移动网络 + Relay 连接：已经是最优路径
        // - WiFi + LAN 连接：已经是最优路径
        final alreadyOnBestPath =
            (context.isMobile && state.isRelay) ||
            (!context.isMobile && context.isWifi && state.isLan);

        if (context.isNone || alreadyOnBestPath) {
          // 无网络或已在最优路径，跳过重连
          debugPrint('[ConnectionNotifier] 待重试标志已满足，跳过重连');
        } else {
          // 需要重新评估连接路径
          debugPrint('[ConnectionNotifier] 检测到待重试标志，立即重新连接');
          Future.microtask(() {
            _doConnect(ConnectType.auto, forceReconnect: true);
          });
        }
      }
    }
  }

  /// 将 ConnectionManagerStatus 映射到 ConnectionStatus
  ConnectionStatus _mapStatus(ConnectionManagerStatus status) {
    switch (status) {
      case ConnectionManagerStatus.disconnected:
        return ConnectionStatus.disconnected;
      case ConnectionManagerStatus.connecting:
        return ConnectionStatus.connecting;
      case ConnectionManagerStatus.connectedLan:
        return ConnectionStatus.connectedLan;
      case ConnectionManagerStatus.connectedRelay:
        return ConnectionStatus.connectedRelay;
    }
  }

  /// 连接成功处理
  ConnectionResult _onConnectionSuccess(ConnectionStatus status) {
    _setStatus(status);
    // 连接成功时清除失败原因（满足需求 7.3）
    state = state.copyWith(clearFailureReason: true);
    DioFactory.resetRetryState();
    // 结束初始化窗口
    DioFactory.endInitWindow();
    _autoReconnectManager.reset();
    // 启动心跳检测
    _startHeartbeat();
    return ConnectionResult.success(status);
  }

  /// 连接失败处理
  /// [type] 连接类型
  /// [failureReason] 失败原因（满足需求 7.3）
  /// [failureDetail] 失败详情
  ConnectionResult _onConnectionFailure(
    ConnectType type, {
    ConnectionFailureReason? failureReason,
    String? failureDetail,
  }) {
    // 停止心跳检测
    _stopHeartbeat();
    _setStatus(ConnectionStatus.disconnected);

    // 更新 state 中的 failureReason 和 failureDetail（满足需求 7.3）
    state = state.copyWith(
      error: '无法连接到 NAS 设备',
      failureReason: failureReason ?? ConnectionFailureReason.unknown,
      failureDetail: failureDetail,
      clearPaths: true,
    );

    debugPrint(
      '[ConnectionNotifier] 连接失败: reason=$failureReason, detail=$failureDetail',
    );

    // 连接失败，启动自动重连（仅对自动连接类型）
    // 根据 failureReason 决定是否启动自动重连（满足需求 8.1, 8.3）
    if (type == ConnectType.auto) {
      _startAutoReconnect(failureReason: failureReason);
    }

    return ConnectionResult.failure('无法连接到 NAS 设备');
  }

  /// 刷新目录树（公共方法，供 AuthProvider 调用）
  /// [username] 用户名（必须）
  Future<void> refreshDirTree({required String username}) async {
    debugPrint('[ConnectionNotifier] 刷新目录树，用户名: $username');
    try {
      final resDirs = await _api.getDirs(username: username);

      final parsed = _api.jsonOrNull<List>(resDirs);

      debugPrint('$resDirs');

      final arr = (parsed ?? const <dynamic>[]).cast<Map<String, dynamic>>();

      // 缓存到NasBridge（同时持久化到本地存储）
      await NasBridge.setDirTree(arr);
      debugPrint('[ConnectionNotifier] 目录树刷新成功，共 ${arr.length} 项');
    } catch (e) {
      debugPrint('[ConnectionNotifier] 刷新目录树失败: $e');
    }
  }

  /// 清理资源
  void _dispose() {
    debugPrint('[ConnectionNotifier] 开始清理资源...');
    _connectivitySubscription?.cancel();
    _connectivitySubscription = null;
    _debounceTimer?.cancel();
    _debounceTimer = null;
    _toastTimer?.cancel();
    _toastTimer = null;
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    _autoReconnectManager.dispose();
    _unauthorizedController.close();
    debugPrint('[ConnectionNotifier] 清理完成');
  }

  // ============================================================================
  // 心跳检测方法
  // ============================================================================

  /// 启动心跳检测
  /// 定期检查连接是否仍然有效，及时发现 NAS/中继断开
  void _startHeartbeat() {
    // 先停止已有的心跳
    _stopHeartbeat();

    // 重置失败计数
    _heartbeatFailCount = 0;

    debugPrint(
      '[ConnectionNotifier] 启动心跳检测，间隔: ${_heartbeatInterval.inSeconds}s',
    );

    _heartbeatTimer = Timer.periodic(_heartbeatInterval, (_) {
      _performHeartbeat();
    });
    _pathPollTimer?.cancel();
    _pathPollTimer = Timer.periodic(_pathPollInterval, (_) async {
      if (state.isConnected) {
        await _updatePathsFromBridge();
      }
    });
  }

  /// 停止心跳检测
  void _stopHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    _heartbeatFailCount = 0;
    _pathPollTimer?.cancel();
    _pathPollTimer = null;
  }

  void _handleHeartbeatFailure(Object error) {
    _heartbeatFailCount++;
    debugPrint(
      '[ConnectionNotifier] 心跳检测失败: $error ($_heartbeatFailCount/$_heartbeatFailThreshold)',
    );
    if (_heartbeatFailCount >= _heartbeatFailThreshold) {
      debugPrint('[ConnectionNotifier] 心跳检测连续失败，判定连接已断开');
      _onHeartbeatFailed();
    }
  }

  /// 执行一次心跳检测
  Future<void> _performHeartbeat() async {
    // 后台状态下不进行心跳检测
    if (_isInBackground) {
      debugPrint('[ConnectionNotifier] App 在后台，跳过心跳检测');
      return;
    }

    // 未连接状态下不进行心跳检测
    if (!state.isConnected) {
      debugPrint('[ConnectionNotifier] 未连接，停止心跳检测');
      _stopHeartbeat();
      return;
    }

    // 正在连接中，跳过本次心跳
    if (_isConnecting) {
      debugPrint('[ConnectionNotifier] 正在连接中，跳过心跳检测');
      return;
    }

    debugPrint('[ConnectionNotifier] 执行心跳检测...');

    try {
      final sw = Stopwatch()..start();
      final isAlive = await _connectionManager.verifyCurrent().timeout(
        _heartbeatTimeout,
        onTimeout: () => false,
      );

      if (isAlive) {
        _heartbeatFailCount = 0;
        pathMetrics.recordHeartbeatSuccess(state.primaryPath);
        await _updatePathsFromBridge();
        debugPrint('[ConnectionNotifier] 心跳检测成功');
      } else {
        sw.stop();
        pathMetrics.recordHeartbeatFailure(state.primaryPath);
        _handleHeartbeatFailure('verify=false');
      }
    } catch (e) {
      _handleHeartbeatFailure(e);
    }
  }

  /// 心跳失败处理
  void _onHeartbeatFailed() {
    // 停止心跳
    _stopHeartbeat();

    Future.microtask(() async {
      final ok = await _attemptFailover();
      if (!ok) {
        final previousStatus = state.status;
        state = state.copyWith(
          failureReason: ConnectionFailureReason.nasOffline,
          failureDetail: 'heartbeat_failed',
        );
        _setStatus(ConnectionStatus.disconnected);
        debugPrint(
          '[ConnectionNotifier] 心跳失败，状态从 $previousStatus 变为 disconnected',
        );
        _startAutoReconnect(failureReason: ConnectionFailureReason.nasOffline);
      }
    });
  }

  Future<void> _updatePathsFromBridge() async {
    try {
      final info = await NasBridge.getConnectionInfo();
      if (info == null) return;
      final m = info as Map<dynamic, dynamic>;
      final mask = (m['AvailablePathMask'] as int?) ?? state.availablePathMask;
      final primary = (m['PrimaryPath'] as String?) ?? state.primaryPath;
      state = state.copyWith(availablePathMask: mask, primaryPath: primary);
    } catch (_) {}
  }

  Future<bool> _attemptFailover() async {
    try {
      final info = await NasBridge.getConnectionInfo();
      if (info == null) return false;
      final m = info as Map<dynamic, dynamic>;
      final connectedness = m['Connectedness'] as String?;
      if (connectedness == 'Connected' || connectedness == 'Limited') {
        final t = m['Type'] as String?;
        final mask = (m['AvailablePathMask'] as int?) ?? 0;
        final primary = t == 'direct_lan'
            ? 'direct_lan'
            : t == 'direct_holepunch'
            ? 'direct_holepunch'
            : 'relay';
        DioFactory.setBaseUrl('http://127.0.0.1:${NasBridge.proxyPort}/');
        state = state.copyWith(primaryPath: primary, availablePathMask: mask);
        _setStatus(ConnectionStatus.connectedRelay);
        return true;
      }
      final ok = await _connectionManager.relayStrategy.ensureConnectedAsBackup(
        forceReconnect: true,
      );
      if (ok) {
        DioFactory.setBaseUrl('http://127.0.0.1:${NasBridge.proxyPort}/');
        state = state.copyWith(
          primaryPath: 'relay',
          availablePathMask: state.availablePathMask | 4,
        );
        _setStatus(ConnectionStatus.connectedRelay);
        return true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }
}
