import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/auth_provider.dart';
import '../providers/connection_provider.dart';
import '../../features/auth/pages/welcome_page.dart';
import '../../features/auth/pages/ip_login_page.dart';
import '../../features/auth/pages/device_find.dart';
import '../../features/home/pages/main_tab_page.dart';
import '../../features/usercenter/pages/user_center_page.dart';
import '../../features/usercenter/pages/all_functions_page.dart';
import '../../features/usercenter/pages/nas_settings_page.dart';
import '../../features/files/pages/recycle_bin_page.dart';
import '../../features/files/pages/file_search_page.dart';
import '../../features/files/pages/create_storage/create_storage_wizard_page.dart';
import '../../features/media_picker/pages/photo_picker_page.dart';
import '../../features/media_picker/pages/video_picker_page.dart';
import '../../features/media_picker/pages/media_upload_picker_page.dart';
import '../../features/local_file_picker/pages/local_file_picker_page.dart';
import '../../features/files/pages/transmission_page.dart';
import '../../features/user_management/pages/user_management_page.dart';
import '../../features/user_management/pages/create_user_page.dart';
import '../../features/user_management/pages/create_group_page.dart';
import '../../features/user_management/pages/user_detail_page.dart';
import '../../features/usercenter/pages/storage_management_page.dart';
import '../../features/community/pages/user_profile_page.dart';
import '../../features/community/pages/post_detail_page.dart';
import '../../features/community/pages/post_editor_page.dart';
import '../../features/community/pages/edit_profile_page.dart';
import '../../features/community/pages/community_search_page.dart';
import '../../features/community/models/post_card_data.dart';
import '../../features/backup/pages/pages.dart';

/// 全局 Navigator Key（用于 Toast 等全局 Overlay）
final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

/// 创建 iOS 风格页面（使用 CupertinoPage 的转场效果）
/// 支持：新页面从右滑入 + 旧页面向左滑出 + 边缘滑动返回手势
Page<T> _buildCupertinoPage<T>({required LocalKey key, required Widget child}) {
  return CupertinoPage<T>(key: key, child: child);
}

/// 创建搜索页面转场（原地渐入，增强沉浸感）
Page<T> _buildSearchFadePage<T>({
  required LocalKey key,
  required Widget child,
}) {
  return CustomTransitionPage<T>(
    key: key,
    child: child,
    transitionDuration: const Duration(milliseconds: 120),
    reverseTransitionDuration: const Duration(milliseconds: 100),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return FadeTransition(opacity: animation, child: child);
    },
  );
}

/// 用于通知 GoRouter 重新评估 redirect 的 Listenable
/// 避免 ref.watch 导致整个 GoRouter 重建（重建会重放 initialLocation 的 welcome 动画）
class _AuthChangeNotifier extends ChangeNotifier {
  _AuthChangeNotifier(Ref ref) {
    ref.listen(authProvider, (_, __) => notifyListeners());
    ref.listen(connectionProvider, (_, __) => notifyListeners());
  }
}

// 路由 Provider
final routerProvider = Provider<GoRouter>((ref) {
  final authChangeNotifier = _AuthChangeNotifier(ref);

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/welcome',
    debugLogDiagnostics: true,
    refreshListenable: authChangeNotifier,
    redirect: (context, state) {
      final authState = ref.read(authProvider);
      final connectionState = ref.read(connectionProvider);
      final isInitialized = authState.isInitialized;
      final isConnectionInitialized = connectionState.isInitialized;
      final authStatus = authState.status;

      final isWelcome = state.uri.toString() == '/welcome';

      // 0. Welcome 页不受 redirect 干扰，由页面自身控制导航时机
      if (isWelcome) return null;

      // 1. 如果未初始化完成，强制留在 Welcome 页
      // 登录页依赖 ConnectionProvider 恢复 hostHeader，需等待其初始化完成
      if (!isInitialized || !isConnectionInitialized) return '/welcome';

      final isLoggedIn = authStatus == AuthStatus.authenticated;
      final isLoggingIn = state.uri.toString() == '/login';
      final isDeviceFind = state.uri.toString() == '/device_find';

      // 2. 如果未登录，且不在登录页 -> 重定向到登录页
      // 允许未登录访问 /device_find
      if (!isLoggedIn && !isLoggingIn && !isDeviceFind) {
        return '/login';
      }

      // 3. 如果已登录，且在登录页 -> 重定向到主页
      if (isLoggedIn && isLoggingIn) {
        return '/main';
      }

      return null;
    },
    routes: [
      // 认证相关页面（无转场动画）
      GoRoute(
        path: '/welcome',
        builder: (context, state) => const WelcomePage(),
      ),
      GoRoute(
        path: '/login',
        pageBuilder: (context, state) => _buildCupertinoPage(
          key: state.pageKey,
          child: const IPLoginPage(),
        ),
      ),
      GoRoute(
        path: '/device_find',
        pageBuilder: (context, state) => _buildCupertinoPage(
          key: state.pageKey,
          child: const DeviceFindPage(),
        ),
      ),
      GoRoute(
        path: '/main',
        pageBuilder: (context, state) => _buildCupertinoPage(
          key: state.pageKey,
          child: const MainTabPage(),
        ),
      ),
      GoRoute(
        path: '/user_center',
        pageBuilder: (context, state) => _buildCupertinoPage(
          key: state.pageKey,
          child: const UserCenterPage(),
        ),
      ),
      GoRoute(
        path: '/file_search',
        pageBuilder: (context, state) => _buildSearchFadePage(
          key: state.pageKey,
          child: const FileSearchPage(),
        ),
      ),

      // 文件管理相关
      GoRoute(
        path: '/recycle_bin',
        pageBuilder: (context, state) => _buildCupertinoPage(
          key: state.pageKey,
          child: const RecycleBinPage(),
        ),
      ),
      GoRoute(
        path: '/transmission',
        pageBuilder: (context, state) {
          final extra = state.extra as Map<String, dynamic>? ?? {};
          final initialTabIndex = extra['initialTabIndex'] as int? ?? 1;
          return _buildCupertinoPage(
            key: state.pageKey,
            child: TransmissionPage(initialTabIndex: initialTabIndex),
          );
        },
      ),
      GoRoute(
        path: '/create_storage_wizard',
        pageBuilder: (context, state) => _buildCupertinoPage(
          key: state.pageKey,
          child: const CreateStorageWizardPage(),
        ),
      ),

      // 用户中心相关
      GoRoute(
        path: '/all_functions',
        pageBuilder: (context, state) => _buildCupertinoPage(
          key: state.pageKey,
          child: const AllFunctionsPage(),
        ),
      ),
      GoRoute(
        path: '/nas_settings',
        pageBuilder: (context, state) => _buildCupertinoPage(
          key: state.pageKey,
          child: const NasSettingsPage(),
        ),
      ),
      GoRoute(
        path: '/storage_management',
        pageBuilder: (context, state) => _buildCupertinoPage(
          key: state.pageKey,
          child: const StorageManagementPage(),
        ),
      ),

      // 媒体选择器
      GoRoute(
        path: '/photo_picker',
        pageBuilder: (context, state) {
          final extra = state.extra as Map<String, dynamic>? ?? {};
          return _buildCupertinoPage(
            key: state.pageKey,
            child: PhotoPickerPage(
              uploadPath: extra['uploadPath'] as String? ?? '',
              parentId: extra['parentId'] as int? ?? 0,
              storageUuid: extra['storageUuid'] as String? ?? '',
              storageName: extra['storageName'] as String? ?? '',
            ),
          );
        },
      ),
      GoRoute(
        path: '/video_picker',
        pageBuilder: (context, state) {
          final extra = state.extra as Map<String, dynamic>? ?? {};
          return _buildCupertinoPage(
            key: state.pageKey,
            child: VideoPickerPage(
              uploadPath: extra['uploadPath'] as String? ?? '',
              parentId: extra['parentId'] as int? ?? 0,
              storageUuid: extra['storageUuid'] as String? ?? '',
              storageName: extra['storageName'] as String? ?? '',
            ),
          );
        },
      ),
      GoRoute(
        path: '/media_picker',
        pageBuilder: (context, state) {
          final extra = state.extra as Map<String, dynamic>? ?? {};
          return _buildCupertinoPage(
            key: state.pageKey,
            child: MediaUploadPickerPage(
              uploadPath: extra['uploadPath'] as String? ?? '',
              parentId: extra['parentId'] as int? ?? 0,
              storageUuid: extra['storageUuid'] as String? ?? '',
              storageName: extra['storageName'] as String? ?? '',
            ),
          );
        },
      ),
      GoRoute(
        path: '/local_file_picker',
        pageBuilder: (context, state) {
          final extra = state.extra as Map<String, dynamic>? ?? {};
          return _buildCupertinoPage(
            key: state.pageKey,
            child: LocalFilePickerPage(
              uploadPath: extra['uploadPath'] as String? ?? '',
              parentId: extra['parentId'] as int? ?? 0,
              storageUuid: extra['storageUuid'] as String? ?? '',
              storageName: extra['storageName'] as String? ?? '',
            ),
          );
        },
      ),

      // 用户管理
      GoRoute(
        path: '/user_management',
        pageBuilder: (context, state) => _buildCupertinoPage(
          key: state.pageKey,
          child: const UserManagementPage(),
        ),
      ),
      GoRoute(
        path: '/user_management/create',
        pageBuilder: (context, state) => _buildCupertinoPage(
          key: state.pageKey,
          child: const CreateUserPage(),
        ),
      ),
      GoRoute(
        path: '/user_management/create_group',
        pageBuilder: (context, state) => _buildCupertinoPage(
          key: state.pageKey,
          child: const CreateGroupPage(),
        ),
      ),
      GoRoute(
        path: '/user_management/detail/:userId',
        pageBuilder: (context, state) {
          final userId =
              int.tryParse(state.pathParameters['userId'] ?? '') ?? 0;
          return _buildCupertinoPage(
            key: state.pageKey,
            child: UserDetailPage(userId: userId),
          );
        },
      ),

      // 社区相关
      GoRoute(
        path: '/user_profile/:username',
        pageBuilder: (context, state) {
          final username = state.pathParameters['username'] ?? '';
          return _buildCupertinoPage(
            key: state.pageKey,
            child: UserProfilePage(username: username),
          );
        },
      ),
      GoRoute(
        path: '/post_detail',
        pageBuilder: (context, state) {
          final extra = state.extra;

          // 支持两种传参方式：
          // 1) 直接传 PostCardData（社区首页等入口）
          // 2) 传 Map：{post: PostCardData, ownerUsername: String?}
          //    用于个人主页注入“当前主页归属者”上下文，详情页据此判断是否展示关注按钮。
          PostCardData? post;
          String? ownerUsername;

          if (extra is PostCardData) {
            post = extra;
          } else if (extra is Map<String, dynamic>) {
            final mappedPost = extra['post'];
            if (mappedPost is PostCardData) {
              post = mappedPost;
              ownerUsername = extra['ownerUsername'] as String?;
            }
          }

          if (post != null) {
            return _buildCupertinoPage(
              key: state.pageKey,
              child: PostDetailPage(post: post, ownerUsername: ownerUsername),
            );
          }

          // 兜底：返回错误页面
          return _buildCupertinoPage(
            key: state.pageKey,
            child: const Scaffold(body: Center(child: Text('无效的帖子数据'))),
          );
        },
      ),
      GoRoute(
        path: '/post_editor',
        pageBuilder: (context, state) => _buildCupertinoPage(
          key: state.pageKey,
          child: const PostEditorPage(),
        ),
      ),
      GoRoute(
        path: '/edit_profile',
        pageBuilder: (context, state) => _buildCupertinoPage(
          key: state.pageKey,
          child: const EditProfilePage(),
        ),
      ),
      GoRoute(
        path: '/community_search',
        pageBuilder: (context, state) => _buildSearchFadePage(
          key: state.pageKey,
          child: const CommunitySearchPage(),
        ),
      ),

      // 备份模块
      GoRoute(
        path: '/backup',
        pageBuilder: (context, state) => _buildCupertinoPage(
          key: state.pageKey,
          child: const BackupMainPage(),
        ),
      ),
      GoRoute(
        path: '/backup/add-folder',
        pageBuilder: (context, state) => _buildCupertinoPage(
          key: state.pageKey,
          child: const AddBackupFolderPage(),
        ),
      ),
      GoRoute(
        path: '/backup/folder/:folderId',
        pageBuilder: (context, state) {
          final folderId =
              int.tryParse(state.pathParameters['folderId'] ?? '') ?? 0;
          return _buildCupertinoPage(
            key: state.pageKey,
            child: BackupFolderDetailPage(folderId: folderId),
          );
        },
      ),
    ],
  );
});
