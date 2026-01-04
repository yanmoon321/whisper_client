import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app_error.dart';
import '../services/toast/app_toast.dart';
import '../widgets/error_dialog.dart';
import '../providers/connection_provider.dart';

/// 全局错误处理器
/// 统一处理错误展示逻辑
class ErrorHandler {
  /// 处理错误并展示给用户
  ///
  /// [error] 原始错误
  /// [context] BuildContext（用于显示弹窗）
  /// [onRetry] 重试回调
  /// [customMessage] 自定义消息（覆盖默认分类消息）
  static void handle(
    dynamic error, {
    BuildContext? context,
    VoidCallback? onRetry,
    String? customMessage,
  }) {
    // 分类错误
    final appError = AppErrorClassifier.classify(error);

    // 如果有自定义消息，创建新的错误对象
    final displayError = customMessage != null
        ? AppError(
            type: appError.type,
            category: appError.category,
            message: customMessage,
            suggestions: appError.suggestions,
            technicalDetail: appError.technicalDetail,
            canRetry: appError.canRetry,
            shouldAutoReconnect: appError.shouldAutoReconnect,
          )
        : appError;

    // 根据错误类型选择展示方式
    if (displayError.type == ErrorType.simple) {
      // 简单错误：Toast
      AppToast.error(displayError.message, context: context);
    } else {
      // 复杂错误：弹窗
      if (context != null) {
        ErrorDialog.show(context, displayError, onRetry: onRetry);
      } else {
        // 没有 context 时降级为 Toast
        AppToast.error(displayError.message);
      }
    }

    // 打印日志
    debugPrint(
      '[ErrorHandler] ${displayError.category.name}: ${displayError.message}',
    );
    if (displayError.technicalDetail != null) {
      debugPrint('[ErrorHandler] Detail: ${displayError.technicalDetail}');
    }
  }

  /// 处理 API 调用，自动捕获错误
  ///
  /// 使用示例:
  /// ```dart
  /// final result = await ErrorHandler.tryAsync(
  ///   () => api.createFolder(...),
  ///   context: context,
  ///   onSuccess: () => AppToast.success('创建成功'),
  /// );
  /// ```
  static Future<T?> tryAsync<T>(
    Future<T> Function() action, {
    BuildContext? context,
    VoidCallback? onSuccess,
    VoidCallback? onRetry,
    String? errorMessage,
  }) async {
    try {
      final result = await action();
      onSuccess?.call();
      return result;
    } catch (e) {
      handle(
        e,
        context: context,
        onRetry: onRetry,
        customMessage: errorMessage,
      );
      return null;
    }
  }
}

/// 操作守卫
/// 在执行操作前进行前置检查
class OperationGuard {
  final WidgetRef ref;
  final BuildContext? context;

  OperationGuard(this.ref, {this.context});

  /// 检查是否可以执行需要网络的操作
  /// 返回 true 表示可以继续，false 表示已显示错误提示
  bool canProceed({bool showToast = true}) {
    final connState = ref.read(connectionProvider);

    // 检查网络连接
    if (connState.status == ConnectionStatus.disconnected) {
      if (showToast) {
        AppToast.error('网络未连接，请检查网络设置', context: context);
      }
      return false;
    }

    // 检查是否正在连接中
    if (connState.status == ConnectionStatus.connecting) {
      if (showToast) {
        AppToast.info('正在连接中，请稍候...', context: context);
      }
      return false;
    }

    return true;
  }

  /// 检查网络并执行操作
  /// 如果网络不可用，显示提示并返回 null
  Future<T?> guardAsync<T>(Future<T> Function() action) async {
    if (!canProceed()) return null;

    try {
      return await action();
    } catch (e) {
      ErrorHandler.handle(e, context: context);
      return null;
    }
  }
}
