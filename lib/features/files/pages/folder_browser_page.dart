import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:whisper_client/features/files/widgets/detail/file_fullscreen_image_viewer.dart';
import '../../../core/theme/app_colors.dart';

import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../models/file_node.dart';

import '../widgets/browser/file_grid.dart';
import '../widgets/browser/file_list.dart';
import '../widgets/common/file_detail_sheet.dart';
import '../widgets/common/create_folder_sheet.dart';
import '../widgets/common/file_more_menu.dart';
import '../../../core/widgets/common/add_card.dart';
import '../../../core/widgets/common/app_bar_icon_button.dart';
import '../widgets/file_management/selection_top_bar.dart';
import '../widgets/file_management/selection_bottom_bar.dart';
import '../widgets/file_management/file_control_bar.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/transfer_task.dart';
import '../services/transfer_manager.dart';
import '../providers/file_browser_provider.dart';
import '../providers/file_selection_provider.dart';
import '../data/repositories/file_repository.dart';

import '../../../core/providers/auth_provider.dart';
import '../widgets/common/folder_empty_state.dart';
import '../../../core/services/toast/app_toast.dart';
import '../../../core/utils/error_handler.dart';

/// 进入一次的新页面：包含返回与面包屑；之后的层级在同一页面内左滑替换内容
class FolderBrowserPage extends ConsumerStatefulWidget {
  final String storageName;
  final String storageUuid;
  final String initialPath;
  final bool initialIsGrid;
  final String rootLabel;

  const FolderBrowserPage({
    super.key,
    required this.storageName,
    required this.storageUuid,
    required this.initialPath,
    this.initialIsGrid = true,
    this.rootLabel = '文件',
  });

  @override
  ConsumerState<FolderBrowserPage> createState() => _FolderBrowserPageState();

  /// 供根页使用的滑动入场路由
  static PageRoute<T> slideRoute<T>(Widget page) {
    return PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final tween = Tween<Offset>(
          begin: const Offset(1, 0),
          end: Offset.zero,
        ).chain(CurveTween(curve: Curves.fastOutSlowIn));
        return SlideTransition(position: animation.drive(tween), child: child);
      },
    );
  }
}

class _FolderBrowserPageState extends ConsumerState<FolderBrowserPage> {
  late String _currentPath;
  List<FileNode> _nodes = [];
  late int _initialDepth; // 初始进入时的层级深度，用于首层返回时退出到根页面
  int _currentFolderId = 0;

  // PageView 相关
  late PageController _pageController;
  final List<_FolderPageData> _pageHistory = []; // 页面历史栈
  int _currentPageIndex = 0;

  // 获取 Provider 状态
  FileRepository get _repository => ref.read(fileRepositoryProvider);

  // 视图模式使用 select 精确监听，与文件管理页面同步
  bool get _isGridMode =>
      ref.watch(fileBrowserProvider.select((s) => s.isGridMode));

  // 本地选择状态 - 不影响全局 Provider 的节点列表
  bool _isSelectionMode = false;
  Set<int> _selectedNodeIds = {};

  /// 对节点列表进行排序
  List<FileNode> _sortNodes(List<FileNode> nodes) {
    if (nodes.isEmpty) return nodes;

    final sortedNodes = List<FileNode>.from(nodes);
    // 使用 ref.read 而不是 ref.watch，避免在 initState 中出错
    final config = ref.read(fileBrowserProvider).sortConfig;

    sortedNodes.sort((a, b) {
      int result;
      switch (config.field) {
        case SortField.name:
          result = a.name.toLowerCase().compareTo(b.name.toLowerCase());
          break;
        case SortField.createTime:
        case SortField.modifyTime:
          final aTime = a.modifiedAt ?? DateTime(1970);
          final bTime = b.modifiedAt ?? DateTime(1970);
          result = aTime.compareTo(bTime);
          break;
        case SortField.size:
          final aSize = a.sizeBytes ?? 0;
          final bSize = b.sizeBytes ?? 0;
          result = aSize.compareTo(bSize);
          break;
      }

      if (config.direction == SortDirection.desc) {
        result = -result;
      }

      return result;
    });

    return sortedNodes;
  }

  /// 退出选择模式
  void _exitSelectionMode() {
    setState(() {
      _isSelectionMode = false;
      _selectedNodeIds = {};
    });
    // 同步更新全局选择状态，以便 MainTabPage 显示底部导航栏
    ref.read(fileSelectionProvider.notifier).set(false);
  }

  /// 切换节点选择状态
  void _toggleNodeSelection(FileNode node) {
    setState(() {
      final newSelectedIds = Set<int>.from(_selectedNodeIds);
      if (newSelectedIds.contains(node.nodeid)) {
        newSelectedIds.remove(node.nodeid);
      } else {
        newSelectedIds.add(node.nodeid);
      }
      _selectedNodeIds = newSelectedIds;
    });
  }

  /// 长按进入选择模式
  void _handleLongPress(FileNode node) {
    if (_isSelectionMode) return;
    setState(() {
      _isSelectionMode = true;
      _selectedNodeIds = {node.nodeid};
    });
    // 同步更新全局选择状态，以便 MainTabPage 隐藏底部导航栏
    ref.read(fileSelectionProvider.notifier).set(true);
  }

  /// 进入选择模式（不选中任何节点）
  void _enterSelectionMode() {
    setState(() {
      _isSelectionMode = true;
      _selectedNodeIds = {};
    });
    ref.read(fileSelectionProvider.notifier).set(true);
  }

  /// 全选
  void _selectAll() {
    setState(() {
      if (_selectedNodeIds.length == _nodes.length) {
        // 已全选，取消全选
        _selectedNodeIds = {};
      } else {
        // 全选
        _selectedNodeIds = _nodes.map((n) => n.nodeid).toSet();
      }
    });
  }

  /// 删除选中的节点（移至回收站）- 委托给 Repository
  Future<void> _deleteSelected() async {
    if (_selectedNodeIds.isEmpty) return;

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

    final count = _selectedNodeIds.length;
    final nodeIds = _selectedNodeIds.toList();
    // 获取选中的节点信息
    final selectedNodes = _nodes
        .where((n) => _selectedNodeIds.contains(n.nodeid))
        .toList();

    debugPrint('[FolderBrowser] Moving to recycle bin: $nodeIds');

    try {
      final success = await _repository.moveNodesToRecycleBin(
        nodeIds,
        selectedNodes,
      );

      if (success) {
        if (mounted) {
          AppToast.success('已移至回收站 $count 项', context: context);
        }
        _exitSelectionMode();
        _rebuildFromCache();
      } else {
        if (mounted) {
          AppToast.error('删除失败', context: context);
        }
      }
    } catch (e) {
      debugPrint('[FolderBrowser] Delete error: $e');
      if (mounted) {
        ErrorHandler.handle(e, context: context);
      }
    }
  }

  List<String> get _segments =>
      _currentPath.split('/').where((e) => e.isNotEmpty).toList();

  @override
  void initState() {
    super.initState();
    _currentPath = widget.initialPath;
    _initialDepth = _currentPath.split('/').where((e) => e.isNotEmpty).length;
    _pageController = PageController();
    // 初始化第一个页面
    _pageHistory.add(
      _FolderPageData(path: _currentPath, nodes: [], loading: true),
    );
    // 延迟到 initState 完成后再调用，避免在 initState 中使用 ref
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _rebuildFromCache();
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _rebuildFromCache() {
    debugPrint('[FolderBrowser] rebuildFromCache path=$_currentPath');

    // 使用 FileRepository 统一获取数据
    final result = _repository.getChildNodesByPathWithInfo(_currentPath);
    final nodes = result.nodes;
    final folderId = result.folderId;

    // 应用排序
    final sortedNodes = _sortNodes(nodes);

    debugPrint(
      '[FolderBrowser] loaded ${sortedNodes.length} nodes, folderId=$folderId',
    );

    _updateCurrentPage(nodes: sortedNodes, folderId: folderId);
  }

  void _updateCurrentPage({
    required List<FileNode> nodes,
    required int folderId,
  }) {
    setState(() {
      _nodes = nodes;
      _currentFolderId = folderId;
      // 更新当前页面数据
      if (_pageHistory.isNotEmpty && _currentPageIndex < _pageHistory.length) {
        _pageHistory[_currentPageIndex] = _FolderPageData(
          path: _currentPath,
          nodes: nodes,
          loading: false,
          folderId: folderId,
        );
      }
    });
  }

  /*
  Future<void> _bootstrapToInitialPath() async {}
  */

  /// 刷新目录树 - 委托给 Repository
  Future<void> _refreshDirTree() async {
    final success = await _repository.refreshDirTree();
    if (success) {
      _rebuildFromCache();
    }
  }

  void _openNode(FileNode node) {
    if (_isSelectionMode) {
      _exitSelectionMode();
      return;
    }
    if (!node.isDirectory) {
      if (node.type == FileType.image) {
        final images = _nodes.where((n) => n.type == FileType.image).toList();
        final initialIndex = images.indexWhere((n) => n.nodeid == node.nodeid);
        if (initialIndex != -1) {
          FileFullscreenImageViewer.show(
            context,
            files: images,
            initialIndex: initialIndex,
          );
          return;
        }
      }

      FileDetailSheet.show(context, node);
      return;
    }
    // 进入子文件夹：添加新页面到历史栈
    final newPath = node.path;
    final newFolderId = int.tryParse(node.id) ?? 0;

    setState(() {
      // 移除当前页面之后的所有页面（如果有的话）
      while (_pageHistory.length > _currentPageIndex + 1) {
        _pageHistory.removeLast();
      }
      // 添加新页面
      _pageHistory.add(
        _FolderPageData(
          path: newPath,
          nodes: [],
          loading: true,
          folderId: newFolderId,
        ),
      );
      _currentPageIndex = _pageHistory.length - 1;
      _currentPath = newPath;
      _currentFolderId = newFolderId;
    });

    // 动画滑动到新页面
    _pageController.animateToPage(
      _currentPageIndex,
      duration: const Duration(milliseconds: 300),
      curve: Curves.linear,
    );

    _rebuildFromCache();
  }

  void _onBreadcrumbTap(int index) {
    // index=-1 表示点击根面包屑，直接返回到根页面
    if (index < 0) {
      Navigator.pop(context);
      return;
    }
    final segs = _segments;
    if (index >= segs.length) return;

    // 计算目标页面索引
    final targetDepth = index + 1;
    final currentDepth = segs.length;
    final targetPageIndex = _currentPageIndex - (currentDepth - targetDepth);

    if (targetPageIndex >= 0 && targetPageIndex < _pageHistory.length) {
      // 目标页面在历史栈中，直接滑动过去
      setState(() {
        _currentPageIndex = targetPageIndex;
        _currentPath = _pageHistory[targetPageIndex].path;
        _currentFolderId = _pageHistory[targetPageIndex].folderId;
        _nodes = _pageHistory[targetPageIndex].nodes;
      });
      _pageController.animateToPage(
        targetPageIndex,
        duration: const Duration(milliseconds: 300),
        curve: Curves.linear,
      );
    } else {
      // 目标页面不在历史栈中，需要重建
      final target = '/${segs.take(index + 1).join('/')}';
      setState(() {
        _pageHistory.clear();
        _pageHistory.add(
          _FolderPageData(path: target, nodes: [], loading: true),
        );
        _currentPageIndex = 0;
        _currentPath = target;
      });
      _pageController.jumpToPage(0);
      _rebuildFromCache();
    }
  }

  void _goBack() {
    final segs = _segments;
    // 如果当前已在或回到首层（初始进入的层级），返回应退出到根页面
    if (segs.length <= _initialDepth) {
      Navigator.pop(context);
      return;
    }

    // 返回上一页
    if (_currentPageIndex > 0) {
      final targetIndex = _currentPageIndex - 1;
      setState(() {
        _currentPageIndex = targetIndex;
        _currentPath = _pageHistory[targetIndex].path;
        _currentFolderId = _pageHistory[targetIndex].folderId;
        _nodes = _pageHistory[targetIndex].nodes;
      });
      _pageController.animateToPage(
        targetIndex,
        duration: const Duration(milliseconds: 250),
        curve: Curves.linear,
      );
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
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
          // Check if this upload belongs to current path
          String normalizedCurrent = _currentPath;
          if (normalizedCurrent.startsWith('/')) {
            normalizedCurrent = normalizedCurrent.substring(1);
          }
          // FileUploadHelper sets targetPath = currentPath (without leading slash)
          if (task.targetPath == normalizedCurrent) {
            debugPrint(
              '[FolderBrowser] Upload completed for current path, refreshing...',
            );
            _rebuildFromCache();
            break; // Only need to refresh once per batch
          }
        }
      }
    });

    final segs = _segments;
    final child = Scaffold(
      appBar: AppBar(
        leading: CommonBackButton(
          onPressed: _goBack,
          size: 46.r,
          padding: EdgeInsets.zero,
        ),
        // title: Text(
        //   segs.isNotEmpty ? segs.last : widget.rootLabel,
        //   style: TextStyle(fontSize: 36.sp, fontWeight: FontWeight.w700),
        // ),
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
      body: Padding(
        padding: EdgeInsets.symmetric(horizontal: 30.w, vertical: 20.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _BreadcrumbBar(
              rootLabel: widget.rootLabel,
              segments: segs,
              onTap: _onBreadcrumbTap,
            ),
            SizedBox(height: 16.h),
            // 排序和视图切换控制栏
            FileControlBar(
              isGridMode: _isGridMode,
              onModeChange: (mode) {
                ref.read(fileBrowserProvider.notifier).setViewMode(mode);
              },
              isSelectionMode: _isSelectionMode,
              canSelect: _nodes.isNotEmpty,
              onSelectTap: () {
                if (_isSelectionMode) {
                  _exitSelectionMode();
                  return;
                }
                if (_nodes.isNotEmpty) {
                  _enterSelectionMode();
                }
              },
              sortConfig: ref.watch(
                fileBrowserProvider.select((s) => s.sortConfig),
              ),
              onSortChanged: (config) {
                ref.read(fileBrowserProvider.notifier).setSortConfig(config);
                _rebuildFromCache();
              },
            ),
            SizedBox(height: 16.h),
            // 内容区：使用 PageView 实现轮播图式滑动
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(), // 禁用手势滑动，只通过代码控制
                itemCount: _pageHistory.length,
                itemBuilder: (context, index) {
                  final pageData = _pageHistory[index];
                  if (pageData.loading) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  // 空状态：显示快捷操作入口
                  if (pageData.nodes.isEmpty) {
                    return FolderEmptyState(
                      onUploadPhoto: _openPhotoPicker,
                      onUploadVideo: _openVideoPicker,
                      onUploadFile: _pickAndUploadFile,
                      onCreateFolder: _openCreateSheet,
                    );
                  }
                  return RefreshIndicator(
                    onRefresh: _refreshDirTree,
                    child: _isGridMode
                        ? FileGrid(
                            files: pageData.nodes,
                            onOpen: _openNode,
                            isSelectionMode: _isSelectionMode,
                            selectedIds: _selectedNodeIds,
                            onSelectionChanged: _toggleNodeSelection,
                            onSelectionModeExit: _exitSelectionMode,
                            onLongPress: _handleLongPress,
                            onMoreTap: _showFileMoreMenu,
                          )
                        : FileList(
                            files: pageData.nodes,
                            onOpen: _openNode,
                            isSelectionMode: _isSelectionMode,
                            selectedIds: _selectedNodeIds,
                            onSelectionChanged: _toggleNodeSelection,
                            onSelectionModeExit: _exitSelectionMode,
                            onLongPress: _handleLongPress,
                            onMoreTap: _showFileMoreMenu,
                          ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );

    return PopScope(
      // 只有在首层且非选择模式时才允许系统返回
      canPop: !_isSelectionMode && _currentPageIndex == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (_isSelectionMode) {
          _exitSelectionMode();
          return;
        }
        // 手势滑动返回时，按面包屑顺序返回上一级
        if (_currentPageIndex > 0) {
          final targetIndex = _currentPageIndex - 1;
          setState(() {
            _currentPageIndex = targetIndex;
            _currentPath = _pageHistory[targetIndex].path;
            _currentFolderId = _pageHistory[targetIndex].folderId;
            _nodes = _pageHistory[targetIndex].nodes;
          });
          _pageController.animateToPage(
            targetIndex,
            duration: const Duration(milliseconds: 250),
            curve: Curves.linear,
          );
        }
      },
      child: Stack(
        children: [
          child,
          // Top Selection Bar
          SelectionTopBar(
            isSelectionMode: _isSelectionMode,
            selectedCount: _selectedNodeIds.length,
            totalCount: _nodes.length,
            topPadding: MediaQuery.of(context).viewPadding.top,
            onCancel: _exitSelectionMode,
            onSelectAll: _selectAll,
          ),
          // Bottom Action Bar
          SelectionBottomBar(
            isSelectionMode: _isSelectionMode,
            selectedCount: _selectedNodeIds.length,
            selectedFiles: _nodes
                .where((n) => _selectedNodeIds.contains(n.nodeid))
                .toList(),
            onDelete: _deleteSelected,
            onCopy: null,
            onMove: null,
            onDownload: null,
          ),
        ],
      ),
    );
  }

  void _showAddMenu() {
    showAddActionMenu(
      context,
      items: [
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
      ],
    );
  }

  /// 获取上传所需的参数
  Map<String, dynamic> _getUploadParams() {
    return {
      'uploadPath': _currentPath,
      'parentId': _currentFolderId,
      'storageUuid': widget.storageUuid,
      'storageName': widget.storageName,
    };
  }

  /// 打开图片选择器
  void _openPhotoPicker() {
    context.push('/photo_picker', extra: _getUploadParams());
  }

  /// 打开视频选择器
  void _openVideoPicker() {
    context.push('/video_picker', extra: _getUploadParams());
  }

  /// 显示文件/文件夹更多菜单
  void _showFileMoreMenu(FileNode node) {
    FileMoreMenu.show(
      context,
      node,
      onDetails: () => FileDetailSheet.show(context, node),
      onRename: null, // TODO: 实现重命名功能
      onCopy: null, // TODO: 实现复制功能
      onMove: null, // TODO: 实现移动功能
      onDelete: () => _deleteSingleNode(node),
    );
  }

  /// 删除单个文件/文件夹（移至回收站）- 委托给 Repository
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

    debugPrint(
      '[FolderBrowser] Moving single node to recycle bin: ${node.nodeid}',
    );

    try {
      final success = await _repository.moveNodesToRecycleBin(
        [node.nodeid],
        [node],
      );

      if (success) {
        if (mounted) {
          AppToast.success('已移至回收站 "${node.name}"', context: context);
        }
        _rebuildFromCache();
      } else {
        if (mounted) {
          AppToast.error('删除失败', context: context);
        }
      }
    } catch (e) {
      debugPrint('[FolderBrowser] Delete error: $e');
      if (mounted) {
        ErrorHandler.handle(e, context: context);
      }
    }
  }

  //上传文件事件
  Future<void> _pickAndUploadFile() async {
    context.push('/local_file_picker', extra: _getUploadParams());
  }

  /// 创建文件夹 - 委托给 Repository
  Future<void> _openCreateSheet() async {
    debugPrint(
      '[FolderBrowser] openCreateSheet start folderId=$_currentFolderId path=$_currentPath storagename=${widget.storageName} uuid=${widget.storageUuid}',
    );
    final result = await CreateFolderSheet.show(
      context,
      initialLocation: 0,
      requireLocation: false,
      locationsData: const [],
    );
    if (result == null) {
      debugPrint('[FolderBrowser] openCreateSheet canceled');
      return;
    }
    try {
      debugPrint(
        '[FolderBrowser] dirCreate req dirname=${result.name} uuid=${widget.storageUuid} parentid=$_currentFolderId storagename=${widget.storageName}',
      );

      final currentUsername = ref.read(authProvider).username ?? '';
      final success = await _repository.createFolder(
        dirname: result.name,
        storagename: widget.storageName,
        uuid: widget.storageUuid,
        parentid: _currentFolderId,
        username: currentUsername,
      );

      if (success) {
        debugPrint('[FolderBrowser] dirCreate success');
        _rebuildFromCache();

        if (mounted) {
          AppToast.success('已创建 ${result.name}', context: context);
        }
      } else {
        if (mounted) {
          AppToast.error('创建失败', context: context);
        }
      }
    } catch (e) {
      debugPrint('[FolderBrowser] dirCreate error: $e');
      if (mounted) {
        ErrorHandler.handle(e, context: context);
      }
    }
  }
}

class _BreadcrumbBar extends StatefulWidget {
  final String rootLabel;
  final List<String> segments;
  final ValueChanged<int> onTap; // -1 表示根

  const _BreadcrumbBar({
    required this.rootLabel,
    required this.segments,
    required this.onTap,
  });

  @override
  State<_BreadcrumbBar> createState() => _BreadcrumbBarState();
}

class _BreadcrumbBarState extends State<_BreadcrumbBar> {
  final ScrollController _scrollController = ScrollController();

  @override
  void didUpdateWidget(covariant _BreadcrumbBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 当 segments 变化时，滚动到最右边
    if (widget.segments.length != oldWidget.segments.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients &&
            _scrollController.position.maxScrollExtent > 0) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lastIndex = widget.segments.length - 1;

    // 构建可滚动部分的面包屑（不包含根目录和第一个箭头）
    final scrollableItems = <Widget>[];
    for (int i = 0; i < widget.segments.length; i++) {
      final isLast = i == lastIndex;
      // 第一个箭头已经固定在根目录右侧，所以从第二个开始添加箭头
      if (i > 0) {
        scrollableItems.add(_BreadcrumbDivider(isGray: isLast));
      }
      scrollableItems.add(
        _BreadcrumbItem(
          label: widget.segments[i],
          onTap: () => widget.onTap(i),
          isGray: isLast,
        ),
      );
    }

    final appColors = AppColors.of(context);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
      decoration: BoxDecoration(
        color: appColors?.cardBackground ?? Colors.white,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(
          color: appColors?.dividerColor ?? Theme.of(context).dividerColor,
        ),
      ),
      child: Row(
        children: [
          // 固定的根目录面包屑（如果没有子目录，则根目录是当前位置，显示灰色）
          _BreadcrumbItem(
            label: widget.rootLabel,
            onTap: () => widget.onTap(-1),
            isGray: widget.segments.isEmpty,
          ),
          // 固定的根目录后面的箭头（只有在有子目录时显示）
          if (widget.segments.isNotEmpty) const _BreadcrumbDivider(),
          // 可滚动的其他面包屑（内容从左到右，超出时可滚动）
          if (widget.segments.isNotEmpty)
            Expanded(
              child: SingleChildScrollView(
                controller: _scrollController,
                scrollDirection: Axis.horizontal,
                child: Row(children: scrollableItems),
              ),
            ),
        ],
      ),
    );
  }
}

class _BreadcrumbItem extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final bool isGray;

  const _BreadcrumbItem({
    required this.label,
    required this.onTap,
    this.isGray = false,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8.r),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 2.h),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 26.sp,
            fontWeight: FontWeight.w600,
            color: isGray
                ? (appColors?.explainTextColor ?? const Color(0xFF86909C))
                : appColors?.defaultTextColor,
          ),
        ),
      ),
    );
  }
}

class _BreadcrumbDivider extends StatelessWidget {
  final bool isGray;

  const _BreadcrumbDivider({this.isGray = false});

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 6.w),
      child: Text(
        '>',
        style: TextStyle(
          fontSize: 26.sp,
          color: isGray
              ? (appColors?.explainTextColor ?? const Color(0xFF86909C))
              : appColors?.defaultTextColor,
        ),
      ),
    );
  }
}

/// 文件夹页面数据，用于 PageView 历史栈
class _FolderPageData {
  final String path;
  final List<FileNode> nodes;
  final bool loading;
  final int folderId;

  _FolderPageData({
    required this.path,
    required this.nodes,
    this.loading = false,
    this.folderId = 0,
  });
}
