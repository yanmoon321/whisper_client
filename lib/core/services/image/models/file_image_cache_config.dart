class FileImageCacheConfig {
  /// 内存缓存最大字节数
  final int maxMemoryBytes;

  /// 内存缓存最大条目数（兜底限制）
  final int maxMemoryEntries;

  /// 文件缓存最大字节数（仅文件管理图片使用）
  final int maxDiskBytes;

  /// 缩略图 TTL
  final Duration thumbnailTtl;

  /// 原图 TTL
  final Duration originalTtl;

  /// 缓存版本号（用于缓存目录版本控制）
  static const int cacheVersion = 1;

  const FileImageCacheConfig({
    this.maxMemoryBytes = 32 * 1024 * 1024, // 32MB
    this.maxMemoryEntries = 300,
    this.maxDiskBytes = 200 * 1024 * 1024, // 200MB
    this.thumbnailTtl = const Duration(days: 30),
    this.originalTtl = const Duration(days: 7),
  });

  FileImageCacheConfig copyWith({
    int? maxMemoryBytes,
    int? maxMemoryEntries,
    int? maxDiskBytes,
    Duration? thumbnailTtl,
    Duration? originalTtl,
  }) {
    return FileImageCacheConfig(
      maxMemoryBytes: maxMemoryBytes ?? this.maxMemoryBytes,
      maxMemoryEntries: maxMemoryEntries ?? this.maxMemoryEntries,
      maxDiskBytes: maxDiskBytes ?? this.maxDiskBytes,
      thumbnailTtl: thumbnailTtl ?? this.thumbnailTtl,
      originalTtl: originalTtl ?? this.originalTtl,
    );
  }

  @override
  String toString() {
    return 'FileImageCacheConfig('
        'memory: ${(maxMemoryBytes / 1024 / 1024).toStringAsFixed(1)}MB, '
        'disk: ${(maxDiskBytes / 1024 / 1024).toStringAsFixed(1)}MB, '
        'thumbTtl: ${thumbnailTtl.inDays}d, '
        'origTtl: ${originalTtl.inDays}d)';
  }
}
