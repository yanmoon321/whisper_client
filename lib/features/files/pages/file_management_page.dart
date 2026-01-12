import 'package:flutter/material.dart' hide ConnectionState;
import 'package:go_router/go_router.dart';
import '../widgets/file_management/file_search_bar.dart';
import '../widgets/file_management/quick_actions_bar.dart';
import '../widgets/file_management/file_control_bar.dart';
import '../widgets/file_management/selection_top_bar.dart';

import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/theme/app_colors.dart';
import '../models/file_node.dart';

import '../widgets/browser/file_list.dart';
import '../widgets/browser/file_grid.dart';
import '../widgets/common/file_detail_sheet.dart';
import '../widgets/common/create_folder_sheet.dart';
import '../widgets/common/file_more_menu.dart';
import 'folder_browser_page.dart';
import '../widgets/dialogs/create_storage_prompt_dialog.dart';
import '../../../core/widgets/common/add_card.dart';
import '../../../core/widgets/common/app_bar_icon_button.dart';
import '../../../core/services/nas/nas_bridge.dart';

import '../widgets/file_management/selection_bottom_bar.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/file_browser_provider.dart';
import '../services/transfer_manager.dart';
import '../models/transfer_task.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/connection_provider.dart';
import '../../../core/providers/connection/connection_state_extension.dart';
import '../data/repositories/file_repository.dart';
import '../../../core/services/toast/app_toast.dart';
import '../../../core/utils/error_handler.dart';
import 'package:permission_handler/permission_handler.dart';

// ============================================================================
// [DEBUG] 传输进度调试 - 测试完成后删除此 import
// ============================================================================
import '../../../core/providers/nas_msg_provider.dart';

class FileManagementPage extends ConsumerStatefulWidget {
  final bool showCreateFolderOnLoad;
  const FileManagementPage({super.key, this.showCreateFolderOnLoad = false});

  @override
  ConsumerState<FileManagementPage> createState() => _FileManagementPageState();
}

class _FileManagementPageState extends ConsumerState<FileManagementPage> {
  final TextEditingController _folderNameCtrl = TextEditingController();

  List<Map<String, dynamic>> _volumes = [];
  int _selectedLocation = 0;
  bool _createSheetOpening = false;
  bool _loadingChildren = false;
  ConnectionStatus? _lastConnectionStatus;

  @override
  void initState() {
    super.initState();
    // 延迟执行，避免在 widget tree building 时修改 provider
    Future.microtask(() => _initStorage());
  }

  @override
  void dispose() {
    _folderNameCtrl.dispose();
    super.dispose();
  }

  /// 处理连接状态变化（由 ref.listen 触发）
  void _onConnectionStatusChanged(
    ConnectionState? previous,
    ConnectionState next,
  ) {
    final status = next.status;

    final authState = ref.read(authProvider);
    if (authState.status != AuthStatus.authenticated) {
      debugPrint('[FileManagementPage] 未登录，忽略连接状态变化');
      if (_lastConnectionStatus != null &&
          _lastConnectionStatus != ConnectionStatus.disconnected) {
        // 清除 Provider 状态
        ref.read(fileBrowserProvider.notifier).updateNodes([]);
      }
      _lastConnectionStatus = status;
      return;
    }

    if (_lastConnectionStatus != status &&
        (status == ConnectionStatus.connectedLan ||
            status == ConnectionStatus.connectedRelay)) {
      debugPrint(
        '[FileManagementPage] Connection status changed to $status, refreshing...',
      );

      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted && !_loadingChildren) {
          _loadChildren();
        }
      });
    }

    _lastConnectionStatus = status;
  }

  Future<void> _initStorage() async {
    List<Map<String, dynamic>> vols = NasBridge.deriveStoragesFromTree(
      NasBridge.dirTree ?? [],
    );

    // 如果从目录树获取不到存储空间，且当前已连接，再从接口获取
    if (vols.isEmpty) {
      final connectionState = ref.read(connectionProvider);
      if (!connectionState.isConnected) {
        debugPrint('[FileManagementPage] 未连接 NAS，跳过从接口获取存储空间（避免启动时打 NAS 接口）');
      } else {
        try {
          final api = ref.read(connectionProvider.notifier).api;
          final res = await api.getStorageInfo();
          final jb = api.jsonOrNull<Map<String, dynamic>>(res);
          if ((res.statusCode ?? 0) == 200 &&
              jb != null &&
              jb['data'] is List) {
            final storages = (jb['data'] as List).cast<Map<String, dynamic>>();
            if (storages.isNotEmpty) {
              vols = storages;
              debugPrint(
                '[FileManagementPage] initStorage: got ${vols.length} volumes from API',
              );
            }
          }
        } catch (e) {
          debugPrint('[FileManagementPage] initStorage: API error: $e');
        }
      }
    }

    if (mounted) {
      setState(() {
        _volumes = vols;
        _selectedLocation = 0;
      });
    }

    debugPrint(
      '[FileManagementPage] initStorage: ${_volumes.length} volumes found',
    );

    await _loadChildren();

    if (mounted && widget.showCreateFolderOnLoad) {
      await Future.delayed(const Duration(milliseconds: 100));
      _openCreateSheet();
    }
  }

  Future<void> _loadChildren() async {
    if (_loadingChildren) {
      debugPrint(
        '[FileManagementPage] _loadChildren already in progress, skipping',
      );
      return;
    }

    _loadingChildren = true;

    try {
      // 使用 FileBrowserProvider 加载节点
      await ref
          .read(fileBrowserProvider.notifier)
          .loadNodes(parentId: 0, path: '/');
    } finally {
      _loadingChildren = false;
    }
  }

  void _enterSelectionMode(FileNode? initialNode) {
    ref.read(fileBrowserProvider.notifier).enterSelectionMode(initialNode);
  }

  void _exitSelectionMode() {
    ref.read(fileBrowserProvider.notifier).exitSelectionMode();
  }

  void _toggleNodeSelection(FileNode node) {
    ref.read(fileBrowserProvider.notifier).toggleSelection(node);
  }

  void _handleLongPress(FileNode node) {
    final state = ref.read(fileBrowserProvider);
    if (!state.isSelectionMode) {
      _enterSelectionMode(node);
    }
  }

  void _selectAll() {
    final state = ref.read(fileBrowserProvider);
    if (state.selectedIds.length == state.nodes.length) {
      ref.read(fileBrowserProvider.notifier).deselectAll();
    } else {
      ref.read(fileBrowserProvider.notifier).selectAll();
    }
  }

  Future<void> _refreshDirTree() async {
    await ref.read(fileBrowserProvider.notifier).refreshDirTree();
  }

  Future<void> _reloadFromCache() async {
    await ref.read(fileBrowserProvider.notifier).reloadCurrentDirectory();
  }

  Future<void> _deleteSelected() async {
    final state = ref.read(fileBrowserProvider);
    if (state.selectedIds.isEmpty) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('删除文件'),
        content: const Text('可在回收站中找回已删除的文件'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('确认删除', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    debugPrint('Deleting nodeids: ${state.selectedIds.toList()}');

    final success = await ref
        .read(fileBrowserProvider.notifier)
        .deleteSelected();

    if (mounted) {
      if (success) {
        AppToast.success(
          '已移至回收站 ${state.selectedIds.length} 项',
          context: context,
        );
      } else {
        AppToast.error('删除失败', context: context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // 使用 select 精确监听需要的字段，减少不必要的重建
    final isSelectionMode = ref.watch(
      fileBrowserProvider.select((s) => s.isSelectionMode),
    );
    final selectedIds = ref.watch(
      fileBrowserProvider.select((s) => s.selectedIds),
    );
    final nodes = ref.watch(fileBrowserProvider.select((s) => s.nodes));
    final isLoading = ref.watch(fileBrowserProvider.select((s) => s.isLoading));
    final isGridMode = ref.watch(
      fileBrowserProvider.select((s) => s.isGridMode),
    );
    final sortConfig = ref.watch(
      fileBrowserProvider.select((s) => s.sortConfig),
    );
    final currentPath = ref.watch(
      fileBrowserProvider.select((s) => s.currentPath),
    );

    // 监听连接状态变化
    ref.listen<ConnectionState>(connectionProvider, _onConnectionStatusChanged);

    // 监听认证状态变化，登录成功后刷新文件列表
    ref.listen<AuthState>(authProvider, (previous, next) {
      if (previous?.status != AuthStatus.authenticated &&
          next.status == AuthStatus.authenticated) {
        debugPrint('[FileManagementPage] 登录成功，刷新文件列表...');
        Future.delayed(const Duration(milliseconds: 300), () {
          if (mounted && !_loadingChildren) {
            _initStorage();
          }
        });
      }
    });

    // 监听上传任务完成，自动刷新文件列表
    ref.listen<List<TransferTask>>(transferManagerProvider, (previous, next) {
      final prevCompleted =
          previous
              ?.where((t) => t.status == TransferStatus.completed)
              .map((e) => e.id)
              .toSet() ??
          {};

      for (final task in next) {
        if (task.status == TransferStatus.completed &&
            !prevCompleted.contains(task.id)) {
          if (task.targetPath == currentPath ||
              task.targetPath == currentPath.substring(1) ||
              task.targetPath.isEmpty && currentPath == '/') {
            debugPrint('[FileManagementPage] 更新成功，刷新...');
            _reloadFromCache();
            break;
          }
        }
      }
    });

    final double topPadding = MediaQuery.of(context).viewPadding.top;

    return PopScope(
      canPop: !isSelectionMode,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && isSelectionMode) {
          _exitSelectionMode();
        }
      },
      child: Stack(
        children: [
          SafeArea(
            bottom: false,
            child: Scaffold(
              resizeToAvoidBottomInset: false,
              // extendBody: true,
              appBar: AppBar(
                title: Text(
                  '文件',
                  style: TextStyle(
                    fontSize: 48.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                elevation: 0,
                actions: [
                  AppBarActions(
                    items: [
                      AppBarActionItem(
                        svgAsset: "assets/icons/add_circle_icon.svg",
                        onTap: _showAddMenu,
                      ),
                      AppBarActionItem(
                        svgAsset: "assets/icons/transmission_icon.svg",
                        onTap: () {
                          context.push('/transmission');
                        },
                      ),
                    ],
                  ),
                ],
              ),
              body: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: () {
                  FocusManager.instance.primaryFocus?.unfocus();
                  if (isSelectionMode) {
                    _exitSelectionMode();
                  }
                },
                child: Padding(
                  padding: EdgeInsets.only(top: 30.h, right: 30.w, left: 30.w),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const FileSearchBar(),
                      SizedBox(height: 46.h),
                      const QuickActionsBar(),
                      SizedBox(height: 63.h),
                      FileControlBar(
                        isGridMode: isGridMode,
                        onModeChange: (mode) {
                          ref
                              .read(fileBrowserProvider.notifier)
                              .setViewMode(mode);
                        },
                        onSelectTap: () {
                          if (nodes.isNotEmpty) {
                            _enterSelectionMode(null);
                          }
                        },
                        sortConfig: sortConfig,
                        onSortChanged: (config) {
                          ref
                              .read(fileBrowserProvider.notifier)
                              .setSortConfig(config);
                        },
                      ),
                      SizedBox(height: 16.h),
                      Expanded(
                        child: isLoading
                            ? const Center(child: CircularProgressIndicator())
                            : RefreshIndicator(
                                onRefresh: _refreshDirTree,
                                child: nodes.isEmpty
                                    ? ListView(children: const [_EmptyState()])
                                    : (isGridMode
                                          ? FileGrid(
                                              files: nodes,
                                              onOpen: _openNode,
                                              isSelectionMode: isSelectionMode,
                                              selectedIds: selectedIds,
                                              onSelectionChanged:
                                                  _toggleNodeSelection,
                                              onSelectionModeExit:
                                                  _exitSelectionMode,
                                              onLongPress: _handleLongPress,
                                              onMoreTap: _showFileMoreMenu,
                                            )
                                          : FileList(
                                              files: nodes,
                                              onOpen: _openNode,
                                              isSelectionMode: isSelectionMode,
                                              selectedIds: selectedIds,
                                              onSelectionChanged:
                                                  _toggleNodeSelection,
                                              onSelectionModeExit:
                                                  _exitSelectionMode,
                                              onLongPress: _handleLongPress,
                                              onMoreTap: _showFileMoreMenu,
                                            )),
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SelectionTopBar(
            isSelectionMode: isSelectionMode,
            selectedCount: selectedIds.length,
            topPadding: topPadding,
            onCancel: _exitSelectionMode,
            onSelectAll: _selectAll,
          ),
          SelectionBottomBar(
            isSelectionMode: isSelectionMode,
            selectedCount: selectedIds.length,
            selectedFiles: nodes
                .where((n) => selectedIds.contains(n.nodeid))
                .toList(),
            onDelete: _deleteSelected,
            onCopy: null,
            onMove: null,
            onDownload: null,
          ),
          // ================================================================
          // [DEBUG] 传输进度调试悬浮按钮 - 测试完成后删除此代码块
          // ================================================================
          _DebugTransferProgressFab(),
        ],
      ),
    );
  }

  Future<void> _pickAndUploadFile() async {
    debugPrint('[FileManagementPage] _pickAndUploadFile called');
    if (_volumes.isEmpty) {
      debugPrint('[FileManagementPage] No volumes found');
      if (mounted) {
        AppToast.warning('请先连接 NAS 或创建存储空间', context: context);
      }
      return;
    }

    // 融合三种权限获取方式，降级兼容
    bool granted = false;

    // 1. 先尝试 storage 权限（阿里云盘方式，弹窗体验好）
    final storageStatus = await Permission.storage.request();
    if (storageStatus.isGranted) {
      granted = true;
      debugPrint('[Permission] storage 权限已授予');
    }

    // 2. 如果 storage 失败，尝试媒体权限（Android 13+ 细分权限）
    if (!granted) {
      final mediaResults = await [
        Permission.photos,
        Permission.videos,
        Permission.audio,
      ].request();
      granted = mediaResults.values.any((s) => s.isGranted);
      if (granted) {
        debugPrint('[Permission] 媒体权限已授予');
      }
    }

    // 3. 如果还是失败，请求 manageExternalStorage（百度网盘方式，跳设置页）
    if (!granted) {
      final manageStatus = await Permission.manageExternalStorage.request();
      granted = manageStatus.isGranted;
      if (granted) {
        debugPrint('[Permission] manageExternalStorage 权限已授予');
      }
    }

    if (!granted) {
      if (mounted) {
        AppToast.warning('未授予文件访问权限', context: context);
      }
      return;
    }

    final vol = _volumes[_selectedLocation];
    final storageUuid =
        (vol['uuid'] as String?) ??
        (vol['devpath'] as String?) ??
        (vol['name'] as String?) ??
        '';

    final storageName = (vol['name'] as String?) ?? 'unknown_storage';
    final currentPath = ref.read(fileBrowserProvider).currentPath;

    context.push(
      '/local_file_picker',
      extra: {
        'uploadPath': currentPath,
        'parentId': 0,
        'storageUuid': storageUuid,
        'storageName': storageName,
      },
    );
  }

  void _showFileMoreMenu(FileNode node) {
    FileMoreMenu.show(
      context,
      node,
      onDetails: () => _openDetails(node),
      onRename: null,
      onCopy: null,
      onMove: null,
      onDelete: () => _deleteSingleNode(node),
    );
  }

  Future<void> _deleteSingleNode(FileNode node) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('删除文件'),
        content: const Text('可在回收站中找回已删除的文件'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('确认删除', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final repository = ref.read(fileRepositoryProvider);
      // 移至回收站而非彻底删除
      final success = await repository.moveNodesToRecycleBin(
        [node.nodeid],
        [node],
      );

      if (mounted) {
        if (success) {
          AppToast.success('已移至回收站 "${node.name}"', context: context);
          await _loadChildren();
        } else {
          AppToast.error('删除失败', context: context);
        }
      }
    } catch (e) {
      debugPrint('Delete error: $e');
      if (mounted) {
        ErrorHandler.handle(e, context: context);
      }
    }
  }

  void _showAddMenu() {
    final browserState = ref.read(fileBrowserProvider);
    final isRootPath = browserState.currentPath == '/';

    // 根目录下只能新建文件夹，不能上传
    final items = isRootPath
        ? [
            AddMenuItem(
              icon: Icons.create_new_folder_outlined,
              label: '新建文件夹',
              onTap: _openCreateSheet,
            ),
          ]
        : [
            AddMenuItem(
              icon: Icons.cloud_upload_outlined,
              label: '上传文件',
              onTap: _pickAndUploadFile,
            ),
            AddMenuItem(
              icon: Icons.photo_library_outlined,
              label: '上传图片',
              onTap: _openPhotoPicker,
            ),
            AddMenuItem(
              icon: Icons.video_library_outlined,
              label: '上传视频',
              onTap: _openVideoPicker,
            ),
            AddMenuItem(
              icon: Icons.create_new_folder_outlined,
              label: '新建文件夹',
              onTap: _openCreateSheet,
            ),
          ];

    showAddActionMenu(context, items: items);
  }

  /// 获取上传所需的存储信息
  Map<String, dynamic>? _getUploadParams() {
    if (_volumes.isEmpty) {
      debugPrint('[FileManagementPage] No volumes found');
      if (mounted) {
        AppToast.warning('请先连接 NAS 或创建存储空间', context: context);
      }
      return null;
    }

    final vol = _volumes[_selectedLocation];
    final storageUuid =
        (vol['uuid'] as String?) ??
        (vol['devpath'] as String?) ??
        (vol['name'] as String?) ??
        '';
    final storageName = (vol['name'] as String?) ?? 'unknown_storage';
    final currentPath = ref.read(fileBrowserProvider).currentPath;

    return {
      'uploadPath': currentPath,
      'parentId': 0,
      'storageUuid': storageUuid,
      'storageName': storageName,
    };
  }

  /// 打开图片选择器
  void _openPhotoPicker() {
    final params = _getUploadParams();
    if (params == null) return;
    context.push('/photo_picker', extra: params);
  }

  /// 打开视频选择器
  void _openVideoPicker() {
    final params = _getUploadParams();
    if (params == null) return;
    context.push('/video_picker', extra: params);
  }

  Future<void> _openCreateSheet() async {
    if (_createSheetOpening) return;
    _createSheetOpening = true;
    try {
      debugPrint('[FileManagementPage] _openCreateSheet: Checking storage...');

      // 从接口获取存储空间列表
      List<Map<String, dynamic>> storages = [];
      try {
        final api = ref.read(connectionProvider.notifier).api;
        final res = await api.getStorageInfo();
        final jb = api.jsonOrNull<Map<String, dynamic>>(res);
        if ((res.statusCode ?? 0) == 200 && jb != null) {
          storages = ((jb['data'] as List?) ?? const <dynamic>[])
              .cast<Map<String, dynamic>>();
        }
      } catch (e) {
        // 网络请求失败（DioFactory 已统一提示），直接返回
        debugPrint('[FileManagementPage] _openCreateSheet: API error: $e');
        return;
      }

      debugPrint(
        '[FileManagementPage] _openCreateSheet: ${storages.length} storages found',
      );
      if (!mounted) return;

      // 没有存储空间，提示创建
      if (storages.isEmpty) {
        final goCreate = await CreateStoragePromptDialog.show(context);
        if (!mounted) return;
        if (goCreate == true) {
          await context.push('/create_storage_wizard');
        }
        return;
      }

      // 默认使用第一个存储空间
      final firstStorage = storages.first;
      final storagename = (firstStorage['name'] as String?) ?? '';
      final uuid = (firstStorage['uuid'] as String?) ?? '';

      if (storagename.isEmpty || uuid.isEmpty) {
        if (mounted) {
          AppToast.error('存储空间信息不完整，无法创建', context: context);
        }
        return;
      }

      // 显示新建文件夹弹窗（不显示位置选择）
      _folderNameCtrl.clear();
      final result = await CreateFolderSheet.show(
        context,
        initialLocation: 0,
        requireLocation: false,
        locationsData: const [],
      );
      if (result == null) return;
      if (!mounted) return;

      debugPrint(
        'FileManagementPage:createFolder storagename=$storagename uuid=$uuid',
      );
      final netOk = await NasBridge.waitLibp2pReady(
        timeout: const Duration(seconds: 3),
      );
      debugPrint('[FileManagementPage] netOk=$netOk');
      if (!netOk) {
        if (mounted) {
          AppToast.error('网络未就绪或连接已断开，请稍后重试', context: context);
        }
        return;
      }

      // 使用 FileBrowserProvider 创建文件夹
      final currentUsername = ref.read(authProvider).username ?? '';
      final success = await ref
          .read(fileBrowserProvider.notifier)
          .createFolder(
            dirname: result.name,
            storagename: storagename,
            uuid: uuid,
            parentid: 0,
            username: currentUsername,
          );

      if (mounted) {
        if (success) {
          AppToast.success('已创建 ${result.name}', context: context);
        } else {
          AppToast.error('创建失败', context: context);
        }
      }
    } catch (e) {
      if (mounted) {
        ErrorHandler.handle(e, context: context);
      }
      if (!mounted) return;
      ref.read(fileBrowserProvider.notifier).setLoading(false);
    } finally {
      _createSheetOpening = false;
    }
  }

  void _openDetails(FileNode node) {
    FileDetailSheet.show(context, node);
  }

  void _openNode(FileNode node) {
    if (!node.isDirectory) {
      _openDetails(node);
      return;
    }
    String storageName = '';
    String storageUuid = '';
    final tree = NasBridge.dirTree;
    if (tree != null) {
      final rootEntry = tree.firstWhere(
        (n) =>
            ((n['parentid'] ?? 0) == 0) &&
            ((n['nodeid']?.toString() ?? '') == node.id),
        orElse: () => const {},
      );
      storageName = (rootEntry['storagename']?.toString()) ?? '';
      storageUuid = (rootEntry['uuid']?.toString()) ?? '';
    }
    if (storageName.isEmpty) {
      if (_volumes.isEmpty) return;
      final vol = _volumes[_selectedLocation];
      storageName =
          (vol['name'] as String?) ?? (vol['devpath'] as String?) ?? '';
      storageUuid =
          (vol['uuid'] as String?) ??
          (vol['devpath'] as String?) ??
          storageName;
    }
    final isGridMode = ref.read(fileBrowserProvider).isGridMode;
    Navigator.of(context).push(
      FolderBrowserPage.slideRoute(
        FolderBrowserPage(
          storageName: storageName,
          storageUuid: storageUuid,
          initialPath: node.path,
          initialIsGrid: isGridMode,
          rootLabel: '根目录',
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    return SizedBox(
      height: 600.h,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SvgPicture.asset(
              'assets/icons/empty_file_icon.svg',
              width: 140.w,
              height: 140.h,
            ),
            SizedBox(height: 12.h),
            Text(
              '暂无数据',
              style: TextStyle(
                fontSize: 26.sp,
                color: appColors?.explainTextColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// [DEBUG] 传输进度调试组件 - 测试完成后删除以下所有代码
// ============================================================================

/// 调试用悬浮按钮 - 点击打开传输进度窗口
class _DebugTransferProgressFab extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 获取屏幕高度，计算垂直居中位置
    final screenHeight = MediaQuery.of(context).size.height;
    return Positioned(
      right: 20.w,
      top: screenHeight / 2 - 28, // 28 是 mini FAB 的半径
      child: FloatingActionButton(
        mini: true,
        backgroundColor: Colors.orange,
        onPressed: () => _showDebugProgressDialog(context),
        child: const Icon(Icons.bug_report, color: Colors.white),
      ),
    );
  }

  void _showDebugProgressDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => const _DebugTransferProgressDialog(),
    );
  }
}

/// 调试用传输进度弹窗
class _DebugTransferProgressDialog extends ConsumerStatefulWidget {
  const _DebugTransferProgressDialog();

  @override
  ConsumerState<_DebugTransferProgressDialog> createState() =>
      _DebugTransferProgressDialogState();
}

class _DebugTransferProgressDialogState
    extends ConsumerState<_DebugTransferProgressDialog> {
  String? _lastSessionId;

  @override
  Widget build(BuildContext context) {
    final asyncProgress = ref.watch(transferProgressStreamProvider);

    return AlertDialog(
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.bug_report, color: Colors.orange, size: 20),
          const SizedBox(width: 8),
          const Flexible(
            child: Text('[DEBUG] 传输进度', style: TextStyle(fontSize: 16)),
          ),
        ],
      ),
      contentPadding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 280, maxHeight: 200),
        child: asyncProgress.when(
          data: (msg) {
            // 检测新消息，如果 sessionId 变化则重置
            if (_lastSessionId != null && _lastSessionId != msg.sessionId) {
              debugPrint('[DEBUG] 新传输会话: ${msg.sessionId}');
            }
            _lastSessionId = msg.sessionId;

            return SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'ID: ${msg.sessionId.length > 20 ? '${msg.sessionId.substring(0, 20)}...' : msg.sessionId}',
                    style: const TextStyle(fontSize: 11, color: Colors.grey),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '状态: ${msg.statusRaw}',
                    style: const TextStyle(fontSize: 13),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '进度: ${msg.progress.toInt()}%',
                    style: const TextStyle(fontSize: 13),
                  ),
                  const SizedBox(height: 6),
                  LinearProgressIndicator(
                    value: msg.progress / 100,
                    backgroundColor: Colors.grey[300],
                    valueColor: AlwaysStoppedAnimation<Color>(
                      msg.isCompleted
                          ? Colors.green
                          : msg.isFailed
                          ? Colors.red
                          : Colors.blue,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '速度: ${(msg.speed / 1024).toStringAsFixed(1)} KB/s',
                    style: const TextStyle(fontSize: 11),
                  ),
                ],
              ),
            );
          },
          error: (e, _) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error, color: Colors.red, size: 36),
              const SizedBox(height: 8),
              Text(
                '错误: $e',
                style: const TextStyle(color: Colors.red, fontSize: 12),
              ),
            ],
          ),
          loading: () => const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              SizedBox(height: 12),
              Text('等待传输消息...', style: TextStyle(fontSize: 13)),
              SizedBox(height: 4),
              Text(
                '上传文件后会显示进度',
                style: TextStyle(fontSize: 11, color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('关闭'),
        ),
      ],
    );
  }
}

// ============================================================================
// [DEBUG] 传输进度调试组件结束
// ============================================================================
