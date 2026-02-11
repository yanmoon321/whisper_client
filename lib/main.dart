// main.dart
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter/services.dart';
import 'core/theme/app_colors.dart'; // 导入自定义颜色文件

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/router/app_router.dart';

import 'core/providers/connection_provider.dart';
import 'core/services/nas/nas_bridge.dart';
import 'core/services/transfer/foreground_transfer_service.dart';
import 'core/providers/theme_provider.dart';
import 'core/services/image/store/store_provider.dart';
import 'core/services/image/store/file_store_provider.dart';
import 'core/services/storage/storage_provider.dart';
import 'core/services/storage/migration_helper.dart';
import 'features/backup/providers/backup_coordinator.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 重置 NasBridge 状态，确保 Flutter 层与 Go 层同步
  // （处理 App 被杀死后重新启动的情况）
  NasBridge.resetState();

  // ConnectionProvider 会在首次访问时自动初始化（通过 Riverpod）
  // 不再需要手动调用 ConnectionService().init()
  // 连接检查由 AuthProvider 在会话恢复后统一触发

  // 全局启用 edge-to-edge，配合各页面的 SafeArea 实现沉浸式效果
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  // 设置系统状态栏与导航栏背景为透明，并关闭对比度强制，避免遮挡内容
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
      systemStatusBarContrastEnforced: false,
      systemNavigationBarContrastEnforced: false,
    ),
  );

  // 简易错误边界：当某个组件构建异常时展示友好提示（可接入日志上报）
  ErrorWidget.builder = (FlutterErrorDetails details) {
    // 在 MaterialApp 之外也可能触发，此时需要显式提供 Directionality
    return const Directionality(
      textDirection: TextDirection.ltr,
      child: Material(
        color: Colors.white,
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              '页面加载出现问题，请稍后重试',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.black54),
            ),
          ),
        ),
      ),
    );
  };

  // 初始化前台传输服务
  await ForegroundTransferService().init();

  // 请求通知权限（用于后台传输进度通知）
  // 在 App 启动时请求，让用户提前了解需要此权限
  await ForegroundTransferService().requestNotificationPermissionOnStartup();

  // 执行 Hive -> Drift 一次性迁移
  // 迁移失败不阻塞启动，允许丢弃旧数据并继续运行
  final migrationStatus = await MigrationHelper.performMigration();
  debugPrint('[Main] 存储迁移状态: $migrationStatus');

  // 创建 ProviderContainer，用于在 Widget 树外访问 Provider
  final container = ProviderContainer();

  // 初始化缓存存储（SQLite/Drift）- 图片缓存
  // 这是 Store 的唯一绑定点，未来替换实现只需修改 store_provider.dart
  await initializeCacheStore(container);
  await initializeFileImageCacheStore(container);

  // 初始化应用存储（SQLite/Drift）- 传输任务、搜索历史
  // 这是应用级存储的唯一绑定点，未来替换实现只需修改 storage_provider.dart
  await initializeAppStorage(container);

  // 注册应用生命周期监听，通过 ProviderContainer 访问 connectionProvider
  final appLifecycleObserver = AppLifecycleObserver(container);
  WidgetsBinding.instance.addObserver(appLifecycleObserver);

  runApp(UncontrolledProviderScope(container: container, child: const MyApp()));
}

/// 监听应用生命周期，确保热重载/退出时停止 Go 节点
/// 同时处理 App 从后台恢复时的连接检查
/// 通过 ProviderContainer 访问 connectionProvider（满足需求 4.5）
class AppLifecycleObserver extends WidgetsBindingObserver {
  final ProviderContainer _container;
  DateTime? _pausedAt; // 记录进入后台的时间
  static const _backgroundTimeout = Duration(minutes: 5); // 后台超时阈值

  AppLifecycleObserver(this._container);

  /// 获取 ConnectionNotifier
  ConnectionNotifier get _connectionNotifier =>
      _container.read(connectionProvider.notifier);

  /// 停止备份模块的所有轮询
  ///
  /// App 进入后台时调用，避免后台持续轮询消耗资源
  /// 满足需求 12.4
  void _stopBackupPolling() {
    try {
      // 检查 backupCoordinatorProvider 是否已初始化
      // 如果用户从未进入备份模块，Provider 可能未被创建
      if (_container.exists(backupCoordinatorProvider)) {
        _container.read(backupCoordinatorProvider.notifier).stopAllPolling();
        debugPrint('[Main] 已停止备份模块轮询');
      }
    } catch (e) {
      // 静默处理异常，避免影响其他生命周期处理
      debugPrint('[Main] 停止备份轮询时出错: $e');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    debugPrint('[Main] App lifecycle changed: $state');

    switch (state) {
      case AppLifecycleState.resumed:
        // App 从后台恢复
        debugPrint('[Main] App resumed, checking connection...');

        // 通知 ConnectionProvider 恢复前台
        _connectionNotifier.onAppResumed();

        // ConnectionProvider 会在首次访问时自动初始化
        // 不再需要手动调用 init()

        // 检查后台时长，如果超过阈值则强制重新连接
        final wasInBackgroundTooLong =
            _pausedAt != null &&
            DateTime.now().difference(_pausedAt!) > _backgroundTimeout;
        _pausedAt = null;

        if (wasInBackgroundTooLong) {
          debugPrint(
            '[Main] App was in background too long, forcing reconnect...',
          );
          // 强制重新评估连接（可能中继已断开）
          _connectionNotifier.connectExplicit();
        } else {
          // 正常检查连接
          _connectionNotifier.checkConnection();
        }
        break;

      case AppLifecycleState.paused:
        // App 进入后台，记录时间并通知 ConnectionProvider
        debugPrint('[Main] App paused');
        _pausedAt = DateTime.now();
        _connectionNotifier.onAppPaused();

        // 停止备份模块的所有轮询，避免后台持续轮询消耗资源
        // 满足需求 12.4
        _stopBackupPolling();
        break;

      case AppLifecycleState.detached:
        // App 被销毁
        // 注意：不要在这里调用 dispose()，因为：
        // 1. 如果进程被杀死，内存会自动释放
        // 2. 如果是热重启，dispose() 会导致单例状态异常
        // Android 的 onDestroy() 会处理 Go 节点的清理
        debugPrint('[Main] App detached');
        break;

      case AppLifecycleState.inactive:
        // App 处于非活动状态（如来电、分屏等），通常不需要处理
        debugPrint('[Main] App inactive');
        break;

      case AppLifecycleState.hidden:
        // App 被隐藏（iOS 多任务切换器中），通常不需要处理
        debugPrint('[Main] App hidden');
        break;
    }
  }
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final themeModeState = ref.watch(themeModeProvider);

    // 定义你的主色调
    const Color primaryColor = Color(0xFF5980E5);
    // 定义你的页面背景色（与 AppColors.scaffoldBackground 保持一致）
    const Color scaffoldBackgroundColor = Color(0xFFFFFFFF);
    return ScreenUtilInit(
      designSize: const Size(786, 1704),
      minTextAdapt: true,
      splitScreenMode: true,
      // useInheritedMediaQuery: false,
      builder: (_, __) {
        return MaterialApp.router(
          routerConfig: router,
          title: 'NAS App',
          debugShowCheckedModeBanner: false, // 隐藏右上角的 Debug 标签
          // 根据当前主题动态设置系统UI样式，保持导航栏透明与图标可读性
          builder: (context, child) {
            final isDark = Theme.of(context).brightness == Brightness.dark;
            final overlayStyle = SystemUiOverlayStyle(
              statusBarColor: Colors.transparent,
              systemNavigationBarColor: Colors.transparent,
              systemNavigationBarDividerColor: Colors.transparent,
              systemStatusBarContrastEnforced: false,
              systemNavigationBarContrastEnforced: false,
              statusBarIconBrightness: isDark
                  ? Brightness.light
                  : Brightness.dark,
              statusBarBrightness: isDark
                  ? Brightness.dark
                  : Brightness.light, // iOS
              systemNavigationBarIconBrightness: isDark
                  ? Brightness.light
                  : Brightness.dark,
            );
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: overlayStyle,
              child: child!,
            );
          },
          theme: ThemeData(
            // 使用系统默认字体，避免加载大体积字体文件导致启动慢
            extensions: const <ThemeExtension<dynamic>>[lightAppColors],

            // 1. 设置颜色方案 (Color Scheme)
            colorScheme: ColorScheme.fromSeed(
              seedColor: primaryColor, // 基于一个种子颜色生成一套和谐的颜色
              brightness: Brightness.light, // 亮色主题
            ),
            // 2. 设置 Scaffold 的默认背景色
            scaffoldBackgroundColor: scaffoldBackgroundColor,

            // 3. 设置 AppBar 的默认样式
            appBarTheme: const AppBarTheme(
              backgroundColor: scaffoldBackgroundColor, // 默认背景色
              foregroundColor: Colors.black, // 默认前景/图标颜色
              scrolledUnderElevation: 0, //移除滚动时的阴影效果
              elevation: 0, // 默认无阴影
              surfaceTintColor: Colors.transparent,
              iconTheme: IconThemeData(
                color: Colors.black,
                size: 24,
              ), // 返回按钮等图标的样式
              titleTextStyle: TextStyle(
                // 标题文字样式
                color: Colors.black,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            // 4. 设置 TextButton 的默认样式
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: primaryColor, // 文本和图标的默认颜色
                textStyle: const TextStyle(
                  fontWeight: FontWeight.w500,
                  fontSize: 16,
                ),
              ),
            ),

            // 5. 设置 IconButton 的默认样式
            iconButtonTheme: IconButtonThemeData(
              style: IconButton.styleFrom(
                foregroundColor: const Color(0xFF333333), // 默认图标颜色 (用于刷新按钮)
              ),
            ),

            // 全局禁用 InkWell 的 splash 和 highlight 效果
            splashColor: Colors.transparent,
            highlightColor: Colors.transparent,
            splashFactory: NoSplash.splashFactory,

            useMaterial3: true,
          ),
          darkTheme: ThemeData(
            // 深色主题
            useMaterial3: true,
            brightness: Brightness.dark,
            // 使用系统默认字体
            // 设置颜色方案
            colorScheme: ColorScheme.fromSeed(
              seedColor: primaryColor,
              brightness: Brightness.dark,
            ),
            scaffoldBackgroundColor: const Color(0xFF1C1F22),
            // 全局禁用 InkWell 的 splash 和 highlight 效果
            splashColor: Colors.transparent,
            highlightColor: Colors.transparent,
            splashFactory: NoSplash.splashFactory,
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: Colors.white,
                textStyle: const TextStyle(
                  fontWeight: FontWeight.w500,
                  fontSize: 16,
                ),
              ),
            ),
            // 设置 IconButton 的默认样式（与亮色主题一致）
            iconButtonTheme: IconButtonThemeData(
              style: IconButton.styleFrom(foregroundColor: Colors.white),
            ),
            appBarTheme: const AppBarTheme(
              backgroundColor: Color(0xFF1C1F22),
              foregroundColor: Colors.white,
              elevation: 0,
              scrolledUnderElevation: 0,
              surfaceTintColor: Colors.transparent,
              iconTheme: IconThemeData(color: Colors.white, size: 24),
              titleTextStyle: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            extensions: const <ThemeExtension<dynamic>>[darkAppColors],
          ),

          themeMode: themeModeState.themeMode, // 由 ThemeModeProvider 控制
        );
      },
    );
  }
}
