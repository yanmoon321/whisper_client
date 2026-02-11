/// 快照保留策略执行结果
///
/// 对应后端 /backup/keepSnapshots 返回的结果
class KeepResult {
  /// 保留的快照数量
  final int keptCount;

  /// 删除的快照数量
  final int removedCount;

  const KeepResult({required this.keptCount, required this.removedCount});

  /// 从 JSON 创建 KeepResult
  ///
  /// 后端返回格式：
  /// - keep: array 保留的快照列表
  /// - remove: array 移除的快照列表
  factory KeepResult.fromJson(Map<String, dynamic> json) {
    // 从 keep 和 remove 数组的长度计算数量
    final keepList = json['keep'] as List<dynamic>?;
    final removeList = json['remove'] as List<dynamic>?;

    return KeepResult(
      keptCount: keepList?.length ?? 0,
      removedCount: removeList?.length ?? 0,
    );
  }

  /// 转换为 JSON
  Map<String, dynamic> toJson() {
    return {'kept_count': keptCount, 'removed_count': removedCount};
  }

  /// 复制并修改
  KeepResult copyWith({int? keptCount, int? removedCount}) {
    return KeepResult(
      keptCount: keptCount ?? this.keptCount,
      removedCount: removedCount ?? this.removedCount,
    );
  }

  /// 获取结果摘要
  String get summary => '保留 $keptCount 个，删除 $removedCount 个';

  @override
  String toString() {
    return 'KeepResult(keptCount: $keptCount, removedCount: $removedCount)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is KeepResult &&
        other.keptCount == keptCount &&
        other.removedCount == removedCount;
  }

  @override
  int get hashCode => Object.hash(keptCount, removedCount);
}
