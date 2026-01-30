// 文件缓存管理器
//
// 使用 Store 接口管理文件缓存索引，实现 LRU 淘汰策略
// Requirements: 4.1, 4.2, 4.3, 4.4

import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

import 'models/cache_entry_metadata.dart';
import 'store/cache_metadata_store.dart';

/// 文件缓存管理器
///
/// 负责管理文件缓存的读写和 LRU 淘汰，使用 Store 接口持久化索引
///
/// 主要功能：
/// - 读取/写入缓存文件
/// - 维护缓存索引（通过 Store 接口）
/// - 执行 LRU 淘汰（当总大小超过限制时）
/// - 更新访问时间（用于 LRU 排序）
///
/// Requirements: 4.1, 4.2, 4.3, 4.4
class FileCacheManager {
  static bool enableLogging = false;

  static void _log(String message) {
    if (!enableLogging) return;
    debugPrint(message);
  }

  /// 缓存元数据存储（抽象接口）
  final CacheMetadataStore _store;

  /// 缓存目录
  final Directory _cacheDir;

  /// 构造函数
  ///
  /// [store] 缓存元数据存储实现
  /// [cacheDir] 缓存文件存放目录
  FileCacheManager({
    required CacheMetadataStore store,
    required Directory cacheDir,
  }) : _store = store,
       _cacheDir = cacheDir;

  /// 获取条目元数据
  ///
  /// [key] 缓存键
  /// 返回对应的元数据，如果不存在返回 null
  ///
  /// Requirements: 4.2
  Future<CacheEntryMetadata?> getMetadata(String key) => _store.get(key);

  /// 读取文件数据
  ///
  /// 从文件系统读取缓存文件，并更新访问时间
  /// 如果文件不存在但索引存在，会清理索引
  ///
  /// [key] 缓存键
  /// 返回文件数据，如果不存在返回 null
  ///
  /// Requirements: 4.4
  Future<Uint8List?> readFile(String key) async {
    final metadata = await _store.get(key);
    if (metadata == null) return null;

    final file = File('${_cacheDir.path}/${metadata.fileName}');
    if (!await file.exists()) {
      // 文件不存在，清理索引（保持一致性）
      _log('[FileCacheManager] 文件不存在，清理索引: $key');
      await _store.delete(key);
      return null;
    }

    try {
      // 更新访问时间（用于 LRU 淘汰）
      await _store.touchLastAccess(key, DateTime.now());
      return await file.readAsBytes();
    } catch (e) {
      _log('[FileCacheManager] 读取文件失败: $e');
      return null;
    }
  }

  /// 写入文件数据
  ///
  /// 将数据写入文件系统，并在 Store 中创建/更新索引
  ///
  /// [key] 缓存键
  /// [data] 文件数据
  /// [isThumbnail] 是否为缩略图（影响 TTL 计算）
  ///
  /// Requirements: 4.2
  Future<void> writeFile(
    String key,
    Uint8List data, {
    required bool isThumbnail,
  }) async {
    final fileName = _generateFileName(key);
    final file = File('${_cacheDir.path}/$fileName');

    try {
      // 确保目录存在
      if (!await _cacheDir.exists()) {
        await _cacheDir.create(recursive: true);
      }

      // 写入文件
      await file.writeAsBytes(data);

      // 创建/更新索引
      final now = DateTime.now();
      final metadata = CacheEntryMetadata(
        key: key,
        sizeBytes: data.length,
        createdAt: now,
        lastAccessedAt: now,
        isThumbnail: isThumbnail,
        fileName: fileName,
      );
      await _store.upsert(metadata);
    } catch (e) {
      _log('[FileCacheManager] 写入文件失败: $e');
      // 如果写入失败，尝试清理可能创建的文件
      try {
        if (await file.exists()) {
          await file.delete();
        }
      } catch (_) {
        // 忽略清理失败
      }
      rethrow;
    }
  }

  /// 执行 LRU 淘汰
  ///
  /// 当总大小超过 maxBytes 时，按 LRU 顺序删除最旧的条目
  /// 直到总大小降到 maxBytes 以下
  ///
  /// [maxBytes] 最大允许的总字节数
  /// [protectedKeys] 受保护的 key 集合，不参与淘汰（用于避免刚写入的条目立刻被淘汰）
  /// 返回被淘汰的条目数量
  ///
  /// Requirements: 4.1, 4.3
  Future<int> evictIfNeeded(int maxBytes, {Set<String> protectedKeys = const {}}) async {
    int evictedCount = 0;

    while (await _store.getTotalBytes() > maxBytes) {
      // 每次获取一批候选条目（按 LRU 排序，最旧的在前）
      final candidates = await _store.getLruCandidates(limit: 10);
      if (candidates.isEmpty) break;

      var deletedAny = false;
      for (final entry in candidates) {
        if (protectedKeys.contains(entry.key)) {
          continue;
        }
        // 删除文件
        final file = File('${_cacheDir.path}/${entry.fileName}');
        try {
          if (await file.exists()) {
            await file.delete();
          }
        } catch (e) {
          _log('[FileCacheManager] 删除文件失败: ${entry.fileName}, $e');
          // 即使文件删除失败，也要清理索引
        }

        // 删除索引
        await _store.delete(entry.key);
        evictedCount++;
        deletedAny = true;

        // 检查是否已满足条件
        if (await _store.getTotalBytes() <= maxBytes) {
          return evictedCount;
        }
      }

      if (!deletedAny) {
        _log('[FileCacheManager] 无可淘汰条目（可能全部受保护），停止淘汰');
        break;
      }
    }

    return evictedCount;
  }

  /// 删除指定缓存条目
  ///
  /// [key] 缓存键
  Future<void> delete(String key) async {
    final metadata = await _store.get(key);
    if (metadata == null) return;

    // 删除文件
    final file = File('${_cacheDir.path}/${metadata.fileName}');
    try {
      if (await file.exists()) {
        await file.delete();
      }
    } catch (e) {
      _log('[FileCacheManager] 删除文件失败: ${metadata.fileName}, $e');
    }

    // 删除索引
    await _store.delete(key);
  }

  /// 清空所有缓存
  ///
  /// 删除所有缓存文件和索引
  Future<void> clear() async {
    // 清空索引
    await _store.clear();

    // 删除所有文件
    try {
      if (await _cacheDir.exists()) {
        await for (final entity in _cacheDir.list()) {
          if (entity is File) {
            try {
              await entity.delete();
            } catch (e) {
              _log('[FileCacheManager] 删除文件失败: ${entity.path}, $e');
            }
          }
        }
      }
    } catch (e) {
      _log('[FileCacheManager] 清空缓存目录失败: $e');
    }
  }

  /// 检查文件是否存在
  ///
  /// [key] 缓存键
  /// 返回文件是否存在于文件系统中
  Future<bool> exists(String key) async {
    final metadata = await _store.get(key);
    if (metadata == null) return false;

    final file = File('${_cacheDir.path}/${metadata.fileName}');
    return await file.exists();
  }

  /// 生成文件名（基于 key 的 MD5）
  ///
  /// [key] 缓存键
  /// 返回 MD5 哈希字符串作为文件名
  String _generateFileName(String key) {
    return md5.convert(key.codeUnits).toString();
  }

  /// 获取缓存总大小（字节）
  ///
  /// 通过 Store 接口获取，应为 O(1) 操作
  Future<int> get totalBytes => _store.getTotalBytes();

  /// 获取缓存条目数量
  ///
  /// 通过 Store 接口获取，应为 O(1) 操作
  Future<int> get entryCount => _store.getEntryCount();

  /// 获取缓存目录路径
  String get cacheDirPath => _cacheDir.path;

  /// 同步索引与文件系统
  ///
  /// 检查索引中的条目是否在文件系统中存在，
  /// 删除不存在文件的索引条目
  ///
  /// 返回清理的条目数量
  Future<int> syncIndex() async {
    int cleanedCount = 0;
    final allEntries = await _store.getAll();

    for (final entry in allEntries) {
      final file = File('${_cacheDir.path}/${entry.fileName}');
      if (!await file.exists()) {
        await _store.delete(entry.key);
        cleanedCount++;
        _log('[FileCacheManager] 清理孤立索引: ${entry.key}');
      }
    }

    return cleanedCount;
  }
}
