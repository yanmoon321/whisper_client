import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/nas/nas_bridge.dart';
import '../../../core/providers/connection_provider.dart';
import '../../../core/widgets/common/login_button.dart';
import '../../../core/utils/error_handler.dart';
import '../../../core/services/toast/app_toast.dart';
// import '../../../core/theme/app_colors.dart';
// import 'package:flutter_svg/flutter_svg.dart';

class RegisterPage extends ConsumerStatefulWidget {
  final String targetIp;
  final String targetPort;
  final String deviceName;

  const RegisterPage({
    super.key,
    required this.targetIp,
    required this.targetPort,
    required this.deviceName,
  });

  @override
  ConsumerState<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends ConsumerState<RegisterPage> {
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;

  Future<void> _register() async {
    final username = _usernameController.text.trim();
    final password = _passwordController.text;

    if (username.isEmpty || password.isEmpty) {
      AppToast.warning('请输入用户名和密码', context: context);
      return;
    }

    setState(() => _isLoading = true);

    try {
      // 确保 Go Host 已启动以获取本机 PeerID
      if (NasBridge.appPeerId == null) {
        debugPrint('[Register] Starting Go Host to get PeerID...');
        await NasBridge.startLibp2p();
      }

      final appPeerId = NasBridge.appPeerId;
      if (appPeerId == null || appPeerId.isEmpty) {
        throw Exception('无法获取本机PeerID');
      }

      // 1. 先设置为 LAN 连接模式，以便 ConnectionProvider 知道 Base URL
      final connNotifier = ref.read(connectionProvider.notifier);
      await connNotifier.setLanConnection(
        widget.targetIp,
        int.parse(widget.targetPort),
      );

      // 2. 调用 API
      final response = await connNotifier.api.adminRegister(
        username: username,
        password: password,
        userpeerid: appPeerId,
      );

      if (response.statusCode == 200 && response.data != null) {
        final data = response.data; // Dio 自动解析 JSON
        // {"message": "超级用户创建成功", "naspeerid": "..."}
        final nasPeerId = data['naspeerid'] as String?;

        if (nasPeerId != null && nasPeerId.isNotEmpty) {
          // 注册成功后，再更新全局状态
          await connNotifier.setLanConnection(
            widget.targetIp,
            int.parse(widget.targetPort),
          );
          await connNotifier.setNasPeerId(nasPeerId);

          if (!mounted) return;
          AppToast.success('注册成功！请登录', context: context);

          // 返回登录页
          Navigator.of(context).popUntil(ModalRoute.withName('/login'));
        } else {
          throw Exception('返回数据缺少 naspeerid');
        }
      } else if (response.statusCode == 409) {
        // 用户已存在
        AppToast.error('该设备已注册过管理员', context: context);
      } else {
        throw Exception('注册失败: ${response.statusMessage}');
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('注册超级管理员'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          padding: EdgeInsets.zero,
          iconSize: 24,
          icon: const Icon(
            Icons.arrow_back_ios_new,
            color: Colors.black,
            size: 24,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        titleTextStyle: const TextStyle(
          color: Colors.black,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '注册设备: ${widget.deviceName}',
              style: const TextStyle(fontSize: 16, color: Colors.grey),
            ),
            Text(
              'IP: ${widget.targetIp}:${widget.targetPort}',
              style: const TextStyle(fontSize: 14, color: Colors.grey),
            ),
            const SizedBox(height: 40),

            TextField(
              controller: _usernameController,
              decoration: const InputDecoration(
                labelText: '用户名',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.person),
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              decoration: InputDecoration(
                labelText: '密码',
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.lock),
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscurePassword ? Icons.visibility_off : Icons.visibility,
                  ),
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                ),
              ),
            ),
            const SizedBox(height: 40),

            SizedBox(
              width: double.infinity,
              child: LoginButton(
                text: _isLoading ? '注册中...' : '立即注册',
                onPressed: _isLoading ? null : _register,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
