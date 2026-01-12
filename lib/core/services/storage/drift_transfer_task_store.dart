// Drift 实现的传输任务存储
//
// 使用 SQLite 持久化传输任务数据

import '../../../features/files/models/transfer_task.dart';
import 'app_database.dart';
import 'transfer_task_store.dart';

/// Drift 实现的传输任务存储
class DriftTransferTaskStore implements TransferTaskStore {
  late final AppDatabase _db;
  bool _initialized = false;

  @override
  Future<void> initialize() async {
    if (_initialized) return;
    _db = AppDatabase.instance;
    _initialized = true;
  }

  @override
  Future<void> close() async {
    // AppDatabase 是单例，不在这里关闭
    _initialized = false;
  }

  @override
  Future<List<TransferTask>> getTasksForUser(
    String peerId,
    String username,
  ) async {
    final rows = await _db.getTasksForUser(peerId, username);
    return rows.map(_rowToTask).toList();
  }

  @override
  Future<void> saveTask(
    String peerId,
    String username,
    TransferTask task,
  ) async {
    final row = _taskToRow(peerId, username, task);
    await _db.upsertTask(row);
  }

  @override
  Future<void> updateTaskStatus(
    String taskId, {
    required TransferStatus status,
    double? progress,
    String? speed,
    String? message,
    int? completedChunks,
    int? totalChunks,
  }) async {
    await _db.updateTaskStatus(
      taskId,
      status: status.name,
      progress: progress,
      speed: speed,
      message: message,
      completedChunks: completedChunks,
      totalChunks: totalChunks,
    );
  }

  @override
  Future<void> deleteTask(String taskId) async {
    await _db.deleteTask(taskId);
  }

  @override
  Future<void> deleteTasks(List<String> taskIds) async {
    await _db.deleteTasks(taskIds);
  }

  @override
  Future<void> deleteAllTasksForUser(String peerId, String username) async {
    await _db.deleteAllTasksForUser(peerId, username);
  }

  /// 将数据库行转换为领域模型
  TransferTask _rowToTask(TransferTaskRow row) {
    return TransferTask(
      id: row.id,
      type: TransferType.values.firstWhere(
        (e) => e.name == row.type,
        orElse: () => TransferType.upload,
      ),
      filePath: row.filePath,
      targetPath: row.targetPath,
      fileName: row.fileName,
      fileSize: row.fileSize,
      createdAt: DateTime.fromMillisecondsSinceEpoch(row.createdAtMillis),
      storageName: row.storageName,
      mimeType: row.mimeType,
      status: TransferStatus.values.firstWhere(
        (e) => e.name == row.status,
        orElse: () => TransferStatus.failed,
      ),
      progress: row.progress,
      speed: row.speed,
      message: row.message,
      completedChunks: row.completedChunks,
      totalChunks: row.totalChunks,
    );
  }

  /// 将领域模型转换为数据库行
  TransferTaskRow _taskToRow(
    String peerId,
    String username,
    TransferTask task,
  ) {
    return TransferTaskRow(
      id: task.id,
      peerId: peerId,
      username: username,
      type: task.type.name,
      filePath: task.filePath,
      targetPath: task.targetPath,
      fileName: task.fileName,
      fileSize: task.fileSize,
      createdAtMillis: task.createdAt.millisecondsSinceEpoch,
      storageName: task.storageName,
      mimeType: task.mimeType,
      status: task.status.name,
      progress: task.progress,
      speed: task.speed,
      message: task.message,
      completedChunks: task.completedChunks,
      totalChunks: task.totalChunks,
    );
  }
}
