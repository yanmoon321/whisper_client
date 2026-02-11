import 'package:flutter/foundation.dart';

import '../../../../core/services/nas/nas_api.dart';
import '../../models/models.dart';

/// 备份仓库接口
///
/// 定义备份模块相关的所有数据操作接口
abstract class BackupRepository {
  /// 获取远程仓库列表
  Future<List<BackupRepo>> listRepos();

  /// 获取备份目录列表
  Future<List<BackupFolder>> viewFolders(String username);

  /// 添加备份目录
  ///
  /// 返回是否成功
  Future<void> addBackupFolder({
    required int repoId,
    required String username,
    required String storageUuid,
    required String path,
  });

  /// 启动备份任务
  ///
  /// 返回后端 task_id（如果有），用于 UI 反馈与调试
  Future<int?> startBackup(int folderId);

  /// 查看备份任务列表
  Future<List<BackupTask>> viewBackupTasks(int folderId);

  /// 查看快照列表
  Future<List<Snapshot>> viewSnapshots(int folderId);

  /// 删除快照
  Future<void> removeSnapshot(int folderId, String shortId);

  /// 根据策略保留快照
  Future<KeepResult> keepSnapshots(int folderId, String keepType, int count);

  /// 从快照恢复
  ///
  /// 返回后端 task_id（如果有），用于 UI 反馈与调试
  Future<int?> restoreSnapshot(int folderId, String snapshotShortId);

  /// 查看恢复任务列表
  Future<List<RestoreTask>> viewRestoreTasks(int folderId);

  /// 删除备份目录
  Future<void> removeBackupFolder(int folderId);
}

/// 备份模块异常
class BackupException implements Exception {
  final String message;
  final String? code;
  final dynamic originalError;

  const BackupException(this.message, {this.code, this.originalError});

  @override
  String toString() => 'BackupException: $message';
}

/// 备份仓库实现
///
/// 封装 NasApi 的备份相关方法，返回类型化的模型对象
class BackupRepositoryImpl implements BackupRepository {
  final Api _api;

  BackupRepositoryImpl(this._api);

  /// 处理 API 响应
  ///
  /// 统一处理 success/message 格式
  /// 注意：不输出完整响应数据，避免泄露敏感信息（如仓库凭证）
  Map<String, dynamic> _handleResponse(dynamic responseData) {
    // 注意：不输出完整响应数据，避免泄露敏感信息
    debugPrint('[BackupRepository] 响应数据类型: ${responseData.runtimeType}');

    Map<String, dynamic> data;
    if (responseData is Map<String, dynamic>) {
      data = responseData;
    } else if (responseData is Map) {
      data = Map<String, dynamic>.from(responseData);
    } else if (responseData is String) {
      // 尝试解析 JSON 字符串
      // 注意：不输出完整字符串内容，避免泄露敏感信息
      debugPrint('[BackupRepository] 收到字符串响应，尝试解析');
      throw BackupException('响应格式错误: 收到字符串而非 JSON 对象');
    } else {
      throw BackupException('响应格式错误: 期望 Map，收到 ${responseData.runtimeType}');
    }

    final success = data['success'] == true;
    final message = data['message'] as String? ?? '未知错误';

    if (!success) {
      throw BackupException(message);
    }

    return data;
  }

  @override
  Future<List<BackupRepo>> listRepos() async {
    try {
      debugPrint('[BackupRepository] 获取仓库列表');
      final response = await _api.listBackupRepos();
      final data = _handleResponse(response.data);

      final reposList = data['repos'] as List<dynamic>? ?? [];
      final repos = reposList
          .map((json) => BackupRepo.fromJson(json as Map<String, dynamic>))
          .toList();

      debugPrint('[BackupRepository] 获取到 ${repos.length} 个仓库');
      return repos;
    } catch (e) {
      debugPrint('[BackupRepository] 获取仓库列表失败: $e');
      if (e is BackupException) rethrow;
      throw BackupException('获取仓库列表失败', originalError: e);
    }
  }

  @override
  Future<List<BackupFolder>> viewFolders(String username) async {
    try {
      debugPrint('[BackupRepository] 获取备份目录列表: $username');
      final response = await _api.viewBackupFolders(username: username);
      final data = _handleResponse(response.data);

      final foldersList = data['folders'] as List<dynamic>? ?? [];
      final folders = foldersList
          .map((json) => BackupFolder.fromJson(json as Map<String, dynamic>))
          .toList();

      debugPrint('[BackupRepository] 获取到 ${folders.length} 个备份目录');
      return folders;
    } catch (e) {
      debugPrint('[BackupRepository] 获取备份目录列表失败: $e');
      if (e is BackupException) rethrow;
      throw BackupException('获取备份目录列表失败', originalError: e);
    }
  }

  @override
  Future<void> addBackupFolder({
    required int repoId,
    required String username,
    required String storageUuid,
    required String path,
  }) async {
    try {
      debugPrint('[BackupRepository] 添加备份目录: $path');
      final response = await _api.addBackupFolder(
        repoId: repoId,
        username: username,
        storageUuid: storageUuid,
        path: path,
      );
      _handleResponse(response.data);
      debugPrint('[BackupRepository] 添加备份目录成功');
    } catch (e) {
      debugPrint('[BackupRepository] 添加备份目录失败: $e');
      if (e is BackupException) rethrow;
      throw BackupException('添加备份目录失败', originalError: e);
    }
  }

  @override
  Future<int?> startBackup(int folderId) async {
    try {
      debugPrint('[BackupRepository] 启动备份任务: folderId=$folderId');
      final response = await _api.startBackup(folderId: folderId);
      final data = _handleResponse(response.data);

      // 解析 task_id（如果后端返回）
      final taskId = data['task_id'] as int?;
      debugPrint('[BackupRepository] 启动备份任务成功, taskId=$taskId');
      return taskId;
    } catch (e) {
      debugPrint('[BackupRepository] 启动备份任务失败: $e');
      if (e is BackupException) rethrow;
      throw BackupException('启动备份任务失败', originalError: e);
    }
  }

  @override
  Future<List<BackupTask>> viewBackupTasks(int folderId) async {
    try {
      debugPrint('[BackupRepository] 获取备份任务列表: folderId=$folderId');
      final response = await _api.viewBackupTasks(folderId: folderId);
      final data = _handleResponse(response.data);

      final tasksList = data['tasks'] as List<dynamic>? ?? [];
      final tasks = tasksList
          .map(
            (json) => BackupTask.fromJson(
              json as Map<String, dynamic>,
              folderId: folderId,
            ),
          )
          .toList();

      debugPrint('[BackupRepository] 获取到 ${tasks.length} 个备份任务');
      return tasks;
    } catch (e) {
      debugPrint('[BackupRepository] 获取备份任务列表失败: $e');
      if (e is BackupException) rethrow;
      throw BackupException('获取备份任务列表失败', originalError: e);
    }
  }

  @override
  Future<List<Snapshot>> viewSnapshots(int folderId) async {
    try {
      debugPrint('[BackupRepository] 获取快照列表: folderId=$folderId');
      final response = await _api.viewSnapshots(folderId: folderId);
      final data = _handleResponse(response.data);

      final snapshotsList = data['snapshots'] as List<dynamic>? ?? [];
      final snapshots = snapshotsList
          .map((json) => Snapshot.fromJson(json as Map<String, dynamic>))
          .toList();

      debugPrint('[BackupRepository] 获取到 ${snapshots.length} 个快照');
      return snapshots;
    } catch (e) {
      debugPrint('[BackupRepository] 获取快照列表失败: $e');
      if (e is BackupException) rethrow;
      throw BackupException('获取快照列表失败', originalError: e);
    }
  }

  @override
  Future<void> removeSnapshot(int folderId, String shortId) async {
    try {
      debugPrint(
        '[BackupRepository] 删除快照: folderId=$folderId, shortId=$shortId',
      );
      final response = await _api.removeSnapshot(
        folderId: folderId,
        shortId: shortId,
      );
      _handleResponse(response.data);
      debugPrint('[BackupRepository] 删除快照成功');
    } catch (e) {
      debugPrint('[BackupRepository] 删除快照失败: $e');
      if (e is BackupException) rethrow;
      throw BackupException('删除快照失败', originalError: e);
    }
  }

  @override
  Future<KeepResult> keepSnapshots(
    int folderId,
    String keepType,
    int count,
  ) async {
    try {
      debugPrint(
        '[BackupRepository] 应用保留策略: folderId=$folderId, keepType=$keepType, count=$count',
      );
      final response = await _api.keepSnapshots(
        folderId: folderId,
        keepType: keepType,
        count: count,
      );
      final data = _handleResponse(response.data);

      final result = KeepResult.fromJson(data);
      debugPrint('[BackupRepository] 保留策略执行成功: ${result.summary}');
      return result;
    } catch (e) {
      debugPrint('[BackupRepository] 应用保留策略失败: $e');
      if (e is BackupException) rethrow;
      throw BackupException('应用保留策略失败', originalError: e);
    }
  }

  @override
  Future<int?> restoreSnapshot(int folderId, String snapshotShortId) async {
    try {
      debugPrint(
        '[BackupRepository] 从快照恢复: folderId=$folderId, snapshotShortId=$snapshotShortId',
      );
      final response = await _api.restoreSnapshot(
        folderId: folderId,
        snapshotShortId: snapshotShortId,
      );
      final data = _handleResponse(response.data);

      // 解析 task_id（如果后端返回）
      final taskId = data['task_id'] as int?;
      debugPrint('[BackupRepository] 恢复任务启动成功, taskId=$taskId');
      return taskId;
    } catch (e) {
      debugPrint('[BackupRepository] 从快照恢复失败: $e');
      if (e is BackupException) rethrow;
      throw BackupException('从快照恢复失败', originalError: e);
    }
  }

  @override
  Future<List<RestoreTask>> viewRestoreTasks(int folderId) async {
    try {
      debugPrint('[BackupRepository] 获取恢复任务列表: folderId=$folderId');
      final response = await _api.viewRestoreTasks(folderId: folderId);
      final data = _handleResponse(response.data);

      final tasksList = data['tasks'] as List<dynamic>? ?? [];
      final tasks = tasksList
          .map(
            (json) => RestoreTask.fromJson(
              json as Map<String, dynamic>,
              folderId: folderId,
            ),
          )
          .toList();

      debugPrint('[BackupRepository] 获取到 ${tasks.length} 个恢复任务');
      return tasks;
    } catch (e) {
      debugPrint('[BackupRepository] 获取恢复任务列表失败: $e');
      if (e is BackupException) rethrow;
      throw BackupException('获取恢复任务列表失败', originalError: e);
    }
  }

  @override
  Future<void> removeBackupFolder(int folderId) async {
    try {
      debugPrint('[BackupRepository] 删除备份目录: folderId=$folderId');
      final response = await _api.removeBackupFolder(folderId: folderId);
      _handleResponse(response.data);
      debugPrint('[BackupRepository] 删除备份目录成功');
    } catch (e) {
      debugPrint('[BackupRepository] 删除备份目录失败: $e');
      if (e is BackupException) rethrow;
      throw BackupException('删除备份目录失败', originalError: e);
    }
  }
}
