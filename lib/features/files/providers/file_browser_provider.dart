/// 文件浏览状态管理器
///
/// 统一管理文件浏览的所有状态
/// 满足需求 1.1, 1.2, 1.3
library;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/repositories/file_repository.dart';
import '../models/file_node.dart';
import 'file_browser_state.dart';
import 'file_selection_provider.dart';
import '../widgets/common/sort_selector.dart';

export 'file_browser_state.dart';
export '../widgets/common/sort_selector.dart';

/// FileBrowserProvider
///
/// 提供 FileBrowserNotifier 实例，用于管理文件浏览状态
/// 满足需求 1.1
final fileBrowserProvider =
    NotifierProvider<FileBrowserNotifier, FileBrowserState>(() {
      return FileBrowserNotifier();
    });

/// 文件浏览状态管理器
///
/// 实现以下功能：
/// - loadNodes: 加载指定路径的文件节点
/// - enterSelectionMode: 进入选择模式
/// - exitSelectionMode: 退出选择模式
/// - toggleSelection: 切换节点选择状态
/// - selectAll: 全选当前目录的所有节点
/// - toggleViewMode: 切换视图模式（网格/列表）
/// - deleteSelected: 删除选中的节点
/// - createFolder: 创建文件夹
/// - refreshDirTree: 刷新目录树
///
/// 满足需求 1.1, 1.2, 1.3
class FileBrowserNotifier extends Notifier<FileBrowserState> {
  FileRepository get _repository => ref.read(fileRepositoryProvider);

  @override
  FileBrowserState build() {
    return const FileBrowserState();
  }

  /// 加载指定父节点 ID 的子节点
  ///
  /// [parentId] 父节点 ID，0 表示根节点
  /// [path] 当前路径，用于显示
  ///
  /// 满足需求 1.3
  Future<void> loadNodes({int parentId = 0, String path = '/'}) async {
    state = state.copyWith(
      isLoading: true,
      errorMessage: null,
      currentParentId: parentId,
      currentPath: path,
    );

    try {
      final nodes = parentId == 0
          ? _repository.getRootNodes()
          : _repository.getChildNodes(parentId);

      state = state.copyWith(nodes: nodes, isLoading: false);
      // 应用当前排序配置
      _sortNodes();

      debugPrint(
        '[FileBrowserNotifier] loadNodes: parentId=$parentId, count=${nodes.length}',
      );
    } catch (e) {
      debugPrint('[FileBrowserNotifier] loadNodes error: $e');
      state = state.copyWith(isLoading: false, errorMessage: '加载失败: $e');
    }
  }

  /// 进入选择模式
  ///
  /// [initialNode] 可选的初始选中节点
  ///
  /// 满足需求 1.2
  void enterSelectionMode([FileNode? initialNode]) {
    final selectedIds = initialNode != null ? {initialNode.nodeid} : <int>{};
    state = state.copyWith(isSelectionMode: true, selectedIds: selectedIds);
    // 同步更新 fileSelectionProvider，以便 MainTabPage 隐藏底部导航栏
    ref.read(fileSelectionProvider.notifier).set(true);
    debugPrint(
      '[FileBrowserNotifier] enterSelectionMode: initialNode=${initialNode?.name}',
    );
  }

  /// 退出选择模式
  ///
  /// 清空选中状态
  ///
  /// 满足需求 1.2
  void exitSelectionMode() {
    state = state.copyWith(isSelectionMode: false, selectedIds: {});
    // 同步更新 fileSelectionProvider，以便 MainTabPage 显示底部导航栏
    ref.read(fileSelectionProvider.notifier).set(false);
    debugPrint('[FileBrowserNotifier] exitSelectionMode');
  }

  /// 切换节点选择状态
  ///
  /// [node] 要切换选择状态的节点
  ///
  /// 满足需求 1.2
  void toggleSelection(FileNode node) {
    final newSelectedIds = Set<int>.from(state.selectedIds);
    if (newSelectedIds.contains(node.nodeid)) {
      newSelectedIds.remove(node.nodeid);
    } else {
      newSelectedIds.add(node.nodeid);
    }

    // 如果没有选中任何节点，自动退出选择模式
    if (newSelectedIds.isEmpty) {
      exitSelectionMode();
      return;
    }

    state = state.copyWith(selectedIds: newSelectedIds);
    debugPrint(
      '[FileBrowserNotifier] toggleSelection: ${node.name}, selected=${newSelectedIds.length}',
    );
  }

  /// 全选当前目录的所有节点
  ///
  /// 满足需求 1.2
  void selectAll() {
    final allIds = state.nodes.map((n) => n.nodeid).toSet();
    state = state.copyWith(selectedIds: allIds);
    debugPrint('[FileBrowserNotifier] selectAll: count=${allIds.length}');
  }

  /// 取消全选
  void deselectAll() {
    state = state.copyWith(selectedIds: {});
    debugPrint('[FileBrowserNotifier] deselectAll');
  }

  /// 切换视图模式（网格/列表）
  void toggleViewMode() {
    state = state.copyWith(isGridMode: !state.isGridMode);
    debugPrint(
      '[FileBrowserNotifier] toggleViewMode: isGrid=${state.isGridMode}',
    );
  }

  /// 设置视图模式
  void setViewMode(bool isGridMode) {
    state = state.copyWith(isGridMode: isGridMode);
  }

  /// 检查节点是否被选中
  bool isSelected(FileNode node) {
    return state.selectedIds.contains(node.nodeid);
  }

  /// 获取选中的节点列表
  List<FileNode> getSelectedNodes() {
    return state.nodes
        .where((n) => state.selectedIds.contains(n.nodeid))
        .toList();
  }

  /// 删除选中的节点（移至回收站）
  ///
  /// 委托给 FileRepository
  ///
  /// 满足需求 6.4
  Future<bool> deleteSelected() async {
    if (state.selectedIds.isEmpty) return true;

    final nodeIds = state.selectedIds.toList();
    final selectedNodes = getSelectedNodes();
    debugPrint(
      '[FileBrowserNotifier] deleteSelected (to recycle bin): ids=$nodeIds',
    );

    // 移至回收站而非彻底删除
    final success = await _repository.moveNodesToRecycleBin(
      nodeIds,
      selectedNodes,
    );

    if (success) {
      // 退出选择模式并重新加载节点
      exitSelectionMode();
      await loadNodes(parentId: state.currentParentId, path: state.currentPath);
    }

    return success;
  }

  /// 彻底删除选中的节点（不经过回收站）
  ///
  /// 委托给 FileRepository
  Future<bool> permanentlyDeleteSelected() async {
    if (state.selectedIds.isEmpty) return true;

    final nodeIds = state.selectedIds.toList();
    debugPrint('[FileBrowserNotifier] permanentlyDeleteSelected: ids=$nodeIds');

    final success = await _repository.deleteNodes(nodeIds);

    if (success) {
      // 退出选择模式并重新加载节点
      exitSelectionMode();
      await loadNodes(parentId: state.currentParentId, path: state.currentPath);
    }

    return success;
  }

  /// 创建文件夹
  ///
  /// 委托给 FileRepository
  ///
  /// 满足需求 6.2
  Future<bool> createFolder({
    required String dirname,
    required String storagename,
    required String uuid,
    required int parentid,
    String? username,
  }) async {
    debugPrint('[FileBrowserNotifier] createFolder: $dirname in $storagename');

    final success = await _repository.createFolder(
      dirname: dirname,
      storagename: storagename,
      uuid: uuid,
      parentid: parentid,
      username: username,
    );

    if (success) {
      // 重新加载节点
      await loadNodes(parentId: state.currentParentId, path: state.currentPath);
    }

    return success;
  }

  /// 刷新目录树
  ///
  /// 委托给 FileRepository
  ///
  /// 满足需求 3.4
  Future<bool> refreshDirTree({String? username}) async {
    debugPrint('[FileBrowserNotifier] refreshDirTree');

    final success = await _repository.refreshDirTree(username: username);

    if (success) {
      // 重新加载当前目录的节点
      await loadNodes(parentId: state.currentParentId, path: state.currentPath);
    }

    return success;
  }

  /// 重新加载当前目录（从缓存读取，不请求接口）
  ///
  /// 用于外部更新缓存后刷新 UI
  Future<void> reloadCurrentDirectory() async {
    await loadNodes(parentId: state.currentParentId, path: state.currentPath);
  }

  /// 更新节点列表（用于外部刷新）
  void updateNodes(List<FileNode> nodes) {
    state = state.copyWith(nodes: nodes, isLoading: false);
  }

  /// 设置加载状态
  void setLoading(bool isLoading) {
    state = state.copyWith(isLoading: isLoading);
  }

  /// 设置错误信息
  void setError(String? errorMessage) {
    state = state.copyWith(errorMessage: errorMessage);
  }

  /// 设置排序配置
  void setSortConfig(SortConfig config) {
    state = state.copyWith(sortConfig: config);
    // 重新排序当前节点
    _sortNodes();
    debugPrint(
      '[FileBrowserNotifier] setSortConfig: field=${config.field.label}, direction=${config.direction}',
    );
  }

  /// 对节点列表进行排序
  void _sortNodes() {
    if (state.nodes.isEmpty) return;

    final sortedNodes = List<FileNode>.from(state.nodes);
    final config = state.sortConfig;

    sortedNodes.sort((a, b) {
      int result;
      switch (config.field) {
        case SortField.name:
          result = a.name.toLowerCase().compareTo(b.name.toLowerCase());
          break;
        case SortField.createTime:
          // 如果没有创建时间，使用修改时间
          final aTime = a.modifiedAt ?? DateTime(1970);
          final bTime = b.modifiedAt ?? DateTime(1970);
          result = aTime.compareTo(bTime);
          break;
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

      // 降序时反转结果
      if (config.direction == SortDirection.desc) {
        result = -result;
      }

      return result;
    });

    state = state.copyWith(nodes: sortedNodes);
  }
}
