import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/theme/app_colors.dart';

/// 通用错误状态组件
///
/// 显示错误信息和重试按钮，可在各列表组件中复用
/// 满足需求 2.3, 3.4, 7.4, 12.2
class ErrorStateWidget extends StatelessWidget {
  /// 错误信息
  final String message;

  /// 重试回调
  final VoidCallback? onRetry;

  /// 错误图标（可选，默认为 error_outline）
  final IconData? icon;

  /// 图标颜色（可选，默认为红色）
  final Color? iconColor;

  /// 重试按钮文本（可选，默认为"重试"）
  final String? retryText;

  /// 是否使用卡片样式（带背景和圆角）
  final bool useCardStyle;

  /// 是否使用水平边距
  final bool useHorizontalMargin;

  const ErrorStateWidget({
    super.key,
    required this.message,
    this.onRetry,
    this.icon,
    this.iconColor,
    this.retryText,
    this.useCardStyle = true,
    this.useHorizontalMargin = true,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final effectiveIconColor = iconColor ?? Colors.red.shade400;

    Widget content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // 错误图标
        Icon(
          icon ?? Icons.error_outline,
          size: 64.r,
          color: effectiveIconColor,
        ),
        SizedBox(height: 16.h),
        // 错误信息
        // 注意：只显示服务器返回的消息，不包含本地调试信息
        // 满足需求 13.3
        Text(
          message,
          style: TextStyle(
            fontSize: 28.sp,
            color: appColors?.explainTextColor ?? const Color(0xFF6C737E),
          ),
          textAlign: TextAlign.center,
        ),
        // 重试按钮
        if (onRetry != null) ...[
          SizedBox(height: 24.h),
          TextButton(
            onPressed: onRetry,
            child: Text(retryText ?? '重试', style: TextStyle(fontSize: 28.sp)),
          ),
        ],
      ],
    );

    // 应用卡片样式
    if (useCardStyle) {
      content = Container(
        padding: EdgeInsets.symmetric(vertical: 32.h, horizontal: 24.w),
        decoration: BoxDecoration(
          color: appColors?.cardBackground ?? Colors.white,
          borderRadius: BorderRadius.circular(24.r),
        ),
        child: content,
      );
    }

    // 应用水平边距
    if (useHorizontalMargin) {
      content = Padding(
        padding: EdgeInsets.symmetric(horizontal: 32.w),
        child: content,
      );
    }

    return content;
  }
}

/// 网络错误状态组件
///
/// 专门用于网络错误的显示，保留已有数据并提供重试
/// 满足需求 12.2
class NetworkErrorStateWidget extends StatelessWidget {
  /// 错误信息
  final String message;

  /// 重试回调
  final VoidCallback? onRetry;

  const NetworkErrorStateWidget({
    super.key,
    required this.message,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return ErrorStateWidget(
      message: message,
      onRetry: onRetry,
      icon: Icons.wifi_off_outlined,
      iconColor: Colors.orange,
      retryText: '点击重试',
    );
  }
}

/// 空状态组件
///
/// 显示空数据状态，可自定义图标和提示文本
class EmptyStateWidget extends StatelessWidget {
  /// 主提示文本
  final String message;

  /// 副提示文本（可选）
  final String? subMessage;

  /// 图标（可选）
  final IconData? icon;

  /// 图标颜色（可选）
  final Color? iconColor;

  /// 是否使用卡片样式
  final bool useCardStyle;

  /// 是否使用水平边距
  final bool useHorizontalMargin;

  const EmptyStateWidget({
    super.key,
    required this.message,
    this.subMessage,
    this.icon,
    this.iconColor,
    this.useCardStyle = true,
    this.useHorizontalMargin = true,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final effectiveIconColor =
        iconColor ?? appColors?.hintText ?? const Color(0xFFBBBFC4);

    Widget content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // 图标
        Icon(
          icon ?? Icons.inbox_outlined,
          size: 64.r,
          color: effectiveIconColor,
        ),
        SizedBox(height: 16.h),
        // 主提示文本
        Text(
          message,
          style: TextStyle(
            fontSize: 28.sp,
            color: appColors?.hintText ?? const Color(0xFFBBBFC4),
          ),
          textAlign: TextAlign.center,
        ),
        // 副提示文本
        if (subMessage != null) ...[
          SizedBox(height: 8.h),
          Text(
            subMessage!,
            style: TextStyle(
              fontSize: 24.sp,
              color: appColors?.hintText ?? const Color(0xFFBBBFC4),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ],
    );

    // 应用卡片样式
    if (useCardStyle) {
      content = Container(
        padding: EdgeInsets.symmetric(vertical: 48.h),
        decoration: BoxDecoration(
          color: appColors?.cardBackground ?? Colors.white,
          borderRadius: BorderRadius.circular(24.r),
        ),
        child: Center(child: content),
      );
    }

    // 应用水平边距
    if (useHorizontalMargin) {
      content = Padding(
        padding: EdgeInsets.symmetric(horizontal: 32.w),
        child: content,
      );
    }

    return content;
  }
}

/// 加载中状态组件
///
/// 显示加载中状态
class LoadingStateWidget extends StatelessWidget {
  /// 是否使用卡片样式
  final bool useCardStyle;

  /// 是否使用水平边距
  final bool useHorizontalMargin;

  const LoadingStateWidget({
    super.key,
    this.useCardStyle = true,
    this.useHorizontalMargin = true,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    Widget content = const Center(child: CircularProgressIndicator());

    // 应用卡片样式
    if (useCardStyle) {
      content = Container(
        padding: EdgeInsets.symmetric(vertical: 48.h),
        decoration: BoxDecoration(
          color: appColors?.cardBackground ?? Colors.white,
          borderRadius: BorderRadius.circular(24.r),
        ),
        child: content,
      );
    }

    // 应用水平边距
    if (useHorizontalMargin) {
      content = Padding(
        padding: EdgeInsets.symmetric(horizontal: 32.w),
        child: content,
      );
    }

    return content;
  }
}
