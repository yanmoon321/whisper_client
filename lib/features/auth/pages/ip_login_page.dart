import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/widgets/common/login_button.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/providers/connection_provider.dart';
import '../../../core/services/nas/nas_bridge.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/utils/error_handler.dart';
import '../../../core/services/toast/app_toast.dart';

class IPLoginPage extends ConsumerStatefulWidget {
  const IPLoginPage({super.key});

  @override
  ConsumerState<IPLoginPage> createState() => _IPLoginPageState();
}

class _IPLoginPageState extends ConsumerState<IPLoginPage> {
  final _ipController = TextEditingController();
  final _accountController = TextEditingController();
  final _passwordController = TextEditingController();
  final _ipFocus = FocusNode();
  final _accountFocus = FocusNode();
  final _passwordFocus = FocusNode();

  bool _obscurePassword = true;
  bool _showPwdHint = false;
  bool _isAgreementChecked = false;
  bool _isLoading = false;
  String? _lastAutoFilledHostHeader;

  @override
  void dispose() {
    _ipController.dispose();
    _accountController.dispose();
    _passwordController.dispose();
    _ipFocus.dispose();
    _accountFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

    // 同步从 ConnectionProvider 读取已缓存的 hostHeader（ConnectionNotifier._init 已提前加载）
    final hostHeader = ref.read(connectionProvider).currentHostHeader;
    if (hostHeader != null && hostHeader.isNotEmpty) {
      _ipController.text = hostHeader;
      _lastAutoFilledHostHeader = hostHeader;
    }
  }

  void _autoFillIpFromHostHeader(String? hostHeader) {
    if (hostHeader == null || hostHeader.isEmpty) return;
    if (_lastAutoFilledHostHeader == hostHeader) return;
    final currentText = _ipController.text.trim();
    if (currentText.isNotEmpty && currentText != _lastAutoFilledHostHeader) {
      return;
    }
    _ipController.text = hostHeader;
    _lastAutoFilledHostHeader = hostHeader;
  }

  /// 解析用户输入的连接目标（IP:Port 或 PeerID）
  ({String? ip, int? port, String? peerId}) _parseConnectionTarget() {
    final manual = _ipController.text.trim();
    if (manual.isEmpty || manual == '获取失败' || manual == '未连接到Wi-Fi') {
      return (ip: null, port: null, peerId: null);
    }
    final parts = manual.split(':');
    if (parts.length == 2) {
      return (ip: parts[0], port: int.tryParse(parts[1]), peerId: null);
    }
    if (!manual.contains('.') && manual.length >= 20) {
      return (ip: null, port: null, peerId: manual);
    }
    return (ip: null, port: null, peerId: null);
  }

  Future<void> _onLogin() async {
    if (_isLoading) return;

    if (_accountController.text.trim().isEmpty ||
        _passwordController.text.isEmpty) {
      AppToast.warning('请输入账号和密码', context: context);
      return;
    }
    if (!_isAgreementChecked) {
      AppToast.warning('请先勾选并同意用户协议', context: context);
      return;
    }

    setState(() => _isLoading = true);
    try {
      final connNotifier = ref.read(connectionProvider.notifier);
      final target = _parseConnectionTarget();

      if (target.peerId != null) {
        await connNotifier.setNasPeerId(target.peerId!);
      }

      // 1. 连接 NAS
      final result = await connNotifier.connectExplicit(
        targetIp: target.ip,
        targetPort: target.port,
      );

      if (!result.success) {
        if (!mounted) return;
        final connState = ref.read(connectionProvider);
        if (connState.failureDetail == 'no_peer_id') {
          await _showNoPeerIdDialog();
        } else {
          ErrorHandler.handle(
            Exception(result.error ?? '连接失败'),
            context: context,
          );
        }
        return;
      }

      // 2. 获取本机 PeerID
      if (NasBridge.appPeerId == null) {
        await NasBridge.getAppPeerId();
      }
      final appPeerId = NasBridge.appPeerId;
      if (appPeerId == null) throw Exception('无法获取本机 PeerID');

      // 3. 登录
      final resp = await connNotifier.api.login(
        username: _accountController.text.trim(),
        password: _passwordController.text,
        userpeerid: appPeerId,
      );

      if (resp.statusCode == 200) {
        final data = resp.data;
        final token = data['token'] as String?;
        final nasPeerId = data['naspeerid'] as String?;

        // 先保存 nasPeerId，loginSuccess 内部 refreshStorage 需要用到
        if (nasPeerId != null) {
          await connNotifier.setNasPeerId(nasPeerId);
        }
        if (token != null) {
          await ref
              .read(authProvider.notifier)
              .loginSuccess(token, _accountController.text.trim());
        }
        // GoRouter 会自动重定向到 /main
      } else if (resp.statusCode == 401) {
        if (!mounted) return;
        AppToast.error('账号或密码错误', context: context);
      } else {
        throw Exception('登录失败: ${resp.statusMessage}');
      }
    } catch (e) {
      if (!mounted) return;
      ErrorHandler.handle(e, context: context);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// 跳转设备发现页面，返回后自动填充 IP 并建立连接
  Future<void> _navigateToDeviceFind() async {
    final result = await context.push('/device_find');
    if (!mounted) return;
    if (result != null && result is Map) {
      final ip = result['ip'];
      final port = result['port'];
      if (ip != null && port != null) {
        setState(() => _ipController.text = '$ip:$port');
        final connNotifier = ref.read(connectionProvider.notifier);
        await connNotifier.setLanConnection(ip, port);
        await connNotifier.checkConnection();
      }
    }
  }

  Future<void> _showNoPeerIdDialog() {
    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('连接 NAS 失败'),
          content: const Text(
            '未配置 NAS PeerID，无法通过中继连接。请先扫描并绑定 NAS，或向管理员索取 PeerID 后录入。',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.of(ctx).pop();
                await _navigateToDeviceFind();
              },
              child: const Text('去扫描 NAS'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                FocusScope.of(context).requestFocus(_ipFocus);
              },
              child: const Text('录入 NasPeerID'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final hostHeader = ref.watch(
      connectionProvider.select((s) => s.currentHostHeader),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _autoFillIpFromHostHeader(hostHeader);
    });

    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;
    final appColors = AppColors.of(context);

    const lineColor = Color(0xFFCED3DA);
    const iconColor = Color(0xFFCED3DA);
    const hintColor = Color(0xCCB9BFC8);

    final horizontalPadding = screenWidth <= 360
        ? 24.0
        : (screenWidth <= 480 ? 28.0 : screenWidth * 0.12);
    final baseSpacing = screenWidth <= 360 ? 14.0 : 16.0;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => FocusScope.of(context).unfocus(),
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                // 上部内容
                Expanded(
                  child: SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.manual,
                    padding: EdgeInsets.symmetric(
                      horizontal: horizontalPadding,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(height: baseSpacing * 2),

                        // Image Logo
                        Center(
                          child: Image.asset(
                            'assets/images/login/imageLogo.png',
                            excludeFromSemantics: true,
                            height: screenHeight * 0.10,
                            fit: BoxFit.contain,
                          ),
                        ),

                        SizedBox(height: baseSpacing * 0.8),

                        // Font Logo
                        Center(
                          child: Image.asset(
                            'assets/images/login/fontLogo.png',
                            excludeFromSemantics: true,
                            width: screenWidth * 0.35,
                            fit: BoxFit.contain,
                          ),
                        ),

                        SizedBox(height: baseSpacing * 3),

                        // IP 输入
                        TextField(
                          controller: _ipController,
                          focusNode: _ipFocus,
                          decoration: InputDecoration(
                            prefixIcon: Padding(
                              padding: const EdgeInsets.only(
                                left: 4,
                                right: 12,
                                top: 12,
                              ),
                              child: Text(
                                "IP",
                                style: const TextStyle(
                                  color: lineColor,
                                  fontSize: 26,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            prefixIconConstraints: const BoxConstraints(
                              minWidth: 44,
                              minHeight: 44,
                            ),
                            hintText: '请输入设备IP:Port或PeerID',
                            hintStyle: const TextStyle(
                              color: hintColor,
                              fontSize: 18,
                              fontWeight: FontWeight.w500,
                            ),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.only(
                              left: 10,
                              right: 16,
                              top: 20,
                            ),
                          ),
                          style: TextStyle(
                            color: appColors?.defaultTextColor,
                            fontSize: 18,
                            fontWeight: FontWeight.w500,
                          ),
                        ),

                        SizedBox(height: baseSpacing * 1.4),

                        // 账号输入
                        TextField(
                          controller: _accountController,
                          focusNode: _accountFocus,
                          decoration: InputDecoration(
                            prefixIcon: Padding(
                              padding: const EdgeInsets.only(right: 16),
                              child: SvgPicture.asset(
                                "assets/images/login/User.svg",
                                colorFilter: const ColorFilter.mode(
                                  iconColor,
                                  BlendMode.srcIn,
                                ),
                                width: 24,
                                height: 24,
                              ),
                            ),
                            prefixIconConstraints: const BoxConstraints(
                              minWidth: 44,
                              minHeight: 44,
                            ),
                            hintText: '账号',
                            hintStyle: const TextStyle(
                              color: hintColor,
                              fontWeight: FontWeight.w500,
                            ),
                            enabledBorder: const UnderlineInputBorder(
                              borderSide: BorderSide(color: lineColor),
                            ),
                            focusedBorder: const UnderlineInputBorder(
                              borderSide: BorderSide(
                                color: lineColor,
                                width: 2.0,
                              ),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 16,
                            ),
                          ),
                          keyboardType: TextInputType.text,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [
                            AutofillHints.username,
                            AutofillHints.email,
                          ],
                          onEditingComplete: () =>
                              _passwordFocus.requestFocus(),
                        ),

                        SizedBox(height: baseSpacing * 1.4),

                        // 密码输入
                        TextField(
                          controller: _passwordController,
                          focusNode: _passwordFocus,
                          obscureText: _obscurePassword,
                          onChanged: (v) {
                            setState(() => _showPwdHint = v.length < 6);
                          },
                          decoration: InputDecoration(
                            prefixIcon: Padding(
                              padding: const EdgeInsets.only(right: 16),
                              child: SvgPicture.asset(
                                "assets/images/login/Pwd.svg",
                                colorFilter: const ColorFilter.mode(
                                  iconColor,
                                  BlendMode.srcIn,
                                ),
                                width: 24,
                                height: 24,
                              ),
                            ),
                            prefixIconConstraints: const BoxConstraints(
                              minWidth: 44,
                              minHeight: 44,
                            ),
                            hintText: '密码',
                            hintStyle: const TextStyle(
                              color: hintColor,
                              fontWeight: FontWeight.w500,
                            ),
                            enabledBorder: const UnderlineInputBorder(
                              borderSide: BorderSide(color: lineColor),
                            ),
                            focusedBorder: const UnderlineInputBorder(
                              borderSide: BorderSide(
                                color: lineColor,
                                width: 2.0,
                              ),
                            ),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                color: const Color(0xFFADB5BD),
                              ),
                              onPressed: () {
                                setState(() {
                                  _obscurePassword = !_obscurePassword;
                                });
                              },
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 16,
                            ),
                          ),
                          keyboardType: TextInputType.text,
                          textInputAction: TextInputAction.done,
                          autofillHints: const [AutofillHints.password],
                          enableSuggestions: false,
                          autocorrect: false,
                          onSubmitted: (_) => _onLogin(),
                        ),

                        const SizedBox(height: 8),

                        // 密码长度提示
                        Visibility(
                          visible: _showPwdHint,
                          maintainAnimation: true,
                          maintainState: true,
                          maintainSize: true,
                          child: const Text(
                            '你的密码必须至少包含6个字符',
                            style: TextStyle(
                              color: Color(0xFFFFC107),
                              fontSize: 14,
                            ),
                          ),
                        ),

                        SizedBox(height: baseSpacing * 1),

                        // 用户协议勾选区域
                        Padding(
                          padding: EdgeInsets.symmetric(vertical: 8.r),
                          child: Row(
                            children: [
                              // 勾选框：点击切换勾选
                              GestureDetector(
                                onTap: () {
                                  FocusScope.of(context).unfocus();
                                  setState(() {
                                    _isAgreementChecked = !_isAgreementChecked;
                                  });
                                },
                                behavior: HitTestBehavior.opaque,
                                child: Padding(
                                  padding: EdgeInsets.all(8.r),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 150),
                                    width: 48.r,
                                    height: 48.r,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: _isAgreementChecked
                                          ? Colors.blue
                                          : Colors.transparent,
                                      border: Border.all(
                                        color: _isAgreementChecked
                                            ? Colors.blue
                                            : const Color(0xFF8A94A3),
                                        width: 1,
                                      ),
                                    ),
                                    child: _isAgreementChecked
                                        ? Icon(
                                            Icons.check,
                                            size: 32.r,
                                            color: Colors.white,
                                          )
                                        : null,
                                  ),
                                ),
                              ),
                              SizedBox(width: 4.r),
                              // 协议文字：暂不响应点击
                              Text.rich(
                                TextSpan(
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: hintColor,
                                  ),
                                  children: [
                                    const TextSpan(text: '同意'),
                                    const TextSpan(
                                      text: '《用户描述协议》',
                                      style: TextStyle(color: Colors.blue),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                        SizedBox(height: baseSpacing),

                        // 登录按钮
                        LoginButton(
                          text: '登录',
                          onPressed: _isLoading ? null : _onLogin,
                        ),
                      ],
                    ),
                  ),
                ),

                // 底部：发现局域网设备
                Padding(
                  padding: EdgeInsets.only(bottom: screenHeight * 0.05, top: 8),
                  child: GestureDetector(
                    onTap: _navigateToDeviceFind,
                    child: Text.rich(
                      TextSpan(
                        style: const TextStyle(fontSize: 14, color: hintColor),
                        children: [
                          const TextSpan(text: '没有账号？'),
                          const TextSpan(
                            text: '发现局域网内设备',
                            style: TextStyle(color: Colors.blue),
                          ),
                        ],
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
