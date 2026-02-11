import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/connection_provider.dart';
import '../../../core/services/toast/app_toast.dart';
import '../data/repositories/backup_repository.dart';
import '../models/models.dart';
import '../utils/error_debouncer.dart';
import '../utils/polling_backoff.dart';
import 'backup_state.dart';

/// 轮询间隔（秒）
const int _pollingIntervalSeconds = 3;

/// 最大重试次数
const int _maxRetries = 3;

/// 错误防抖间隔（毫秒）
const int _errorDebounceMs = 2000;

/// 备份仓库 Provider
final backupRepositoryProvider = Provider<BackupRepository>((ref) {
  final api = ref.watch(connectionProvider.notifier).api;
  return BackupRepositoryImpl(api);
});

/// 备份模块状态协调器 Provider
///
/// 统一管理仓库、目录、任务、快照、恢复任务的状态
/// 满足需求 11.1, 11.5
final backupCoordinatorProvider =
    NotifierProvider<BackupCoordinator, BackupState>(() {
      return BackupCoordinator();
    });

/// 备份模块状态协调器
///
/// 统一管理仓库、目录、任务、快照、恢复任务的状态
/// 满足需求 11.1, 11.5
class BackupCoordinator extends Notifier<BackupState> {
  late BackupRepository _repository;

  // ==================== 轮询定时器管理 ====================

  /// 备份任务轮询定时器（按 folderId 索引）
  final Map<int, Timer> _backupPollingTimers = {};

  /// 恢复任务轮询定时器（按 folderId 索引）
  final Map<int, Timer> _restorePollingTimers = {};

  /// 备份任务轮询重试计数（按 folderId 索引）
  final Map<int, PollingBackoff> _backupPollingBackoff = {};

  /// 恢复任务轮询重试计数（按 folderId 索引）
  final Map<int, PollingBackoff> _restorePollingBackoff = {};

  final Map<int, Object> _backupPollingTokens = {};

  final Map<int, Object> _restorePollingTokens = {};

  // ==================== 错误防抖 ====================

  /// 错误防抖器
  final ErrorDebouncer _errorDebouncer = ErrorDebouncer(
    debounceIntervalMs: _errorDebounceMs,
  );

  @override
  BackupState build() {
    _repository = ref.watch(backupRepositoryProvider);

    // 监听 ref 的 dispose 事件，清理所有轮询
    ref.onDispose(() {
      stopAllPolling();
    });

    return const BackupState();
  }

  /// 获取当前用户名
  String? get _currentUsername => ref.read(authProvider).username;

  // ============================================================================
  // 仓库操作
  // ============================================================================

  /// 加载仓库列表
  ///
  /// 满足需求 2.1
  Future<void> loadRepos() async {
    if (state.isLoadingRepos) return;

    state = state.copyWith(isLoadingRepos: true, clearReposError: true);

    try {
      final repos = await _repository.listRepos();
      state = state.copyWith(repos: repos, isLoadingRepos: false);
      debugPrint('[BackupCoordinator] 加载仓库列表成功，共 ${repos.length} 个');
    } catch (e) {
      final message = _extractErrorMessage(e);
      state = state.copyWith(isLoadingRepos: false, reposError: message);
      debugPrint('[BackupCoordinator] 加载仓库列表失败: $message');
    }
  }

  // ============================================================================
  // 目录操作
  // ============================================================================

  /// 加载目录列表
  ///
  /// 满足需求 3.1
  Future<void> loadFolders() async {
    final username = _currentUsername;
    if (username == null) {
      debugPrint('[BackupCoordinator] 未登录，无法加载目录列表');
      return;
    }

    if (state.isLoadingFolders) return;

    state = state.copyWith(isLoadingFolders: true, clearFoldersError: true);

    try {
      final folders = await _repository.viewFolders(username);
      state = state.copyWith(folders: folders, isLoadingFolders: false);
      debugPrint('[BackupCoordinator] 加载目录列表成功，共 ${folders.length} 个');
    } catch (e) {
      final message = _extractErrorMessage(e);
      state = state.copyWith(isLoadingFolders: false, foldersError: message);
      debugPrint('[BackupCoordinator] 加载目录列表失败: $message');
    }
  }

  /// 添加备份目录
  ///
  /// 成功后自动刷新目录列表
  /// 满足需求 4.3, 11.4
  Future<bool> addFolder({
    required int repoId,
    required String storageUuid,
    required String path,
  }) async {
    final username = _currentUsername;
    if (username == null) {
      _handleError('未登录，无法添加备份目录');
      return false;
    }

    if (state.isAddingFolder) return false;

    state = state.copyWith(isAddingFolder: true);

    try {
      await _repository.addBackupFolder(
        repoId: repoId,
        username: username,
        storageUuid: storageUuid,
        path: path,
      );

      state = state.copyWith(isAddingFolder: false);
      debugPrint('[BackupCoordinator] 添加备份目录成功: $path');

      // 状态联动：刷新目录列表
      await loadFolders();

      return true;
    } catch (e) {
      final message = _extractErrorMessage(e);
      state = state.copyWith(isAddingFolder: false);
      _handleError(message);
      debugPrint('[BackupCoordinator] 添加备份目录失败: $message');
      return false;
    }
  }

  /// 删除备份目录
  ///
  /// 成功后自动刷新目录列表
  Future<bool> removeFolder(int folderId) async {
    try {
      await _repository.removeBackupFolder(folderId);
      debugPrint('[BackupCoordinator] 删除备份目录成功: folderId=$folderId');

      // 停止该目录的轮询
      stopPollingForFolder(folderId);

      // 状态联动：刷新目录列表
      await loadFolders();

      return true;
    } catch (e) {
      final message = _extractErrorMessage(e);
      _handleError(message);
      debugPrint('[BackupCoordinator] 删除备份目录失败: $message');
      return false;
    }
  }

  // ============================================================================
  // 备份操作
  // ============================================================================

  /// 检查是否可以启动备份
  ///
  /// 如果有进行中的任务，返回 false
  /// 满足需求 5.5
  bool canStartBackup(int folderId) {
    final detail = state.getFolderDetail(folderId);
    return !detail.hasInProgressBackupTask && !detail.isStartingBackup;
  }

  /// 启动备份任务
  ///
  /// 成功后开始轮询任务状态
  /// 满足需求 5.2, 5.3, 5.5, 11.2
  Future<bool> startBackup(int folderId) async {
    // 防重复启动
    if (!canStartBackup(folderId)) {
      debugPrint('[BackupCoordinator] 已有进行中的备份任务，跳过');
      return false;
    }

    // 更新状态：正在启动备份
    _updateFolderDetail(folderId, (detail) {
      return detail.copyWith(isStartingBackup: true);
    });

    try {
      await _repository.startBackup(folderId);

      // 更新状态：启动完成
      _updateFolderDetail(folderId, (detail) {
        return detail.copyWith(isStartingBackup: false);
      });

      debugPrint('[BackupCoordinator] 启动备份任务成功: folderId=$folderId');

      // 状态联动：刷新任务列表并开始轮询
      await loadBackupTasks(folderId);
      _startBackupPolling(folderId);

      return true;
    } catch (e) {
      final message = _extractErrorMessage(e);

      // 更新状态：启动失败
      _updateFolderDetail(folderId, (detail) {
        return detail.copyWith(isStartingBackup: false);
      });

      _handleError(message);
      debugPrint('[BackupCoordinator] 启动备份任务失败: $message');
      return false;
    }
  }

  /// 加载备份任务列表
  ///
  /// 满足需求 6.1
  Future<void> loadBackupTasks(int folderId) async {
    final detail = state.getFolderDetail(folderId);
    if (detail.isLoadingTasks) return;

    _updateFolderDetail(folderId, (d) {
      return d.copyWith(isLoadingTasks: true, clearTasksError: true);
    });

    try {
      final tasks = await _repository.viewBackupTasks(folderId);

      _updateFolderDetail(folderId, (d) {
        return d.copyWith(tasks: tasks, isLoadingTasks: false);
      });

      debugPrint('[BackupCoordinator] 加载备份任务成功，共 ${tasks.length} 个');
    } catch (e) {
      final message = _extractErrorMessage(e);

      _updateFolderDetail(folderId, (d) {
        return d.copyWith(isLoadingTasks: false, tasksError: message);
      });

      debugPrint('[BackupCoordinator] 加载备份任务失败: $message');
    }
  }

  // ============================================================================
  // 快照操作
  // ============================================================================

  /// 加载快照列表
  ///
  /// 满足需求 7.1
  Future<void> loadSnapshots(int folderId) async {
    return _loadSnapshots(folderId);
  }

  Future<void> _loadSnapshots(int folderId, {Object? guardToken}) async {
    if (guardToken != null && _backupPollingTokens[folderId] != guardToken) {
      return;
    }
    final detail = state.getFolderDetail(folderId);
    if (detail.isLoadingSnapshots) return;

    _updateFolderDetail(folderId, (d) {
      return d.copyWith(isLoadingSnapshots: true, clearSnapshotsError: true);
    });

    try {
      final snapshots = await _repository.viewSnapshots(folderId);

      if (guardToken != null && _backupPollingTokens[folderId] != guardToken) {
        return;
      }
      _updateFolderDetail(folderId, (d) {
        return d.copyWith(snapshots: snapshots, isLoadingSnapshots: false);
      });

      debugPrint('[BackupCoordinator] 加载快照列表成功，共 ${snapshots.length} 个');
    } catch (e) {
      final message = _extractErrorMessage(e);

      if (guardToken != null && _backupPollingTokens[folderId] != guardToken) {
        return;
      }
      _updateFolderDetail(folderId, (d) {
        return d.copyWith(isLoadingSnapshots: false, snapshotsError: message);
      });

      debugPrint('[BackupCoordinator] 加载快照列表失败: $message');
    }
  }

  /// 删除快照
  ///
  /// 成功后自动刷新快照列表
  /// 满足需求 8.2, 11.4
  Future<bool> removeSnapshot(int folderId, String shortId) async {
    final detail = state.getFolderDetail(folderId);
    if (detail.isRemovingSnapshot) return false;

    _updateFolderDetail(folderId, (d) {
      return d.copyWith(isRemovingSnapshot: true);
    });

    try {
      await _repository.removeSnapshot(folderId, shortId);

      _updateFolderDetail(folderId, (d) {
        return d.copyWith(isRemovingSnapshot: false);
      });

      debugPrint('[BackupCoordinator] 删除快照成功: $shortId');

      // 状态联动：刷新快照列表
      await loadSnapshots(folderId);

      return true;
    } catch (e) {
      final message = _extractErrorMessage(e);

      _updateFolderDetail(folderId, (d) {
        return d.copyWith(isRemovingSnapshot: false);
      });

      _handleError(message);
      debugPrint('[BackupCoordinator] 删除快照失败: $message');
      return false;
    }
  }

  /// 应用快照保留策略
  ///
  /// 成功后自动刷新快照列表
  /// 满足需求 9.2, 11.4
  Future<KeepResult?> keepSnapshots(
    int folderId,
    String keepType,
    int count,
  ) async {
    final detail = state.getFolderDetail(folderId);
    if (detail.isApplyingKeepPolicy) return null;

    _updateFolderDetail(folderId, (d) {
      return d.copyWith(isApplyingKeepPolicy: true);
    });

    try {
      final result = await _repository.keepSnapshots(folderId, keepType, count);

      _updateFolderDetail(folderId, (d) {
        return d.copyWith(isApplyingKeepPolicy: false);
      });

      debugPrint('[BackupCoordinator] 应用保留策略成功: ${result.summary}');

      // 状态联动：刷新快照列表
      await loadSnapshots(folderId);

      return result;
    } catch (e) {
      final message = _extractErrorMessage(e);

      _updateFolderDetail(folderId, (d) {
        return d.copyWith(isApplyingKeepPolicy: false);
      });

      _handleError(message);
      debugPrint('[BackupCoordinator] 应用保留策略失败: $message');
      return null;
    }
  }

  // ============================================================================
  // 恢复操作
  // ============================================================================

  /// 从快照恢复
  ///
  /// 成功后开始轮询恢复任务状态
  /// 满足需求 10.2, 11.3
  Future<bool> restoreSnapshot(int folderId, String snapshotShortId) async {
    final detail = state.getFolderDetail(folderId);
    if (detail.isRestoring) return false;

    _updateFolderDetail(folderId, (d) {
      return d.copyWith(isRestoring: true);
    });

    try {
      await _repository.restoreSnapshot(folderId, snapshotShortId);

      _updateFolderDetail(folderId, (d) {
        return d.copyWith(isRestoring: false);
      });

      debugPrint('[BackupCoordinator] 启动恢复任务成功: $snapshotShortId');

      // 状态联动：刷新恢复任务列表并开始轮询
      await loadRestoreTasks(folderId);
      _startRestorePolling(folderId);

      return true;
    } catch (e) {
      final message = _extractErrorMessage(e);

      _updateFolderDetail(folderId, (d) {
        return d.copyWith(isRestoring: false);
      });

      _handleError(message);
      debugPrint('[BackupCoordinator] 启动恢复任务失败: $message');
      return false;
    }
  }

  /// 加载恢复任务列表
  ///
  /// 满足需求 10.3
  Future<void> loadRestoreTasks(int folderId) async {
    final detail = state.getFolderDetail(folderId);
    if (detail.isLoadingRestoreTasks) return;

    _updateFolderDetail(folderId, (d) {
      return d.copyWith(
        isLoadingRestoreTasks: true,
        clearRestoreTasksError: true,
      );
    });

    try {
      final tasks = await _repository.viewRestoreTasks(folderId);

      _updateFolderDetail(folderId, (d) {
        return d.copyWith(restoreTasks: tasks, isLoadingRestoreTasks: false);
      });

      debugPrint('[BackupCoordinator] 加载恢复任务成功，共 ${tasks.length} 个');
    } catch (e) {
      final message = _extractErrorMessage(e);

      _updateFolderDetail(folderId, (d) {
        return d.copyWith(
          isLoadingRestoreTasks: false,
          restoreTasksError: message,
        );
      });

      debugPrint('[BackupCoordinator] 加载恢复任务失败: $message');
    }
  }

  // ============================================================================
  // 辅助方法
  // ============================================================================

  /// 更新指定目录的详情状态
  ///
  /// 如果 Notifier 已被销毁（页面已 dispose），则静默忽略更新
  void _updateFolderDetail(
    int folderId,
    FolderDetailState Function(FolderDetailState) updater,
  ) {
    // 检查是否可以安全更新状态
    // 使用 try-catch 捕获所有可能的异常，包括 AssertionError
    try {
      final currentDetail = state.getFolderDetail(folderId);
      final newDetail = updater(currentDetail);
      state = state.updateFolderDetail(folderId, newDetail);
    } on AssertionError catch (e) {
      // Widget 已被销毁时会抛出 AssertionError
      debugPrint('[BackupCoordinator] 状态更新被忽略（Widget 已销毁）: $e');
    } catch (e) {
      // 其他异常也静默忽略
      debugPrint('[BackupCoordinator] 状态更新被忽略: $e');
    }
  }

  /// 提取错误消息
  String _extractErrorMessage(dynamic error) {
    if (error is BackupException) {
      return error.message;
    }
    return error.toString();
  }

  // ============================================================================
  // 轮询管理
  // ============================================================================

  /// 开始备份任务轮询
  ///
  /// 每 3 秒轮询一次，终态时自动停止
  /// 满足需求 6.3, 6.4
  void _startBackupPolling(int folderId) {
    // 如果已有轮询，先停止
    _stopBackupPolling(folderId);

    // 初始化退避策略
    _backupPollingBackoff[folderId] = PollingBackoff(
      baseIntervalSeconds: _pollingIntervalSeconds,
      maxRetries: _maxRetries,
    );
    final token = Object();
    _backupPollingTokens[folderId] = token;

    // 更新轮询状态
    _updateFolderDetail(folderId, (d) {
      return d.copyWith(isPollingTasks: true);
    });

    debugPrint('[BackupCoordinator] 开始备份任务轮询: folderId=$folderId');

    // 启动定时器
    _scheduleBackupPolling(folderId, _pollingIntervalSeconds, token);
  }

  /// 调度下一次备份轮询
  void _scheduleBackupPolling(int folderId, int intervalSeconds, Object token) {
    _backupPollingTimers[folderId] = Timer(
      Duration(seconds: intervalSeconds),
      () => _pollBackupTasks(folderId, token),
    );
  }

  /// 执行备份任务轮询
  Future<void> _pollBackupTasks(int folderId, Object token) async {
    if (_backupPollingTokens[folderId] != token) return;
    final backoff = _backupPollingBackoff[folderId];
    if (backoff == null) return;

    try {
      final tasks = await _repository.viewBackupTasks(folderId);

      if (_backupPollingTokens[folderId] != token) return;
      // 成功，重置退避
      backoff.onSuccess();

      _updateFolderDetail(folderId, (d) {
        return d.copyWith(tasks: tasks, clearTasksError: true);
      });

      // 检查是否需要继续轮询
      final latestTask = tasks.isNotEmpty ? tasks.first : null;
      if (latestTask == null || latestTask.isTerminal) {
        debugPrint('[BackupCoordinator] 备份任务已完成，停止轮询');
        // 任务完成后刷新快照列表
        if (latestTask?.status == BackupTaskStatus.completed) {
          await _loadSnapshots(folderId, guardToken: token);
        }
        if (_backupPollingTokens[folderId] != token) return;
        // 先更新轮询状态，再停止轮询
        _updateFolderDetail(folderId, (d) {
          return d.copyWith(isPollingTasks: false);
        });
        _stopBackupPolling(folderId);
        return;
      }

      if (_backupPollingTokens[folderId] != token) return;
      // 继续轮询
      _scheduleBackupPolling(folderId, _pollingIntervalSeconds, token);
    } catch (e) {
      if (_backupPollingTokens[folderId] != token) return;
      // 错误，增加退避计数
      backoff.onError();

      debugPrint(
        '[BackupCoordinator] 备份任务轮询失败 (重试 ${backoff.retryCount}/$_maxRetries): $e',
      );

      if (backoff.shouldStop) {
        // 达到最大重试次数，停止轮询
        debugPrint('[BackupCoordinator] 达到最大重试次数，停止备份轮询');

        // 先更新错误状态和轮询状态，再停止轮询（停止轮询会清除 token）
        _updateFolderDetail(folderId, (d) {
          return d.copyWith(tasksError: '轮询失败，请手动刷新', isPollingTasks: false);
        });

        _stopBackupPolling(folderId);
        return;
      }

      // 指数退避重试
      final backoffSeconds = backoff.nextIntervalSeconds;
      debugPrint('[BackupCoordinator] ${backoffSeconds}s 后重试');
      _scheduleBackupPolling(folderId, backoffSeconds, token);
    }
  }

  /// 停止备份任务轮询
  void _stopBackupPolling(int folderId) {
    _backupPollingTimers[folderId]?.cancel();
    _backupPollingTimers.remove(folderId);
    _backupPollingBackoff.remove(folderId);
    _backupPollingTokens.remove(folderId);

    // 注意：不在这里更新 isPollingTasks 状态
    // 因为调用此方法时页面可能已经 dispose，更新状态会导致异常
    // 状态会在下次进入页面时重新初始化

    debugPrint('[BackupCoordinator] 停止备份任务轮询: folderId=$folderId');
  }

  /// 开始恢复任务轮询
  ///
  /// 每 3 秒轮询一次，终态时自动停止
  /// 满足需求 10.3, 10.4
  void _startRestorePolling(int folderId) {
    // 如果已有轮询，先停止
    _stopRestorePolling(folderId);

    // 初始化退避策略
    _restorePollingBackoff[folderId] = PollingBackoff(
      baseIntervalSeconds: _pollingIntervalSeconds,
      maxRetries: _maxRetries,
    );
    final token = Object();
    _restorePollingTokens[folderId] = token;

    // 更新轮询状态
    _updateFolderDetail(folderId, (d) {
      return d.copyWith(isPollingRestoreTasks: true);
    });

    debugPrint('[BackupCoordinator] 开始恢复任务轮询: folderId=$folderId');

    // 启动定时器
    _scheduleRestorePolling(folderId, _pollingIntervalSeconds, token);
  }

  /// 调度下一次恢复轮询
  void _scheduleRestorePolling(
    int folderId,
    int intervalSeconds,
    Object token,
  ) {
    _restorePollingTimers[folderId] = Timer(
      Duration(seconds: intervalSeconds),
      () => _pollRestoreTasks(folderId, token),
    );
  }

  /// 执行恢复任务轮询
  Future<void> _pollRestoreTasks(int folderId, Object token) async {
    if (_restorePollingTokens[folderId] != token) return;
    final backoff = _restorePollingBackoff[folderId];
    if (backoff == null) return;

    try {
      final tasks = await _repository.viewRestoreTasks(folderId);

      if (_restorePollingTokens[folderId] != token) return;
      // 成功，重置退避
      backoff.onSuccess();

      _updateFolderDetail(folderId, (d) {
        return d.copyWith(restoreTasks: tasks, clearRestoreTasksError: true);
      });

      // 检查是否需要继续轮询
      final latestTask = tasks.isNotEmpty ? tasks.first : null;
      if (latestTask == null || latestTask.isTerminal) {
        debugPrint('[BackupCoordinator] 恢复任务已完成，停止轮询');
        // 先更新轮询状态，再停止轮询
        _updateFolderDetail(folderId, (d) {
          return d.copyWith(isPollingRestoreTasks: false);
        });
        _stopRestorePolling(folderId);
        return;
      }

      if (_restorePollingTokens[folderId] != token) return;
      // 继续轮询
      _scheduleRestorePolling(folderId, _pollingIntervalSeconds, token);
    } catch (e) {
      if (_restorePollingTokens[folderId] != token) return;
      // 错误，增加退避计数
      backoff.onError();

      debugPrint(
        '[BackupCoordinator] 恢复任务轮询失败 (重试 ${backoff.retryCount}/$_maxRetries): $e',
      );

      if (backoff.shouldStop) {
        // 达到最大重试次数，停止轮询
        debugPrint('[BackupCoordinator] 达到最大重试次数，停止恢复轮询');

        // 先更新错误状态和轮询状态，再停止轮询（停止轮询会清除 token）
        _updateFolderDetail(folderId, (d) {
          return d.copyWith(
            restoreTasksError: '轮询失败，请手动刷新',
            isPollingRestoreTasks: false,
          );
        });

        _stopRestorePolling(folderId);
        return;
      }

      // 指数退避重试
      final backoffSeconds = backoff.nextIntervalSeconds;
      debugPrint('[BackupCoordinator] ${backoffSeconds}s 后重试');
      _scheduleRestorePolling(folderId, backoffSeconds, token);
    }
  }

  /// 停止恢复任务轮询
  void _stopRestorePolling(int folderId) {
    _restorePollingTimers[folderId]?.cancel();
    _restorePollingTimers.remove(folderId);
    _restorePollingBackoff.remove(folderId);
    _restorePollingTokens.remove(folderId);

    // 注意：不在这里更新 isPollingRestoreTasks 状态
    // 因为调用此方法时页面可能已经 dispose，更新状态会导致异常
    // 状态会在下次进入页面时重新初始化

    debugPrint('[BackupCoordinator] 停止恢复任务轮询: folderId=$folderId');
  }

  /// 停止指定目录的所有轮询
  ///
  /// 页面 dispose 时调用
  /// 满足需求 12.4
  void stopPollingForFolder(int folderId) {
    _stopBackupPolling(folderId);
    _stopRestorePolling(folderId);
    debugPrint('[BackupCoordinator] 停止目录所有轮询: folderId=$folderId');
  }

  /// 停止所有轮询
  ///
  /// App 进入后台或 Provider dispose 时调用
  /// 满足需求 12.4
  void stopAllPolling() {
    // 停止所有备份轮询
    for (final timer in _backupPollingTimers.values) {
      timer.cancel();
    }
    _backupPollingTimers.clear();
    _backupPollingBackoff.clear();
    _backupPollingTokens.clear();

    // 停止所有恢复轮询
    for (final timer in _restorePollingTimers.values) {
      timer.cancel();
    }
    _restorePollingTimers.clear();
    _restorePollingBackoff.clear();
    _restorePollingTokens.clear();

    // 注意：不在这里更新状态
    // 因为调用此方法时 Provider 可能正在 dispose，更新状态会导致异常

    debugPrint('[BackupCoordinator] 停止所有轮询');
  }

  // ============================================================================
  // 错误处理
  // ============================================================================

  /// 处理错误
  ///
  /// 支持错误防抖（2秒内相同错误不重复 Toast）
  /// 满足需求 12.1, 12.3
  void _handleError(String message, {bool showToast = true}) {
    if (!showToast) return;

    // 使用错误防抖器检查是否应该显示
    if (!_errorDebouncer.shouldShowError(message)) {
      debugPrint('[BackupCoordinator] 错误防抖，跳过 Toast: $message');
      return;
    }

    AppToast.error(message);
  }
}
