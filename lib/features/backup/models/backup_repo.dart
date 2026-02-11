/// 远程备份仓库模型
///
/// 对应后端 /backup/listRepos 返回的仓库信息
/// 注意：不存储 details 字段，避免敏感信息泄露
class BackupRepo {
  /// 仓库 ID
  final int repoId;

  /// 仓库标识，如 "b2:wxbnas:folder"
  final String repository;

  /// 仓库类型：b2/sftp/rest
  final String category;

  /// 创建时间（可能为空）
  final DateTime? createdAt;

  const BackupRepo({
    required this.repoId,
    required this.repository,
    required this.category,
    this.createdAt,
  });

  /// 从 JSON 创建 BackupRepo
  ///
  /// 兼容字段差异：
  /// - repo_id/id 的解析回退
  /// - category/catogory 的解析回退（后端可能有拼写错误）
  /// - created_at 缺失/不可解析时的容错
  ///
  /// 安全性：不解析 details 字段，避免敏感信息（如凭证）进入模型
  /// 满足需求 13.1
  factory BackupRepo.fromJson(Map<String, dynamic> json) {
    // 兼容 repo_id 和 id 两种字段名
    final repoId = (json['repo_id'] as int?) ?? (json['id'] as int?) ?? 0;

    // 兼容 category 和 catogory（拼写错误）两种字段名
    final category =
        (json['category'] as String?) ?? (json['catogory'] as String?) ?? '';

    // 解析创建时间，容错处理
    DateTime? createdAt;
    final createdAtRaw = json['created_at'];
    if (createdAtRaw != null) {
      if (createdAtRaw is String && createdAtRaw.isNotEmpty) {
        createdAt = DateTime.tryParse(createdAtRaw);
      } else if (createdAtRaw is int) {
        // 支持时间戳格式
        createdAt = DateTime.fromMillisecondsSinceEpoch(createdAtRaw);
      }
    }

    return BackupRepo(
      repoId: repoId,
      repository: json['repository'] as String? ?? '',
      category: category,
      createdAt: createdAt,
    );
  }

  /// 转换为 JSON
  Map<String, dynamic> toJson() {
    return {
      'repo_id': repoId,
      'repository': repository,
      'category': category,
      if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
    };
  }

  /// 复制并修改
  BackupRepo copyWith({
    int? repoId,
    String? repository,
    String? category,
    DateTime? createdAt,
  }) {
    return BackupRepo(
      repoId: repoId ?? this.repoId,
      repository: repository ?? this.repository,
      category: category ?? this.category,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  String toString() {
    // 安全输出：不包含敏感信息（如 details 字段）
    // 满足需求 13.1, 13.2
    return 'BackupRepo(repoId: $repoId, repository: $repository, category: $category)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is BackupRepo && other.repoId == repoId;
  }

  @override
  int get hashCode => repoId.hashCode;
}
