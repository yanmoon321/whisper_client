import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'file_cache_manager.dart';
import 'memory_lru_cache.dart';
import 'models/cache_statistics.dart';
import 'models/file_image_cache_config.dart';
import 'models/image_cache_config.dart'; // Needed for ImageCacheConfig compatibility in MemoryLruCache if strict types
import 'store/cache_metadata_store.dart';

/// 文件缓存读取结果
class _FileCacheResult {
  final Uint8List data;
  final bool isExpired;

  const _FileCacheResult({required this.data, required this.isExpired});
}

/// 文件管理图片缓存服务
///
/// 独立于社区图片缓存，管理文件管理模块的图片缓存（缩略图 + 原图）
/// Requirements: 文件管理缓存方案 7.1
class FileImageCacheService {
  static bool enableLogging = false;

  static void _log(String message) {
    if (!enableLogging) return;
    debugPrint(message);
  }

  static FileImageCacheService? _instance;

  static FileImageCacheService get instance {
    final instance = _instance;
    if (instance == null) {
      throw StateError(
        'FileImageCacheService 未初始化，请先调用 FileImageCacheService.initializeShared()',
      );
    }
    return instance;
  }

  static bool get isInitialized => _instance != null;

  /// 初始化共享实例
  static Future<void> initializeShared({
    required CacheMetadataStore store,
    FileImageCacheConfig? config,
  }) async {
    if (_instance != null) {
      _log('[FileImageCacheService] 已初始化，跳过重复初始化');
      return;
    }

    final service = FileImageCacheService._(
      store: store,
      config: config ?? const FileImageCacheConfig(),
    );
    await service._initialize();
    _instance = service;

    _log('[FileImageCacheService] 初始化完成');
  }

  @visibleForTesting
  static void resetForTesting() {
    _instance = null;
  }

  FileImageCacheService._({
    required CacheMetadataStore store,
    required FileImageCacheConfig config,
  }) : _store = store,
       _config = config;

  final CacheMetadataStore _store;
  final FileImageCacheConfig _config;
  final MemoryLruCache _memoryCache = MemoryLruCache();
  late final FileCacheManager _fileCache;
  late final Directory _cacheDir;

  // 简单的统计
  int _memoryHitCount = 0;
  int _memoryMissCount = 0;
  int _fileHitCount = 0;
  int _fileMissCount = 0;
  int _fileEvictionCount = 0;
  int _downloadCount = 0;
  int _downloadTotalBytes = 0;
  int _downloadTotalDurationMs = 0;

  final Map<String, Future<Uint8List?>> _pendingDownloads = {};
  final Set<String> _pendingRefreshes = {};

  static bool debugDisableCache = false;

  FileImageCacheConfig get config => _config;

  /// 同步获取内存缓存
  Uint8List? getFromMemoryCacheSync(String fileKey, {bool thumbnail = true}) {
    final cacheKey = _buildKey(fileKey, thumbnail);
    final data = _memoryCache.get(cacheKey);

    if (data != null) {
      _memoryHitCount++;
    } else {
      _memoryMissCount++;
    }

    return data;
  }

  /// 获取或下载图片
  ///
  /// Requirements: 7.4.2
  Future<Uint8List?> getOrDownload(
    String fileKey, {
    required bool thumbnail,
    required Future<List<int>?> Function() downloader,
  }) async {
    if (debugDisableCache) {
      _log('[FileImageCacheService] 调试模式：跳过缓存，重新下载 $fileKey');
      return _downloadAndCache(fileKey, thumbnail, downloader);
    }

    final cacheKey = _buildKey(fileKey, thumbnail);

    // 1. 内存缓存
    final memData = _memoryCache.get(cacheKey);
    if (memData != null) {
      _memoryHitCount++;
      return memData;
    }
    _memoryMissCount++;

    // 2. 文件缓存
    final fileResult = await _getFromFileCache(cacheKey, thumbnail);
    if (fileResult != null) {
      _fileHitCount++;

      // 加载到内存缓存
      // Adapter for MemoryLruCache which expects ImageCacheConfig
      // We create a temporary ImageCacheConfig with values from FileImageCacheConfig
      final imageConfig = ImageCacheConfig(
        maxMemoryBytes: _config.maxMemoryBytes,
        maxMemoryEntries: _config.maxMemoryEntries,
      );
      _memoryCache.put(cacheKey, fileResult.data, imageConfig);

      // stale-while-revalidate
      if (fileResult.isExpired) {
        _scheduleRefresh(
          cacheKey,
          thumbnail: thumbnail,
          downloader: downloader,
        );
      }

      return fileResult.data;
    }
    _fileMissCount++;

    // 3. 下载
    final pending = _pendingDownloads[cacheKey];
    if (pending != null) {
      return await pending;
    }

    final future = _downloadAndCache(fileKey, thumbnail, downloader);
    _pendingDownloads[cacheKey] = future;

    try {
      return await future;
    } finally {
      _pendingDownloads.remove(cacheKey);
    }
  }

  /// 清理所有缓存
  Future<void> clear() async {
    _memoryCache.clear();
    await _fileCache.clear();
    await _store.clear();

    _memoryHitCount = 0;
    _memoryMissCount = 0;
    _fileHitCount = 0;
    _fileMissCount = 0;
    _fileEvictionCount = 0;
    _downloadCount = 0;
    _downloadTotalBytes = 0;
    _downloadTotalDurationMs = 0;

    _log('[FileImageCacheService] 缓存已清除');
  }

  /// 获取统计信息
  Future<CacheStatistics> get statistics async {
    return CacheStatistics(
      memoryEntryCount: _memoryCache.entryCount,
      memoryTotalBytes: _memoryCache.totalBytes,
      memoryHitCount: _memoryHitCount,
      memoryMissCount: _memoryMissCount,
      memoryEvictionCount: _memoryCache.evictionCount,
      fileEntryCount: await _fileCache.entryCount,
      fileTotalBytes: await _fileCache.totalBytes,
      fileHitCount: _fileHitCount,
      fileMissCount: _fileMissCount,
      fileEvictionCount: _fileEvictionCount,
      downloadCount: _downloadCount,
      downloadTotalBytes: _downloadTotalBytes,
      downloadTotalDurationMs: _downloadTotalDurationMs,
      // 下面这些暂不统计
      decodeWaitCount: 0,
      prefetchHitCount: 0,
      prefetchMissCount: 0,
    );
  }

  // === 私有方法 ===

  Future<void> _initialize() async {
    _cacheDir = await _initCacheDir();
    _fileCache = FileCacheManager(store: _store, cacheDir: _cacheDir);

    final cleanedCount = await _fileCache.syncIndex();
    if (cleanedCount > 0) {
      _log('[FileImageCacheService] 清理了 $cleanedCount 个孤立索引');
    }
  }

  Future<Directory> _initCacheDir() async {
    final appDir = await getApplicationCacheDirectory();
    final cacheDir = Directory(
      '${appDir.path}/file_image_cache_v${FileImageCacheConfig.cacheVersion}',
    );

    if (!await cacheDir.exists()) {
      await cacheDir.create(recursive: true);
    }

    return cacheDir;
  }

  String _buildKey(String fileKey, bool thumbnail) {
    return '$fileKey:$thumbnail';
  }

  Future<_FileCacheResult?> _getFromFileCache(
    String cacheKey,
    bool thumbnail,
  ) async {
    try {
      final metadata = await _fileCache.getMetadata(cacheKey);
      if (metadata == null) return null;

      final data = await _fileCache.readFile(cacheKey);
      if (data == null) return null;

      // 检查过期
      // 需要把 FileImageCacheConfig 转换为 ImageCacheConfig 才能使用 isExpired 方法
      // 或者我们手动判断
      final ttl = thumbnail ? _config.thumbnailTtl : _config.originalTtl;
      final age = DateTime.now().difference(metadata.createdAt);
      final isExpired = age > ttl;

      return _FileCacheResult(data: data, isExpired: isExpired);
    } catch (e) {
      _log('[FileImageCacheService] 读取文件缓存失败: $e');
      return null;
    }
  }

  void _scheduleRefresh(
    String cacheKey, {
    required bool thumbnail,
    required Future<List<int>?> Function() downloader,
  }) {
    if (_pendingRefreshes.contains(cacheKey)) return;
    _pendingRefreshes.add(cacheKey);

    Future(() async {
      try {
        final startTime = DateTime.now();
        final data = await downloader();

        if (data != null && data.isNotEmpty) {
          final bytes = Uint8List.fromList(data);
          final duration = DateTime.now().difference(startTime).inMilliseconds;

          await _fileCache.writeFile(cacheKey, bytes, isThumbnail: thumbnail);

          final imageConfig = ImageCacheConfig(
            maxMemoryBytes: _config.maxMemoryBytes,
            maxMemoryEntries: _config.maxMemoryEntries,
          );
          _memoryCache.put(cacheKey, bytes, imageConfig);

          // 触发淘汰
          // FileCacheManager.evictIfNeeded expects limitBytes
          final evicted = await _fileCache.evictIfNeeded(_config.maxDiskBytes);
          if (evicted > 0) {
            _fileEvictionCount += evicted;
          }

          _downloadCount++;
          _downloadTotalBytes += bytes.length;
          _downloadTotalDurationMs += duration;
        }
      } catch (e) {
        _log('[FileImageCacheService] 后台刷新失败: $cacheKey, $e');
      } finally {
        _pendingRefreshes.remove(cacheKey);
      }
    });
  }

  Future<Uint8List?> _downloadAndCache(
    String fileKey,
    bool thumbnail,
    Future<List<int>?> Function() downloader,
  ) async {
    final cacheKey = _buildKey(fileKey, thumbnail);
    final startTime = DateTime.now();

    try {
      final data = await downloader();
      if (data == null || data.isEmpty) return null;

      final bytes = Uint8List.fromList(data);
      final duration = DateTime.now().difference(startTime).inMilliseconds;

      await _fileCache.writeFile(cacheKey, bytes, isThumbnail: thumbnail);

      final imageConfig = ImageCacheConfig(
        maxMemoryBytes: _config.maxMemoryBytes,
        maxMemoryEntries: _config.maxMemoryEntries,
      );
      _memoryCache.put(cacheKey, bytes, imageConfig);

      final evicted = await _fileCache.evictIfNeeded(_config.maxDiskBytes);
      if (evicted > 0) {
        _fileEvictionCount += evicted;
      }

      _downloadCount++;
      _downloadTotalBytes += bytes.length;
      _downloadTotalDurationMs += duration;

      if (kDebugMode) {
        _logImageDimensions(bytes);
      }

      return bytes;
    } catch (e) {
      _log('[FileImageCacheService] 下载失败: $e');
      return null;
    }
  }

  Future<void> _logImageDimensions(Uint8List bytes) async {
    try {
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      final image = frame.image;
      _log('[FileImageCacheService] 图片尺寸: ${image.width} x ${image.height}');
      image.dispose();
    } catch (e) {
      // ignore
    }
  }
}
