import '../../files/utils/file_format_utils.dart';

/// 备份快照模型
///
/// 对应后端 /backup/viewSnapshots 返回的快照信息
class Snapshot {
  /// 快照短 ID，用于删除和恢复
  final String shortId;

  /// 备份路径
  final String path;

  /// 快照时间
  final DateTime time;

  /// 快照大小（字节），可能为空
  final int? bytesSize;

  const Snapshot({
    required this.shortId,
    required this.path,
    required this.time,
    this.bytesSize,
  });

  /// 格式化的大小显示
  String get formattedSize {
    if (bytesSize == null) return '未知';
    return FileFormatUtils.formatBytes(bytesSize);
  }

  /// 从 JSON 创建 Snapshot
  ///
  /// 兼容字段差异：
  /// - short_id/shortId 的解析回退
  /// - time 缺失/不可解析时的容错
  /// - bytes_size/bytesSize 的解析回退
  factory Snapshot.fromJson(Map<String, dynamic> json) {
    // 兼容 short_id 和 shortId 两种字段名
    final shortId =
        (json['short_id'] as String?) ?? (json['shortId'] as String?) ?? '';

    // 解析快照时间
    DateTime time = DateTime.now();
    final timeRaw = json['time'];
    if (timeRaw != null) {
      if (timeRaw is String && timeRaw.isNotEmpty) {
        time = DateTime.tryParse(timeRaw) ?? DateTime.now();
      } else if (timeRaw is int) {
        time = DateTime.fromMillisecondsSinceEpoch(timeRaw);
      }
    }

    // 解析快照大小
    int? bytesSize;
    final bytesSizeRaw = json['bytes_size'] ?? json['bytesSize'];
    if (bytesSizeRaw != null) {
      if (bytesSizeRaw is int) {
        bytesSize = bytesSizeRaw;
      } else if (bytesSizeRaw is String) {
        bytesSize = int.tryParse(bytesSizeRaw);
      }
    }

    return Snapshot(
      shortId: shortId,
      path: json['path'] as String? ?? '',
      time: time,
      bytesSize: bytesSize,
    );
  }

  /// 转换为 JSON
  Map<String, dynamic> toJson() {
    return {
      'short_id': shortId,
      'path': path,
      'time': time.toIso8601String(),
      if (bytesSize != null) 'bytes_size': bytesSize,
    };
  }

  /// 复制并修改
  Snapshot copyWith({
    String? shortId,
    String? path,
    DateTime? time,
    int? bytesSize,
  }) {
    return Snapshot(
      shortId: shortId ?? this.shortId,
      path: path ?? this.path,
      time: time ?? this.time,
      bytesSize: bytesSize ?? this.bytesSize,
    );
  }

  @override
  String toString() {
    return 'Snapshot(shortId: $shortId, path: $path, time: $time, size: $formattedSize)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Snapshot && other.shortId == shortId;
  }

  @override
  int get hashCode => shortId.hashCode;
}
