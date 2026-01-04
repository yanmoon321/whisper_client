import 'dart:io';
import 'dart:ui' as ui;
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// 图片缓存服务
///
/// 用于管理通过 Dio 下载的 NAS 图片的本地缓存
/// 支持 Relay 模式下的图片加载
class ImageCacheService {
  static ImageCacheService? _instance;
  static ImageCacheService get instance => _instance ??= ImageCacheService._();

  ImageCacheService._();

  /// 调试模式：禁用缓存（设为 true 时每次都重新下载）
  static bool debugDisableCache = false;

  /// 缓存目录
  Directory? _cacheDir;

  /// 内存缓存（LRU，最多 100 张）
  final Map<String, Uint8List> _memoryCache = {};
  final List<String> _memoryCacheKeys = [];
  static const int _maxMemoryCacheSize = 100;

  /// 正在下载的任务（防止重复下载）
  final Map<String, Future<Uint8List?>> _pendingDownloads = {};

  /// 初始化缓存目录
  Future<void> _ensureCacheDir() async {
    if (_cacheDir != null) return;

    final appDir = await getApplicationCacheDirectory();
    _cacheDir = Directory('${appDir.path}/nas_images');
    if (!await _cacheDir!.exists()) {
      await _cacheDir!.create(recursive: true);
    }
  }

  /// 生成缓存文件名（基于路径的 MD5）
  String _getCacheFileName(String filepath, bool thumbnail) {
    final key = '$filepath:$thumbnail';
    final hash = md5.convert(key.codeUnits).toString();
    return hash;
  }

  /// 获取缓存文件路径
  Future<File> _getCacheFile(String filepath, bool thumbnail) async {
    await _ensureCacheDir();
    final fileName = _getCacheFileName(filepath, thumbnail);
    return File('${_cacheDir!.path}/$fileName');
  }

  /// 从内存缓存获取（内部方法）
  Uint8List? _getFromMemoryCache(String filepath, bool thumbnail) {
    final key = '$filepath:$thumbnail';
    return _memoryCache[key];
  }

  /// 同步检查内存缓存（公开方法）
  ///
  /// 用于在 UI 层快速判断是否有缓存，避免异步加载导致的闪烁
  Uint8List? getFromMemoryCacheSync(String filepath, {bool thumbnail = true}) {
    final data = _getFromMemoryCache(filepath, thumbnail);
    if (data != null) {
      // 更新 LRU 顺序
      final key = '$filepath:$thumbnail';
      _memoryCacheKeys.remove(key);
      _memoryCacheKeys.add(key);
    }
    return data;
  }

  /// 添加到内存缓存
  void _addToMemoryCache(String filepath, bool thumbnail, Uint8List data) {
    final key = '$filepath:$thumbnail';

    // 如果已存在，先移除（用于 LRU 更新）
    if (_memoryCache.containsKey(key)) {
      _memoryCacheKeys.remove(key);
    }

    // 如果超出限制，移除最旧的
    while (_memoryCacheKeys.length >= _maxMemoryCacheSize) {
      final oldestKey = _memoryCacheKeys.removeAt(0);
      _memoryCache.remove(oldestKey);
    }

    _memoryCache[key] = data;
    _memoryCacheKeys.add(key);
  }

  /// 从本地文件缓存获取
  Future<Uint8List?> _getFromFileCache(String filepath, bool thumbnail) async {
    try {
      final file = await _getCacheFile(filepath, thumbnail);
      if (await file.exists()) {
        return await file.readAsBytes();
      }
    } catch (e) {
      debugPrint('[ImageCacheService] 读取文件缓存失败: $e');
    }
    return null;
  }

  /// 保存到本地文件缓存
  Future<void> _saveToFileCache(
    String filepath,
    bool thumbnail,
    Uint8List data,
  ) async {
    try {
      final file = await _getCacheFile(filepath, thumbnail);
      await file.writeAsBytes(data);
    } catch (e) {
      debugPrint('[ImageCacheService] 保存文件缓存失败: $e');
    }
  }

  /// 获取缓存的图片（优先内存 -> 文件）
  ///
  /// 返回缓存的图片数据，如果没有缓存返回 null
  Future<Uint8List?> getCachedImage(
    String filepath, {
    bool thumbnail = true,
  }) async {
    // 1. 先查内存缓存
    final memoryData = _getFromMemoryCache(filepath, thumbnail);
    if (memoryData != null) {
      return memoryData;
    }

    // 2. 再查文件缓存
    final fileData = await _getFromFileCache(filepath, thumbnail);
    if (fileData != null) {
      // 加载到内存缓存
      _addToMemoryCache(filepath, thumbnail, fileData);
      return fileData;
    }

    return null;
  }

  /// 缓存图片数据
  Future<void> cacheImage(
    String filepath,
    Uint8List data, {
    bool thumbnail = true,
  }) async {
    // 添加到内存缓存
    _addToMemoryCache(filepath, thumbnail, data);

    // 保存到文件缓存
    await _saveToFileCache(filepath, thumbnail, data);
  }

  /// 获取或下载图片
  ///
  /// 如果有缓存直接返回，否则调用 downloader 下载并缓存
  Future<Uint8List?> getOrDownload(
    String filepath, {
    bool thumbnail = true,
    required Future<List<int>?> Function() downloader,
  }) async {
    // 调试模式：跳过缓存，每次都重新下载
    if (debugDisableCache) {
      debugPrint('[ImageCacheService] 调试模式：跳过缓存，重新下载 $filepath');
      return _downloadAndCache(filepath, thumbnail, downloader);
    }

    // 1. 先查缓存
    final cached = await getCachedImage(filepath, thumbnail: thumbnail);
    if (cached != null) {
      return cached;
    }

    // 2. 检查是否正在下载
    final pendingKey = '$filepath:$thumbnail';
    if (_pendingDownloads.containsKey(pendingKey)) {
      return _pendingDownloads[pendingKey];
    }

    // 3. 开始下载
    final downloadFuture = _downloadAndCache(filepath, thumbnail, downloader);
    _pendingDownloads[pendingKey] = downloadFuture;

    try {
      final result = await downloadFuture;
      return result;
    } finally {
      _pendingDownloads.remove(pendingKey);
    }
  }

  /// 下载并缓存
  Future<Uint8List?> _downloadAndCache(
    String filepath,
    bool thumbnail,
    Future<List<int>?> Function() downloader,
  ) async {
    try {
      final data = await downloader();
      if (data != null && data.isNotEmpty) {
        final bytes = Uint8List.fromList(data);

        // 输出图片大小
        final sizeKB = (bytes.length / 1024).toStringAsFixed(2);
        final sizeMB = (bytes.length / 1024 / 1024).toStringAsFixed(2);
        debugPrint('[ImageCacheService] 下载图片成功: $filepath');
        debugPrint('  文件大小: ${bytes.length} bytes ($sizeKB KB / $sizeMB MB)');
        debugPrint('  缩略图: $thumbnail');

        // 解码图片获取像素尺寸
        try {
          final codec = await ui.instantiateImageCodec(bytes);
          final frame = await codec.getNextFrame();
          final image = frame.image;
          debugPrint('  图片尺寸: ${image.width} x ${image.height} 像素');
          debugPrint(
            '  总像素数: ${image.width * image.height} (${((image.width * image.height) / 1000000).toStringAsFixed(2)} MP)',
          );
          image.dispose();
        } catch (e) {
          debugPrint('  无法解析图片尺寸: $e');
        }

        await cacheImage(filepath, bytes, thumbnail: thumbnail);
        return bytes;
      }
    } catch (e) {
      debugPrint('[ImageCacheService] 下载图片失败: $e');
    }
    return null;
  }

  /// 清除所有缓存
  Future<void> clearCache() async {
    // 清除内存缓存
    _memoryCache.clear();
    _memoryCacheKeys.clear();

    // 清除文件缓存
    try {
      await _ensureCacheDir();
      if (await _cacheDir!.exists()) {
        await _cacheDir!.delete(recursive: true);
        await _cacheDir!.create(recursive: true);
      }
    } catch (e) {
      debugPrint('[ImageCacheService] 清除缓存失败: $e');
    }
  }

  /// 获取缓存大小（字节）
  Future<int> getCacheSize() async {
    try {
      await _ensureCacheDir();
      int totalSize = 0;
      await for (final entity in _cacheDir!.list()) {
        if (entity is File) {
          totalSize += await entity.length();
        }
      }
      return totalSize;
    } catch (e) {
      return 0;
    }
  }
}
