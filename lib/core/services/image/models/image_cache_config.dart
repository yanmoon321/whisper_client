// 图片缓存服务配置
//
// 定义缓存系统的各项配置参数，支持不同网络模式的差异化策略
// Requirements: 3.2, 8.1, 8.2, 8.3, 8.4

/// 图片缓存服务配置
///
/// 包含内存缓存、文件缓存、TTL、预取等配置参数
/// 支持 LAN 和 Relay 两种网络模式的差异化配置
class ImageCacheConfig {
  /// 内存缓存最大字节数（默认 64MB）
  ///
  /// Requirements: 3.2
  final int maxMemoryBytes;

  /// 内存缓存最大条目数（兜底限制，默认 500）
  ///
  /// 防止 key 爆炸导致内存问题
  final int maxMemoryEntries;

  /// 文件缓存最大字节数（默认 500MB）
  final int maxDiskBytes;

  /// 缩略图 TTL（默认 30 天）
  final Duration thumbnailTtl;

  /// 原图 TTL（默认 7 天）
  final Duration originalTtl;

  /// 预取并发数（默认 3）
  final int prefetchConcurrency;

  /// 缓存版本号（用于文件缓存目录版本控制）
  ///
  /// 版本变更时会清理旧版本缓存目录
  static const int cacheVersion = 2;

  const ImageCacheConfig({
    this.maxMemoryBytes = 64 * 1024 * 1024, // 64MB
    this.maxMemoryEntries = 500,
    this.maxDiskBytes = 500 * 1024 * 1024, // 500MB
    this.thumbnailTtl = const Duration(days: 30),
    this.originalTtl = const Duration(days: 7),
    this.prefetchConcurrency = 3,
  });

  /// LAN 模式配置
  ///
  /// 局域网环境下：
  /// - 更大的内存缓存（96MB）：LAN 带宽充足，优先使用内存缓存
  /// - 较小的磁盘缓存（300MB）：重新下载成本低
  /// - 较短的 TTL：内容更新频繁时能更快获取新版本
  ///
  /// Requirements: 8.1, 8.4
  factory ImageCacheConfig.lan() => const ImageCacheConfig(
    maxMemoryBytes: 96 * 1024 * 1024, // 96MB - 更大内存缓存
    maxMemoryEntries: 600,
    maxDiskBytes: 300 * 1024 * 1024, // 300MB - 较小磁盘缓存
    thumbnailTtl: Duration(days: 7), // 较短 TTL
    originalTtl: Duration(days: 3),
    prefetchConcurrency: 5, // 更高并发
  );

  /// Relay 模式配置
  ///
  /// 中继网络环境下：
  /// - 较小的内存缓存（48MB）：节省内存给网络缓冲
  /// - 更大的磁盘缓存（800MB）：减少重复下载，节省流量
  /// - 更长的 TTL：减少刷新频率，降低网络开销
  ///
  /// Requirements: 8.1, 8.2, 8.3
  factory ImageCacheConfig.relay() => const ImageCacheConfig(
    maxMemoryBytes: 48 * 1024 * 1024, // 48MB - 较小内存缓存
    maxMemoryEntries: 400,
    maxDiskBytes: 800 * 1024 * 1024, // 800MB - 更大磁盘缓存
    thumbnailTtl: Duration(days: 60), // 更长 TTL
    originalTtl: Duration(days: 14),
    prefetchConcurrency: 2, // 较低并发，避免占用过多带宽
  );

  /// 创建副本并更新指定字段
  ImageCacheConfig copyWith({
    int? maxMemoryBytes,
    int? maxMemoryEntries,
    int? maxDiskBytes,
    Duration? thumbnailTtl,
    Duration? originalTtl,
    int? prefetchConcurrency,
  }) {
    return ImageCacheConfig(
      maxMemoryBytes: maxMemoryBytes ?? this.maxMemoryBytes,
      maxMemoryEntries: maxMemoryEntries ?? this.maxMemoryEntries,
      maxDiskBytes: maxDiskBytes ?? this.maxDiskBytes,
      thumbnailTtl: thumbnailTtl ?? this.thumbnailTtl,
      originalTtl: originalTtl ?? this.originalTtl,
      prefetchConcurrency: prefetchConcurrency ?? this.prefetchConcurrency,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ImageCacheConfig &&
        other.maxMemoryBytes == maxMemoryBytes &&
        other.maxMemoryEntries == maxMemoryEntries &&
        other.maxDiskBytes == maxDiskBytes &&
        other.thumbnailTtl == thumbnailTtl &&
        other.originalTtl == originalTtl &&
        other.prefetchConcurrency == prefetchConcurrency;
  }

  @override
  int get hashCode {
    return Object.hash(
      maxMemoryBytes,
      maxMemoryEntries,
      maxDiskBytes,
      thumbnailTtl,
      originalTtl,
      prefetchConcurrency,
    );
  }

  @override
  String toString() {
    return 'ImageCacheConfig('
        'maxMemoryBytes: ${(maxMemoryBytes / 1024 / 1024).toStringAsFixed(0)}MB, '
        'maxMemoryEntries: $maxMemoryEntries, '
        'maxDiskBytes: ${(maxDiskBytes / 1024 / 1024).toStringAsFixed(0)}MB, '
        'thumbnailTtl: ${thumbnailTtl.inDays}d, '
        'originalTtl: ${originalTtl.inDays}d, '
        'prefetchConcurrency: $prefetchConcurrency)';
  }
}
