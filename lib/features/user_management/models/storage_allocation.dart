/// 存储空间分配数据模型
class StorageAllocation {
  /// 存储空间 ID
  final String storageId;

  /// 存储空间名称
  final String storageName;

  /// 总容量（字节）
  final int totalCapacityBytes;

  /// 配额（字节），null 表示无限制
  final int? quotaBytes;

  /// 单位 (GB, TB)
  final String unit;

  /// 已使用空间（字节）
  final int usedBytes;

  const StorageAllocation({
    required this.storageId,
    required this.storageName,
    required this.totalCapacityBytes,
    this.quotaBytes,
    this.unit = 'GB',
    this.usedBytes = 0,
  });

  /// 是否无限制
  bool get isUnlimited => quotaBytes == null;

  /// 获取配额显示文本
  String get quotaDisplayText {
    if (isUnlimited) return '无限制';
    return _formatBytes(quotaBytes!);
  }

  /// 获取总容量显示文本
  String get totalCapacityDisplayText => _formatBytes(totalCapacityBytes);

  /// 获取已使用空间显示文本
  String get usedDisplayText => _formatBytes(usedBytes);

  /// 格式化字节数
  static String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    if (bytes < 1024 * 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
    }
    return '${(bytes / (1024 * 1024 * 1024 * 1024)).toStringAsFixed(1)} TB';
  }

  /// 从 JSON 创建 StorageAllocation
  factory StorageAllocation.fromJson(Map<String, dynamic> json) {
    return StorageAllocation(
      storageId: json['storageId']?.toString() ?? '',
      storageName: json['storageName'] as String? ?? '',
      totalCapacityBytes: json['totalCapacityBytes'] as int? ?? 0,
      quotaBytes: json['quotaBytes'] as int?,
      unit: json['unit'] as String? ?? 'GB',
      usedBytes: json['usedBytes'] as int? ?? 0,
    );
  }

  /// 转换为 JSON
  Map<String, dynamic> toJson() {
    return {
      'storageId': storageId,
      'storageName': storageName,
      'totalCapacityBytes': totalCapacityBytes,
      'quotaBytes': quotaBytes,
      'unit': unit,
      'usedBytes': usedBytes,
    };
  }

  /// 复制并修改
  StorageAllocation copyWith({
    String? storageId,
    String? storageName,
    int? totalCapacityBytes,
    int? quotaBytes,
    String? unit,
    int? usedBytes,
    bool clearQuota = false,
  }) {
    return StorageAllocation(
      storageId: storageId ?? this.storageId,
      storageName: storageName ?? this.storageName,
      totalCapacityBytes: totalCapacityBytes ?? this.totalCapacityBytes,
      quotaBytes: clearQuota ? null : (quotaBytes ?? this.quotaBytes),
      unit: unit ?? this.unit,
      usedBytes: usedBytes ?? this.usedBytes,
    );
  }

  @override
  String toString() {
    return 'StorageAllocation(storageId: $storageId, storageName: $storageName, '
        'quota: $quotaDisplayText)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is StorageAllocation && other.storageId == storageId;
  }

  @override
  int get hashCode => storageId.hashCode;
}
