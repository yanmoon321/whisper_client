// 文件管理缩略图缓存配置
//
// 定义文件管理模块专用的缩略图缓存参数
// 与社区图片缓存独立，避免互相污染

/// 文件管理缩略图缓存配置
///
/// 专门针对文件浏览场景优化：
/// - 只缓存缩略图，不缓存原图
/// - 较小的内存缓存（文件列表通常一次显示较多项）
/// - 较大的磁盘缓存（文件数量可能很多）
class ThumbnailCacheConfig {
  /// 内存缓存最大字节数（默认 32MB）
  final int maxMemoryBytes;

  /// 内存缓存最大条目数（兜底限制，默认 300）
  final int maxMemoryEntries;

  /// 文件缓存最大字节数（默认 200MB）
  final int maxDiskBytes;

  /// 缩略图 TTL（默认 30 天）
  final Duration thumbnailTtl;

  /// 缓存版本号（用于文件缓存目录版本控制）
  static const int cacheVersion = 1;

  const ThumbnailCacheConfig({
    this.maxMemoryBytes = 32 * 1024 * 1024, // 32MB
    this.maxMemoryEntries = 300,
    this.maxDiskBytes = 200 * 1024 * 1024, // 200MB
    this.thumbnailTtl = const Duration(days: 30),
  });

  /// LAN 模式配置
  ///
  /// 局域网环境下：更大内存缓存，较短 TTL
  factory ThumbnailCacheConfig.lan() => const ThumbnailCacheConfig(
    maxMemoryBytes: 48 * 1024 * 1024, // 48MB
    maxMemoryEntries: 400,
    maxDiskBytes: 150 * 1024 * 1024, // 150MB
    thumbnailTtl: Duration(days: 14),
  );

  /// Relay 模式配置
  ///
  /// 中继网络环境下：较小内存缓存，更大磁盘缓存，更长 TTL
  factory ThumbnailCacheConfig.relay() => const ThumbnailCacheConfig(
    maxMemoryBytes: 24 * 1024 * 1024, // 24MB
    maxMemoryEntries: 200,
    maxDiskBytes: 300 * 1024 * 1024, // 300MB
    thumbnailTtl: Duration(days: 60),
  );

  /// 创建副本并更新指定字段
  ThumbnailCacheConfig copyWith({
    int? maxMemoryBytes,
    int? maxMemoryEntries,
    int? maxDiskBytes,
    Duration? thumbnailTtl,
  }) {
    return ThumbnailCacheConfig(
      maxMemoryBytes: maxMemoryBytes ?? this.maxMemoryBytes,
      maxMemoryEntries: maxMemoryEntries ?? this.maxMemoryEntries,
      maxDiskBytes: maxDiskBytes ?? this.maxDiskBytes,
      thumbnailTtl: thumbnailTtl ?? this.thumbnailTtl,
    );
  }

  @override
  String toString() {
    return 'ThumbnailCacheConfig('
        'maxMemoryBytes: ${(maxMemoryBytes / 1024 / 1024).toStringAsFixed(0)}MB, '
        'maxMemoryEntries: $maxMemoryEntries, '
        'maxDiskBytes: ${(maxDiskBytes / 1024 / 1024).toStringAsFixed(0)}MB, '
        'thumbnailTtl: ${thumbnailTtl.inDays}d)';
  }
}
