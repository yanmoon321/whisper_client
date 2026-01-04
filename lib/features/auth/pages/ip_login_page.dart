// import 'dart:ffi';
import 'dart:async';
import 'package:flutter/gestures.dart'; // 手势；用于协议文字点击
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // SystemUiOverlayStyle / 键盘工具
import 'package:flutter_svg/svg.dart';
import '../../../core/widgets/common/login_button.dart';
// import 'package:network_info_plus/network_info_plus.dart';
import '../../../core/theme/app_colors.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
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
  final TextEditingController _ipController = TextEditingController();
  final TextEditingController _accountController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final FocusNode _accountFocus = FocusNode();
  final FocusNode _passwordFocus = FocusNode();
  final TapGestureRecognizer _agreementTap = TapGestureRecognizer();

  bool _obscurePassword = true;
  bool _showPwdHint = false;
  bool _isAgreementChecked = false;
  bool _isLoading = false;
  // String _ipAddress = ''; // 默认空

  @override
  void dispose() {
    _ipController.dispose();
    _accountController.dispose();
    _passwordController.dispose();
    _accountFocus.dispose();
    _passwordFocus.dispose();
    _agreementTap.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    // 启用 edge-to-edge，让内容可延伸到系统状态栏和导航栏区域
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }

  // _initIPAddress 及其调用已移除

  Future<void> _onLogin() async {
    if (_isLoading) return;
    // 基础校验与反馈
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

      // 1. 使用显式连接（不检查认证状态）
      // 解析用户输入的 IP:Port（如果有）
      String? targetIp;
      int? targetPort;
      final manual = _ipController.text.trim();
      if (manual.isNotEmpty && manual != '获取失败' && manual != '未连接到Wi-Fi') {
        final parts = manual.split(':');
        if (parts.length == 2) {
          targetIp = parts[0];
          targetPort = int.tryParse(parts[1]);
        }
      }

      final result = await connNotifier.connectExplicit(
        targetIp: targetIp,
        targetPort: targetPort,
      );

      if (!result.success) {
        if (mounted) {
          // 使用 ErrorHandler 处理连接错误
          ErrorHandler.handle(
            Exception(result.error ?? '连接失败'),
            context: context,
          );
        }
        return;
      }

      // 2. 获取本机 PeerID (用于登录)
      if (NasBridge.appPeerId == null) {
        // 仅获取 ID，不强制启动 Proxy
        await NasBridge.getAppPeerId();
      }
      final appPeerId = NasBridge.appPeerId;
      if (appPeerId == null) throw Exception('无法获取本机 PeerID');

      debugPrint('开始登陆');
      debugPrint('账号: ${_accountController.text.trim()}');
      debugPrint('密码: ${_passwordController.text}');
      debugPrint('PeerID: $appPeerId');
      // 3. 登录
      final resp = await connNotifier.api.login(
        username: _accountController.text.trim(),
        password: _passwordController.text,
        userpeerid: appPeerId,
      );

      debugPrint('登录结果: $resp');
      if (resp.statusCode == 200) {
        final data = resp.data; // Dio 自动解析 JSON
        // 期望: { "message": "Login successful", "role": "superuser", "naspeerid": "...", "token": "..." }
        debugPrint('登录响应数据: $data');

        final token = data['token'] as String?;
        final nasPeerId = data['naspeerid'] as String?;
        debugPrint('解析到的 token: ${token != null ? "有" : "无"}');
        debugPrint('解析到的 nasPeerId: $nasPeerId');

        // 重要：先保存 nasPeerId，再调用 loginSuccess
        // 因为 loginSuccess 内部会调用 refreshStorage，需要用到 nasPeerId
        if (nasPeerId != null) {
          await connNotifier.setNasPeerId(nasPeerId);
          debugPrint('已保存 nasPeerId: $nasPeerId');
        } else {
          debugPrint('警告: 服务器未返回 naspeerid 字段！');
        }

        if (token != null) {
          // 使用 Riverpod 更新认证状态
          await ref
              .read(authProvider.notifier)
              .loginSuccess(token, _accountController.text.trim());
        }

        // 登录成功后，GoRouter 会自动重定向到 /main，无需手动跳转
      } else if (resp.statusCode == 401) {
        // 账号或密码错误
        AppToast.error('账号或密码错误', context: context);
      } else {
        throw Exception('登录失败: ${resp.statusMessage}');
      }
    } catch (e) {
      if (!mounted) return;
      // 使用 ErrorHandler 统一处理错误
      ErrorHandler.handle(e, context: context);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final screenSize = mediaQuery.size;
    final screenWidth = screenSize.width;
    final screenHeight = screenSize.height;

    final bool isEditing = _accountFocus.hasFocus || _passwordFocus.hasFocus;

    final AppColors? appColors = AppColors.of(context);

    // 常量化颜色，减少对象创建与重绘不确定性
    const Color lineColor = Color(0xFFCED3DA);
    const Color iconColor = Color(0xFFCED3DA);
    const Color hintColor = Color(0xCCB9BFC8); // 约等于 0.8 透明度

    // 响应式横向边距，兼顾小屏
    final double horizontalPadding = screenWidth <= 360
        ? 24
        : (screenWidth <= 480 ? 28 : screenWidth * 0.12);
    // 基础间距随屏幕宽度微调
    final double baseSpacing = screenWidth <= 360 ? 14 : 16;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        // backgroundColor: Colors.white,
        resizeToAvoidBottomInset: false,
        body: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => FocusScope.of(context).unfocus(),
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                //上部内容
                Expanded(
                  child: Stack(
                    children: [
                      SingleChildScrollView(
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.manual,
                        padding: EdgeInsets.symmetric(
                          horizontal: horizontalPadding,
                        ),
                        // .copyWith(
                        //   bottom:
                        //       MediaQuery.of(context).viewInsets.bottom , //键盘弹出时底部添加多一点空间
                        // ),
                        child: Stack(
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                AnimatedSize(
                                  duration: const Duration(milliseconds: 300),
                                  curve: Curves.easeOut,
                                  child: SizedBox(
                                    height: isEditing
                                        ? baseSpacing *
                                              2 //0.1
                                        : baseSpacing * 2,
                                  ),
                                ),
                                //logo
                                AnimatedSize(
                                  duration: const Duration(milliseconds: 200),
                                  curve: Curves.easeOut,
                                  child: SvgPicture.asset(
                                    'assets/images/login/wxb_logo.svg',
                                    excludeFromSemantics: true,
                                    height: isEditing
                                        ? screenHeight *
                                              0.085 //0.08
                                        : screenHeight * 0.085,
                                    colorFilter: ColorFilter.mode(
                                      appColors?.defaultTextColor ??
                                          Colors.black,
                                      BlendMode.srcIn,
                                    ),
                                  ),
                                ),

                                const Text(
                                  'Whisper',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 30,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),

                                SizedBox(height: baseSpacing * 3),

                                // IP 输入（左侧“IP”灰字，只有底部的线）
                                TextField(
                                  controller: _ipController,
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
                                    border: const UnderlineInputBorder(),
                                    enabledBorder: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                    disabledBorder: InputBorder.none,
                                    contentPadding: const EdgeInsets.only(
                                      left: 10,
                                      right: 16,
                                      top: 20,
                                    ),
                                  ),
                                  readOnly: false, // 允许手动输入
                                  style: TextStyle(
                                    color: appColors?.defaultTextColor,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),

                                SizedBox(height: baseSpacing * 1.4),

                                // 账号输入（左侧人形灰图标，右侧灰色“眼睛”图标），仅底部线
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
                                    border: const UnderlineInputBorder(),
                                    enabledBorder: UnderlineInputBorder(
                                      borderSide: const BorderSide(
                                        color: lineColor,
                                      ),
                                    ),
                                    focusedBorder: UnderlineInputBorder(
                                      borderSide: const BorderSide(
                                        color: lineColor,
                                        width: 2.0,
                                      ),
                                    ),

                                    // 右侧灰色“眼睛”图标（静态以还原视觉）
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

                                // 密码输入（左锁灰图标，右侧可切换显示/隐藏），仅底部线
                                TextField(
                                  controller: _passwordController,
                                  focusNode: _passwordFocus,
                                  obscureText: _obscurePassword,
                                  onChanged: (v) {
                                    setState(() {
                                      _showPwdHint = v.length < 6;
                                    });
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
                                    border: const UnderlineInputBorder(),
                                    enabledBorder: UnderlineInputBorder(
                                      borderSide: const BorderSide(
                                        color: lineColor,
                                      ),
                                    ),
                                    focusedBorder: UnderlineInputBorder(
                                      borderSide: const BorderSide(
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

                                SizedBox(height: baseSpacing * 2),

                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    SizedBox(
                                      width: 12,
                                      height: 12,
                                      child: Checkbox(
                                        value: _isAgreementChecked,
                                        shape: const CircleBorder(),
                                        side: const BorderSide(
                                          color: Color.fromARGB(
                                            255,
                                            138,
                                            148,
                                            163,
                                          ),
                                          width: 1.0,
                                        ),
                                        // fillColor: const MaterialStatePropertyAll(Colors.blue),
                                        onChanged: (bool? value) {
                                          FocusScope.of(context).unfocus();
                                          setState(() {
                                            _isAgreementChecked =
                                                value ?? false;
                                          });
                                        },
                                        materialTapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                        activeColor: Colors.blue, // 勾选后的颜色
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    RichText(
                                      text: TextSpan(
                                        style: const TextStyle(
                                          fontSize: 14,
                                          color: hintColor,
                                        ),
                                        children: [
                                          const TextSpan(text: '同意'),
                                          TextSpan(
                                            text: '《用户描述协议》',
                                            style: const TextStyle(
                                              color: Colors.blue,
                                            ),
                                            recognizer: _agreementTap
                                              ..onTap = () {
                                                ScaffoldMessenger.of(
                                                  context,
                                                ).showSnackBar(
                                                  const SnackBar(
                                                    content: Text(
                                                      '打开协议页面（待实现）',
                                                    ),
                                                  ),
                                                );
                                              },
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),

                                SizedBox(height: baseSpacing),

                                LoginButton(
                                  text: '登录', // 传入想要的文字
                                  onPressed: _isLoading
                                      ? null
                                      : () {
                                          _onLogin();
                                        },
                                ),

                                // SizedBox(height: screenHeight * 0.05),
                              ],
                            ),

                            if (_isLoading)
                              Positioned.fill(
                                child: IgnorePointer(
                                  child: Container(
                                    color: Colors.black.withOpacity(0),
                                    alignment: Alignment.center,
                                    child: const SizedBox(
                                      width: 28,
                                      height: 28,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                //底部文字
                Padding(
                  padding: EdgeInsets.only(bottom: screenHeight * 0.05, top: 8),
                  // height: screenHeight,
                  // width: screenWidth,
                  // left: 0,
                  // bottom: screenHeight * 0.01,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      RichText(
                        text: TextSpan(
                          style: const TextStyle(
                            fontSize: 14,
                            color: hintColor,
                          ),
                          children: [
                            const TextSpan(text: '没有账号？'),
                            TextSpan(
                              text: '发现局域网内设备',
                              style: const TextStyle(color: Colors.blue),
                              recognizer: _agreementTap
                                ..onTap = () async {
                                  // 正确的方式 (推入新页面)
                                  final result = await context.push(
                                    '/device_find',
                                  );
                                  if (result != null && result is Map) {
                                    final ip = result['ip'];
                                    final port = result['port'];
                                    if (ip != null && port != null) {
                                      debugPrint(
                                        'Selected device from discovery: $ip:$port',
                                      );
                                      // 1. 自动填充 IP 输入框
                                      setState(() {
                                        _ipController.text = '$ip:$port';
                                      });

                                      // 2. 设置 LAN 连接并触发检查 (使用 Riverpod Provider)
                                      // 必须 await，确保 setLanConnection 里的 _currentBaseUrl 和存储都写入完毕
                                      // 否则下面的 checkConnection 会读到空值
                                      final connNotifier = ref.read(
                                        connectionProvider.notifier,
                                      );
                                      await connNotifier.setLanConnection(
                                        ip,
                                        port,
                                      );
                                      await connNotifier.checkConnection();
                                    }
                                  }
                                },
                            ),
                          ],
                        ),
                      ),
                    ],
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
