import 'package:dio/dio.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';
import 'package:cookie_jar/cookie_jar.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter/foundation.dart';
import '../toast/app_toast.dart';

/// 网络错误类型
enum NetworkErrorType {
  /// 无网络连接（连接状态为 disconnected）
  noConnection,

  /// 连接超时
  timeout,

  /// 服务器不可达
  unreachable,

  /// 其他错误
  other,
}

class DioFactory {
  static final FlutterSecureStorage _storage = const FlutterSecureStorage();
  static final CookieJar _cookieJar = CookieJar();
  static final Dio _dio = Dio();
  static bool _initialized = false;
  static VoidCallback? _onUnauthorized;
  static Future<void> Function(NetworkErrorType type)? _onConnectionError;
  static String _debugLabel = 'Dio';

  // 内存缓存 Token，避免每次请求都读取 SecureStorage
  static String? _cachedToken;
  static String? get token => _cachedToken;

  // App 后台状态标志，后台时禁止自动重试
  static bool _isInBackground = false;

  // 连接状态检查回调（由 ConnectionProvider 设置）
  static bool Function()? _isConnectedChecker;

  // 网络错误 Toast 防抖
  static DateTime? _lastNetworkErrorToast;
  static const _toastDebounceInterval = Duration(seconds: 3);

  // App 启动初始化窗口（在此期间不拦截请求，不显示网络错误 Toast）
  static DateTime? _initWindowEnd;
  static const _initWindowDuration = Duration(seconds: 3);

  // 重试控制：防止无限循环
  static bool _isRetrying = false;
  static DateTime? _lastRetryTime;
  static const _retryInterval = Duration(seconds: 10); // 重试冷却时间

  /// 设置连接状态检查器
  /// 由 ConnectionProvider 在初始化时调用
  static void setConnectionChecker(bool Function() checker) {
    _isConnectedChecker = checker;
  }

  /// 启动初始化窗口
  /// App 启动时调用，在窗口期内不拦截请求，不显示网络错误 Toast
  static void startInitWindow() {
    _initWindowEnd = DateTime.now().add(_initWindowDuration);
    debugPrint('[DioFactory] 启动初始化窗口，${_initWindowDuration.inSeconds}s 内不拦截请求');
  }

  /// 检查是否在初始化窗口内
  static bool get _isInInitWindow {
    if (_initWindowEnd == null) return false;
    return DateTime.now().isBefore(_initWindowEnd!);
  }

  /// 结束初始化窗口（连接成功后调用）
  static void endInitWindow() {
    _initWindowEnd = null;
    debugPrint('[DioFactory] 初始化窗口结束');
  }

  /// 检查是否已连接
  static bool get isConnected => _isConnectedChecker?.call() ?? true;

  /// 显示网络错误 Toast（带防抖）
  static void _showNetworkErrorToast(NetworkErrorType type) {
    // 初始化窗口内不显示任何网络错误 Toast，避免冷启动/热重载时的误报
    if (_isInInitWindow) {
      debugPrint('[DioFactory] 初始化窗口内，跳过网络错误 Toast: $type');
      return;
    }

    final now = DateTime.now();
    if (_lastNetworkErrorToast != null &&
        now.difference(_lastNetworkErrorToast!) < _toastDebounceInterval) {
      return; // 防抖：3秒内不重复提示
    }
    _lastNetworkErrorToast = now;

    String message;
    switch (type) {
      case NetworkErrorType.noConnection:
        message = '网络未连接';
        break;
      case NetworkErrorType.timeout:
        message = '网络连接超时';
        break;
      case NetworkErrorType.unreachable:
        message = 'NAS 不可达';
        break;
      case NetworkErrorType.other:
        message = '网络请求失败';
        break;
    }
    AppToast.error(message);
  }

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
            // 检查连接状态（跳过某些不需要检查的请求）
            // 初始化窗口内不拦截请求，让请求正常发出等待连接完成
            final skipConnectionCheck =
                options.extra['skipConnectionCheck'] == true;
            if (!skipConnectionCheck &&
                !_isInInitWindow &&
                _isConnectedChecker != null &&
                !_isConnectedChecker!()) {
              debugPrint('[$_debugLabel] 请求被拦截：网络未连接 ${options.path}');
              _showNetworkErrorToast(NetworkErrorType.noConnection);
              return handler.reject(
                DioException(
                  requestOptions: options,
                  type: DioExceptionType.connectionError,
                  message: '网络未连接',
                ),
              );
            }

            // 直接使用内存缓存的 Token
            // AuthNotifier 保证了在进入 authenticated 页面前 Token 已初始化
            if (_cachedToken != null) {
              options.headers['Authorization'] = 'Bearer $_cachedToken';
            }

            if (kDebugMode) {
              options.headers.forEach((key, value) {
                debugPrint('[$_debugLabel] Header: $key = $value');
              });
            }
            handler.next(options);
          },
          onResponse: (response, handler) {
            debugPrint(
              '[$_debugLabel] rsp ${response.statusCode ?? ""} ${response.requestOptions.path}',
            );
            handler.next(response);
          },
          onError: (e, handler) async {
            debugPrint('[$_debugLabel] err ${e.message ?? ""}');
            if (e.response?.statusCode == 401) {
              _onUnauthorized?.call();
            }

            final skipConnectionCheck =
                e.requestOptions.extra['skipConnectionCheck'] == true;
            if (skipConnectionCheck) {
              handler.next(e);
              return;
            }

            if (_isConnectionError(e.type)) {
              final errorType = _mapDioExceptionToNetworkError(e.type);
              _showNetworkErrorToast(errorType);
              if (_onConnectionError != null && !_isInBackground) {
                await _onConnectionError!.call(errorType);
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

  /// 将 DioExceptionType 映射为 NetworkErrorType
  static NetworkErrorType _mapDioExceptionToNetworkError(
    DioExceptionType type,
  ) {
    switch (type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return NetworkErrorType.timeout;
      case DioExceptionType.connectionError:
        return NetworkErrorType.unreachable;
      default:
        return NetworkErrorType.other;
    }
  }

  static void setBaseUrl(String baseUrl) {
    final url = baseUrl.endsWith('/') ? baseUrl : baseUrl + '/';
    dio.options.baseUrl = url;
  }

  static void configure({
    VoidCallback? onUnauthorized,
    Future<void> Function(NetworkErrorType type)? onConnectionError,
    String? debugLabel,
  }) {
    _onUnauthorized = onUnauthorized;
    _onConnectionError = onConnectionError;
    if (debugLabel != null) _debugLabel = debugLabel;
  }

  static bool _isConnectionError(DioExceptionType type) {
    return type == DioExceptionType.connectionError ||
        type == DioExceptionType.connectionTimeout ||
        type == DioExceptionType.sendTimeout ||
        type == DioExceptionType.receiveTimeout;
  }
}
