/// 文件浏览状态模型
///
/// 使用 Freezed 定义不可变状态类
/// 满足需求 1.1
library;

import 'package:freezed_annotation/freezed_annotation.dart';
import '../models/file_node.dart';
import '../widgets/common/sort_selector.dart';

part 'file_browser_state.freezed.dart';

/// 文件浏览状态
///
/// 包含文件浏览所需的所有状态：
/// - nodes: 当前目录的文件节点列表
/// - isLoading: 是否正在加载
/// - isSelectionMode: 是否处于选择模式
/// - selectedIds: 已选中的节点 ID 集合
/// - isGridMode: 是否为网格视图模式
/// - currentPath: 当前路径
/// - errorMessage: 错误信息
///
/// 满足需求 1.1
@freezed
abstract class FileBrowserState with _$FileBrowserState {
  const factory FileBrowserState({
    /// 当前目录的文件节点列表
    @Default([]) List<FileNode> nodes,

    /// 是否正在加载
    @Default(true) bool isLoading,

    /// 是否处于选择模式
    @Default(false) bool isSelectionMode,

    /// 已选中的节点 ID 集合
    @Default({}) Set<int> selectedIds,

    /// 是否为网格视图模式
    @Default(true) bool isGridMode,

    /// 当前路径
    @Default('/') String currentPath,

    /// 当前父节点 ID（用于获取子节点）
    @Default(0) int currentParentId,

    /// 错误信息
    String? errorMessage,

    /// 排序配置
    @Default(SortConfig()) SortConfig sortConfig,
  }) = _FileBrowserState;
}
