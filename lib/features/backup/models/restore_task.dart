/// 恢复任务状态枚举
enum RestoreTaskStatus {
  /// 等待中
  waiting,

  /// 恢复中
  working,

  /// 已完成
  completed,

  /// 失败
  failed,

  /// 未知状态（用于容错）
  unknown;

  /// 从字符串解析状态
  static RestoreTaskStatus fromString(String? value) {
    switch (value?.toLowerCase()) {
      case 'waiting':
        return RestoreTaskStatus.waiting;
      case 'working':
        return RestoreTaskStatus.working;
      case 'completed':
      case 'success': // 后端返回 success
        return RestoreTaskStatus.completed;
      case 'failed':
        return RestoreTaskStatus.failed;
      default:
        return RestoreTaskStatus.unknown;
    }
  }

  /// 获取显示名称
  String get displayName {
    switch (this) {
      case RestoreTaskStatus.waiting:
        return '等待中';
      case RestoreTaskStatus.working:
        return '恢复中';
      case RestoreTaskStatus.completed:
        return '已完成';
      case RestoreTaskStatus.failed:
        return '失败';
      case RestoreTaskStatus.unknown:
        return '未知';
    }
  }
}

/// 恢复任务模型
///
/// 对应后端 /backup/viewRestoreTasks 返回的任务信息
class RestoreTask {
  /// 任务 ID（可能为空）
  final int? taskId;

  /// 目录 ID
  final int folderId;

  /// 任务状态
  final RestoreTaskStatus status;

  /// 创建时间
  final DateTime createTime;

  /// 开始时间（可能为空）
  final DateTime? startTime;

  /// 结束时间（可能为空）
  final DateTime? endTime;

  /// 错误信息（可能为空）
  final String? errorMessage;

  const RestoreTask({
    this.taskId,
    required this.folderId,
    required this.status,
    required this.createTime,
    this.startTime,
    this.endTime,
    this.errorMessage,
  });

  /// 是否为终态（用于判断是否停止轮询）
  bool get isTerminal =>
      status == RestoreTaskStatus.completed ||
      status == RestoreTaskStatus.failed ||
      status == RestoreTaskStatus.unknown;

  /// 是否正在进行中
  bool get isInProgress =>
      status == RestoreTaskStatus.waiting ||
      status == RestoreTaskStatus.working;

  /// 从 JSON 创建 RestoreTask
  factory RestoreTask.fromJson(Map<String, dynamic> json, {int? folderId}) {
    final taskId = json['task_id'] as int? ?? json['id'] as int?;
    final parsedFolderId = folderId ?? (json['folder_id'] as int?) ?? 0;
    final status = RestoreTaskStatus.fromString(json['status'] as String?);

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

    return RestoreTask(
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
  RestoreTask copyWith({
    int? taskId,
    int? folderId,
    RestoreTaskStatus? status,
    DateTime? createTime,
    DateTime? startTime,
    DateTime? endTime,
    String? errorMessage,
  }) {
    return RestoreTask(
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
    return 'RestoreTask(taskId: $taskId, folderId: $folderId, status: $status)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is RestoreTask &&
        other.taskId == taskId &&
        other.folderId == folderId;
  }

  @override
  int get hashCode => Object.hash(taskId, folderId);
}
