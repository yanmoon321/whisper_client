import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/nas/nas_bridge.dart';
import '../models/transfer_task.dart';
import 'file_uploader.dart';
import 'dart:io';
import 'package:hive/hive.dart';
import '../../../core/providers/connection_provider.dart';
import '../../../core/services/transfer/foreground_transfer_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

// 全局 Provider，使用 NotifierProvider
final transferManagerProvider =
    NotifierProvider<TransferManager, List<TransferTask>>(() {
      return TransferManager();
    });

class TransferManager extends Notifier<List<TransferTask>> {
  // 本地维护活跃的上传器
  final Map<String, FileUploader> _uploaders = {};
  Box<TransferTask>? _box;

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

    // Box 名称格式: transfer_tasks_{nas_id}_{username}
    final boxName = 'transfer_tasks_${safePeerId}_$safeUsername';

    if (_box != null && _box!.isOpen && _box!.name != boxName) {
      await _box!.close();
    }

    if (_box != null && _box!.isOpen && _box!.name == boxName) {
      return; // 该用户的 Box 已打开
    }

    debugPrint(
      '[TransferManager] 正在为用户初始化 Hive 存储: $username @ NAS: $peerId (Box: $boxName)',
    );

    if (Hive.isBoxOpen(boxName)) {
      _box = Hive.box<TransferTask>(boxName);
    } else {
      _box = await Hive.openBox<TransferTask>(boxName);
    }

    // 从磁盘加载任务
    final tasks = _box!.values.toList();

    // 恢复逻辑：将"上传中"状态重置为"已暂停"，防止状态锁定
    final recoveredTasks = tasks.map((t) {
      if (t.status == TransferStatus.uploading ||
          t.status == TransferStatus.pending) {
        return t.copyWith(status: TransferStatus.paused, message: '应用已重启，任务暂停');
      }
      return t;
    }).toList();

    // 按创建时间降序排序（最新的在前）
    recoveredTasks.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    state = recoveredTasks;

    // 将标准化后的状态同步回数据库
    for (var task in recoveredTasks) {
      await _box!.put(task.id, task);
    }
  }

  Future<void> startUpload({
    required String filePath,
    required String targetPath,
    required String storageUuid,
    required String storageName,
    required String username,
    required int parentId,
  }) async {
    // 严格检查：必须已初始化存储
    if (_box == null || !_box!.isOpen) {
      // 最后尝试使用传入的用户名初始化
      await _initFromConnectionService(username);
      if (_box == null || !_box!.isOpen) {
        debugPrint('[TransferManager] 严重错误: 无法开始上传，存储 Box 未打开（可能缺少 PeerID）');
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
      status: TransferStatus.pending,
    );

    // 2. 立即持久化
    await _box!.put(taskId, task);

    // 3. 更新内存状态
    state = [task, ...state];

    // 4. 开始执行上传
    _executeUpload(task, storageUuid, username, parentId);
  }

  void _executeUpload(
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
      onProgress: (progress, speed) {
        _updateTaskProgress(task.id, progress, speed);
        // 更新前台服务通知
        _updateForegroundNotification();
      },
    );

    _uploaders[task.id] = uploader;
    // 更新任务状态
    _updateTaskStatus(task.id, TransferStatus.uploading, message: "正在上传...");

    // 启动前台服务
    _foregroundService.onTransferStarted();

    uploader
        .start()
        .then((_) {
          _updateTaskStatus(
            task.id,
            TransferStatus.completed,
            message: "上传成功",
            progress: 1.0,
          );
          _uploaders.remove(task.id);
          // 通知前台服务任务完成
          _foregroundService.onTransferFinished();
        })
        .catchError((e) {
          _updateTaskStatus(
            task.id,
            TransferStatus.failed,
            message: "上传失败: $e",
          );
          _uploaders.remove(task.id);
          // 通知前台服务任务完成（失败也算完成）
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
    if (_box != null && completedIds.isNotEmpty) {
      await _box!.deleteAll(completedIds);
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

    final updatedTask = state.firstWhere(
      (t) => t.id == taskId,
      orElse: () => state.first,
    );
    _box?.put(taskId, updatedTask);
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

    try {
      final index = state.indexWhere((t) => t.id == taskId);
      if (index != -1) {
        _box?.put(taskId, state[index]);
      }
    } catch (e) {
      debugPrint("[TransferManager] 更新持久化失败: $e");
    }
  }
}
