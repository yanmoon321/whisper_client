import 'dart:io';
import 'package:android_intent_plus/android_intent.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../../../core/services/nas/nas_api.dart';
import '../../../core/services/toast/app_toast.dart';
import '../../../core/widgets/common/imagetext_column.dart';
import '../../../core/theme/app_colors.dart'; // 导入自定义颜色文件
import 'package:nsd/nsd.dart' as nsd_service;
import 'package:flutter/services.dart'; // Uint8List
import 'package:permission_handler/permission_handler.dart';
import 'register_page.dart';

class FoundDevice {
  final String name;
  final String ip;
  final int port;
  final Map<String, Uint8List?>? txtRecord;

  const FoundDevice({
    required this.name,
    required this.ip,
    required this.port,
    this.txtRecord,
  });
}

class DeviceFindPage extends StatefulWidget {
  const DeviceFindPage({super.key});

  @override
  State<StatefulWidget> createState() => _DeviceFindPageState();
}

class _DeviceFindPageState extends State<DeviceFindPage>
    with WidgetsBindingObserver {
  bool _isScanning = false;
  String _statusText = '正在寻找同一网络下的设备...';
  List<FoundDevice> _devices = [];
  String serviceTypeDiscover = '_http._tcp';
  nsd_service.Discovery? _discovery;

  /// 是否刚从设置页面返回（用于自动重新扫描）
  bool _returnedFromSettings = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    nsd_service.enableLogging(nsd_service.LogTopic.calls);
    _startScan();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    stopDiscovery(_discovery);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // 从设置页面返回时，App 会从 paused/inactive 变为 resumed
    if (state == AppLifecycleState.resumed && _returnedFromSettings) {
      _returnedFromSettings = false;
      // 延迟一点再扫描，等待 WiFi 连接稳定
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) {
          _startScan();
        }
      });
    }
  }

  Future<void> stopDiscovery(nsd_service.Discovery? discovery) async {
    if (discovery != null) {
      await nsd_service.stopDiscovery(discovery);
    }
  }

  /// 显示 WiFi 未开启的引导对话框
  void _showWifiRequiredDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('需要开启 WiFi'),
        content: const Text(
          '扫描局域网内的 NAS 设备需要连接到 WiFi 网络。\n\n'
          '请确保您的手机已连接到与 NAS 设备相同的 WiFi 网络。',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              // 跳转到系统 WiFi 设置页面
              _openWifiSettings();
            },
            child: const Text('去设置'),
          ),
        ],
      ),
    );
  }

  /// 打开系统 WiFi 设置页面
  Future<void> _openWifiSettings() async {
    if (Platform.isAndroid) {
      // Android: 使用 android_intent_plus 打开 WiFi 设置
      try {
        _returnedFromSettings = true; // 标记即将进入设置
        const intent = AndroidIntent(action: 'android.settings.WIFI_SETTINGS');
        await intent.launch();
      } catch (e) {
        _returnedFromSettings = false;
        debugPrint('打开 WiFi 设置失败: $e');
      }
    }
    // iOS 暂不支持直接打开 WiFi 设置
  }

  Future<void> _startScan() async {
    if (_isScanning) return;

    setState(() {
      _isScanning = true;
      _statusText = '正在寻找同一网络下的设备...';
      _devices = [];
    });

    try {
      // 停止之前的扫描（如果有）
      await stopDiscovery(_discovery);

      // 检测 WiFi 状态
      final connectivityResult = await Connectivity().checkConnectivity();
      final isWifiConnected = connectivityResult.contains(
        ConnectivityResult.wifi,
      );

      if (!isWifiConnected) {
        // WiFi 未开启，显示引导对话框
        if (mounted) {
          setState(() {
            _isScanning = false;
            _statusText = '请开启 WiFi 以扫描局域网设备';
          });
          _showWifiRequiredDialog();
        }
        return;
      }

      // 请求位置权限 (Android mDNS 需要)
      if (Platform.isAndroid) {
        if (await Permission.location.request().isDenied) {
          debugPrint('Location permission denied');
          // 可以选择提示用户
        }
      }

      // 开始新的 mDNS 扫描
      // 服务类型: _nas-server._tcp (用户指定)
      _discovery = await nsd_service.startDiscovery(serviceTypeDiscover);

      _discovery!.addServiceListener((service, status) {
        if (status == nsd_service.ServiceStatus.found) {
          // Filter: 只显示名称包含 WXBNAS 的设备
          if (service.name != null && service.name!.contains('WXBNAS')) {
            debugPrint(
              '[mDNS] Found service: ${service.name} at ${service.host}:${service.port}',
            );
            // 注意：mDNS 发现的服务可能没有立即解析出 host/port，或者可能有多个地址
            // nsd 包通常会自动解析
            final ip = service.host;
            final port = service.port;
            final txtRecord = service.txt;
            //ASCII编码的txtRecord转换成字符型
            // 将 txtRecord (Map<String, Uint8List?>?) 拼接成字符串
            final txtRecordString =
                txtRecord?.entries
                    .map(
                      (e) => '${e.key}=${String.fromCharCodes(e.value ?? [])}',
                    )
                    .join(',') ??
                '';
            debugPrint('txtRecord: $txtRecordString');

            if (ip != null && port != null) {
              // 避免重复添加 (根据 IP:Port 去重)
              final existingIndex = _devices.indexWhere(
                (d) => d.ip == ip && d.port == port,
              );
              if (existingIndex == -1) {
                if (mounted) {
                  setState(() {
                    _devices.add(
                      FoundDevice(
                        name: service.name ?? 'Unknown NAS',
                        ip: ip,
                        port: port,
                        txtRecord: txtRecord, // 需要在 FoundDevice 中添加此字段
                      ),
                    );
                    _statusText = '找到${_devices.length}个设备';
                  });
                }
              }
            }
          }
        }
      });

      // 5秒后自动停止扫描动画，但保持监听？或者停止监听？
      // 通常扫描几秒后停止比较省电
      Future.delayed(const Duration(seconds: 5), () {
        if (mounted && _isScanning) {
          setState(() {
            _isScanning = false;
            if (_devices.isEmpty) {
              _statusText = '未发现设备';
            }
          });
          stopDiscovery(_discovery);
          _discovery = null;
        }
      });
    } catch (e) {
      if (!mounted) return;
      debugPrint('Scan error: $e');
      setState(() {
        _isScanning = false;
        _statusText = '扫描失败: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final screenWidth = mediaQuery.size.width;
    final screenHeight = mediaQuery.size.height;

    // 响应式横向边距，兼顾小屏
    final double horizontalPadding = screenWidth <= 360
        ? 24
        : (screenWidth <= 480 ? 28 : screenWidth * 0.12);
    // 基础间距随屏幕宽度微调

    final AppColors? appColors = AppColors.of(context);

    return Scaffold(
      appBar: AppBar(),
      // backgroundColor: Color.fromRGBO(245,245,247, 1),
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusScope.of(context).unfocus(),
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // const SizedBox(height: 12),
                ImageTextColumn(text: _statusText),

                SizedBox(height: screenHeight * 0.04),

                // 区块标题与刷新
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '局域网设备',
                      style: TextStyle(
                        color: appColors?.explainTextColor,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    IconButton(
                      tooltip: '刷新',
                      icon: const Icon(Icons.refresh),
                      onPressed: _isScanning ? null : _startScan,
                    ),
                  ],
                ),

                const SizedBox(height: 2),

                if (_isScanning && _devices.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: CircularProgressIndicator(),
                  )
                else if (_devices.isEmpty && !_isScanning)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Text(
                      '未发现设备',
                      style: TextStyle(color: Colors.black54),
                    ),
                  )
                else
                  // 在 _DeviceFindPageState.build() 的设备列表位置
                  Expanded(
                    child: Stack(
                      children: [
                        // 列表本体（保持硬裁剪）
                        ListView.builder(
                          clipBehavior: Clip.hardEdge,
                          padding: const EdgeInsets.only(top: 5, bottom: 10),
                          itemCount: _devices.length,
                          cacheExtent: 300, // 提前缓存可视区域外的内容，平滑滚动
                          itemBuilder: (context, index) {
                            final dev = _devices[index];
                            return _DeviceCard(
                              device: dev,
                              onEnter: () async {
                                // 显示加载中
                                showDialog(
                                  context: context,
                                  barrierDismissible: false,
                                  builder: (c) => const Center(
                                    child: CircularProgressIndicator(),
                                  ),
                                );

                                try {
                                  final baseUrl =
                                      'http://${dev.ip}:${dev.port}';
                                  debugPrint('Checking superuser at $baseUrl');

                                  final dio = Dio(
                                    BaseOptions(
                                      baseUrl: baseUrl,
                                      connectTimeout: const Duration(
                                        seconds: 3,
                                      ),
                                      receiveTimeout: const Duration(
                                        seconds: 3,
                                      ),
                                    ),
                                  );
                                  final api = Api(dio);

                                  final response = await api.checkSuper();
                                  debugPrint(
                                    'CheckSuper response: ${response.data}',
                                  );

                                  // 关闭加载框
                                  if (mounted && Navigator.canPop(context)) {
                                    Navigator.pop(context);
                                  }

                                  if (!mounted) return;

                                  final data = api.jsonOrNull<Map>(response);
                                  int? superuser;
                                  if (data != null) {
                                    superuser = data['superuser'];
                                  }

                                  if (superuser == 1) {
                                    // 已有超管 -> 返回 IP/Port 给登录页
                                    Navigator.pop(context, {
                                      'ip': dev.ip,
                                      'port': dev.port,
                                    });
                                  } else {
                                    // 没有超管 -> 跳转注册页
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => RegisterPage(
                                          targetIp: dev.ip,
                                          targetPort: dev.port.toString(),
                                          deviceName: dev.name,
                                        ),
                                      ),
                                    );
                                  }
                                } catch (e) {
                                  debugPrint('CheckSuper error: $e');
                                  // 关闭加载框
                                  if (mounted && Navigator.canPop(context)) {
                                    Navigator.pop(context);
                                  }
                                  if (mounted) {
                                    AppToast.error(
                                      '连接设备失败: $e',
                                      context: context,
                                    );
                                  }
                                }
                              },
                            );
                          },
                        ),

                        // 顶部淡出遮罩
                        Positioned(
                          top: 0,
                          left: 0,
                          right: 0,
                          child: IgnorePointer(
                            child: Container(
                              height: 15,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Theme.of(context).scaffoldBackgroundColor,
                                    Color.fromRGBO(245, 245, 247, 0.01),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),

                        // 底部淡出遮罩
                        Positioned(
                          bottom: 0,
                          left: 0,
                          right: 0,
                          child: IgnorePointer(
                            child: Container(
                              height: 20,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.bottomCenter,
                                  end: Alignment.topCenter,
                                  colors: [
                                    Theme.of(context).scaffoldBackgroundColor,
                                    Theme.of(context).scaffoldBackgroundColor
                                        .withValues(alpha: 0),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                // SizedBox(height: screenHeight * 0.35),
                const SizedBox(height: 40),

                Text(
                  '新设备找不到?',
                  style: TextStyle(
                    color: appColors?.explainTextColor,
                    fontSize: 14,
                  ),
                ),
                // const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    TextButton.icon(
                      onPressed: () {
                        AppToast.info('扫码查找待实现', context: context);
                      },
                      icon: const Icon(
                        Icons.qr_code_scanner,
                        color: Color(0xFF317EF9),
                      ),
                      label: const Text(
                        '扫码查找',
                        style: TextStyle(color: Color(0xFF317EF9)),
                      ),
                    ),
                    const SizedBox(width: 28),
                    TextButton.icon(
                      onPressed: () {
                        // 手动输入 IP 逻辑，暂时跳回登录页或弹出对话框
                        // Navigator.pushNamed(context, '/login');
                        AppToast.info('手动输入IP待实现', context: context);
                      },
                      icon: Icon(Icons.edit, color: appColors?.primaryBlue),
                      label: Text(
                        '手动输入IP',
                        style: TextStyle(color: appColors?.primaryBlue),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DeviceCard extends StatelessWidget {
  final FoundDevice device;
  final VoidCallback onEnter;

  const _DeviceCard({super.key, required this.device, required this.onEnter});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Color(0x12000000), // 约 7% 黑，降低模糊半径进一步减负
            blurRadius: 8,
            offset: Offset(0, 4),
            spreadRadius: -1,
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: const Color(0xFF2F343B),
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: const Icon(Icons.memory, color: Colors.white),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  device.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${device.ip}:${device.port}',
                  style: const TextStyle(fontSize: 13, color: Colors.black54),
                ),
              ],
            ),
          ),
          InkWell(
            borderRadius: BorderRadius.circular(24),
            onTap: onEnter,
            child: Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                color: Color(0xFF1F2329),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.arrow_forward, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}
