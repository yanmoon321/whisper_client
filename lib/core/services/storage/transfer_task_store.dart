// 传输任务存储接口
//
// 抽象传输任务的持久化操作，隔离具体存储实现
// 当前使用 Drift(SQLite) 实现

import '../../../features/files/models/transfer_task.dart';

/// 传输任务存储接口
///
/// 提供传输任务的 CRUD 操作
/// 按 peerId + username 隔离不同用户的数据
abstract class TransferTaskStore {
  /// 初始化存储
  Future<void> initialize();

  /// 关闭存储
  Future<void> close();

  /// 获取指定用户的所有任务
  ///
  /// [peerId] NAS PeerID
  /// [username] 用户名
  /// 返回按创建时间降序排列的任务列表
  Future<List<TransferTask>> getTasksForUser(String peerId, String username);

  /// 保存任务（插入或更新）
  Future<void> saveTask(String peerId, String username, TransferTask task);

  /// 更新任务状态
  Future<void> updateTaskStatus(
    String taskId, {
    required TransferStatus status,
    double? progress,
    String? speed,
    String? message,
    int? completedChunks,
    int? totalChunks,
  });

  /// 删除任务
  Future<void> deleteTask(String taskId);

  /// 批量删除任务
  Future<void> deleteTasks(List<String> taskIds);

  /// 删除指定用户的所有任务
  Future<void> deleteAllTasksForUser(String peerId, String username);
}
