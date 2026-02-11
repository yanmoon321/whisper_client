/// 备份目录模型
///
/// 对应后端 /backup/viewFolders 返回的目录信息
class BackupFolder {
  /// 目录 ID
  final int folderId;

  /// 备份路径
  final String path;

  /// 创建时间
  final DateTime createTime;

  const BackupFolder({
    required this.folderId,
    required this.path,
    required this.createTime,
  });

  /// 从 JSON 创建 BackupFolder
  ///
  /// 兼容字段差异：
  /// - folder_id/id 的解析回退
  /// - create_time 缺失/不可解析时的容错
  factory BackupFolder.fromJson(Map<String, dynamic> json) {
    // 兼容 folder_id 和 id 两种字段名
    final folderId = (json['folder_id'] as int?) ?? (json['id'] as int?) ?? 0;

    // 解析创建时间，容错处理
    DateTime createTime = DateTime.now();
    final createTimeRaw = json['create_time'];
    if (createTimeRaw != null) {
      if (createTimeRaw is String && createTimeRaw.isNotEmpty) {
        createTime = DateTime.tryParse(createTimeRaw) ?? DateTime.now();
      } else if (createTimeRaw is int) {
        // 支持时间戳格式
        createTime = DateTime.fromMillisecondsSinceEpoch(createTimeRaw);
      }
    }

    return BackupFolder(
      folderId: folderId,
      path: json['path'] as String? ?? '',
      createTime: createTime,
    );
  }

  /// 转换为 JSON
  Map<String, dynamic> toJson() {
    return {
      'folder_id': folderId,
      'path': path,
      'create_time': createTime.toIso8601String(),
    };
  }

  /// 复制并修改
  BackupFolder copyWith({int? folderId, String? path, DateTime? createTime}) {
    return BackupFolder(
      folderId: folderId ?? this.folderId,
      path: path ?? this.path,
      createTime: createTime ?? this.createTime,
    );
  }

  @override
  String toString() {
    return 'BackupFolder(folderId: $folderId, path: $path, createTime: $createTime)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is BackupFolder && other.folderId == folderId;
  }

  @override
  int get hashCode => folderId.hashCode;
}
