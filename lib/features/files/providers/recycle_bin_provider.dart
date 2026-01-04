import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/connection_provider.dart';
import '../models/file_node.dart';

/// 回收站状态
class RecycleBinState {
  final List<FileNode> items;
  final bool isLoading;

  const RecycleBinState({this.items = const [], this.isLoading = false});

  RecycleBinState copyWith({List<FileNode>? items, bool? isLoading}) {
    return RecycleBinState(
      items: items ?? this.items,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

/// 回收站 Notifier
///
/// 管理回收站中的文件/文件夹列表
/// 数据来源于接口 /listRecycleBin
class RecycleBinNotifier extends Notifier<RecycleBinState> {
  @override
  RecycleBinState build() {
    return const RecycleBinState();
  }

  /// 从接口加载回收站列表
  /// 如果未传入用户名，则从 AuthProvider 获取当前登录用户名
  Future<void> loadFromApi({String? username}) async {
    final user = username ?? ref.read(authProvider).username;
    if (user == null || user.isEmpty) {
      debugPrint('[RecycleBin] 无法获取用户名，跳过加载');
      return;
    }

    state = state.copyWith(isLoading: true);
    try {
      final api = ref.read(connectionProvider.notifier).api;
      final res = await api.listRecycleBin(username: user);
      final m = api.jsonOrNull<Map<String, dynamic>>(res);

      debugPrint('[RecycleBin] 响应: $m');

      if (m?['success'] == true) {
        final nodes = (m?['nodes'] as List<dynamic>?) ?? [];
        final items = nodes
            .map((n) => _mapToFileNode(n as Map<String, dynamic>))
            .toList();
        state = state.copyWith(items: items, isLoading: false);
        debugPrint('[RecycleBin] Loaded ${items.length} items from API');
      } else {
        debugPrint('[RecycleBin] Load failed: ${m?['message']}');
        state = state.copyWith(isLoading: false);
      }
    } catch (e) {
      debugPrint('[RecycleBin] Load error: $e');
      state = state.copyWith(isLoading: false);
    }
  }

  /// 刷新回收站列表
  /// 如果未传入用户名，则从 AuthProvider 获取当前登录用户名
  Future<void> refresh({String? username}) async {
    await loadFromApi(username: username);
  }

  /// 从回收站移除项目（本地状态更新）
  void removeItems(List<int> nodeIds) {
    final newItems = state.items
        .where((item) => !nodeIds.contains(item.nodeid))
        .toList();
    state = state.copyWith(items: newItems);
  }

  /// 清空回收站
  void clear() {
    state = state.copyWith(items: []);
  }

  /// 设置加载状态
  void setLoading(bool loading) {
    state = state.copyWith(isLoading: loading);
  }

  /// 将接口返回的数据映射为 FileNode
  FileNode _mapToFileNode(Map<String, dynamic> data) {
    final nodeid = data['id'] as int? ?? 0;
    final id = nodeid.toString();
    final name = data['name']?.toString() ?? '';
    final type = data['type']?.toString() ?? 'dir';
    final size = (data['size'] is int)
        ? data['size'] as int
        : int.tryParse('${data['size']}') ?? 0;
    final updated = DateTime.tryParse(data['updated_at']?.toString() ?? '');
    final parentIdInt = data['parent_id'] as int? ?? 0;
    final parentId = parentIdInt.toString();
    final storageName = data['storage_name']?.toString();
    final path = data['path_with_name']?.toString() ?? '/$name';

    return type == 'dir'
        ? FileNode.folder(
            nodeid: nodeid,
            id: id,
            name: name,
            path: path,
            parentId: parentId,
            storageName: storageName,
            modifiedAt: updated,
          )
        : FileNode.file(
            nodeid: nodeid,
            id: id,
            name: name,
            path: path,
            parentId: parentId,
            storageName: storageName,
            sizeBytes: size,
            modifiedAt: updated,
          );
  }
}

/// 回收站 Provider 实例
final recycleBinProvider =
    NotifierProvider<RecycleBinNotifier, RecycleBinState>(() {
      return RecycleBinNotifier();
    });
