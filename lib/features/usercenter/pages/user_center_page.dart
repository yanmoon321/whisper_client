import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/connection_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../models/app_tool_item.dart';
import '../models/quick_action_item.dart';
import '../models/resource_data.dart';
import '../models/function_item.dart';
import '../providers/all_functions_page_provider.dart';
import '../widgets/app_tools_grid.dart';
import '../widgets/device_card.dart';
import '../widgets/ip_address_dialog.dart';
import '../widgets/quick_actions.dart';
import '../widgets/resource_monitor.dart';
import '../widgets/settings_drawer.dart';
import '../widgets/theme_settings_sheet.dart';

/// 用户中心主页面
///
/// 显示用户信息、设备状态、快捷操作、应用工具和资源监测
///
/// Requirements: 9.1, 9.2, 9.3
class UserCenterPage extends ConsumerStatefulWidget {
  const UserCenterPage({super.key});

  @override
  ConsumerState<UserCenterPage> createState() => _UserCenterPageState();
}

class _UserCenterPageState extends ConsumerState<UserCenterPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final connectionState = ref.watch(connectionProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFFFFFFF),
      // TODO: 测试用悬浮按钮，后续删除
      floatingActionButton: Padding(
        padding: EdgeInsets.only(bottom: 160.h),
        child: FloatingActionButton(
          mini: true,
          onPressed: () => _callNodeDiscovery(context),
          tooltip: '节点发现测试',
          child: const Icon(Icons.radar, size: 20),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 32.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: 20.h),
              // 顶部菜单区域（移除头像和用户名，仅保留菜单入口）
              Row(
                children: [
                  const Spacer(),
                  IconButton(
                    onPressed: () => _showSettingsMenu(context),
                    icon: Icon(
                      Icons.menu,
                      size: 48.w,
                      color:
                          appColors?.defaultTextColor ?? const Color(0xFF1F2329),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 40.h),
              // 设备信息卡片
              DeviceCard(
                deviceName: 'Whisper',
                onIpTap: () => _showIpAddressDialog(
                  context,
                  connectionState.currentBaseUrl,
                ),
                onRelayTap: () =>
                    _showRelayPeerIdDialog(context, connectionState.nasPeerId),
              ),
              SizedBox(height: 40.h),
              // 功能快捷入口
              QuickActions(actions: _buildQuickActionItems()),
              SizedBox(height: 40.h),
              // Tab切换区域
              _buildTabSection(context, appColors),
              SizedBox(height: 120.h), // 底部留白给底部导航栏
            ],
          ),
        ),
      ),
    );
  }

  /// 构建快捷操作项列表
  ///
  /// 使用 quickFunctionsConfigProvider 获取保存的快捷功能配置
  /// 满足需求 8.1, 8.2
  List<QuickActionItem> _buildQuickActionItems() {
    // 从 provider 获取快捷功能配置（异步）
    final quickFunctionsAsync = ref.watch(quickFunctionsConfigProvider);

    // 处理异步状态，使用默认配置作为加载中/错误时的回退
    final quickFunctions = quickFunctionsAsync.when(
      data: (functions) => functions,
      loading: () => <FunctionItem>[],
      error: (_, __) => <FunctionItem>[],
    );

    // 将 FunctionItem 转换为 QuickActionItem
    final items = quickFunctions.map((item) {
      return QuickActionItem(
        svgPath: item.svgPath,
        label: item.label,
        onTap: () => _handleFunctionTap(item.id),
      );
    }).toList();

    // 添加"全部"按钮，点击跳转到全部功能页面
    items.add(
      QuickActionItem(
        svgPath: 'assets/icons/all_apps_icon.svg',
        label: '全部',
        onTap: () => _navigateToAllFunctionsPage(),
      ),
    );

    return items;
  }

  /// 处理功能项点击
  void _handleFunctionTap(String functionId) {
    debugPrint('[UserCenterPage] 功能项点击: $functionId');
    switch (functionId) {
      case 'nas_settings':
        context.push('/nas_settings');
        break;
      case 'user':
        // 用户管理功能入口
        // 满足需求 1.1
        debugPrint('[UserCenterPage] 导航到用户管理页面');
        context.push('/user_management');
        break;
      case 'storage':
        // 存储空间管理功能入口
        debugPrint('[UserCenterPage] 导航到存储空间管理页面');
        context.push('/storage_management');
        break;
      case 'hard_disk':
      case 'network_settings':
      case 'remote_access':
        // TODO: 实现其他功能页面跳转
        break;
    }
  }

  /// 跳转到全部功能页面
  ///
  /// 返回后刷新快捷功能配置
  /// 满足需求 1.1, 8.3
  Future<void> _navigateToAllFunctionsPage() async {
    await context.push('/all_functions');
    // 返回后刷新配置
    ref.read(quickFunctionsConfigProvider.notifier).refresh();
    // 修复 bug: 退出全部功能页面后，强制重置其状态，防止下次进入时仍处于编辑模式
    ref.invalidate(allFunctionsPageProvider);
  }

  /// 构建应用工具项列表
  List<AppToolItem> _buildAppToolItems() {
    return [
      AppToolItem(
        iconPath: 'assets/application_tool/file_manager.png',
        label: '文件管理',
        onTap: () {},
      ),
      AppToolItem(
        iconPath: 'assets/application_tool/download.png',
        label: '下载',
        onTap: () =>
            context.push('/transmission', extra: {'initialTabIndex': 0}),
      ),
      AppToolItem(
        iconPath: 'assets/application_tool/backup.png',
        label: '备份',
        onTap: () => context.push('/backup'),
      ),
      AppToolItem(
        iconPath: 'assets/application_tool/album.png',
        label: '相册',
        onTap: () {},
      ),
      AppToolItem(
        iconPath: 'assets/application_tool/resource_monitor.png',
        label: '资源管理',
        onTap: () {},
      ),
      AppToolItem(
        iconPath: 'assets/application_tool/log.png',
        label: '日志',
        onTap: () {},
      ),
      AppToolItem(
        iconPath: 'assets/application_tool/recycle_bin.png',
        label: '回收站',
        onTap: () => context.push('/recycle_bin'),
      ),
      AppToolItem(
        iconPath: 'assets/application_tool/media_center.png',
        label: '影视中心',
        onTap: () {},
      ),
      AppToolItem(
        iconPath: 'assets/application_tool/app_store.png',
        label: '应用中心',
        onTap: () {},
      ),
    ];
  }

  /// Tab切换区域
  Widget _buildTabSection(BuildContext context, AppColors? appColors) {
    return Column(
      children: [
        // Tab标签
        Row(
          children: [
            _buildTabItem('应用工具', 0, appColors),
            SizedBox(width: 40.w),
            _buildTabItem('资源监测', 1, appColors),
          ],
        ),
        SizedBox(height: 32.h),
        // Tab内容
        AnimatedBuilder(
          animation: _tabController,
          builder: (context, child) {
            return _tabController.index == 0
                ? AppToolsGrid(apps: _buildAppToolItems())
                : ResourceMonitor(data: ResourceData.empty());
          },
        ),
      ],
    );
  }

  /// 构建Tab标签项
  Widget _buildTabItem(String title, int index, AppColors? appColors) {
    final isSelected = _tabController.index == index;
    return GestureDetector(
      onTap: () {
        setState(() {
          _tabController.animateTo(index);
        });
      },
      child: Text(
        title,
        style: TextStyle(
          fontSize: 32.sp,
          fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
          color: isSelected
              ? (appColors?.defaultTextColor ?? const Color(0xFF1F2329))
              : (appColors?.explainTextColor ?? const Color(0xFF6C737E)),
        ),
      ),
    );
  }

  /// 显示设置菜单
  void _showSettingsMenu(BuildContext context) {
    SettingsDrawer.show(
      context,
      onScanTap: () {
        // TODO: 扫一扫功能
      },
      onThemeTap: () {
        ThemeSettingsSheet.show(context);
      },
      onPrivacyTap: () {
        // TODO: 隐私管理
      },
      onLanguageTap: () {
        // TODO: 语言设置
      },
      onSecurityTap: () {
        // TODO: 安全设置
      },
      onVersionTap: () {
        // TODO: 版本更新
      },
      onHelpTap: () {
        // TODO: 帮助与反馈
      },
      onAboutTap: () {
        // TODO: 关于Whisper
      },
      onSwitchAccountTap: () {
        // TODO: 切换账号
      },
      onLogoutTap: () {
        ref.read(authProvider.notifier).logout();
      },
    );
  }

  /// 显示局域网IP地址弹窗
  void _showIpAddressDialog(BuildContext context, String? baseUrl) {
    if (baseUrl == null) return;
    IpAddressDialog.show(context, baseUrl: baseUrl);
  }

  /// 显示中继连接PeerID弹窗
  void _showRelayPeerIdDialog(BuildContext context, String? peerId) {
    if (peerId == null) return;
    IpAddressDialog.showRelay(context, peerId: peerId);
  }

  /// 调用节点发现接口（测试用）
  Future<void> _callNodeDiscovery(BuildContext context) async {
    try {
      final api = ref.read(connectionProvider.notifier).api;
      debugPrint('[UserCenterPage] 调用 nodeDiscovery 接口...');
      final response = await api.nodeDiscovery();
      debugPrint('[UserCenterPage] nodeDiscovery 原始响应: ${response.data}');

      // 兼容 Map 和 String 两种响应格式
      final data = api.jsonOrNull<Map<String, dynamic>>(response);
      final success = data?['success'] == true;
      final message = data?['message'] ?? response.data?.toString() ?? '已发送';

      debugPrint(
        '[UserCenterPage] nodeDiscovery 响应: success=$success, message=$message',
      );
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(success ? '节点发现已触发' : message)));
      }
    } catch (e) {
      debugPrint('[UserCenterPage] nodeDiscovery 异常: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('节点发现异常: $e')));
      }
    }
  }
}
