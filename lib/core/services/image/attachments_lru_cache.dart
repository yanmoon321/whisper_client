import 'dart:collection';

import '../../../features/community/models/post_attachment.dart';

/// 帖子附件缓存统计数据
class AttachmentsCacheStatistics {
  /// 当前缓存条目数
  final int entryCount;

  /// 缓存命中次数
  final int hitCount;

  /// 缓存未命中次数
  final int missCount;

  /// 淘汰次数
  final int evictionCount;

  const AttachmentsCacheStatistics({
    this.entryCount = 0,
    this.hitCount = 0,
    this.missCount = 0,
    this.evictionCount = 0,
  });

  /// 计算命中率
  double get hitRate {
    final total = hitCount + missCount;
    return total > 0 ? hitCount / total : 0;
  }

  @override
  String toString() {
    return 'AttachmentsCacheStatistics('
        'entries: $entryCount, '
        'hits: $hitCount, '
        'misses: $missCount, '
        'evictions: $evictionCount, '
        'hitRate: ${(hitRate * 100).toStringAsFixed(1)}%)';
  }
}

/// 帖子附件缓存（LRU 策略）
///
/// 使用 LinkedHashMap 实现 LRU 淘汰策略，当缓存条目数达到上限时，
/// 淘汰最近最少使用的条目。
///
/// 满足需求 11.1, 11.2, 11.3, 11.4
class AttachmentsLruCache {
  /// 最大缓存条目数
  final int maxEntries;

  /// 缓存数据（LinkedHashMap 保持插入/访问顺序）
  final LinkedHashMap<String, List<PostAttachment>> _cache =
      LinkedHashMap<String, List<PostAttachment>>();

  // 统计数据
  int _hitCount = 0;
  int _missCount = 0;
  int _evictionCount = 0;

  /// 创建附件缓存
  ///
  /// [maxEntries] 最大缓存条目数，默认 50
  AttachmentsLruCache({this.maxEntries = 50});

  /// 获取缓存的附件列表
  ///
  /// 如果缓存命中，会将该条目移动到最近使用位置（LRU 更新）
  /// 返回 null 表示缓存未命中
  List<PostAttachment>? get(String postId) {
    final data = _cache.remove(postId);
    if (data == null) {
      _missCount++;
      return null;
    }
    // 重新插入到末尾（最近使用）
    _cache[postId] = data;
    _hitCount++;
    return data;
  }

  /// 写入缓存
  ///
  /// 如果缓存已满，会淘汰最近最少使用的条目
  void put(String postId, List<PostAttachment> attachments) {
    // 移除已存在的条目（如果有）
    _cache.remove(postId);

    // 淘汰最旧的条目直到有空间
    while (_cache.length >= maxEntries) {
      _cache.remove(_cache.keys.first);
      _evictionCount++;
    }

    // 写入新条目
    _cache[postId] = attachments;
  }

  /// 检查是否包含指定帖子的缓存
  ///
  /// 注意：此方法不会更新 LRU 顺序，仅用于检查
  bool containsKey(String postId) {
    return _cache.containsKey(postId);
  }

  /// 移除指定帖子的缓存
  List<PostAttachment>? remove(String postId) {
    return _cache.remove(postId);
  }

  /// 清空所有缓存
  void clear() {
    _cache.clear();
    _hitCount = 0;
    _missCount = 0;
    _evictionCount = 0;
  }

  /// 当前缓存条目数
  int get length => _cache.length;

  /// 缓存是否为空
  bool get isEmpty => _cache.isEmpty;

  /// 缓存是否非空
  bool get isNotEmpty => _cache.isNotEmpty;

  /// 获取统计数据
  AttachmentsCacheStatistics get statistics => AttachmentsCacheStatistics(
    entryCount: _cache.length,
    hitCount: _hitCount,
    missCount: _missCount,
    evictionCount: _evictionCount,
  );

  /// 获取统计数据（Map 格式，用于调试）
  Map<String, int> get stats => {
    'entries': _cache.length,
    'hits': _hitCount,
    'misses': _missCount,
    'evictions': _evictionCount,
  };
}
