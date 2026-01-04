import 'package:dio/dio.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';
import 'package:cookie_jar/cookie_jar.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter/foundation.dart';

class DioFactory {
  static final FlutterSecureStorage _storage = const FlutterSecureStorage();
  static final CookieJar _cookieJar = CookieJar();
  static final Dio _dio = Dio();
  static bool _initialized = false;
  static VoidCallback? _onUnauthorized;
  static Future<void> Function()? _onConnectionError;
  static String _debugLabel = 'Dio';

  // 内存缓存 Token，避免每次请求都读取 SecureStorage
  static String? _cachedToken;
  static String? get token => _cachedToken;

  // App 后台状态标志，后台时禁止自动重试
  static bool _isInBackground = false;

  // 重试控制：防止无限循环
  static bool _isRetrying = false;
  static DateTime? _lastRetryTime;
  static const _retryInterval = Duration(seconds: 10); // 重试冷却时间

  /// 设置 App 后台状态
  static void setBackgroundState(bool isBackground) {
    _isInBackground = isBackground;
    debugPrint('[DioFactory] Background state: $isBackground');
  }

  /// 重置重试状态（连接成功后调用）
  static void resetRetryState() {
    _isRetrying = false;
    _lastRetryTime = null;
    debugPrint('[DioFactory] 重试状态已重置');
  }

  /// 预加载 Token 到内存 (App启动时调用)
  static Future<void> initToken() async {
    try {
      _cachedToken = await _storage.read(key: 'auth_token');
    } catch (e) {
      debugPrint('DioFactory: Failed to load token: $e');
    }
  }

  /// 设置 Token (登录成功时调用)
  static Future<void> setToken(String token) async {
    _cachedToken = token;
    await _storage.write(key: 'auth_token', value: token);
  }

  /// 清除 Token (登出时调用)
  static Future<void> clearToken() async {
    _cachedToken = null;
    await _storage.delete(key: 'auth_token');
  }

  static Dio get dio {
    if (!_initialized) {
      _dio.options.connectTimeout = const Duration(seconds: 15);
      _dio.options.receiveTimeout = const Duration(
        seconds: 120,
      ); // 2 mins for large chunks
      _dio.options.sendTimeout = const Duration(
        seconds: 120,
      ); // 2 mins for large chunks
      _dio.options.validateStatus = (status) => true;
      _dio.interceptors.add(CookieManager(_cookieJar));
      _dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) async {
            // 直接使用内存缓存的 Token
            // AuthNotifier 保证了在进入 authenticated 页面前 Token 已初始化
            if (_cachedToken != null) {
              options.headers['token'] = _cachedToken;
            }

            if (kDebugMode) {
              options.headers.forEach((key, value) {
                debugPrint(
                  '[' +
                      _debugLabel +
                      '] Header: ' +
                      key +
                      ' = ' +
                      value.toString(),
                );
              });
            }
            handler.next(options);
          },
          onResponse: (response, handler) {
            debugPrint(
              '[' +
                  _debugLabel +
                  '] rsp ' +
                  (response.statusCode?.toString() ?? '') +
                  ' ' +
                  response.requestOptions.path,
            );
            handler.next(response);
          },
          onError: (e, handler) async {
            debugPrint('[$_debugLabel] err ${e.message ?? ""}');
            if (e.response?.statusCode == 401) {
              _onUnauthorized?.call();
            }
            // 后台状态下不进行自动重试，避免循环错误
            if (_isInBackground) {
              debugPrint('[$_debugLabel] App 在后台，跳过自动重试');
              handler.next(e);
              return;
            }
            // 连接错误时的重试逻辑（带冷却时间和互斥锁）
            if (_onConnectionError != null && _isConnectionError(e.type)) {
              // 检查是否正在重试中
              if (_isRetrying) {
                debugPrint('[$_debugLabel] 已有重试进行中，跳过');
                handler.next(e);
                return;
              }
              // 检查冷却时间
              final now = DateTime.now();
              if (_lastRetryTime != null &&
                  now.difference(_lastRetryTime!) < _retryInterval) {
                debugPrint('[$_debugLabel] 重试冷却中，跳过');
                handler.next(e);
                return;
              }
              // 开始重试
              _isRetrying = true;
              _lastRetryTime = now;
              try {
                debugPrint('[$_debugLabel] 尝试重新连接...');
                await _onConnectionError!.call();
                final opts = Options(
                  method: e.requestOptions.method,
                  headers: e.requestOptions.headers,
                );
                final cloneReq = await _dio.request(
                  e.requestOptions.path,
                  options: opts,
                  data: e.requestOptions.data,
                  queryParameters: e.requestOptions.queryParameters,
                );
                _isRetrying = false;
                return handler.resolve(cloneReq);
              } catch (retryErr) {
                debugPrint('[$_debugLabel] 重试失败: $retryErr');
                _isRetrying = false;
              }
            }
            handler.next(e);
          },
        ),
      );
      _initialized = true;
    }
    return _dio;
  }

  static void setBaseUrl(String baseUrl) {
    final url = baseUrl.endsWith('/') ? baseUrl : baseUrl + '/';
    dio.options.baseUrl = url;
  }

  static void configure({
    VoidCallback? onUnauthorized,
    Future<void> Function()? onConnectionError,
    String? debugLabel,
  }) {
    _onUnauthorized = onUnauthorized;
    _onConnectionError = onConnectionError;
    if (debugLabel != null) _debugLabel = debugLabel;
  }

  static bool _isConnectionError(DioExceptionType type) {
    return type == DioExceptionType.connectionError ||
        type == DioExceptionType.sendTimeout ||
        type == DioExceptionType.receiveTimeout;
  }
}
