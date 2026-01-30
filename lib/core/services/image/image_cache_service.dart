// 图片缓存服务
//
// 管理 NAS 图片的内存缓存和文件缓存，支持 LRU 淘汰和 TTL 过期
// Requirements: 2.4, 3.1, 4.1, 5.1, 5.2, 5.3, 5.5, 6.3, 6.4

import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:path_provider/path_provider.dart';

import 'file_cache_manager.dart';
import 'memory_lru_cache.dart';
import 'models/cache_statistics.dart';
import 'models/image_cache_config.dart';
import 'prefetch_queue.dart';
import 'store/cache_metadata_store.dart';

/// 文件缓存读取结果
///
/// 支持过期判断以实现 stale-while-revalidate 机制
class _FileCacheResult {
  /// 缓存数据
  final Uint8List data;

  /// 是否已过期（需要后台刷新）
  final bool isExpired;

  const _FileCacheResult({required this.data, required this.isExpired});
}

/// 缓存统计收集器
///
/// 内部类，用于收集和记录缓存操作的统计数据
/// Requirements: 5.1, 5.2, 5.3, 5.5
class _CacheStats {
  // 内存缓存统计
  int _memoryHitCount = 0;
  int _memoryMissCount = 0;

  // 文件缓存统计
  int _fileHitCount = 0;
  int _fileMissCount = 0;
  int _fileEvictionCount = 0;

  // 下载统计
  int _downloadCount = 0;
  int _downloadTotalBytes = 0;
  int _downloadTotalDurationMs = 0;

  // 其他统计
  int _decodeWaitCount = 0;
  int _prefetchHitCount = 0;
  int _prefetchMissCount = 0;

  /// 记录内存缓存命中
  void recordMemoryHit() => _memoryHitCount++;

  /// 记录内存缓存未命中
  void recordMemoryMiss() => _memoryMissCount++;

  /// 记录文件缓存命中
  void recordFileHit() => _fileHitCount++;

  /// 记录文件缓存未命中
  void recordFileMiss() => _fileMissCount++;

  /// 记录文件缓存淘汰
  void recordFileEviction(int count) => _fileEvictionCount += count;

  /// 记录下载完成
  void recordDownload(int bytes, int durationMs) {
    _downloadCount++;
    _downloadTotalBytes += bytes;
    _downloadTotalDurationMs += durationMs;
  }

  /// 记录解码等待
  void recordDecodeWait() => _decodeWaitCount++;

  /// 记录预取命中（已缓存，跳过下载）
  void recordPrefetchHit() => _prefetchHitCount++;

  /// 记录预取未命中（需要下载）
  void recordPrefetchMiss() => _prefetchMissCount++;

  /// 生成统计快照
  ///
  /// [memoryCache] 内存缓存实例，用于获取当前状态
  /// [fileCache] 文件缓存管理器，用于获取当前状态
  Future<CacheStatistics> snapshot(
    MemoryLruCache memoryCache,
    FileCacheManager fileCache,
  ) async {
    return CacheStatistics(
      memoryEntryCount: memoryCache.entryCount,
      memoryTotalBytes: memoryCache.totalBytes,
      memoryHitCount: _memoryHitCount,
      memoryMissCount: _memoryMissCount,
      memoryEvictionCount: memoryCache.evictionCount,
      fileEntryCount: await fileCache.entryCount,
      fileTotalBytes: await fileCache.totalBytes,
      fileHitCount: _fileHitCount,
      fileMissCount: _fileMissCount,
      fileEvictionCount: _fileEvictionCount,
      downloadCount: _downloadCount,
      downloadTotalBytes: _downloadTotalBytes,
      downloadTotalDurationMs: _downloadTotalDurationMs,
      decodeWaitCount: _decodeWaitCount,
      prefetchHitCount: _prefetchHitCount,
      prefetchMissCount: _prefetchMissCount,
    );
  }

  /// 重置统计数据
  void reset() {
    _memoryHitCount = 0;
    _memoryMissCount = 0;
    _fileHitCount = 0;
    _fileMissCount = 0;
    _fileEvictionCount = 0;
    _downloadCount = 0;
    _downloadTotalBytes = 0;
    _downloadTotalDurationMs = 0;
    _decodeWaitCount = 0;
    _prefetchHitCount = 0;
    _prefetchMissCount = 0;
  }
}

/// 图片缓存服务
///
/// 管理 NAS 图片的分层缓存：内存缓存 → 文件缓存 → 网络下载
///
/// 主要功能：
/// - 内存 LRU 缓存（按字节大小限制）
/// - 文件缓存（持久化，支持 LRU 淘汰）
/// - TTL 过期机制（stale-while-revalidate）
/// - 缓存统计与观测
/// - 网络策略差异化配置
///
/// 使用方式：
/// ```dart
/// // 初始化（应用启动时）
/// await ImageCacheService.initializeShared(store: driftStore);
///
/// // 获取或下载图片
/// final bytes = await ImageCacheService.instance.getOrDownload(
///   'storageUuid/username/path',
///   thumbnail: true,
///   downloader: () => api.downloadFile(...),
/// );
/// ```
///
/// Requirements: 2.4, 3.1, 4.1
class ImageCacheService {
  static bool enableLogging = false;

  static void _log(String message) {
    if (!enableLogging) return;
    debugPrint(message);
  }

  /// 单例实例
  static ImageCacheService? _instance;

  /// 获取单例实例
  ///
  /// 必须先调用 [initializeShared] 初始化
  /// 否则抛出 [StateError]
  static ImageCacheService get instance {
    final instance = _instance;
    if (instance == null) {
      throw StateError(
        'ImageCacheService 未初始化，请先调用 ImageCacheService.initializeShared()',
      );
    }
    return instance;
  }

  /// 检查是否已初始化
  static bool get isInitialized => _instance != null;

  /// 初始化共享实例
  ///
  /// 在应用启动时调用，注入 Store 实现
  ///
  /// [store] 缓存元数据存储实现（如 DriftCacheMetadataStore）
  /// [config] 可选的初始配置，默认使用 [ImageCacheConfig] 默认值
  ///
  /// Requirements: 12.4
  static Future<void> initializeShared({
    required CacheMetadataStore store,
    ImageCacheConfig? config,
  }) async {
    if (_instance != null) {
      _log('[ImageCacheService] 已初始化，跳过重复初始化');
      return;
    }

    final service = ImageCacheService._(store: store, config: config);
    await service._initialize();
    _instance = service;

    _log('[ImageCacheService] 初始化完成');
  }

  /// 重置单例（仅用于测试）
  @visibleForTesting
  static void resetForTesting() {
    _instance = null;
  }

  // === 私有构造和字段 ===

  /// 私有构造函数
  ImageCacheService._({
    required CacheMetadataStore store,
    ImageCacheConfig? config,
  }) : _store = store,
       _config = config ?? const ImageCacheConfig();

  /// 缓存元数据存储
  final CacheMetadataStore _store;

  /// 当前配置
  ImageCacheConfig _config;

  /// 内存缓存（LRU by bytes）
  final MemoryLruCache _memoryCache = MemoryLruCache();

  /// 文件缓存管理器
  late final FileCacheManager _fileCache;

  /// 缓存目录
  late final Directory _cacheDir;

  /// 统计数据收集器
  final _CacheStats _stats = _CacheStats();

  /// 正在下载的任务（防止重复下载）
  final Map<String, Future<Uint8List?>> _pendingDownloads = {};

  /// 正在后台刷新的任务（防止重复刷新）
  final Set<String> _pendingRefreshes = {};

  /// 预取队列
  late PrefetchQueue _prefetchQueue;

  /// 调试模式：禁用缓存（设为 true 时每次都重新下载）
  static bool debugDisableCache = false;

  /// 原图缓存事件流控制器
  ///
  /// 当原图缓存成功时发出事件，通知监听者（如 NasCachedImage）
  /// 事件内容为缓存 key（不含 :thumbnail 后缀）
  final StreamController<String> _originalCachedController =
      StreamController<String>.broadcast();

  /// 原图缓存事件流
  ///
  /// 监听此流可在原图缓存成功时收到通知
  /// 用于实现全屏查看器加载原图后，轮播图实时切换到原图
  Stream<String> get onOriginalCached => _originalCachedController.stream;

  // === 公开 API ===

  /// 获取当前配置
  ImageCacheConfig get config => _config;

  /// 不会使现有缓存失效，仅影响后续操作
  ///
  /// Requirements: 8.5
  void updateConfig(ImageCacheConfig config) {
    _log('[ImageCacheService] 更新配置: $config');

    // 如果并发数变化，重建预取队列
    if (config.prefetchConcurrency != _config.prefetchConcurrency) {
      _prefetchQueue = PrefetchQueue(concurrency: config.prefetchConcurrency);
      _log('[ImageCacheService] 重建预取队列，并发数: ${config.prefetchConcurrency}');
    }

    _config = config;
  }

  /// 同步获取内存缓存
  ///
  /// 用于 UI 层快速判断是否有缓存，避免异步加载导致的闪烁
  /// 如果命中，会更新 LRU 顺序
  ///
  /// [key] 缓存键（storageUuid/postUsername/path 格式）
  /// [thumbnail] 是否为缩略图
  /// 返回缓存数据，如果不存在返回 null
  Uint8List? getFromMemoryCacheSync(String key, {bool thumbnail = true}) {
    final cacheKey = _buildKey(key, thumbnail);
    final data = _memoryCache.get(cacheKey);

    if (data != null) {
      _stats.recordMemoryHit();
    } else {
      _stats.recordMemoryMiss();
    }

    return data;
  }

  /// 获取或下载图片
  ///
  /// 按优先级查找：内存缓存 → 文件缓存 → 网络下载
  /// 支持 stale-while-revalidate：过期缓存立即返回，后台刷新
  ///
  /// [key] 缓存键（storageUuid/postUsername/path 格式）
  /// [thumbnail] 是否为缩略图
  /// [downloader] 下载函数，返回图片字节数据
  /// 返回图片数据，如果下载失败返回 null
  ///
  /// Requirements: 2.4, 3.1, 4.1
  Future<Uint8List?> getOrDownload(
    String key, {
    bool thumbnail = true,
    required Future<List<int>?> Function() downloader,
  }) async {
    // 调试模式：跳过缓存
    if (debugDisableCache) {
      _log('[ImageCacheService] 调试模式：跳过缓存，重新下载 $key');
      return _downloadAndCache(key, thumbnail, downloader);
    }

    final cacheKey = _buildKey(key, thumbnail);

    // 1. 内存缓存
    final memData = _memoryCache.get(cacheKey);
    if (memData != null) {
      _stats.recordMemoryHit();
      return memData;
    }
    _stats.recordMemoryMiss();

    // 2. 文件缓存
    final fileResult = await _getFromFileCache(cacheKey, thumbnail);
    if (fileResult != null) {
      _stats.recordFileHit();

      // 加载到内存缓存
      _memoryCache.put(cacheKey, fileResult.data, _config);

      // 如果已过期，后台刷新（stale-while-revalidate）
      if (fileResult.isExpired) {
        _scheduleRefresh(
          cacheKey,
          thumbnail: thumbnail,
          downloader: downloader,
        );
      }

      return fileResult.data;
    }
    _stats.recordFileMiss();

    // 3. 下载（防止重复下载）
    final pending = _pendingDownloads[cacheKey];
    if (pending != null) {
      return await pending;
    }

    final future = _downloadAndCache(key, thumbnail, downloader);
    _pendingDownloads[cacheKey] = future;

    try {
      return await future;
    } finally {
      _pendingDownloads.remove(cacheKey);
    }
  }

  /// 获取统计数据快照
  ///
  /// Requirements: 5.5
  Future<CacheStatistics> get statistics =>
      _stats.snapshot(_memoryCache, _fileCache);

  /// 记录解码等待（供 NasCachedImage 调用）
  void recordDecodeWait() => _stats.recordDecodeWait();

  /// 记录预取命中（供 PrefetchQueue 调用）
  ///
  /// 当预取时发现已缓存，记录命中
  void recordPrefetchHit() => _stats.recordPrefetchHit();

  /// 记录预取未命中（供 PrefetchQueue 调用）
  ///
  /// 当预取时需要下载，记录未命中
  void recordPrefetchMiss() => _stats.recordPrefetchMiss();

  /// 预取图片列表
  ///
  /// 批量预加载图片到缓存，用于提前加载即将显示的图片
  /// 支持并发控制、去重和取消
  ///
  /// [keys] 要预取的缓存键列表（storageUuid/postUsername/path 格式）
  /// [thumbnail] 是否为缩略图，默认为 true
  /// [downloader] 下载函数，接收 key 返回图片字节数据
  ///
  /// 使用示例：
  /// ```dart
  /// await ImageCacheService.instance.prefetch(
  ///   ['uuid1/user1/image1.jpg', 'uuid1/user1/image2.jpg'],
  ///   thumbnail: true,
  ///   downloader: (key) => api.downloadFile(key),
  /// );
  /// ```
  ///
  /// Requirements: 9.1, 9.2, 9.5
  Future<void> prefetch(
    List<String> keys, {
    bool thumbnail = true,
    required Future<List<int>?> Function(String key) downloader,
  }) async {
    if (keys.isEmpty) return;

    _log('[ImageCacheService] 开始预取 ${keys.length} 个图片');

    await _prefetchQueue.enqueue(
      keys: keys,
      thumbnail: thumbnail,
      downloader: downloader,
      cacheService: this,
      config: _config,
    );

    _log('[ImageCacheService] 预取完成');
  }

  /// 取消预取任务
  ///
  /// [key] 缓存键
  /// [thumbnail] 是否为缩略图
  void cancelPrefetch(String key, {bool thumbnail = true}) {
    _prefetchQueue.cancel(key, thumbnail);
  }

  void cancelPrefetchBatch(List<String> keys, {bool thumbnail = true}) {
    if (keys.isEmpty) return;
    _prefetchQueue.cancelAll(keys, thumbnail);
  }

  /// 取消所有预取任务
  void cancelAllPrefetch() {
    _prefetchQueue.clear();
  }

  /// 获取当前预取队列中的任务数
  int get pendingPrefetchCount => _prefetchQueue.pendingCount;

  /// 清除所有缓存
  Future<void> clearCache() async {
    // 清除内存缓存
    _memoryCache.clear();

    // 清除文件缓存
    await _fileCache.clear();

    // 重置统计
    _stats.reset();

    _log('[ImageCacheService] 缓存已清除');
  }

  /// 获取缓存大小（字节）
  Future<int> getCacheSize() async {
    return await _fileCache.totalBytes;
  }

  /// 获取内存缓存大小（字节）
  int get memoryCacheSize => _memoryCache.totalBytes;

  /// 获取内存缓存条目数
  int get memoryCacheEntryCount => _memoryCache.entryCount;

  // === 私有方法 ===

  /// 初始化服务
  Future<void> _initialize() async {
    // 初始化缓存目录
    _cacheDir = await _initCacheDir();

    // 初始化文件缓存管理器
    _fileCache = FileCacheManager(store: _store, cacheDir: _cacheDir);

    _applyFlutterImageCacheLimits();

    // 初始化预取队列
    _prefetchQueue = PrefetchQueue(concurrency: _config.prefetchConcurrency);

    // 同步索引与文件系统
    final cleanedCount = await _fileCache.syncIndex();
    if (cleanedCount > 0) {
      _log('[ImageCacheService] 清理了 $cleanedCount 个孤立索引');
    }

    // 清理旧版本缓存
    await _cleanupOldVersions();
  }

  void _applyFlutterImageCacheLimits() {
    final decodedMaxBytes = (_config.maxMemoryBytes * 2).clamp(
      64 * 1024 * 1024,
      256 * 1024 * 1024,
    );
    final decodedMaxEntries = (_config.maxMemoryEntries * 2).clamp(300, 2000);

    PaintingBinding.instance.imageCache.maximumSizeBytes = decodedMaxBytes;
    PaintingBinding.instance.imageCache.maximumSize = decodedMaxEntries;

    _log(
      '[ImageCacheService] Flutter ImageCache 限制: '
      'maxBytes=${(decodedMaxBytes / 1024 / 1024).toStringAsFixed(0)}MB, '
      'maxEntries=$decodedMaxEntries',
    );
  }

  /// 初始化缓存目录
  Future<Directory> _initCacheDir() async {
    final appDir = await getApplicationCacheDirectory();
    final cacheDir = Directory(
      '${appDir.path}/nas_images_v${ImageCacheConfig.cacheVersion}',
    );

    if (!await cacheDir.exists()) {
      await cacheDir.create(recursive: true);
    }

    return cacheDir;
  }

  /// 清理旧版本缓存目录
  ///
  /// 检测并删除旧版本的缓存目录，包括：
  /// - 无版本号的旧目录（nas_images）
  /// - 版本号小于当前版本的目录（nas_images_vN，N < currentVersion）
  ///
  /// Requirements: 7.1, 7.2, 7.4
  Future<void> _cleanupOldVersions() async {
    try {
      final appDir = await getApplicationCacheDirectory();
      final currentVersion = ImageCacheConfig.cacheVersion;
      final cleanedDirs = <String>[];

      _log('[ImageCacheService] 开始检测旧版本缓存，当前版本: v$currentVersion');

      await for (final entity in appDir.list()) {
        if (entity is Directory) {
          final name = entity.path.split(Platform.pathSeparator).last;
          final shouldClean = _shouldCleanDirectory(name, currentVersion);

          if (shouldClean) {
            _log('[ImageCacheService] 发现旧版本缓存目录: $name');
            try {
              await entity.delete(recursive: true);
              cleanedDirs.add(name);
              _log('[ImageCacheService] 已清理旧版本缓存目录: $name');
            } catch (e) {
              _log('[ImageCacheService] 清理目录失败 $name: $e');
            }
          }
        }
      }

      // 记录清理结果
      if (cleanedDirs.isNotEmpty) {
        _log(
          '[ImageCacheService] 缓存版本迁移完成，'
          '清理了 ${cleanedDirs.length} 个旧版本目录: $cleanedDirs',
        );
      } else {
        _log('[ImageCacheService] 无旧版本缓存需要清理');
      }
    } catch (e) {
      _log('[ImageCacheService] 清理旧版本缓存失败: $e');
    }
  }

  /// 判断目录是否应该被清理
  ///
  /// [dirName] 目录名称
  /// [currentVersion] 当前缓存版本
  /// 返回 true 表示应该清理
  bool _shouldCleanDirectory(String dirName, int currentVersion) {
    // 匹配无版本号的旧目录：nas_images
    if (dirName == 'nas_images') {
      return true;
    }

    // 匹配带版本号的旧目录：nas_images_vN（N < currentVersion）
    if (dirName.startsWith('nas_images_v')) {
      final versionStr = dirName.substring('nas_images_v'.length);
      final version = int.tryParse(versionStr);
      if (version != null && version < currentVersion) {
        return true;
      }
    }

    return false;
  }

  /// 构建缓存键
  String _buildKey(String key, bool thumbnail) {
    return '$key:$thumbnail';
  }

  /// 从文件缓存获取
  ///
  /// 返回 _FileCacheResult 包含数据和过期状态
  /// Requirements: 6.3
  Future<_FileCacheResult?> _getFromFileCache(
    String cacheKey,
    bool thumbnail,
  ) async {
    try {
      // 获取元数据检查过期状态
      final metadata = await _fileCache.getMetadata(cacheKey);
      if (metadata == null) return null;

      // 读取文件数据
      final data = await _fileCache.readFile(cacheKey);
      if (data == null) return null;

      // 检查是否过期
      final isExpired = metadata.isExpired(_config);

      return _FileCacheResult(data: data, isExpired: isExpired);
    } catch (e) {
      _log('[ImageCacheService] 读取文件缓存失败: $e');
      return null;
    }
  }

  /// 后台刷新过期条目
  ///
  /// 实现 stale-while-revalidate：立即返回过期缓存，后台刷新
  /// Requirements: 6.4
  void _scheduleRefresh(
    String cacheKey, {
    required bool thumbnail,
    required Future<List<int>?> Function() downloader,
  }) {
    // 防止重复刷新
    if (_pendingRefreshes.contains(cacheKey)) return;
    _pendingRefreshes.add(cacheKey);

    _log('[ImageCacheService] 后台刷新过期缓存: $cacheKey');

    // 异步刷新，不阻塞当前请求
    Future(() async {
      try {
        final startTime = DateTime.now();
        final data = await downloader();

        if (data != null && data.isNotEmpty) {
          final bytes = Uint8List.fromList(data);
          final duration = DateTime.now().difference(startTime).inMilliseconds;

          // 更新文件缓存
          await _fileCache.writeFile(cacheKey, bytes, isThumbnail: thumbnail);

          // 更新内存缓存
          _memoryCache.put(cacheKey, bytes, _config);

          // 触发文件缓存淘汰
          final evicted = await _fileCache.evictIfNeeded(
            _config.maxDiskBytes,
            protectedKeys: {cacheKey},
          );
          if (evicted > 0) {
            _stats.recordFileEviction(evicted);
          }

          _stats.recordDownload(bytes.length, duration);
          _log('[ImageCacheService] 后台刷新完成: $cacheKey');
        }
      } catch (e) {
        _log('[ImageCacheService] 后台刷新失败: $cacheKey, $e');
      } finally {
        _pendingRefreshes.remove(cacheKey);
      }
    });
  }

  /// 下载并缓存
  Future<Uint8List?> _downloadAndCache(
    String key,
    bool thumbnail,
    Future<List<int>?> Function() downloader,
  ) async {
    final cacheKey = _buildKey(key, thumbnail);
    final startTime = DateTime.now();

    try {
      final data = await downloader();
      if (data == null || data.isEmpty) return null;

      final bytes = Uint8List.fromList(data);
      final duration = DateTime.now().difference(startTime).inMilliseconds;

      // 输出调试信息
      _logDownloadInfo(key, bytes, thumbnail);

      // 写入文件缓存
      await _fileCache.writeFile(cacheKey, bytes, isThumbnail: thumbnail);

      // 写入内存缓存
      _memoryCache.put(cacheKey, bytes, _config);

      // 触发文件缓存淘汰
      final evicted = await _fileCache.evictIfNeeded(
        _config.maxDiskBytes,
        protectedKeys: {cacheKey},
      );
      if (evicted > 0) {
        _stats.recordFileEviction(evicted);
        _log('[ImageCacheService] 淘汰了 $evicted 个文件缓存条目');
      }
      if (bytes.length > _config.maxDiskBytes) {
        _log(
          '[ImageCacheService] 警告：单文件大小超过磁盘上限，'
          '可能导致总缓存超过限制：key=$cacheKey '
          'size=${(bytes.length / 1024 / 1024).toStringAsFixed(2)}MB '
          'limit=${(_config.maxDiskBytes / 1024 / 1024).toStringAsFixed(0)}MB',
        );
      }

      // 记录统计
      _stats.recordDownload(bytes.length, duration);

      // 如果是原图，发出事件通知
      if (!thumbnail) {
        _log('[ImageCacheService] 原图缓存成功，发出通知: $key');
        _originalCachedController.add(key);
      }

      return bytes;
    } catch (e) {
      _log('[ImageCacheService] 下载图片失败: $e');
      return null;
    }
  }

  /// 输出下载信息（调试用）
  void _logDownloadInfo(String key, Uint8List bytes, bool thumbnail) {
    final sizeKB = (bytes.length / 1024).toStringAsFixed(2);
    final sizeMB = (bytes.length / 1024 / 1024).toStringAsFixed(2);

    _log('[ImageCacheService] 下载图片成功: $key');
    _log('  文件大小: ${bytes.length} bytes ($sizeKB KB / $sizeMB MB)');
    _log('  缩略图: $thumbnail');

    // 解码图片获取像素尺寸（异步，不阻塞）
    _logImageDimensions(bytes);
  }

  /// 异步输出图片尺寸信息
  Future<void> _logImageDimensions(Uint8List bytes) async {
    try {
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      final image = frame.image;

      _log('  图片尺寸: ${image.width} x ${image.height} 像素');
      _log(
        '  总像素数: ${image.width * image.height} '
        '(${((image.width * image.height) / 1000000).toStringAsFixed(2)} MP)',
      );

      image.dispose();
    } catch (e) {
      _log('  无法解析图片尺寸: $e');
    }
  }
}
