/// 备份任务状态枚举
enum BackupTaskStatus {
  /// 等待中
  waiting,

  /// 执行中
  working,

  /// 已完成
  completed,

  /// 失败
  failed,

  /// 无更新（快照未变化）
  notUpdate,

  /// 未知状态（用于容错）
  unknown;

  /// 从字符串解析状态
  static BackupTaskStatus fromString(String? value) {
    // 统一转小写比较，兼容各种命名风格
    switch (value?.toLowerCase()) {
      case 'waiting':
        return BackupTaskStatus.waiting;
      case 'working':
        return BackupTaskStatus.working;
      case 'completed':
        return BackupTaskStatus.completed;
      case 'failed':
        return BackupTaskStatus.failed;
      // 兼容 noUpdate, notupdate, not_update, noupdate 等写法
      case 'noupdate':
      case 'notupdate':
      case 'not_update':
      case 'no_update':
        return BackupTaskStatus.notUpdate;
      default:
        return BackupTaskStatus.unknown;
    }
  }

  /// 获取显示名称
  String get displayName {
    switch (this) {
      case BackupTaskStatus.waiting:
        return '等待中';
      case BackupTaskStatus.working:
        return '执行中';
      case BackupTaskStatus.completed:
        return '已完成';
      case BackupTaskStatus.failed:
        return '失败';
      case BackupTaskStatus.notUpdate:
        return '无更新';
      case BackupTaskStatus.unknown:
        return '未知';
    }
  }
}

/// 备份任务模型
///
/// 对应后端 /backup/viewBackupTasks 返回的任务信息
class BackupTask {
  /// 任务 ID（可能为空）
  final int? taskId;

  /// 目录 ID
  final int folderId;

  /// 任务状态
  final BackupTaskStatus status;

  /// 创建时间
  final DateTime createTime;

  /// 开始时间（可能为空）
  final DateTime? startTime;

  /// 结束时间（可能为空）
  final DateTime? endTime;

  /// 错误信息（可能为空）
  final String? errorMessage;

  const BackupTask({
    this.taskId,
    required this.folderId,
    required this.status,
    required this.createTime,
    this.startTime,
    this.endTime,
    this.errorMessage,
  });

  /// 是否为终态（用于判断是否停止轮询）
  ///
  /// 终态包括：completed、failed、notUpdate、unknown
  bool get isTerminal =>
      status == BackupTaskStatus.completed ||
      status == BackupTaskStatus.failed ||
      status == BackupTaskStatus.notUpdate ||
      status == BackupTaskStatus.unknown;

  /// 是否正在进行中
  bool get isInProgress =>
      status == BackupTaskStatus.waiting || status == BackupTaskStatus.working;

  /// 从 JSON 创建 BackupTask
  ///
  /// 兼容字段差异：
  /// - status 枚举映射与未知状态回退
  /// - 时间字段缺失/不可解析时的容错
  factory BackupTask.fromJson(Map<String, dynamic> json, {int? folderId}) {
    // 解析任务 ID
    final taskId = json['task_id'] as int? ?? json['id'] as int?;

    // 解析目录 ID
    final parsedFolderId = folderId ?? (json['folder_id'] as int?) ?? 0;

    // 解析状态
    final status = BackupTaskStatus.fromString(json['status'] as String?);

    // 解析创建时间
    DateTime createTime = DateTime.now();
    final createTimeRaw = json['create_time'];
    if (createTimeRaw != null) {
      if (createTimeRaw is String && createTimeRaw.isNotEmpty) {
        createTime = DateTime.tryParse(createTimeRaw) ?? DateTime.now();
      } else if (createTimeRaw is int) {
        createTime = DateTime.fromMillisecondsSinceEpoch(createTimeRaw);
      }
    }

    // 解析开始时间
    DateTime? startTime;
    final startTimeRaw = json['start_time'];
    if (startTimeRaw != null) {
      if (startTimeRaw is String && startTimeRaw.isNotEmpty) {
        startTime = DateTime.tryParse(startTimeRaw);
      } else if (startTimeRaw is int) {
        startTime = DateTime.fromMillisecondsSinceEpoch(startTimeRaw);
      }
    }

    // 解析结束时间
    DateTime? endTime;
    final endTimeRaw = json['end_time'];
    if (endTimeRaw != null) {
      if (endTimeRaw is String && endTimeRaw.isNotEmpty) {
        endTime = DateTime.tryParse(endTimeRaw);
      } else if (endTimeRaw is int) {
        endTime = DateTime.fromMillisecondsSinceEpoch(endTimeRaw);
      }
    }

    return BackupTask(
      taskId: taskId,
      folderId: parsedFolderId,
      status: status,
      createTime: createTime,
      startTime: startTime,
      endTime: endTime,
      errorMessage:
          json['error_message'] as String? ?? json['error'] as String?,
    );
  }

  /// 转换为 JSON
  Map<String, dynamic> toJson() {
    return {
      if (taskId != null) 'task_id': taskId,
      'folder_id': folderId,
      'status': status.name,
      'create_time': createTime.toIso8601String(),
      if (startTime != null) 'start_time': startTime!.toIso8601String(),
      if (endTime != null) 'end_time': endTime!.toIso8601String(),
      if (errorMessage != null) 'error_message': errorMessage,
    };
  }

  /// 复制并修改
  BackupTask copyWith({
    int? taskId,
    int? folderId,
    BackupTaskStatus? status,
    DateTime? createTime,
    DateTime? startTime,
    DateTime? endTime,
    String? errorMessage,
  }) {
    return BackupTask(
      taskId: taskId ?? this.taskId,
      folderId: folderId ?? this.folderId,
      status: status ?? this.status,
      createTime: createTime ?? this.createTime,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  String toString() {
    return 'BackupTask(taskId: $taskId, folderId: $folderId, status: $status)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is BackupTask &&
        other.taskId == taskId &&
        other.folderId == folderId;
  }

  @override
  int get hashCode => Object.hash(taskId, folderId);
}
