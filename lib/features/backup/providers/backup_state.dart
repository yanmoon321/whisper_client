import '../models/models.dart';

/// 单个目录的详情状态
///
/// 包含备份任务、快照、恢复任务的状态
/// 满足需求 11.1
class FolderDetailState {
  // ==================== 备份任务 ====================

  /// 备份任务列表
  final List<BackupTask> tasks;

  /// 是否正在加载任务
  final bool isLoadingTasks;

  /// 任务加载错误
  final String? tasksError;

  /// 是否正在轮询任务
  final bool isPollingTasks;

  // ==================== 快照 ====================

  /// 快照列表
  final List<Snapshot> snapshots;

  /// 是否正在加载快照
  final bool isLoadingSnapshots;

  /// 快照加载错误
  final String? snapshotsError;

  // ==================== 恢复任务 ====================

  /// 恢复任务列表
  final List<RestoreTask> restoreTasks;

  /// 是否正在加载恢复任务
  final bool isLoadingRestoreTasks;

  /// 恢复任务加载错误
  final String? restoreTasksError;

  /// 是否正在轮询恢复任务
  final bool isPollingRestoreTasks;

  // ==================== 操作状态 ====================

  /// 是否正在启动备份
  final bool isStartingBackup;

  /// 是否正在删除快照
  final bool isRemovingSnapshot;

  /// 是否正在应用保留策略
  final bool isApplyingKeepPolicy;

  /// 是否正在恢复
  final bool isRestoring;

  const FolderDetailState({
    this.tasks = const [],
    this.isLoadingTasks = false,
    this.tasksError,
    this.isPollingTasks = false,
    this.snapshots = const [],
    this.isLoadingSnapshots = false,
    this.snapshotsError,
    this.restoreTasks = const [],
    this.isLoadingRestoreTasks = false,
    this.restoreTasksError,
    this.isPollingRestoreTasks = false,
    this.isStartingBackup = false,
    this.isRemovingSnapshot = false,
    this.isApplyingKeepPolicy = false,
    this.isRestoring = false,
  });

  /// 复制并修改
  FolderDetailState copyWith({
    List<BackupTask>? tasks,
    bool? isLoadingTasks,
    String? tasksError,
    bool? isPollingTasks,
    List<Snapshot>? snapshots,
    bool? isLoadingSnapshots,
    String? snapshotsError,
    List<RestoreTask>? restoreTasks,
    bool? isLoadingRestoreTasks,
    String? restoreTasksError,
    bool? isPollingRestoreTasks,
    bool? isStartingBackup,
    bool? isRemovingSnapshot,
    bool? isApplyingKeepPolicy,
    bool? isRestoring,
    // 特殊参数：用于清除错误
    bool clearTasksError = false,
    bool clearSnapshotsError = false,
    bool clearRestoreTasksError = false,
  }) {
    return FolderDetailState(
      tasks: tasks ?? this.tasks,
      isLoadingTasks: isLoadingTasks ?? this.isLoadingTasks,
      tasksError: clearTasksError ? null : (tasksError ?? this.tasksError),
      isPollingTasks: isPollingTasks ?? this.isPollingTasks,
      snapshots: snapshots ?? this.snapshots,
      isLoadingSnapshots: isLoadingSnapshots ?? this.isLoadingSnapshots,
      snapshotsError: clearSnapshotsError
          ? null
          : (snapshotsError ?? this.snapshotsError),
      restoreTasks: restoreTasks ?? this.restoreTasks,
      isLoadingRestoreTasks:
          isLoadingRestoreTasks ?? this.isLoadingRestoreTasks,
      restoreTasksError: clearRestoreTasksError
          ? null
          : (restoreTasksError ?? this.restoreTasksError),
      isPollingRestoreTasks:
          isPollingRestoreTasks ?? this.isPollingRestoreTasks,
      isStartingBackup: isStartingBackup ?? this.isStartingBackup,
      isRemovingSnapshot: isRemovingSnapshot ?? this.isRemovingSnapshot,
      isApplyingKeepPolicy: isApplyingKeepPolicy ?? this.isApplyingKeepPolicy,
      isRestoring: isRestoring ?? this.isRestoring,
    );
  }

  /// 是否有进行中的备份任务
  bool get hasInProgressBackupTask => tasks.any((task) => task.isInProgress);

  /// 是否有进行中的恢复任务
  bool get hasInProgressRestoreTask =>
      restoreTasks.any((task) => task.isInProgress);

  /// 获取最新的备份任务
  BackupTask? get latestBackupTask => tasks.isNotEmpty ? tasks.first : null;

  /// 获取最新的恢复任务
  RestoreTask? get latestRestoreTask =>
      restoreTasks.isNotEmpty ? restoreTasks.first : null;

  /// 是否有任何加载中状态
  bool get isAnyLoading =>
      isLoadingTasks ||
      isLoadingSnapshots ||
      isLoadingRestoreTasks ||
      isStartingBackup ||
      isRemovingSnapshot ||
      isApplyingKeepPolicy ||
      isRestoring;

  /// 是否有任何错误
  bool get hasAnyError =>
      tasksError != null || snapshotsError != null || restoreTasksError != null;

  @override
  String toString() {
    return 'FolderDetailState(tasks: ${tasks.length}, snapshots: ${snapshots.length}, '
        'restoreTasks: ${restoreTasks.length}, polling: $isPollingTasks/$isPollingRestoreTasks)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is FolderDetailState &&
        _listEquals(other.tasks, tasks) &&
        other.isLoadingTasks == isLoadingTasks &&
        other.tasksError == tasksError &&
        other.isPollingTasks == isPollingTasks &&
        _listEquals(other.snapshots, snapshots) &&
        other.isLoadingSnapshots == isLoadingSnapshots &&
        other.snapshotsError == snapshotsError &&
        _listEquals(other.restoreTasks, restoreTasks) &&
        other.isLoadingRestoreTasks == isLoadingRestoreTasks &&
        other.restoreTasksError == restoreTasksError &&
        other.isPollingRestoreTasks == isPollingRestoreTasks &&
        other.isStartingBackup == isStartingBackup &&
        other.isRemovingSnapshot == isRemovingSnapshot &&
        other.isApplyingKeepPolicy == isApplyingKeepPolicy &&
        other.isRestoring == isRestoring;
  }

  @override
  int get hashCode {
    return Object.hash(
      Object.hashAll(tasks),
      isLoadingTasks,
      tasksError,
      isPollingTasks,
      Object.hashAll(snapshots),
      isLoadingSnapshots,
      snapshotsError,
      Object.hashAll(restoreTasks),
      isLoadingRestoreTasks,
      restoreTasksError,
      isPollingRestoreTasks,
      isStartingBackup,
      isRemovingSnapshot,
      isApplyingKeepPolicy,
      isRestoring,
    );
  }
}

/// 备份模块整体状态
///
/// 包含仓库列表、目录列表、目录详情状态
/// 满足需求 11.1
class BackupState {
  // ==================== 仓库列表 ====================

  /// 仓库列表
  final List<BackupRepo> repos;

  /// 是否正在加载仓库
  final bool isLoadingRepos;

  /// 仓库加载错误
  final String? reposError;

  // ==================== 目录列表 ====================

  /// 目录列表
  final List<BackupFolder> folders;

  /// 是否正在加载目录
  final bool isLoadingFolders;

  /// 目录加载错误
  final String? foldersError;

  // ==================== 目录详情 ====================

  /// 目录详情状态（按 folderId 索引）
  final Map<int, FolderDetailState> folderDetails;

  // ==================== 操作状态 ====================

  /// 是否正在添加目录
  final bool isAddingFolder;

  const BackupState({
    this.repos = const [],
    this.isLoadingRepos = false,
    this.reposError,
    this.folders = const [],
    this.isLoadingFolders = false,
    this.foldersError,
    this.folderDetails = const {},
    this.isAddingFolder = false,
  });

  /// 复制并修改
  BackupState copyWith({
    List<BackupRepo>? repos,
    bool? isLoadingRepos,
    String? reposError,
    List<BackupFolder>? folders,
    bool? isLoadingFolders,
    String? foldersError,
    Map<int, FolderDetailState>? folderDetails,
    bool? isAddingFolder,
    // 特殊参数：用于清除错误
    bool clearReposError = false,
    bool clearFoldersError = false,
  }) {
    return BackupState(
      repos: repos ?? this.repos,
      isLoadingRepos: isLoadingRepos ?? this.isLoadingRepos,
      reposError: clearReposError ? null : (reposError ?? this.reposError),
      folders: folders ?? this.folders,
      isLoadingFolders: isLoadingFolders ?? this.isLoadingFolders,
      foldersError: clearFoldersError
          ? null
          : (foldersError ?? this.foldersError),
      folderDetails: folderDetails ?? this.folderDetails,
      isAddingFolder: isAddingFolder ?? this.isAddingFolder,
    );
  }

  /// 获取指定目录的详情状态
  FolderDetailState getFolderDetail(int folderId) {
    return folderDetails[folderId] ?? const FolderDetailState();
  }

  /// 更新指定目录的详情状态
  BackupState updateFolderDetail(int folderId, FolderDetailState detail) {
    final newDetails = Map<int, FolderDetailState>.from(folderDetails);
    newDetails[folderId] = detail;
    return copyWith(folderDetails: newDetails);
  }

  /// 是否有任何加载中状态
  bool get isAnyLoading => isLoadingRepos || isLoadingFolders || isAddingFolder;

  /// 是否有任何错误
  bool get hasAnyError => reposError != null || foldersError != null;

  /// 仓库列表是否为空
  bool get isReposEmpty => repos.isEmpty;

  /// 目录列表是否为空
  bool get isFoldersEmpty => folders.isEmpty;

  @override
  String toString() {
    return 'BackupState(repos: ${repos.length}, folders: ${folders.length}, '
        'folderDetails: ${folderDetails.length})';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is BackupState &&
        _listEquals(other.repos, repos) &&
        other.isLoadingRepos == isLoadingRepos &&
        other.reposError == reposError &&
        _listEquals(other.folders, folders) &&
        other.isLoadingFolders == isLoadingFolders &&
        other.foldersError == foldersError &&
        _mapEquals(other.folderDetails, folderDetails) &&
        other.isAddingFolder == isAddingFolder;
  }

  @override
  int get hashCode {
    return Object.hash(
      Object.hashAll(repos),
      isLoadingRepos,
      reposError,
      Object.hashAll(folders),
      isLoadingFolders,
      foldersError,
      Object.hashAll(folderDetails.entries),
      isAddingFolder,
    );
  }
}

/// 列表相等性比较
bool _listEquals<T>(List<T> a, List<T> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (int i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// Map 相等性比较
bool _mapEquals<K, V>(Map<K, V> a, Map<K, V> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (final key in a.keys) {
    if (!b.containsKey(key) || a[key] != b[key]) return false;
  }
  return true;
}
