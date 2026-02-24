import 'package:flutter/material.dart' hide ConnectionState;
import 'package:go_router/go_router.dart';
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

// ============================================================================
// [DEBUG] 传输进度调试 - 测试完成后删除此 import
// ============================================================================
// import '../../../core/providers/nas_msg_provider.dart';

class FileManagementPage extends ConsumerStatefulWidget {
  final bool showCreateFolderOnLoad;
  const FileManagementPage({super.key, this.showCreateFolderOnLoad = false});

  @override
  ConsumerState<FileManagementPage> createState() => _FileManagementPageState();
}

class _FileManagementPageState extends ConsumerState<FileManagementPage>
    with TickerProviderStateMixin {
  final TextEditingController _folderNameCtrl = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  List<Map<String, dynamic>> _volumes = [];
  int _selectedLocation = 0;
  bool _createSheetOpening = false;
  bool _loadingChildren = false;
  ConnectionStatus? _lastConnectionStatus;

  // === 弹性动画控制器 ===
  late AnimationController _quickActionsController;

  // 当前折叠状态
  bool _isCollapsed = false;
  // 上一次滚动位置（用于检测滚动方向）
  double _lastScrollOffset = 0.0;
  // 累计滑动距离（用于判断是否触发展开动画）
  double _scrollDelta = 0.0;
  // 展开动画触发的滑动距离阈值
  static const double _expandScrollThreshold = 50.0;

  void _logStorages(String tag, List<Map<String, dynamic>> storages) {
    debugPrint('[FileManagementPage] $tag: storages.length=${storages.length}');
    for (var i = 0; i < storages.length; i++) {
      final s = storages[i];
      final name = s['name'];
      final uuid = s['uuid'];
      final devpath = s['devpath'];
      final type = s['type'] ?? s['devtype'] ?? s['fsType'];
      final size = s['size'] ?? s['total'] ?? s['totalSize'];
      final used = s['used'] ?? s['usedSize'];
      final avail = s['available'] ?? s['free'] ?? s['freeSize'];
      debugPrint(
        '[FileManagementPage] $tag[$i]: name=$name uuid=$uuid devpath=$devpath type=$type size=$size used=$used available=$avail rawKeys=${s.keys.toList()}',
      );
    }
  }

  List<Map<String, dynamic>> _parseStoragesFromStorageInfoResponse(
    Map<String, dynamic>? jb,
  ) {
    if (jb == null) return [];

    dynamic raw = jb['data'];
    if (raw is Map<String, dynamic>) {
      raw =
          raw['volumes'] ??
          raw['storages'] ??
          raw['storage'] ??
          raw['items'] ??
          raw['list'] ??
          raw['data'];
    }

    raw ??= jb['volumes'] ?? jb['storages'] ?? jb['storage'];

    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }

    return [];
  }

  @override
  void initState() {
    super.initState();
    _initAnimationControllers();
    _scrollController.addListener(_onScroll);
    // 延迟执行，避免在 widget tree building 时修改 provider
    Future.microtask(() => _initStorage());
  }

  void _initAnimationControllers() {
    // 快捷应用动画：350ms，使用弹性曲线
    _quickActionsController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
      value: 1.0, // 初始展开
    );
  }

  void _onScroll() {
    final offset = _scrollController.offset;
    final delta = offset - _lastScrollOffset; // 正值=上滑，负值=下滑
    final isScrollingDown = delta < 0; // 下滑（手指向下，offset 减小）
    _lastScrollOffset = offset;

    // 折叠触发阈值：当滚动到这个距离时触发折叠动画
    const collapseThreshold = 100.0;

    // 统一的动画时长和曲线
    const duration = Duration(milliseconds: 300);
    const curve = Curves.easeOutCubic;

    if (offset >= collapseThreshold && !_isCollapsed) {
      // 触发折叠动画 - 所有元素同步
      _isCollapsed = true;
      _scrollDelta = 0.0; // 重置累计滑动距离
      _quickActionsController.animateTo(0.0, duration: duration, curve: curve);
    } else if (_isCollapsed) {
      // 已折叠状态下
      if (isScrollingDown) {
        _scrollDelta += delta.abs(); // 累加下滑距离
      }
      // 当累计下滑距离超过阈值，或者滚动位置接近顶部时，触发展开动画
      // 这样可以防止用户多次小幅下滑导致文件列表和工具栏分离
      if (_scrollDelta >= _expandScrollThreshold || offset <= 20.0) {
        _isCollapsed = false;
        _scrollDelta = 0.0;
        _quickActionsController.animateTo(
          1.0,
          duration: duration,
          curve: curve,
        );
      }
    }
  }

  @override
  void dispose() {
    _folderNameCtrl.dispose();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _quickActionsController.dispose();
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
          if ((res.statusCode ?? 0) == 200) {
            final storages = _parseStoragesFromStorageInfoResponse(jb);
            debugPrint(
              '[FileManagementPage] initStorage: getStorageInfo raw=$jb',
            );
            _logStorages('initStorage', storages);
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
    final appColors = AppColors.of(context);

    return PopScope(
      canPop: !isSelectionMode,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && isSelectionMode) {
          _exitSelectionMode();
        }
      },
      child: Stack(
        children: [
          Scaffold(
            resizeToAvoidBottomInset: false,
            body: ScrollConfiguration(
              behavior: const _NoStretchNoBounceScrollBehavior(),
              child: RefreshIndicator(
                onRefresh: _refreshDirTree,
                triggerMode: RefreshIndicatorTriggerMode.anywhere,
                edgeOffset: 0,
                displacement: 1,
                child: CustomScrollView(
                    controller: _scrollController,
                    physics: const ClampingScrollPhysics(
                      parent: AlwaysScrollableScrollPhysics(),
                    ),
                    slivers: [
                      Builder(
                        builder: (context) {
                          // 计算各元素的尺寸
                          final statusBarHeight = MediaQuery.of(
                            context,
                          ).viewPadding.top;
                          final screenWidth = MediaQuery.of(context).size.width;

                          // 搜索框固定在 AppBar：展开/折叠高度统一
                          final expandedSearchHeight = 72.h;
                          final expandedSearchHPadding = 30.w;

                          // 搜索框折叠时的参数（在 AppBar 中）
                          final collapsedSearchHeight = 72.h; // 增大高度
                          // 预留左侧“文件”标题区域，避免被搜索框覆盖
                          final collapsedSearchLeft = 220.w;
                          // 折叠后搜索框右边距离 actions 按钮的空间（增大间距）
                          final actionsWidth = 190.w;

                          // 展开高度：标题(60) + 间距(20) + 搜索框(72) + 间距(30) + 快捷应用(100) + 底部间距(20)
                          final expandedHeight = 302.h;
                          // 折叠后仍需容纳：搜索框 + 工具栏（否则会出现“可见但不可点击/点穿”）
                          final collapsedHeight = 176.h;

                          return SliverAppBar(
                            floating: false, // 禁用浮动，避免自动弹回导致与动画不同步
                            snap: false, // 禁用 snap
                            pinned: true, // AppBar 固定不滑走
                            expandedHeight: expandedHeight,
                            collapsedHeight: collapsedHeight,
                            toolbarHeight: kToolbarHeight,
                            backgroundColor: appColors?.scaffoldBackground,
                            surfaceTintColor: Colors.transparent,
                            elevation: 0,
                            shadowColor: Colors.transparent,
                            forceMaterialTransparency: true,
                            automaticallyImplyLeading: false,
                            titleSpacing: 0,
                            title: const SizedBox.shrink(),
                            // 头部区域拦截垂直拖动，避免在工具栏/快捷应用上滑动时触发主列表滚动
                            flexibleSpace: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onVerticalDragStart: (_) {},
                              onVerticalDragUpdate: (_) {},
                              onVerticalDragEnd: (_) {},
                              child: AnimatedBuilder(
                                animation: _quickActionsController,
                                builder: (context, child) {
                                // 从动画控制器获取值（带弹性曲线）
                                final quickActionsT =
                                    _quickActionsController.value;
                                // 搜索框固定在 AppBar 区域，不参与展开/收起位移动画
                                const searchT = 0.0;

                                // === 搜索框位移动画计算 ===
                                // 展开时搜索框的位置
                                final expandedSearchTop =
                                    statusBarHeight + 12.h + 60.h + 50.h;
                                final expandedSearchLeft =
                                    expandedSearchHPadding;
                                final expandedSearchWidth =
                                    screenWidth - expandedSearchHPadding * 2;

                                // 折叠时搜索框的位置（垂直居中于 AppBar）
                                final collapsedSearchTop =
                                    statusBarHeight +
                                    (kToolbarHeight - collapsedSearchHeight) /
                                        2;
                                final collapsedSearchWidth =
                                    screenWidth -
                                    collapsedSearchLeft -
                                    actionsWidth;

                                // 插值计算当前位置和尺寸
                                final searchTop =
                                    collapsedSearchTop +
                                    (expandedSearchTop - collapsedSearchTop) *
                                        searchT;
                                final searchLeft =
                                    collapsedSearchLeft +
                                    (expandedSearchLeft - collapsedSearchLeft) *
                                        searchT;
                                final searchWidth =
                                    collapsedSearchWidth +
                                    (expandedSearchWidth -
                                            collapsedSearchWidth) *
                                        searchT;
                                final searchHeight =
                                    collapsedSearchHeight +
                                    (expandedSearchHeight -
                                            collapsedSearchHeight) *
                                        searchT;
                                final searchRadius = searchHeight / 2;

                                // === 标题固定显示 ===
                                // 搜索框重构后，页面标题“文件”始终显示
                                const titleOpacity = 1.0;
                                const titleScale = 1.0;
                                const titleOffset = 0.0;

                                // === 快捷应用动画 ===
                                final quickActionsOpacity = quickActionsT;
                                final quickActionsScale =
                                    0.95 + 0.05 * quickActionsT;

                                return Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    // 页面背景
                                    Positioned.fill(
                                      child: Container(
                                        color: appColors?.scaffoldBackground,
                                      ),
                                    ),
                                    // 兜底命中层：拦截头部空白区域点击，避免穿透到后面的文件项
                                    Positioned.fill(
                                      child: GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTap: () {},
                                      ),
                                    ),
                                    // 搜索框+快捷应用+工具栏 统一容器
                                    // 整体跟随动画移动，避免元素分离
                                    Positioned(
                                      top: searchTop,
                                      left: 0,
                                      right: 0,
                                      child: Container(
                                        // 覆盖背景，避免滚动内容从该区域“穿透”
                                        color: appColors?.scaffoldBackground,
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            // 搜索框 - 使用精确的左边距和宽度
                                            Padding(
                                              padding: EdgeInsets.only(
                                                left: searchLeft,
                                              ),
                                              child: GestureDetector(
                                                onTap: () => context.push(
                                                  '/file_search',
                                                ),
                                                child: Hero(
                                                  tag: 'file_search_box',
                                                  child: Material(
                                                    type: MaterialType
                                                        .transparency,
                                                    child: Container(
                                                      width: searchWidth,
                                                      height: searchHeight,
                                                      decoration: BoxDecoration(
                                                        color: appColors
                                                            ?.searchBoxBackground,
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              searchRadius,
                                                            ),
                                                        border: Border.all(
                                                          color:
                                                              appColors
                                                                  ?.searchBoxBorder ??
                                                              const Color(
                                                                0xFF2A2E31,
                                                              ),
                                                          width: 1,
                                                        ),
                                                      ),
                                                      child: Row(
                                                        children: [
                                                          SizedBox(
                                                            width:
                                                                28.w *
                                                                (0.9 +
                                                                    searchT *
                                                                        0.1),
                                                          ),
                                                          SvgPicture.asset(
                                                            'assets/icons/search_icon.svg',
                                                            width:
                                                                44.r *
                                                                (0.9 +
                                                                    searchT *
                                                                        0.1),
                                                            height:
                                                                44.r *
                                                                (0.9 +
                                                                    searchT *
                                                                        0.1),
                                                            colorFilter: ColorFilter.mode(
                                                              appColors
                                                                      ?.searchIconColor ??
                                                                  const Color(
                                                                    0xFF2A2E31,
                                                                  ),
                                                              BlendMode.srcIn,
                                                            ),
                                                          ),
                                                          SizedBox(
                                                            width:
                                                                24.w *
                                                                (0.9 +
                                                                    searchT *
                                                                        0.1),
                                                          ),
                                                          Text(
                                                            '搜索文件',
                                                            style: TextStyle(
                                                              fontSize:
                                                                  32.sp *
                                                                  (0.9 +
                                                                      searchT *
                                                                          0.1),
                                                              color: appColors
                                                                  ?.hintText,
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                            // 快捷应用（带渐隐效果）
                                            ClipRect(
                                              child: Align(
                                                alignment: Alignment.topCenter,
                                                heightFactor: quickActionsT,
                                                child: Opacity(
                                                  opacity: quickActionsOpacity,
                                                  child: Padding(
                                                    padding: EdgeInsets.only(
                                                      top: 30.h,
                                                      left: 30.w,
                                                      right: 30.w,
                                                    ),
                                                    child: Transform.scale(
                                                      scale: quickActionsScale,
                                                      alignment:
                                                          Alignment.topCenter,
                                                      child:
                                                          const QuickActionsBar(),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                            // 工具栏（与搜索、快捷应用同一背景层）
                                            Padding(
                                              padding: EdgeInsets.only(
                                                top: 18.h,
                                                left: 30.w,
                                                right: 30.w,
                                              ),
                                              child: FileControlBar(
                                                isGridMode: isGridMode,
                                                onModeChange: (mode) {
                                                  ref
                                                      .read(fileBrowserProvider.notifier)
                                                      .setViewMode(mode);
                                                },
                                                isSelectionMode: isSelectionMode,
                                                canSelect: nodes.isNotEmpty,
                                                onSelectTap: () {
                                                  if (isSelectionMode) {
                                                    _exitSelectionMode();
                                                    return;
                                                  }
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
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    // "文件"标题（固定显示，置于搜索容器上层）
                                    Positioned(
                                      top: statusBarHeight + 24.h - titleOffset,
                                      left: 30.w,
                                      child: Opacity(
                                        opacity: titleOpacity,
                                        child: Transform.scale(
                                          scale: titleScale,
                                          alignment: Alignment.centerLeft,
                                          child: Text(
                                            '文件',
                                            style: TextStyle(
                                              fontSize: 48.sp,
                                              fontWeight: FontWeight.w700,
                                              color:
                                                  appColors?.defaultTextColor,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                                },
                              ),
                            ),
                            actions: [
                              AppBarActions(
                                items: [
                                  AppBarActionItem(
                                    svgAsset:
                                        "assets/icons/add_circle_icon.svg",
                                    onTap: _showAddMenu,
                                  ),
                                  AppBarActionItem(
                                    svgAsset:
                                        "assets/icons/transmission_icon.svg",
                                    onTap: () {
                                      context.push('/transmission');
                                    },
                                  ),
                                ],
                              ),
                            ],
                          );
                        },
                      ),
                      SliverPadding(
                        padding: EdgeInsets.only(
                          left: 30.w,
                          right: 30.w,
                          top: 20.h,
                        ),
                        sliver: isLoading
                            ? const SliverFillRemaining(
                                hasScrollBody: false,
                                child: Center(
                                  child: CircularProgressIndicator(),
                                ),
                              )
                            : nodes.isEmpty
                            ? const SliverToBoxAdapter(child: _EmptyState())
                            : SliverToBoxAdapter(
                                child: isGridMode
                                    ? FileGrid(
                                        files: nodes,
                                        onOpen: _openNode,
                                        isSelectionMode: isSelectionMode,
                                        selectedIds: selectedIds,
                                        onSelectionChanged:
                                            _toggleNodeSelection,
                                        onSelectionModeExit: _exitSelectionMode,
                                        onLongPress: _handleLongPress,
                                        onMoreTap: _showFileMoreMenu,
                                        shrinkWrap: true,
                                        physics:
                                            const NeverScrollableScrollPhysics(),
                                      )
                                    : FileList(
                                        files: nodes,
                                        onOpen: _openNode,
                                        isSelectionMode: isSelectionMode,
                                        selectedIds: selectedIds,
                                        onSelectionChanged:
                                            _toggleNodeSelection,
                                        onSelectionModeExit: _exitSelectionMode,
                                        onLongPress: _handleLongPress,
                                        onMoreTap: _showFileMoreMenu,
                                        shrinkWrap: true,
                                        physics:
                                            const NeverScrollableScrollPhysics(),
                                      ),
                              ),
                      ),
                    ],
                  ),
              ),
            ),
          ),
          SelectionTopBar(
            isSelectionMode: isSelectionMode,
            selectedCount: selectedIds.length,
            totalCount: nodes.length,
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
          // _DebugTransferProgressFab(),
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

    // 权限由 LocalFilePickerPage 自己处理，这里直接跳转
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
              svgPath: 'assets/icons/create_folder_icon.svg',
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
              icon: Icons.perm_media_outlined,
              label: '上传媒体',
              onTap: _openMediaPicker,
            ),
            AddMenuItem(
              svgPath: 'assets/icons/create_folder_icon.svg',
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

  void _openMediaPicker() {
    final params = _getUploadParams();
    if (params == null) return;
    context.push('/media_picker', extra: params);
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
          storages = _parseStoragesFromStorageInfoResponse(jb);
          debugPrint(
            '[FileManagementPage] _openCreateSheet: getStorageInfo raw=$jb',
          );
          _logStorages('_openCreateSheet', storages);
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
          if (mounted) {
            await _initStorage();
          }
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

class _NoStretchNoBounceScrollBehavior extends MaterialScrollBehavior {
  const _NoStretchNoBounceScrollBehavior();

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    return child;
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    return SizedBox(
      height: 500.h,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SvgPicture.asset(
              'assets/icons/empty_file_icon.svg',
              width: 180.w,
              height: 180.h,
            ),
            SizedBox(height: 16.h),
            Text(
              '暂无数据',
              style: TextStyle(
                fontSize: 32.sp,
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
// class _DebugTransferProgressFab extends ConsumerWidget {
//   @override
//   Widget build(BuildContext context, WidgetRef ref) {
//     // 获取屏幕高度，计算垂直居中位置
//     final screenHeight = MediaQuery.of(context).size.height;
//     return Positioned(
//       right: 20.w,
//       top: screenHeight / 2 - 28, // 28 是 mini FAB 的半径
//       child: FloatingActionButton(
//         mini: true,
//         backgroundColor: Colors.orange,
//         onPressed: () => _showDebugProgressDialog(context),
//         child: const Icon(Icons.bug_report, color: Colors.white),
//       ),
//     );
//   }

//   void _showDebugProgressDialog(BuildContext context) {
//     showDialog(
//       context: context,
//       builder: (ctx) => const _DebugTransferProgressDialog(),
//     );
//   }
// }

// /// 调试用传输进度弹窗
// class _DebugTransferProgressDialog extends ConsumerStatefulWidget {
//   const _DebugTransferProgressDialog();

//   @override
//   ConsumerState<_DebugTransferProgressDialog> createState() =>
//       _DebugTransferProgressDialogState();
// }

// class _DebugTransferProgressDialogState
//     extends ConsumerState<_DebugTransferProgressDialog> {
//   String? _lastSessionId;

//   @override
//   Widget build(BuildContext context) {
//     final asyncProgress = ref.watch(transferProgressStreamProvider);

//     return AlertDialog(
//       title: Row(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           const Icon(Icons.bug_report, color: Colors.orange, size: 20),
//           const SizedBox(width: 8),
//           const Flexible(
//             child: Text('[DEBUG] 传输进度', style: TextStyle(fontSize: 16)),
//           ),
//         ],
//       ),
//       contentPadding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
//       content: ConstrainedBox(
//         constraints: const BoxConstraints(maxWidth: 280, maxHeight: 200),
//         child: asyncProgress.when(
//           data: (msg) {
//             // 检测新消息，如果 sessionId 变化则重置
//             if (_lastSessionId != null && _lastSessionId != msg.sessionId) {
//               debugPrint('[DEBUG] 新传输会话: ${msg.sessionId}');
//             }
//             _lastSessionId = msg.sessionId;

//             return SingleChildScrollView(
//               child: Column(
//                 mainAxisSize: MainAxisSize.min,
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Text(
//                     'ID: ${msg.sessionId.length > 20 ? '${msg.sessionId.substring(0, 20)}...' : msg.sessionId}',
//                     style: const TextStyle(fontSize: 11, color: Colors.grey),
//                   ),
//                   const SizedBox(height: 6),
//                   Text(
//                     '状态: ${msg.statusRaw}',
//                     style: const TextStyle(fontSize: 13),
//                   ),
//                   const SizedBox(height: 6),
//                   Text(
//                     '进度: ${msg.progress.toInt()}%',
//                     style: const TextStyle(fontSize: 13),
//                   ),
//                   const SizedBox(height: 6),
//                   LinearProgressIndicator(
//                     value: msg.progress / 100,
//                     backgroundColor: Colors.grey[300],
//                     valueColor: AlwaysStoppedAnimation<Color>(
//                       msg.isCompleted
//                           ? Colors.green
//                           : msg.isFailed
//                           ? Colors.red
//                           : Colors.blue,
//                     ),
//                   ),
//                   const SizedBox(height: 6),
//                   Text(
//                     '速度: ${(msg.speed / 1024).toStringAsFixed(1)} KB/s',
//                     style: const TextStyle(fontSize: 11),
//                   ),
//                 ],
//               ),
//             );
//           },
//           error: (e, _) => Column(
//             mainAxisSize: MainAxisSize.min,
//             children: [
//               const Icon(Icons.error, color: Colors.red, size: 36),
//               const SizedBox(height: 8),
//               Text(
//                 '错误: $e',
//                 style: const TextStyle(color: Colors.red, fontSize: 12),
//               ),
//             ],
//           ),
//           loading: () => const Column(
//             mainAxisSize: MainAxisSize.min,
//             children: [
//               SizedBox(
//                 width: 24,
//                 height: 24,
//                 child: CircularProgressIndicator(strokeWidth: 2),
//               ),
//               SizedBox(height: 12),
//               Text('等待传输消息...', style: TextStyle(fontSize: 13)),
//               SizedBox(height: 4),
//               Text(
//                 '上传文件后会显示进度',
//                 style: TextStyle(fontSize: 11, color: Colors.grey),
//               ),
//             ],
//           ),
//         ),
//       ),
//       actions: [
//         TextButton(
//           onPressed: () => Navigator.of(context).pop(),
//           child: const Text('关闭'),
//         ),
//       ],
//     );
//   }
// }

// ============================================================================
// [DEBUG] 传输进度调试组件结束
// ============================================================================

// ============================================================================
// 自定义弹性曲线 - 模拟 iOS 的弹性动画效果
// ============================================================================

/// 弹性曲线，模拟弹簧物理效果
/// [damping] 阻尼系数，越大弹性越小（回弹越少）
/// [stiffness] 刚度系数，越大弹簧越硬（动画越快）
class _SpringCurve extends Curve {
  final double damping;
  final double stiffness;

  const _SpringCurve({this.damping = 15, this.stiffness = 100});

  @override
  double transformInternal(double t) {
    // 添加轻微过冲效果（iOS 风格）
    if (t < 0.6) {
      // 快速上升阶段
      return Curves.easeOutCubic.transform(t / 0.6) * 1.08;
    } else if (t < 0.75) {
      // 过冲阶段
      final overshootT = (t - 0.6) / 0.15;
      return 1.08 - 0.06 * Curves.easeInOutSine.transform(overshootT);
    } else if (t < 0.9) {
      // 回弹阶段
      final bounceT = (t - 0.75) / 0.15;
      return 1.02 + 0.02 * Curves.easeInOutSine.transform(bounceT);
    } else {
      // 稳定阶段
      final settleT = (t - 0.9) / 0.1;
      return 1.04 - 0.04 * Curves.easeOutCubic.transform(settleT);
    }
  }
}
