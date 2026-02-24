import 'package:flutter/material.dart';
import '../../router/app_router.dart';

/// Toast 类型
enum ToastType { success, error, warning, info }

/// Toast 配置
class _ToastConfig {
  final Color backgroundColor;
  final Color textColor;
  final Color iconColor;
  final IconData icon;

  const _ToastConfig({
    required this.backgroundColor,
    required this.textColor,
    required this.iconColor,
    required this.icon,
  });
}

/// 全局 Toast 服务
/// 使用 Overlay 实现，不依赖第三方库
class AppToast {
  static OverlayEntry? _currentEntry;
  static bool _isShowing = false;

  /// 获取 Toast 配置
  static _ToastConfig _getConfig(ToastType type) {
    switch (type) {
      case ToastType.success:
        return const _ToastConfig(
          backgroundColor: Colors.white,
          textColor: Color(0xFF1F2937),
          iconColor: Color(0xFF16A34A),
          icon: Icons.check_circle_outline,
        );
      case ToastType.error:
        return const _ToastConfig(
          backgroundColor: Colors.white,
          textColor: Color(0xFF1F2937),
          iconColor: Color(0xFFDC2626),
          icon: Icons.error_outline,
        );
      case ToastType.warning:
        return const _ToastConfig(
          backgroundColor: Colors.white,
          textColor: Color(0xFF1F2937),
          iconColor: Color(0xFFD97706),
          icon: Icons.warning_amber_outlined,
        );
      case ToastType.info:
        return const _ToastConfig(
          backgroundColor: Colors.white,
          textColor: Color(0xFF1F2937),
          iconColor: Color(0xFF2563EB),
          icon: Icons.info_outline,
        );
    }
  }

  /// 显示成功 Toast
  static void success(String message, {BuildContext? context}) {
    _show(message, ToastType.success, context: context);
  }

  /// 显示错误 Toast
  static void error(String message, {BuildContext? context}) {
    _show(message, ToastType.error, context: context);
  }

  /// 显示警告 Toast
  static void warning(String message, {BuildContext? context}) {
    _show(message, ToastType.warning, context: context);
  }

  /// 显示信息 Toast
  static void info(String message, {BuildContext? context}) {
    _show(message, ToastType.info, context: context);
  }

  /// 内部显示方法
  static void _show(
    String message,
    ToastType type, {
    BuildContext? context,
    Duration duration = const Duration(seconds: 2),
  }) {
    // 获取 Overlay
    final overlay = _getOverlay(context);
    if (overlay == null) {
      debugPrint('[AppToast] 无法获取 Overlay，消息: $message');
      return;
    }

    // 如果已有 Toast 显示，先移除
    _dismiss();

    final config = _getConfig(type);

    _currentEntry = OverlayEntry(
      builder: (context) => _ToastWidget(
        message: message,
        config: config,
        onDismiss: _dismiss,
        duration: duration,
      ),
    );

    _isShowing = true;
    overlay.insert(_currentEntry!);
  }

  /// 获取 Overlay
  static OverlayState? _getOverlay(BuildContext? context) {
    if (context != null) {
      return Overlay.of(context);
    }
    // 使用全局 rootNavigatorKey 获取 Overlay
    final navigatorState = rootNavigatorKey.currentState;
    if (navigatorState != null) {
      return navigatorState.overlay;
    }
    return null;
  }

  /// 关闭当前 Toast
  static void _dismiss() {
    if (_currentEntry != null && _isShowing) {
      _currentEntry?.remove();
      _currentEntry = null;
      _isShowing = false;
    }
  }
}

/// Toast Widget
class _ToastWidget extends StatefulWidget {
  final String message;
  final _ToastConfig config;
  final VoidCallback onDismiss;
  final Duration duration;

  const _ToastWidget({
    required this.message,
    required this.config,
    required this.onDismiss,
    required this.duration,
  });

  @override
  State<_ToastWidget> createState() => _ToastWidgetState();
}

class _ToastWidgetState extends State<_ToastWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));

    _controller.forward();

    // 自动消失
    Future.delayed(widget.duration, () {
      if (mounted) {
        _controller.reverse().then((_) {
          widget.onDismiss();
        });
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 24,
      right: 24,
      top: 0,
      bottom: 0,
      child: IgnorePointer(
        child: Center(
          child: SlideTransition(
            position: _slideAnimation,
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: Material(
                color: Colors.transparent,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: widget.config.backgroundColor,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: const Color(0x14000000),
                        width: 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.12),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          widget.config.icon,
                          color: widget.config.iconColor,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            widget.message,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: widget.config.textColor,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              height: 1.2,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
