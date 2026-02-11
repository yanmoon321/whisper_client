import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/connection_provider.dart';

/// 启动欢迎页：蓝色全屏 → 镜头拉远 → 露出白底 + 吉祥物 + 文字 → 直接跳转登录页
class WelcomePage extends ConsumerStatefulWidget {
  const WelcomePage({super.key});

  @override
  ConsumerState<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends ConsumerState<WelcomePage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleAnim;
  late final Animation<double> _contentOpacityAnim;
  bool _hasNavigated = false;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );

    // 吉祥物缩放：从 50x 缩小到 1x（模拟镜头拉远）
    _scaleAnim = Tween<double>(begin: 50.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.7, curve: Curves.easeOutCubic),
      ),
    );

    // 文字和底部装饰：20%~100% 淡入
    _contentOpacityAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.2, 1.0, curve: Curves.easeIn),
      ),
    );

    // 动画结束后尝试导航
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _tryNavigate();
      }
    });

    _controller.forward();
  }

  /// 动画播完 + auth 初始化完成后导航
  void _tryNavigate() {
    if (_hasNavigated || !mounted) return;
    if (!_controller.isCompleted) return;

    final authState = ref.read(authProvider);
    final connectionState = ref.read(connectionProvider);
    if (!authState.isInitialized) return;
    if (!connectionState.isInitialized) return;

    _hasNavigated = true;
    if (authState.status == AuthStatus.authenticated) {
      context.go('/main');
    } else {
      context.go('/login');
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 监听 auth 初始化完成，如果动画已播完则立即导航
    ref.listen<AuthState>(authProvider, (_, next) {
      if (next.isInitialized) _tryNavigate();
    });
    ref.listen(connectionProvider, (_, next) {
      if (next.isInitialized) _tryNavigate();
    });

    final size = MediaQuery.of(context).size;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        body: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return Stack(
              fit: StackFit.expand,
              children: [
                // 第一层：渐变底色（白色 → #F5F5F7）
                Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.white, Color(0xFFF5F5F7)],
                      stops: [0.0, 0.85],
                    ),
                  ),
                ),

                // 第二层：顶部背景装饰（随文字一起淡入）
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: Opacity(
                    opacity: _contentOpacityAnim.value,
                    child: Image.asset(
                      'assets/images/welcome/Group1285.png',
                      width: size.width,
                      fit: BoxFit.fitWidth,
                    ),
                  ),
                ),

                // 第三层：Logo 横排（淡入，位置调整到上方）
                Positioned(
                  top: size.height * 0.18,
                  left: 0,
                  right: 0,
                  child: Opacity(
                    opacity: _contentOpacityAnim.value,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // imageLogo 在左，不要太大
                        Image.asset(
                          'assets/images/login/imageLogo.png',
                          height: 40,
                          fit: BoxFit.contain,
                        ),
                        const SizedBox(width: 10),
                        // fontLogo 在右
                        Image.asset(
                          'assets/images/login/fontLogo.png',
                          height: 28,
                          fit: BoxFit.contain,
                        ),
                      ],
                    ),
                  ),
                ),

                // 第四层：底部圆弧装饰（淡入）
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Opacity(
                    opacity: _contentOpacityAnim.value,
                    child: Image.asset(
                      'assets/images/welcome/welcomeArc.png',
                      width: size.width,
                      fit: BoxFit.fitWidth,
                    ),
                  ),
                ),

                // 第五层：脚底阴影（动画结束时淡入）
                Positioned(
                  bottom: size.height * 0.11,
                  right: 70,
                  child: Opacity(
                    opacity: (_controller.value < 0.8)
                        ? 0.0
                        : ((_controller.value - 0.8) / 0.2).clamp(0.0, 1.0),
                    child: Image.asset(
                      'assets/images/welcome/welcomeShadow.png',
                      width: size.width * 0.55,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),

                // 第六层：吉祥物（缩放动画）
                Positioned(
                  bottom: size.height * 0.19,
                  right: 20,
                  child: Transform.scale(
                    scale: _scaleAnim.value,
                    alignment: Alignment.bottomCenter,
                    child: Image.asset(
                      'assets/images/welcome/welcomeLogo.png',
                      width: size.width * 0.6,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
