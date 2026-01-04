import 'package:dio/dio.dart';

/// 错误类型枚举
enum ErrorType {
  /// 简单错误 - 只显示 Toast
  simple,

  /// 复杂错误 - 显示详情弹窗
  complex,
}

/// 错误分类
enum ErrorCategory {
  network, // 网络层错误
  p2p, // P2P 层错误
  api, // API 层错误
  auth, // 认证错误
  business, // 业务错误
  system, // 系统错误
}

/// 应用错误模型
class AppError {
  /// 错误类型（简单/复杂）
  final ErrorType type;

  /// 错误分类
  final ErrorCategory category;

  /// 用户友好的消息
  final String message;

  /// 操作建议列表（复杂错误时显示）
  final List<String>? suggestions;

  /// 技术详情（复杂错误时可复制）
  final String? technicalDetail;

  /// 是否可重试
  final bool canRetry;

  /// 是否需要自动重连
  final bool shouldAutoReconnect;

  const AppError({
    required this.type,
    required this.category,
    required this.message,
    this.suggestions,
    this.technicalDetail,
    this.canRetry = false,
    this.shouldAutoReconnect = false,
  });

  /// 简单错误工厂方法
  factory AppError.simple(String message, {ErrorCategory? category}) {
    return AppError(
      type: ErrorType.simple,
      category: category ?? ErrorCategory.business,
      message: message,
    );
  }

  /// 复杂错误工厂方法（群晖风格）
  factory AppError.complex({
    required String message,
    required ErrorCategory category,
    List<String>? suggestions,
    String? technicalDetail,
    bool canRetry = false,
    bool shouldAutoReconnect = false,
  }) {
    return AppError(
      type: ErrorType.complex,
      category: category,
      message: message,
      suggestions: suggestions,
      technicalDetail: technicalDetail,
      canRetry: canRetry,
      shouldAutoReconnect: shouldAutoReconnect,
    );
  }

  /// 生成可复制的错误信息
  String get copyableInfo {
    final buffer = StringBuffer();
    buffer.writeln('错误: $message');
    if (technicalDetail != null) {
      buffer.writeln('详情: $technicalDetail');
    }
    buffer.writeln('时间: ${DateTime.now().toIso8601String()}');
    return buffer.toString();
  }
}

/// 错误分类器
/// 将各种异常转换为用户友好的 AppError
class AppErrorClassifier {
  /// 分类错误
  static AppError classify(dynamic error) {
    final errorStr = error.toString().toLowerCase();

    // ========================================
    // P2P 层错误（优先检查）
    // ========================================

    // 中继预留失效
    if (errorStr.contains('no reservation') || errorStr.contains('204')) {
      return AppError.complex(
        message: '连接已断开',
        category: ErrorCategory.p2p,
        suggestions: ['设备已开机', '网络连接正常', '稍后重试'],
        technicalDetail: _extractDetail(error, 'no reservation'),
        canRetry: true,
        shouldAutoReconnect: true,
      );
    }

    // 找不到目标节点
    if (errorStr.contains('no good addresses') ||
        errorStr.contains('no active dial')) {
      return AppError.complex(
        message: '无法找到 NAS 设备',
        category: ErrorCategory.p2p,
        suggestions: ['设备已开机并联网', '设备与手机在同一网络', 'NAS 服务正常运行'],
        technicalDetail: _extractDetail(error, 'no good addresses'),
        canRetry: true,
        shouldAutoReconnect: true,
      );
    }

    // 协议不支持
    if (errorStr.contains('protocol') && errorStr.contains('not supported')) {
      return AppError.complex(
        message: 'NAS 版本不兼容',
        category: ErrorCategory.p2p,
        suggestions: ['更新 NAS 固件到最新版本', '更新 App 到最新版本'],
        technicalDetail: _extractDetail(error, 'protocol not supported'),
        canRetry: false,
      );
    }

    // 连接被限流
    if (errorStr.contains('dial backoff')) {
      return AppError.complex(
        message: '连接过于频繁',
        category: ErrorCategory.p2p,
        suggestions: ['等待几秒后重试'],
        technicalDetail: _extractDetail(error, 'dial backoff'),
        canRetry: true,
      );
    }

    // 流被重置
    if (errorStr.contains('stream reset') ||
        errorStr.contains('connection reset')) {
      return AppError.complex(
        message: '连接被中断',
        category: ErrorCategory.p2p,
        suggestions: ['检查网络稳定性', '重试操作'],
        technicalDetail: _extractDetail(error, 'stream reset'),
        canRetry: true,
      );
    }

    // ========================================
    // 网络层错误
    // ========================================

    if (error is DioException) {
      return _classifyDioError(error);
    }

    // 通用网络错误关键词
    if (errorStr.contains('socketexception') ||
        errorStr.contains('connection refused') ||
        errorStr.contains('network is unreachable')) {
      return AppError.complex(
        message: '网络连接失败',
        category: ErrorCategory.network,
        suggestions: ['检查 WiFi 或移动数据是否开启', '检查网络信号强度', '尝试切换网络'],
        technicalDetail: _extractDetail(error, 'network error'),
        canRetry: true,
      );
    }

    // ========================================
    // 未知错误
    // ========================================

    return AppError.complex(
      message: '操作失败',
      category: ErrorCategory.system,
      suggestions: ['稍后重试', '如问题持续，请联系客服'],
      technicalDetail: error.toString(),
      canRetry: true,
    );
  }

  /// 分类 Dio 错误
  static AppError _classifyDioError(DioException error) {
    // 先检查错误消息中是否包含 P2P 相关错误
    final errorMsg = error.message?.toLowerCase() ?? '';
    final responseData = error.response?.data?.toString().toLowerCase() ?? '';
    final combinedError = '$errorMsg $responseData';

    if (combinedError.contains('no reservation') ||
        combinedError.contains('no good addresses') ||
        combinedError.contains('no active dial')) {
      return classify(error.message ?? error.toString());
    }

    // 超时错误
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return AppError.complex(
          message: '连接超时',
          category: ErrorCategory.network,
          suggestions: ['检查网络连接', 'NAS 设备可能响应较慢', '稍后重试'],
          technicalDetail: 'timeout: ${error.type.name}',
          canRetry: true,
        );

      case DioExceptionType.connectionError:
        return AppError.complex(
          message: '无法连接到服务器',
          category: ErrorCategory.network,
          suggestions: ['检查网络连接', '确认 NAS 设备已开机', '检查防火墙设置'],
          technicalDetail: error.message,
          canRetry: true,
          shouldAutoReconnect: true,
        );

      case DioExceptionType.badResponse:
        return _classifyHttpStatus(error);

      case DioExceptionType.cancel:
        return AppError.simple('操作已取消');

      default:
        return AppError.complex(
          message: '网络请求失败',
          category: ErrorCategory.network,
          suggestions: ['检查网络连接', '稍后重试'],
          technicalDetail: error.message,
          canRetry: true,
        );
    }
  }

  /// 分类 HTTP 状态码错误
  static AppError _classifyHttpStatus(DioException error) {
    final statusCode = error.response?.statusCode;
    final responseData = error.response?.data;

    // 尝试从响应中提取业务错误消息
    String? bizMessage;
    if (responseData is Map) {
      bizMessage =
          responseData['message'] as String? ??
          responseData['msg'] as String? ??
          responseData['error'] as String?;
    }

    switch (statusCode) {
      case 400:
        return AppError.simple(
          bizMessage ?? '请求参数错误',
          category: ErrorCategory.api,
        );

      case 401:
        return AppError.simple('登录已过期，请重新登录', category: ErrorCategory.auth);

      case 403:
        return AppError.simple(
          bizMessage ?? '没有权限执行此操作',
          category: ErrorCategory.auth,
        );

      case 404:
        return AppError.simple(
          bizMessage ?? '请求的资源不存在',
          category: ErrorCategory.api,
        );

      case 409:
        return AppError.simple(
          bizMessage ?? '资源冲突',
          category: ErrorCategory.business,
        );

      case 500:
      case 502:
      case 503:
        return AppError.complex(
          message: 'NAS 服务异常',
          category: ErrorCategory.api,
          suggestions: ['NAS 服务可能正在重启', '稍后重试', '检查 NAS 运行状态'],
          technicalDetail: 'HTTP $statusCode',
          canRetry: true,
        );

      default:
        return AppError.complex(
          message: bizMessage ?? '请求失败',
          category: ErrorCategory.api,
          suggestions: ['稍后重试'],
          technicalDetail: 'HTTP $statusCode',
          canRetry: true,
        );
    }
  }

  /// 提取错误详情
  static String _extractDetail(dynamic error, String fallback) {
    if (error is Exception) {
      return error.toString();
    }
    return error?.toString() ?? fallback;
  }
}
