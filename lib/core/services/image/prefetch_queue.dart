// 预取队列管理
//
// 管理图片预取任务，支持并发控制、去重和取消
// Requirements: 9.1, 9.3, 9.4

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:pool/pool.dart';

import 'image_cache_service.dart';
import 'models/image_cache_config.dart';

/// 预取队列管理器
///
/// 管理图片预取任务，提供以下功能：
/// - 并发控制：使用 Pool 限制同时进行的下载数量
/// - 去重逻辑：相同的 key 不会重复加入队列
/// - 取消支持：可以取消排队中的预取任务
///
/// 使用方式：
/// ```dart
/// final queue = PrefetchQueue(concurrency: 3);
/// await queue.enqueue(
///   keys: ['key1', 'key2', 'key3'],
///   thumbnail: true,
///   downloader: (key) => api.downloadFile(key),
///   cacheService: ImageCacheService.instance,
///   config: config,
/// );
/// ```
///
/// Requirements: 9.1, 9.3, 9.4
class PrefetchQueue {
  static bool enableLogging = false;

  static void _log(String message) {
    if (!enableLogging) return;
    debugPrint(message);
  }

  /// 并发控制池
  final Pool _pool;

  /// 待处理的预取任务（用于去重）
  ///
  /// 格式：'$key:$thumbnail'
  final Set<String> _pending = {};

  /// 已取消的任务
  final Set<String> _cancelled = {};

  /// 创建预取队列
  ///
  /// [concurrency] 最大并发数，默认为 3
  PrefetchQueue({int concurrency = 3}) : _pool = Pool(concurrency);

  /// 当前待处理任务数
  int get pendingCount => _pending.length;

  /// 检查任务是否在队列中
  bool isPending(String key, bool thumbnail) {
    return _pending.contains(_buildPendingKey(key, thumbnail));
  }

  /// 批量预取图片
  ///
  /// [keys] 要预取的缓存键列表（storageUuid/postUsername/path 格式）
  /// [thumbnail] 是否为缩略图
  /// [downloader] 下载函数，接收 key 返回图片字节数据
  /// [cacheService] 缓存服务实例
  /// [config] 缓存配置
  ///
  /// 返回完成的 Future，所有预取任务完成后 resolve
  ///
  /// Requirements: 9.1, 9.3, 9.4
  Future<void> enqueue({
    required List<String> keys,
    required bool thumbnail,
    required Future<List<int>?> Function(String key) downloader,
    required ImageCacheService cacheService,
    required ImageCacheConfig config,
  }) async {
    final futures = <Future<void>>[];

    for (final key in keys) {
      final pendingKey = _buildPendingKey(key, thumbnail);

      // 跳过已在队列中的任务（去重）
      if (_pending.contains(pendingKey)) {
        _log('[PrefetchQueue] 跳过重复任务: $key');
        continue;
      }

      // 跳过已缓存的（内存缓存检查）
      if (cacheService.getFromMemoryCacheSync(key, thumbnail: thumbnail) !=
          null) {
        cacheService.recordPrefetchHit();
        _log('[PrefetchQueue] 跳过已缓存: $key');
        continue;
      }

      // 记录预取未命中（需要下载）
      cacheService.recordPrefetchMiss();

      // 加入待处理集合
      _pending.add(pendingKey);

      // 创建预取任务
      futures.add(
        _executePrefetch(
          key: key,
          pendingKey: pendingKey,
          thumbnail: thumbnail,
          downloader: downloader,
          cacheService: cacheService,
        ),
      );
    }

    // 等待所有任务完成
    if (futures.isNotEmpty) {
      await Future.wait(futures);
    }
  }

  /// 取消预取任务
  ///
  /// 标记任务为已取消，如果任务尚未开始执行则会被跳过
  /// 已经在执行中的任务无法中断，但结果会被丢弃
  ///
  /// [key] 缓存键
  /// [thumbnail] 是否为缩略图
  ///
  /// Requirements: 9.4
  void cancel(String key, bool thumbnail) {
    final pendingKey = _buildPendingKey(key, thumbnail);
    if (_pending.contains(pendingKey)) {
      _cancelled.add(pendingKey);
      _log('[PrefetchQueue] 取消任务: $key');
    }
  }

  /// 批量取消预取任务
  ///
  /// [keys] 要取消的缓存键列表
  /// [thumbnail] 是否为缩略图
  void cancelAll(List<String> keys, bool thumbnail) {
    for (final key in keys) {
      cancel(key, thumbnail);
    }
  }

  /// 清空所有待处理任务
  ///
  /// 标记所有待处理任务为已取消
  void clear() {
    _cancelled.addAll(_pending);
    _log('[PrefetchQueue] 清空所有任务: ${_pending.length} 个');
  }

  /// 执行单个预取任务
  Future<void> _executePrefetch({
    required String key,
    required String pendingKey,
    required bool thumbnail,
    required Future<List<int>?> Function(String key) downloader,
    required ImageCacheService cacheService,
  }) async {
    // 使用 Pool 控制并发
    await _pool.withResource(() async {
      try {
        // 检查是否已取消
        if (_cancelled.contains(pendingKey)) {
          _log('[PrefetchQueue] 任务已取消，跳过: $key');
          return;
        }

        // 再次检查缓存（可能在排队期间已被其他请求缓存）
        if (cacheService.getFromMemoryCacheSync(key, thumbnail: thumbnail) !=
            null) {
          _log('[PrefetchQueue] 排队期间已缓存，跳过: $key');
          return;
        }

        // 执行下载和缓存
        await cacheService.getOrDownload(
          key,
          thumbnail: thumbnail,
          downloader: () => downloader(key),
        );

        _log('[PrefetchQueue] 预取完成: $key');
      } catch (e) {
        _log('[PrefetchQueue] 预取失败: $key, $e');
      } finally {
        // 清理状态
        _pending.remove(pendingKey);
        _cancelled.remove(pendingKey);
      }
    });
  }

  /// 构建待处理任务的唯一键
  String _buildPendingKey(String key, bool thumbnail) {
    return '$key:$thumbnail';
  }
}
