// 缓存统计数据
//
// 提供缓存系统的运行时统计信息，用于监控和调试
// Requirements: 5.1, 5.2, 5.5

/// 缓存统计数据
///
/// 包含内存缓存、文件缓存、下载、预取等各项统计指标
/// 通过 [ImageCacheService.statistics] 获取只读快照
class CacheStatistics {
  // === 内存缓存统计 ===

  /// 内存缓存条目数
  final int memoryEntryCount;

  /// 内存缓存总字节数
  final int memoryTotalBytes;

  /// 内存缓存命中次数
  final int memoryHitCount;

  /// 内存缓存未命中次数
  final int memoryMissCount;

  /// 内存缓存淘汰次数
  final int memoryEvictionCount;

  // === 文件缓存统计 ===

  /// 文件缓存条目数
  final int fileEntryCount;

  /// 文件缓存总字节数
  final int fileTotalBytes;

  /// 文件缓存命中次数
  final int fileHitCount;

  /// 文件缓存未命中次数
  final int fileMissCount;

  /// 文件缓存淘汰次数
  final int fileEvictionCount;

  // === 下载统计 ===

  /// 下载次数
  final int downloadCount;

  /// 下载总字节数
  final int downloadTotalBytes;

  /// 下载总耗时（毫秒）
  final int downloadTotalDurationMs;

  // === 其他统计 ===

  /// 解码等待次数（Decode_Wait）
  final int decodeWaitCount;

  /// 预取命中次数（已缓存，跳过下载）
  final int prefetchHitCount;

  /// 预取未命中次数（需要下载）
  final int prefetchMissCount;

  const CacheStatistics({
    this.memoryEntryCount = 0,
    this.memoryTotalBytes = 0,
    this.memoryHitCount = 0,
    this.memoryMissCount = 0,
    this.memoryEvictionCount = 0,
    this.fileEntryCount = 0,
    this.fileTotalBytes = 0,
    this.fileHitCount = 0,
    this.fileMissCount = 0,
    this.fileEvictionCount = 0,
    this.downloadCount = 0,
    this.downloadTotalBytes = 0,
    this.downloadTotalDurationMs = 0,
    this.decodeWaitCount = 0,
    this.prefetchHitCount = 0,
    this.prefetchMissCount = 0,
  });

  /// 内存缓存命中率
  ///
  /// 返回 0.0 ~ 1.0 之间的值
  /// Requirements: 5.1
  double get memoryHitRate {
    final total = memoryHitCount + memoryMissCount;
    return total > 0 ? memoryHitCount / total : 0.0;
  }

  /// 文件缓存命中率
  ///
  /// 返回 0.0 ~ 1.0 之间的值
  /// Requirements: 5.2
  double get fileHitRate {
    final total = fileHitCount + fileMissCount;
    return total > 0 ? fileHitCount / total : 0.0;
  }

  /// 预取命中率
  ///
  /// 返回 0.0 ~ 1.0 之间的值
  double get prefetchHitRate {
    final total = prefetchHitCount + prefetchMissCount;
    return total > 0 ? prefetchHitCount / total : 0.0;
  }

  /// 平均下载耗时（毫秒）
  double get averageDownloadDurationMs {
    return downloadCount > 0 ? downloadTotalDurationMs / downloadCount : 0.0;
  }

  /// 平均下载大小（字节）
  double get averageDownloadBytes {
    return downloadCount > 0 ? downloadTotalBytes / downloadCount : 0.0;
  }

  /// 创建副本并更新指定字段
  CacheStatistics copyWith({
    int? memoryEntryCount,
    int? memoryTotalBytes,
    int? memoryHitCount,
    int? memoryMissCount,
    int? memoryEvictionCount,
    int? fileEntryCount,
    int? fileTotalBytes,
    int? fileHitCount,
    int? fileMissCount,
    int? fileEvictionCount,
    int? downloadCount,
    int? downloadTotalBytes,
    int? downloadTotalDurationMs,
    int? decodeWaitCount,
    int? prefetchHitCount,
    int? prefetchMissCount,
  }) {
    return CacheStatistics(
      memoryEntryCount: memoryEntryCount ?? this.memoryEntryCount,
      memoryTotalBytes: memoryTotalBytes ?? this.memoryTotalBytes,
      memoryHitCount: memoryHitCount ?? this.memoryHitCount,
      memoryMissCount: memoryMissCount ?? this.memoryMissCount,
      memoryEvictionCount: memoryEvictionCount ?? this.memoryEvictionCount,
      fileEntryCount: fileEntryCount ?? this.fileEntryCount,
      fileTotalBytes: fileTotalBytes ?? this.fileTotalBytes,
      fileHitCount: fileHitCount ?? this.fileHitCount,
      fileMissCount: fileMissCount ?? this.fileMissCount,
      fileEvictionCount: fileEvictionCount ?? this.fileEvictionCount,
      downloadCount: downloadCount ?? this.downloadCount,
      downloadTotalBytes: downloadTotalBytes ?? this.downloadTotalBytes,
      downloadTotalDurationMs:
          downloadTotalDurationMs ?? this.downloadTotalDurationMs,
      decodeWaitCount: decodeWaitCount ?? this.decodeWaitCount,
      prefetchHitCount: prefetchHitCount ?? this.prefetchHitCount,
      prefetchMissCount: prefetchMissCount ?? this.prefetchMissCount,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CacheStatistics &&
        other.memoryEntryCount == memoryEntryCount &&
        other.memoryTotalBytes == memoryTotalBytes &&
        other.memoryHitCount == memoryHitCount &&
        other.memoryMissCount == memoryMissCount &&
        other.memoryEvictionCount == memoryEvictionCount &&
        other.fileEntryCount == fileEntryCount &&
        other.fileTotalBytes == fileTotalBytes &&
        other.fileHitCount == fileHitCount &&
        other.fileMissCount == fileMissCount &&
        other.fileEvictionCount == fileEvictionCount &&
        other.downloadCount == downloadCount &&
        other.downloadTotalBytes == downloadTotalBytes &&
        other.downloadTotalDurationMs == downloadTotalDurationMs &&
        other.decodeWaitCount == decodeWaitCount &&
        other.prefetchHitCount == prefetchHitCount &&
        other.prefetchMissCount == prefetchMissCount;
  }

  @override
  int get hashCode {
    return Object.hash(
      memoryEntryCount,
      memoryTotalBytes,
      memoryHitCount,
      memoryMissCount,
      memoryEvictionCount,
      fileEntryCount,
      fileTotalBytes,
      fileHitCount,
      fileMissCount,
      fileEvictionCount,
      downloadCount,
      downloadTotalBytes,
      downloadTotalDurationMs,
      decodeWaitCount,
      prefetchHitCount,
      prefetchMissCount,
    );
  }

  /// 格式化输出统计信息
  ///
  /// Requirements: 5.5
  @override
  String toString() {
    final memoryMB = (memoryTotalBytes / 1024 / 1024).toStringAsFixed(2);
    final fileMB = (fileTotalBytes / 1024 / 1024).toStringAsFixed(2);
    final downloadMB = (downloadTotalBytes / 1024 / 1024).toStringAsFixed(2);
    final downloadSec = (downloadTotalDurationMs / 1000).toStringAsFixed(1);
    final memoryHitPct = (memoryHitRate * 100).toStringAsFixed(1);
    final fileHitPct = (fileHitRate * 100).toStringAsFixed(1);
    final prefetchHitPct = (prefetchHitRate * 100).toStringAsFixed(1);

    return '''
CacheStatistics:
  Memory: $memoryEntryCount entries, $memoryMB MB
    Hit: $memoryHitCount, Miss: $memoryMissCount, Rate: $memoryHitPct%
    Evictions: $memoryEvictionCount
  File: $fileEntryCount entries, $fileMB MB
    Hit: $fileHitCount, Miss: $fileMissCount, Rate: $fileHitPct%
    Evictions: $fileEvictionCount
  Downloads: $downloadCount, $downloadMB MB, $downloadSec s total
  Prefetch: Hit $prefetchHitCount, Miss $prefetchMissCount, Rate: $prefetchHitPct%
  Decode Wait: $decodeWaitCount''';
  }
}
