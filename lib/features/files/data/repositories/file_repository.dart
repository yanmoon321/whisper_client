/// 文件数据仓库
///
/// 负责文件操作的数据访问层，与 UI 组件解耦
/// 满足需求 3.1, 3.2, 3.3, 3.4, 3.5
library;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/providers/connection_provider.dart';
import '../../../../core/services/nas/nas_bridge.dart';
import '../../models/file_node.dart';
import '../../providers/recycle_bin_provider.dart';

/// FileRepository Provider
///
/// 提供 FileRepository 实例，注入 ConnectionProvider 依赖
/// 满足需求 3.1
final fileRepositoryProvider = Provider<FileRepository>((ref) {
  return FileRepository(ref);
});

/// 文件数据仓库
///
/// 提供文件操作的数据访问方法：
/// - 获取根节点和子节点
/// - 创建文件夹
/// - 删除节点
/// - 搜索节点
/// - 刷新目录树
///
/// 满足需求 3.1
class FileRepository {
  final Ref _ref;

  FileRepository(this._ref);

  /// 获取根节点列表
  ///
  /// 从 NasBridge.dirTree 获取 parentid == 0 的节点
  /// 满足需求 3.1
  List<FileNode> getRootNodes() {
    final tree = NasBridge.dirTree;
    if (tree == null || tree.isEmpty) {
      return [];
    }

    final rootNodes = tree.where((n) => (n['parentid'] ?? 0) == 0).toList();
    return rootNodes.map(_mapToFileNode).toList();
  }

  /// 获取指定父节点的子节点列表
  ///
  /// [parentId] 父节点 ID
  /// 从 NasBridge.dirTree 获取 parentid == parentId 的节点
  /// 满足需求 3.1
  List<FileNode> getChildNodes(int parentId) {
    final tree = NasBridge.dirTree;
    if (tree == null || tree.isEmpty) {
      return [];
    }

    final childNodes = tree
        .where((n) => (n['parentid'] ?? 0) == parentId)
        .toList();
    return childNodes.map(_mapToFileNode).toList();
  }

  /// 根据路径获取子节点列表
  ///
  /// [path] 路径字符串，如 '/folder1/subfolder'
  /// 先找到路径对应的节点，再获取其子节点
  /// 满足需求 3.1
  List<FileNode> getChildNodesByPath(String path) {
    final result = getChildNodesByPathWithInfo(path);
    return result.nodes;
  }

  /// 根据路径获取子节点列表，同时返回当前文件夹 ID
  ///
  /// [path] 路径字符串，如 '/folder1/subfolder'
  /// 返回 (nodes: 子节点列表, folderId: 当前文件夹ID)
  ({List<FileNode> nodes, int folderId}) getChildNodesByPathWithInfo(
    String path,
  ) {
    final tree = NasBridge.dirTree;
    if (tree == null || tree.isEmpty) {
      return (nodes: [], folderId: 0);
    }

    // 如果是根路径，返回根节点
    if (path == '/' || path.isEmpty) {
      return (nodes: getRootNodes(), folderId: 0);
    }

    // 解析路径，找到对应的节点
    final pathParts = path.split('/').where((p) => p.isNotEmpty).toList();
    if (pathParts.isEmpty) {
      return (nodes: getRootNodes(), folderId: 0);
    }

    // 从根节点开始，逐级查找
    int? currentParentId = 0;
    for (final part in pathParts) {
      final node = tree.firstWhere(
        (n) =>
            (n['parentid'] ?? 0) == currentParentId &&
            (n['nodename']?.toString() ?? '') == part,
        orElse: () => <String, dynamic>{},
      );
      if (node.isEmpty) {
        debugPrint('[FileRepository] Path not found: $path at part: $part');
        return (nodes: [], folderId: 0);
      }
      currentParentId = node['nodeid'] as int?;
    }

    if (currentParentId == null) {
      return (nodes: [], folderId: 0);
    }

    return (nodes: getChildNodes(currentParentId), folderId: currentParentId);
  }

  /// 创建文件夹
  ///
  /// [dirname] 文件夹名称
  /// [storagename] 存储空间名称
  /// [uuid] 存储空间唯一标识
  /// [parentid] 父节点 ID
  /// [username] 用户名
  ///
  /// 返回是否创建成功
  /// 满足需求 3.2
  Future<bool> createFolder({
    required String dirname,
    required String storagename,
    required String uuid,
    required int parentid,
    String? username,
  }) async {
    try {
      final api = _ref.read(connectionProvider.notifier).api;
      final currentUsername =
          username ?? _ref.read(authProvider).username ?? '';
      final res = await api.dirCreate(
        data: (
          dirname: dirname,
          storagename: storagename,
          uuid: uuid,
          parentid: parentid,
          username: currentUsername,
        ),
      );

      final jb = api.jsonOrNull<Map<String, dynamic>>(res) ?? {};
      if (jb['success'] != true) {
        final message = (jb['message'] as String?) ?? '创建失败';
        debugPrint('[FileRepository] createFolder failed: $message');
        return false;
      }

      debugPrint(
        '[FileRepository] createFolder success: ${jb['fullpath']} id=${jb['folderid']}',
      );

      // 刷新目录树缓存
      await refreshDirTree();
      return true;
    } catch (e) {
      debugPrint('[FileRepository] createFolder error: $e');
      return false;
    }
  }

  /// 删除节点（彻底删除）
  ///
  /// [nodeIds] 要删除的节点 ID 列表
  ///
  /// 返回是否删除成功
  /// 满足需求 3.3
  Future<bool> deleteNodes(List<int> nodeIds) async {
    if (nodeIds.isEmpty) return true;

    try {
      final api = _ref.read(connectionProvider.notifier).api;
      final res = await api.delNodes(nodeids: nodeIds);
      final m = api.jsonOrNull<Map<String, dynamic>>(res);
      final msg = m?['message']?.toString() ?? '';

      debugPrint('[FileRepository] deleteNodes response: $msg');

      // 刷新目录树缓存
      await refreshDirTree();
      return true;
    } catch (e) {
      debugPrint('[FileRepository] deleteNodes error: $e');
      return false;
    }
  }

  /// 将节点移至回收站
  ///
  /// [nodeIds] 要移至回收站的节点 ID 列表
  /// [nodes] 对应的节点信息列表（保留参数兼容性，但不再使用）
  ///
  /// 返回是否成功
  Future<bool> moveNodesToRecycleBin(
    List<int> nodeIds,
    List<FileNode> nodes,
  ) async {
    if (nodeIds.isEmpty) return true;

    try {
      final api = _ref.read(connectionProvider.notifier).api;
      final res = await api.setNodesToBin(nodeIds: nodeIds);
      debugPrint('[FileRepository] moveNodesToRecycleBin 请求参数为: $nodeIds');
      debugPrint('[FileRepository] moveNodesToRecycleBin 响应结果为: $res');

      final m = api.jsonOrNull<Map<String, dynamic>>(res);
      final success = m?['success'] == true;

      if (success) {
        // 刷新回收站列表（从接口获取最新数据）
        _ref.read(recycleBinProvider.notifier).refresh();
        // 刷新目录树缓存
        await refreshDirTree();
      }

      return success;
    } catch (e) {
      debugPrint('[FileRepository] moveNodesToRecycleBin error: $e');
      return false;
    }
  }

  /// 从回收站恢复单个节点
  ///
  /// [nodeId] 要恢复的节点 ID
  ///
  /// 返回是否成功
  Future<bool> restoreNodeFromRecycleBin(int nodeId) async {
    try {
      final api = _ref.read(connectionProvider.notifier).api;
      final res = await api.restoreNodeFromBin(nodeId: nodeId);
      final m = api.jsonOrNull<Map<String, dynamic>>(res);
      final success = m?['success'] == true;
      final msg = m?['message']?.toString() ?? '';

      debugPrint('[FileRepository] restoreNodeFromRecycleBin response: $msg');

      if (success) {
        // 刷新回收站列表
        _ref.read(recycleBinProvider.notifier).refresh();
        // 刷新目录树缓存
        await refreshDirTree();
      }

      return success;
    } catch (e) {
      debugPrint('[FileRepository] restoreNodeFromRecycleBin error: $e');
      return false;
    }
  }

  /// 从回收站批量恢复多个节点
  ///
  /// [nodeIds] 要恢复的节点 ID 列表
  /// [skipRecycleBinRefresh] 是否跳过回收站刷新（用于乐观更新场景）
  ///
  /// 返回成功恢复的数量
  Future<int> restoreNodesFromRecycleBin(
    List<int> nodeIds, {
    bool skipRecycleBinRefresh = false,
  }) async {
    if (nodeIds.isEmpty) return 0;

    try {
      final api = _ref.read(connectionProvider.notifier).api;
      final responses = await api.restoreNodesFromBin(nodeIds: nodeIds);

      int successCount = 0;
      debugPrint(
        "restoreNodesFromRecycleBin 传入的id为 node_id $nodeIds  响应结果为 $responses",
      );

      for (int i = 0; i < responses.length; i++) {
        final m = api.jsonOrNull<Map<String, dynamic>>(responses[i]);
        if (m?['success'] == true) {
          successCount++;
        }
      }

      debugPrint(
        '[FileRepository] restoreNodesFromRecycleBin: $successCount/${nodeIds.length} restored',
      );

      if (successCount > 0) {
        // 刷新目录树缓存
        await refreshDirTree();
      }

      return successCount;
    } catch (e) {
      debugPrint('[FileRepository] restoreNodesFromRecycleBin error: $e');
      return 0;
    }
  }

  /// 搜索节点
  ///
  /// [keyword] 搜索关键词
  /// 排序规则（优先级从高到低）：
  /// 1. 名称以关键词开头 > 名称包含关键词
  /// 2. 文件夹 > 文件
  /// 3. 按名称字母排序
  ///
  /// 返回匹配的节点列表
  /// 满足需求 3.5
  List<FileNode> searchNodes(String keyword) {
    final tree = NasBridge.dirTree;
    if (tree == null || tree.isEmpty || keyword.isEmpty) {
      return [];
    }

    final lowerKeyword = keyword.toLowerCase();
    final results = <FileNode>[];

    for (final node in tree) {
      final nodeName = node['nodename']?.toString() ?? '';
      if (nodeName.toLowerCase().contains(lowerKeyword)) {
        results.add(_mapToFileNode(node));
      }
    }

    // 智能排序
    results.sort((a, b) {
      final aName = a.name.toLowerCase();
      final bName = b.name.toLowerCase();

      // 1. 以关键词开头的优先
      final aStartsWith = aName.startsWith(lowerKeyword);
      final bStartsWith = bName.startsWith(lowerKeyword);
      if (aStartsWith && !bStartsWith) return -1;
      if (!aStartsWith && bStartsWith) return 1;

      // 2. 文件夹优先于文件
      if (a.isDirectory && !b.isDirectory) return -1;
      if (!a.isDirectory && b.isDirectory) return 1;

      // 3. 按名称字母排序
      return aName.compareTo(bName);
    });

    return results;
  }

  /// 简单搜索（精确包含匹配，用于快速过滤）
  ///
  /// [keyword] 搜索关键词
  /// 使用简单的 contains 匹配，性能更好
  List<FileNode> searchNodesSimple(String keyword) {
    final tree = NasBridge.dirTree;
    if (tree == null || tree.isEmpty || keyword.isEmpty) {
      return [];
    }

    final lowerKeyword = keyword.toLowerCase();
    final results = <FileNode>[];

    for (final node in tree) {
      final name = (node['nodename']?.toString() ?? '').toLowerCase();
      if (name.contains(lowerKeyword)) {
        results.add(_mapToFileNode(node));
      }
    }

    return results;
  }

  /// 刷新目录树
  ///
  /// 从服务器拉取最新的目录树数据并缓存到 NasBridge
  /// 注意：网络失败时保留现有缓存，不清空数据
  /// 满足需求 3.4
  Future<bool> refreshDirTree({String? username}) async {
    try {
      final user = username ?? _ref.read(authProvider).username;
      if (user == null || user.isEmpty) {
        debugPrint('[FileRepository] 无法获取用户名，跳过刷新目录树');
        return false;
      }

      // 检查网络连接状态，无网络时直接返回失败但保留缓存
      final connectionState = _ref.read(connectionProvider);
      if (connectionState.status == ConnectionStatus.disconnected) {
        debugPrint('[FileRepository] 网络未连接，跳过刷新目录树（保留缓存）');
        return false;
      }

      final api = _ref.read(connectionProvider.notifier).api;
      final resDirs = await api.getDirs(username: user);
      debugPrint('[FileRepository] awqz${resDirs}');
      // 检查响应状态码，非 200 时保留缓存
      if (resDirs.statusCode != 200) {
        debugPrint(
          '[FileRepository] 目录树刷新失败: HTTP ${resDirs.statusCode}（保留缓存）',
        );
        return false;
      }

      final parsed = api.jsonOrNull<List>(resDirs);

      // 只有成功获取到数据时才更新缓存
      if (parsed != null) {
        final arr = parsed.cast<Map<String, dynamic>>();
        await NasBridge.setDirTree(arr);
        debugPrint('[FileRepository] 目录树刷新成功，目录数量: ${arr.length}');

        return true;
      } else {
        debugPrint('[FileRepository] 目录树响应数据为空（保留缓存）');
        return false;
      }
    } catch (e) {
      // 网络异常时保留现有缓存，不清空数据
      debugPrint('[FileRepository] 目录树刷新失败: $e（保留缓存）');
      return false;
    }
  }

  /// 将原始数据映射为 FileNode 对象
  FileNode _mapToFileNode(Map<String, dynamic> data) {
    final nodeid = data['nodeid'] as int? ?? 0;
    final id = nodeid.toString();
    final name = data['nodename']?.toString() ?? '';
    final type = data['type']?.toString() ?? 'dir';
    final size = (data['size'] is int)
        ? data['size'] as int
        : int.tryParse('${data['size']}') ?? 0;
    final updated = DateTime.tryParse(data['updated_at']?.toString() ?? '');
    final parentIdInt = data['parentid'] as int? ?? 0;
    final parentId = parentIdInt.toString();

    // 获取存储空间 UUID
    final storageUuid = data['uuid']?.toString();

    // 获取文件 UUID 名称（用于社区附件上传）
    // 注意：后端返回的字段名是 fileuuidname（无下划线）
    final fileUuidName = data['fileuuidname']?.toString();

    // 获取存储空间名称
    // 如果后端没有返回 storagename，则从路径或根节点名称获取
    String? storageName = data['storagename']?.toString();
    if (storageName == null || storageName.isEmpty) {
      // 对于根节点（parentid == 0），存储空间名称就是节点名称
      if (parentIdInt == 0) {
        storageName = name;
      } else {
        // 对于非根节点，尝试从目录树中找到根节点的名称
        storageName = _findStorageName(data);
      }
    }

    // 构建路径：从根节点到当前节点的完整路径
    final path = _buildNodePath(data);

    // 判断是否为文件夹：type == 'dir' 表示文件夹，否则 type 就是 MIME 类型
    final isDirectory = type == 'dir';

    return isDirectory
        ? FileNode.folder(
            nodeid: nodeid,
            id: id,
            name: name,
            path: path,
            parentId: parentId,
            storageUuid: storageUuid,
            storageName: storageName,
            modifiedAt: updated,
          )
        : FileNode.file(
            nodeid: nodeid,
            id: id,
            name: name,
            path: path,
            parentId: parentId,
            storageUuid: storageUuid,
            storageName: storageName,
            fileUuidName: fileUuidName, // 文件 UUID 名称（用于社区附件上传）
            sizeBytes: size,
            modifiedAt: updated,
            fileType: type, // type 字段就是 MIME 类型
          );
  }

  /// 构建节点的完整路径
  String _buildNodePath(Map<String, dynamic> data) {
    final tree = NasBridge.dirTree;
    if (tree == null) {
      return '/${data['nodename'] ?? ''}';
    }

    final pathParts = <String>[];
    var currentNode = data;

    // 向上遍历构建路径
    while (true) {
      final name = currentNode['nodename']?.toString() ?? '';
      if (name.isNotEmpty) {
        pathParts.insert(0, name);
      }

      final parentId = currentNode['parentid'] as int?;
      if (parentId == null || parentId == 0) {
        break;
      }

      // 查找父节点
      final parentNode = tree.firstWhere(
        (n) => (n['nodeid'] as int?) == parentId,
        orElse: () => <String, dynamic>{},
      );

      if (parentNode.isEmpty) {
        break;
      }

      currentNode = parentNode;
    }

    return '/${pathParts.join('/')}';
  }

  /// 根据节点 ID 获取节点信息
  FileNode? getNodeById(int nodeId) {
    final tree = NasBridge.dirTree;
    if (tree == null || tree.isEmpty) {
      return null;
    }

    final node = tree.firstWhere(
      (n) => (n['nodeid'] as int?) == nodeId,
      orElse: () => <String, dynamic>{},
    );

    if (node.isEmpty) {
      return null;
    }

    return _mapToFileNode(node);
  }

  /// 获取存储卷列表
  List<Map<String, dynamic>> getStorageVolumes() {
    return NasBridge.deriveStoragesFromTree(NasBridge.dirTree ?? []);
  }

  /// 从目录树中查找节点所属的存储空间名称
  /// 通过向上遍历找到根节点（parentid == 0）的名称
  String? _findStorageName(Map<String, dynamic> data) {
    final tree = NasBridge.dirTree;
    if (tree == null) return null;

    var currentNode = data;

    // 向上遍历找到根节点
    while (true) {
      final parentId = currentNode['parentid'] as int?;
      if (parentId == null || parentId == 0) {
        // 当前节点就是根节点，返回其名称或 storagename
        return currentNode['storagename']?.toString() ??
            currentNode['nodename']?.toString();
      }

      // 查找父节点
      final parentNode = tree.firstWhere(
        (n) => (n['nodeid'] as int?) == parentId,
        orElse: () => <String, dynamic>{},
      );

      if (parentNode.isEmpty) {
        break;
      }

      currentNode = parentNode;
    }

    return null;
  }
}
