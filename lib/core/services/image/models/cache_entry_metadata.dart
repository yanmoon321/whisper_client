// 缓存条目元数据领域模型
//
// 与底层存储无关的纯领域模型，用于表示缓存条目的元数据信息
// Requirements: 6.1, 6.5

import 'image_cache_config.dart';

/// 缓存条目元数据
///
/// 存储缓存条目的关键信息，包括大小、创建时间、访问时间等
/// 用于 LRU 淘汰和 TTL 过期判断
class CacheEntryMetadata {
  /// 缓存键（由 storageUuid/postUsername/path:thumbnail 组成）
  final String key;

  /// 文件大小（字节）
  final int sizeBytes;

  /// 创建时间
  final DateTime createdAt;

  /// 最后访问时间
  final DateTime lastAccessedAt;

  /// 是否为缩略图
  final bool isThumbnail;

  /// 文件名（由 key 的 MD5 生成）
  final String fileName;

  const CacheEntryMetadata({
    required this.key,
    required this.sizeBytes,
    required this.createdAt,
    required this.lastAccessedAt,
    required this.isThumbnail,
    required this.fileName,
  });

  /// 判断缓存条目是否已过期
  ///
  /// 根据条目类型（缩略图/原图）使用不同的 TTL 进行判断
  /// - 缩略图使用 [ImageCacheConfig.thumbnailTtl]
  /// - 原图使用 [ImageCacheConfig.originalTtl]
  ///
  /// Requirements: 6.1
  bool isExpired(ImageCacheConfig config) {
    final ttl = isThumbnail ? config.thumbnailTtl : config.originalTtl;
    return DateTime.now().difference(createdAt) > ttl;
  }

  /// 更新访问时间，返回新的元数据实例
  ///
  /// 用于 LRU 淘汰策略，每次访问时更新 lastAccessedAt
  ///
  /// Requirements: 6.5
  CacheEntryMetadata touchAt(DateTime time) {
    return CacheEntryMetadata(
      key: key,
      sizeBytes: sizeBytes,
      createdAt: createdAt,
      lastAccessedAt: time,
      isThumbnail: isThumbnail,
      fileName: fileName,
    );
  }

  /// 创建副本并更新指定字段
  CacheEntryMetadata copyWith({
    String? key,
    int? sizeBytes,
    DateTime? createdAt,
    DateTime? lastAccessedAt,
    bool? isThumbnail,
    String? fileName,
  }) {
    return CacheEntryMetadata(
      key: key ?? this.key,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      createdAt: createdAt ?? this.createdAt,
      lastAccessedAt: lastAccessedAt ?? this.lastAccessedAt,
      isThumbnail: isThumbnail ?? this.isThumbnail,
      fileName: fileName ?? this.fileName,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CacheEntryMetadata &&
        other.key == key &&
        other.sizeBytes == sizeBytes &&
        other.createdAt == createdAt &&
        other.lastAccessedAt == lastAccessedAt &&
        other.isThumbnail == isThumbnail &&
        other.fileName == fileName;
  }

  @override
  int get hashCode {
    return Object.hash(
      key,
      sizeBytes,
      createdAt,
      lastAccessedAt,
      isThumbnail,
      fileName,
    );
  }

  @override
  String toString() {
    return 'CacheEntryMetadata('
        'key: $key, '
        'sizeBytes: $sizeBytes, '
        'createdAt: $createdAt, '
        'lastAccessedAt: $lastAccessedAt, '
        'isThumbnail: $isThumbnail, '
        'fileName: $fileName)';
  }
}
