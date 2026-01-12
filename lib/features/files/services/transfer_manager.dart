import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/nas/nas_bridge.dart';
import '../models/transfer_task.dart';
import 'file_uploader.dart';
import 'dart:io';
import 'dart:async';
import '../../../core/providers/connection_provider.dart';
import '../../../core/services/transfer/foreground_transfer_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../data/repositories/file_repository.dart';
import '../../../core/services/storage/transfer_task_store.dart';
import '../../../core/services/storage/storage_provider.dart';

// 全局 Provider，使用 NotifierProvider
final transferManagerProvider =
    NotifierProvider<TransferManager, List<TransferTask>>(() {
      return TransferManager();
    });

class TransferManager extends Notifier<List<TransferTask>> {
  // 本地维护活跃的上传器
  final Map<String, FileUploader> _uploaders = {};

  // 当前用户的 PeerID 和用户名（用于 Store 隔离）
  String? _currentPeerId;
  String? _currentUsername;

  // 上传队列：确保 /upload/init 请求串行执行，避免后端 SQLite 锁冲突
  Future<void> _currentInitTask = Future.value();

  // 依赖项
  final ForegroundTransferService _foregroundService =
      ForegroundTransferService();

  // 存储键名常量（与 ConnectionProvider 保持一致）
  static const _kNasPeerIdKey = 'nas_peer_id';

  @override
  List<TransferTask> build() {
    // 这里不再自动初始化，因为需要从 AuthProvider 获取用户名
    // 初始化现在由 AuthProvider（登录/调试模式）严格触发
    return [];
  }

  /// 获取 TransferTaskStore
  TransferTaskStore get _store => ref.read(transferTaskStoreProvider);

  /// 根据当前连接的 NAS PeerID + 用户名初始化存储
  /// 这是操作用户的唯一数据来源
  Future<void> _initFromConnectionService(String username) async {
    // 优先从 ConnectionProvider 内存中读取
    String? peerId = ref.read(connectionProvider).nasPeerId;
    debugPrint('[TransferManager] ConnectionProvider.nasPeerId: $peerId');

    // 如果内存中没有，尝试从本地存储读取（解决初始化时序问题）
    if (peerId == null || peerId.isEmpty) {
      debugPrint(
        '[TransferManager] ConnectionProvider 中未找到 PeerID，尝试从本地存储读取...',
      );
      const storage = FlutterSecureStorage();
      peerId = await storage.read(key: _kNasPeerIdKey);
      debugPrint('[TransferManager] 本地存储中的 PeerID: $peerId');
    }

    // 如果还是没有，使用默认 PeerID（临时方案）
    if (peerId == null || peerId.isEmpty) {
      peerId = NasBridge.defaultNasPeerId;
      debugPrint('[TransferManager] 使用默认 PeerID: $peerId');
    }

    if (peerId.isEmpty) {
      debugPrint('[TransferManager] 警告: 未找到 NAS PeerID，跳过存储初始化');
      debugPrint('[TransferManager] 提示: 请确保登录时服务器返回了 naspeerid 字段');
      return;
    }

    debugPrint('[TransferManager] 使用 PeerID: $peerId, 用户名: $username');
    await _initStorageForUser(peerId, username);
  }

  /// 公开方法：强制刷新存储（例如登录后/切换设备后）
  Future<void> refreshStorage(String username) async {
    await _initFromConnectionService(username);
  }

  Future<void> _initStorageForUser(String peerId, String username) async {
    // 清理 PeerID 和用户名中的特殊字符
    final safePeerId = peerId.replaceAll(RegExp(r'[^\w]'), '_');
    final safeUsername = username.replaceAll(RegExp(r'[^\w]'), '_');

    // 如果已经是同一用户，不需要重新加载
    if (_currentPeerId == safePeerId && _currentUsername == safeUsername) {
      return;
    }

    _currentPeerId = safePeerId;
    _currentUsername = safeUsername;

    debugPrint('[TransferManager] 正在为用户初始化存储: $username @ NAS: $peerId');

    // 从 SQLite 加载任务
    final tasks = await _store.getTasksForUser(safePeerId, safeUsername);

    // 恢复逻辑：将"上传中"状态重置为"已暂停"，防止状态锁定
    final recoveredTasks = <TransferTask>[];
    for (final t in tasks) {
      if (t.status == TransferStatus.uploading ||
          t.status == TransferStatus.pending) {
        final recovered = t.copyWith(
          status: TransferStatus.paused,
          message: '应用已重启，任务暂停',
        );
        recoveredTasks.add(recovered);
        // 更新数据库中的状态
        await _store.updateTaskStatus(
          t.id,
          status: TransferStatus.paused,
          message: '应用已重启，任务暂停',
        );
      } else {
        recoveredTasks.add(t);
      }
    }

    // 按创建时间降序排序（最新的在前）
    recoveredTasks.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    state = recoveredTasks;
    debugPrint('[TransferManager] 加载了 ${recoveredTasks.length} 个任务');
  }

  Future<void> startUpload({
    required String filePath,
    required String targetPath,
    required String storageUuid,
    required String storageName,
    required String username,
    required int parentId,
    String? mimeType,
  }) async {
    // 严格检查：必须已初始化存储
    if (_currentPeerId == null || _currentUsername == null) {
      // 最后尝试使用传入的用户名初始化
      await _initFromConnectionService(username);
      if (_currentPeerId == null || _currentUsername == null) {
        debugPrint('[TransferManager] 严重错误: 无法开始上传，存储未初始化（可能缺少 PeerID）');
        return;
      }
    }

    final file = File(filePath);
    if (!file.existsSync()) {
      debugPrint('[TransferManager] 错误: 文件不存在: $filePath');
      return;
    }

    final fileName = file.uri.pathSegments.last;
    final fileSize = await file.length();
    final taskId = '${DateTime.now().millisecondsSinceEpoch}_$fileName';

    // 1. 创建任务对象
    final task = TransferTask(
      id: taskId,
      type: TransferType.upload,
      filePath: filePath,
      targetPath: targetPath,
      fileName: fileName,
      fileSize: fileSize,
      createdAt: DateTime.now(),
      storageName: storageName,
      mimeType: mimeType,
      status: TransferStatus.pending,
    );

    // 2. 立即持久化到 SQLite
    await _store.saveTask(_currentPeerId!, _currentUsername!, task);

    // 3. 更新内存状态
    state = [task, ...state];

    // 4. 启动上传任务
    _queueUpload(task, storageUuid, username, parentId);
  }

  void _queueUpload(
    TransferTask task,
    String storageUuid,
    String username,
    int parentId,
  ) {
    final connectionNotifier = ref.read(connectionProvider.notifier);
    final uploader = FileUploader(
      filePath: task.filePath,
      targetPath: task.targetPath,
      storageUuid: storageUuid,
      storageName: task.storageName,
      username: username,
      parentId: parentId,
      api: connectionNotifier.api,
      getConnectionStatus: () => ref.read(connectionProvider).status,
      checkConnection: () => connectionNotifier.checkConnection(),
      mimeType: task.mimeType,
      onProgress: (progress, speed) {
        _updateTaskProgress(task.id, progress, speed);
        _updateForegroundNotification();
      },
    );

    _uploaders[task.id] = uploader;
    _updateTaskStatus(task.id, TransferStatus.uploading, message: "正在上传...");

    _foregroundService.onTransferStarted();

    uploader
        .start()
        .then((_) async {
          debugPrint('[TransferManager] 上传完成，开始刷新目录树...');
          try {
            final repository = ref.read(fileRepositoryProvider);
            final success = await repository.refreshDirTree();
            debugPrint('[TransferManager] 目录树刷新结果: $success');
          } catch (e) {
            debugPrint(
              '[TransferManager] refreshDirTree after upload failed: $e',
            );
          }
          debugPrint('[TransferManager] 更新任务状态为 completed');
          _updateTaskStatus(
            task.id,
            TransferStatus.completed,
            message: "上传成功",
            progress: 1.0,
          );
          _uploaders.remove(task.id);
          _foregroundService.onTransferFinished();
        })
        .catchError((e) {
          _updateTaskStatus(
            task.id,
            TransferStatus.failed,
            message: "上传失败: $e",
          );
          _uploaders.remove(task.id);
          _foregroundService.onTransferFinished();
        });
  }

  /// 更新前台服务通知
  void _updateForegroundNotification() {
    final uploadingTasks = state
        .where((t) => t.status == TransferStatus.uploading)
        .toList();
    if (uploadingTasks.isEmpty) return;

    final completedCount = state
        .where((t) => t.status == TransferStatus.completed)
        .length;
    final totalCount = state.length;
    final currentTask = uploadingTasks.first;

    _foregroundService.updateProgress(
      completedTasks: completedCount,
      totalTasks: totalCount,
      currentFileName: currentTask.fileName,
      progress: currentTask.progress,
    );
  }

  void cancelTask(String taskId) {
    if (_uploaders.containsKey(taskId)) {
      _uploaders[taskId]?.cancel();
      _uploaders.remove(taskId);
      // 通知前台服务任务完成（取消也算完成）
      _foregroundService.onTransferFinished();
    }
    _updateTaskStatus(taskId, TransferStatus.failed, message: "用户取消");
  }

  Future<void> retryTask(String taskId) async {
    // 当前限制：我们没有持久化 storageUuid/parentId
    // 所以跨重启的完整重试暂时不可用
    // 这里标记为待处理状态
    _updateTaskStatus(taskId, TransferStatus.pending, message: "等待重试 (需重新上传)");
  }

  Future<void> clearCompleted() async {
    final active = state
        .where((t) => t.status != TransferStatus.completed)
        .toList();
    final completedIds = state
        .where((t) => t.status == TransferStatus.completed)
        .map((e) => e.id)
        .toList();

    state = active;
    if (completedIds.isNotEmpty) {
      await _store.deleteTasks(completedIds);
    }
  }

  // 辅助方法：更新指定任务的进度
  void _updateTaskProgress(String taskId, double progress, String speed) {
    state = [
      for (final t in state)
        if (t.id == taskId)
          t.copyWith(
            progress: progress,
            speed: speed,
            status: TransferStatus.uploading,
            message: "上传中 ${(progress * 100).toStringAsFixed(0)}%",
          )
        else
          t,
    ];

    // 异步更新数据库（不阻塞 UI）
    _store.updateTaskStatus(
      taskId,
      status: TransferStatus.uploading,
      progress: progress,
      speed: speed,
      message: "上传中 ${(progress * 100).toStringAsFixed(0)}%",
    );
  }

  void _updateTaskStatus(
    String taskId,
    TransferStatus status, {
    String? message,
    double? progress,
  }) {
    state = [
      for (final t in state)
        if (t.id == taskId)
          t.copyWith(
            status: status,
            message: message ?? t.message,
            progress: progress ?? t.progress,
          )
        else
          t,
    ];

    // 异步更新数据库（不阻塞 UI）
    _store.updateTaskStatus(
      taskId,
      status: status,
      message: message,
      progress: progress,
    );
  }
}
