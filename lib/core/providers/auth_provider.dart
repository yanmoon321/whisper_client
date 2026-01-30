import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/token_payload.dart';
import '../services/network/dio_factory.dart';
import '../utils/jwt_utils.dart';
import '../../features/files/services/transfer_manager.dart';
import '../../features/community/services/user_profile_cache_service.dart';
import 'dart:async';

// ============================================================================
// 认证事件定义
// ============================================================================

/// 认证事件类型
enum AuthEventType {
  /// 登录成功
  loginSuccess,

  /// 登出
  logout,
}

/// 认证事件
class AuthEvent {
  final AuthEventType type;
  final String? username;

  const AuthEvent({required this.type, this.username});

  /// 创建登录成功事件
  factory AuthEvent.loginSuccess(String username) {
    return AuthEvent(type: AuthEventType.loginSuccess, username: username);
  }

  /// 创建登出事件
  factory AuthEvent.logout() {
    return AuthEvent(type: AuthEventType.logout);
  }
}

/// 认证事件流控制器（全局单例）
final _authEventController = StreamController<AuthEvent>.broadcast();

/// 认证事件流 Provider
/// 用于通知 ConnectionProvider 处理登录/登出事件
final authEventStreamProvider = StreamProvider<AuthEvent>((ref) {
  return _authEventController.stream;
});

// 认证状态枚举
enum AuthStatus { initial, authenticated, unauthenticated }

// 认证状态类
class AuthState {
  final AuthStatus status;
  final String? token;
  final String? username;
  final String? nickname;
  final String? avatarPath;
  final String? intro;
  final String? error;
  final bool isInitialized;
  final TokenPayload? tokenPayload;

  const AuthState({
    this.status = AuthStatus.initial,
    this.token,
    this.username,
    this.nickname,
    this.avatarPath,
    this.intro,
    this.error,
    this.isInitialized = false,
    this.tokenPayload,
  });

  /// 是否为超级管理员
  bool get isSuperuser => tokenPayload?.isSuperuser ?? false;

  /// 用户角色
  String? get role => tokenPayload?.role;

  /// 用户 ID
  int? get userId => tokenPayload?.id;

  /// WebRTC Peer ID
  String? get webrtcPeerId => tokenPayload?.webrtcPeerId;

  /// User Peer ID
  String? get userPeerId => tokenPayload?.userPeerId;

  AuthState copyWith({
    AuthStatus? status,
    String? token,
    String? username,
    String? nickname,
    String? avatarPath,
    String? intro,
    String? error,
    bool? isInitialized,
    TokenPayload? tokenPayload,
  }) {
    return AuthState(
      status: status ?? this.status,
      token: token ?? this.token,
      username: username ?? this.username,
      nickname: nickname ?? this.nickname,
      avatarPath: avatarPath ?? this.avatarPath,
      intro: intro ?? this.intro,
      error: error ?? this.error,
      isInitialized: isInitialized ?? this.isInitialized,
      tokenPayload: tokenPayload ?? this.tokenPayload,
    );
  }
}

// AuthNotifier
class AuthNotifier extends Notifier<AuthState> {
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  // Expose initialization future for testing
  late final Future<void> initialization;

  @override
  AuthState build() {
    initialization = _init();

    return const AuthState();
  }

  /// 解析 JWT Token 并返回 TokenPayload
  TokenPayload? _parseToken(String token) {
    final payload = JwtUtils.parsePayload(token);
    if (payload == null) {
      debugPrint('[AuthProvider] JWT Token 解析失败');
      return null;
    }
    return TokenPayload.fromMap(payload);
  }

  Future<void> _init() async {
    // 初始化 Token 到内存
    await DioFactory.initToken();

    // 尝试恢复会话
    final token = DioFactory.token;
    final username = await _storage.read(key: 'auth_username');

    if (token != null &&
        token.isNotEmpty &&
        username != null &&
        username.isNotEmpty) {
      // 解析 JWT Token
      final tokenPayload = _parseToken(token);

      // 恢复成功
      // 刷新 TransferManager
      ref.read(transferManagerProvider.notifier).refreshStorage(username);

      // 尝试从缓存恢复用户资料（头像、昵称、简介）
      final cachedProfile = await UserProfileCacheService.get(username);

      state = state.copyWith(
        status: AuthStatus.authenticated,
        token: token,
        username: username,
        nickname: cachedProfile?.nickname,
        avatarPath: cachedProfile?.avatar,
        intro: cachedProfile?.bio,
        isInitialized: true,
        tokenPayload: tokenPayload,
      );

      debugPrint(
        '[AuthProvider] 会话恢复成功，用户角色: ${tokenPayload?.role}, '
        '缓存资料: ${cachedProfile != null ? "有" : "无"}',
      );

      // 发布登录成功事件，通知 ConnectionProvider 触发连接
      debugPrint('[AuthProvider] 发布登录成功事件');
      _authEventController.add(AuthEvent.loginSuccess(username));
    } else {
      // 无效会话
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        isInitialized: true,
      );
    }
  }

  /// 处理 401 未授权事件（由外部调用）
  void handleUnauthorized() {
    debugPrint('[AuthProvider] 收到 401 未授权事件，触发登出');
    logout();
  }

  /// 更新用户资料元数据（头像、昵称、简介）
  ///
  /// 同时更新内存状态和本地缓存
  void updateUserProfileMeta({
    String? nickname,
    String? avatarPath,
    String? intro,
  }) {
    state = state.copyWith(
      nickname: nickname,
      avatarPath: avatarPath,
      intro: intro,
    );

    // 同步更新缓存
    final username = state.username;
    if (username != null) {
      UserProfileCacheService.save(
        username: username,
        nickname: nickname,
        avatar: avatarPath,
        bio: intro,
        peerId: state.userPeerId,
      );
    }
  }

  Future<void> loginSuccess(String token, String username) async {
    // 解析 JWT Token
    final tokenPayload = _parseToken(token);

    // 更新 DioFactory 内存缓存和存储
    await DioFactory.setToken(token);
    await _storage.write(key: 'auth_username', value: username);

    // 初始化传输中心存储 (使用 PeerID + Username 作为 key)
    ref.read(transferManagerProvider.notifier).refreshStorage(username);

    // 更新认证状态
    state = state.copyWith(
      status: AuthStatus.authenticated,
      token: token,
      username: username,
      tokenPayload: tokenPayload,
    );
    debugPrint('[AuthProvider] 认证状态已更新，用户角色: ${tokenPayload?.role}');

    // 发布登录成功事件，通知 ConnectionProvider 触发连接和刷新目录树
    debugPrint('[AuthProvider] 发布登录成功事件');
    _authEventController.add(AuthEvent.loginSuccess(username));
  }

  Future<void> logout() async {
    debugPrint('[AuthProvider] 开始登出流程');

    // 1. 发布登出事件，通知 ConnectionProvider 执行清理
    debugPrint('[AuthProvider] 发布登出事件');
    _authEventController.add(AuthEvent.logout());

    // 2. 清除 DioFactory 内存缓存和存储
    await DioFactory.clearToken();
    await _storage.delete(key: 'auth_username');

    // 3. 清除用户资料缓存
    await UserProfileCacheService.clearAll();

    // 4. 更新状态（清除 tokenPayload）
    state = AuthState(status: AuthStatus.unauthenticated, isInitialized: true);

    debugPrint('[AuthProvider] 登出完成');
  }
}

// Provider 定义
final authProvider = NotifierProvider<AuthNotifier, AuthState>(() {
  return AuthNotifier();
});
