// 内存 LRU 缓存
//
// 使用 LinkedHashMap 实现 LRU 淘汰策略
// 支持按字节大小限制和条目数限制
// Requirements: 3.1, 3.3, 3.4, 3.5

import 'dart:collection';
import 'dart:typed_data';

import 'models/image_cache_config.dart';

/// 内存缓存条目
///
/// 存储图片数据及其字节大小
class MemoryCacheEntry {
  /// 图片数据
  final Uint8List data;

  /// 数据字节大小
  final int size;

  const MemoryCacheEntry({required this.data, required this.size});
}

/// 内存 LRU 缓存
///
/// 使用 LinkedHashMap 实现 LRU（最近最少使用）淘汰策略：
/// - 按字节大小限制：总字节数不超过 maxMemoryBytes
/// - 按条目数限制：条目数不超过 maxMemoryEntries（兜底保护）
///
/// LRU 实现原理：
/// - LinkedHashMap 按插入顺序维护条目
/// - 访问时移除并重新插入，使其移动到末尾（最近使用）
/// - 淘汰时从头部移除（最久未使用）
///
/// Requirements: 3.1, 3.3, 3.4, 3.5
class MemoryLruCache {
  /// 缓存数据（LinkedHashMap 保持插入/访问顺序）
  ///
  /// 头部是最久未使用的条目，尾部是最近使用的条目
  final LinkedHashMap<String, MemoryCacheEntry> _cache =
      LinkedHashMap<String, MemoryCacheEntry>();

  /// 当前总字节数
  int _totalBytes = 0;

  /// 淘汰计数（用于统计）
  int _evictionCount = 0;

  /// 获取缓存条目（更新 LRU 顺序）
  ///
  /// 如果条目存在，将其移动到最近使用位置（末尾）
  /// 返回图片数据，如果不存在返回 null
  ///
  /// Requirements: 3.5 - 跟踪每个缓存条目的字节大小
  Uint8List? get(String key) {
    final entry = _cache.remove(key);
    if (entry == null) return null;

    // 重新插入到末尾（最近使用）
    _cache[key] = entry;
    return entry.data;
  }

  /// 写入缓存条目（触发淘汰）
  ///
  /// 写入流程：
  /// 1. 如果 key 已存在，先移除旧条目并更新总字节数
  /// 2. 淘汰最久未使用的条目，直到满足字节和条目数限制
  /// 3. 写入新条目
  ///
  /// Requirements:
  /// - 3.1: 按总字节大小限制内存缓存
  /// - 3.3: 超过 maxMemoryBytes 时使用 LRU 策略淘汰
  /// - 3.4: 维护 maxEntries 限制作为兜底保护
  /// - 3.5: 跟踪每个缓存条目的字节大小
  void put(String key, Uint8List data, ImageCacheConfig config) {
    final size = data.length;

    // 移除已存在的条目（更新场景）
    final existing = _cache.remove(key);
    if (existing != null) {
      _totalBytes -= existing.size;
    }

    // 淘汰直到满足限制
    // 条件：总字节数 + 新条目大小 > maxMemoryBytes 或 条目数 >= maxMemoryEntries
    while (_shouldEvict(size, config)) {
      if (_cache.isEmpty) break;

      // 移除最久未使用的条目（头部）
      final oldestKey = _cache.keys.first;
      final removed = _cache.remove(oldestKey);
      if (removed != null) {
        _totalBytes -= removed.size;
        _evictionCount++;
      }
    }

    // 写入新条目（插入到末尾，表示最近使用）
    _cache[key] = MemoryCacheEntry(data: data, size: size);
    _totalBytes += size;
  }

  /// 判断是否需要淘汰
  ///
  /// 满足以下任一条件时需要淘汰：
  /// 1. 总字节数 + 新条目大小 > maxMemoryBytes
  /// 2. 条目数 >= maxMemoryEntries
  bool _shouldEvict(int newEntrySize, ImageCacheConfig config) {
    if (_cache.isEmpty) return false;

    // 字节大小限制检查
    if (_totalBytes + newEntrySize > config.maxMemoryBytes) {
      return true;
    }

    // 条目数限制检查（兜底保护）
    if (_cache.length >= config.maxMemoryEntries) {
      return true;
    }

    return false;
  }

  /// 移除指定条目
  ///
  /// 返回被移除的数据，如果不存在返回 null
  Uint8List? remove(String key) {
    final entry = _cache.remove(key);
    if (entry != null) {
      _totalBytes -= entry.size;
      return entry.data;
    }
    return null;
  }

  /// 检查是否包含指定 key
  bool containsKey(String key) => _cache.containsKey(key);

  /// 清空缓存
  void clear() {
    _cache.clear();
    _totalBytes = 0;
    // 注意：不重置 _evictionCount，保留历史统计
  }

  /// 当前条目数
  int get entryCount => _cache.length;

  /// 当前总字节数
  int get totalBytes => _totalBytes;

  /// 淘汰计数（累计）
  int get evictionCount => _evictionCount;

  /// 重置淘汰计数（用于统计周期重置）
  void resetEvictionCount() {
    _evictionCount = 0;
  }

  /// 获取所有缓存的 key 列表（按 LRU 顺序，最久未使用在前）
  List<String> get keys => _cache.keys.toList();

  @override
  String toString() {
    return 'MemoryLruCache('
        'entries: $entryCount, '
        'totalBytes: ${(totalBytes / 1024 / 1024).toStringAsFixed(2)}MB, '
        'evictions: $evictionCount)';
  }
}
