// 帖子图片预取管理器
//
// 监听列表滚动，预取即将进入视口的帖子图片
// 包括封面缩略图和原图

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import '../../../core/services/image/image_cache_service.dart';
import '../../../core/services/nas/nas_api.dart';
import '../../../core/utils/nas_path_utils.dart';
import '../models/post.dart';

/// 帖子图片预取管理器
///
/// 功能：
/// - 监听滚动位置，预取即将进入视口的帖子图片
/// - 预取范围：当前视口下方 2-3 个帖子
/// - 同时预取缩略图和原图
/// - 使用 ImageCacheService.prefetch 不阻塞 UI
class PostPrefetchManager {
  /// API 实例
  final Api api;

  /// 帖子列表
  List<Post> _posts = [];

  /// 上次预取的索引范围（避免重复预取）
  int _lastPrefetchedEndIndex = -1;

  /// 预取范围（视口下方的帖子数量）
  final int prefetchAhead;

  /// 是否启用预取
  bool enabled;

  /// 创建预取管理器
  ///
  /// [api] NAS API 实例
  /// [prefetchAhead] 预取范围，默认为 3（预取视口下方 3 个帖子）
  /// [enabled] 是否启用预取，默认为 true
  PostPrefetchManager({
    required this.api,
    this.prefetchAhead = 3,
    this.enabled = true,
  });

  /// 更新帖子列表
  void updatePosts(List<Post> posts) {
    _posts = posts;
    // 帖子列表变化时重置预取状态
    _lastPrefetchedEndIndex = -1;
  }

  /// 处理滚动事件
  ///
  /// 在 ScrollController 的监听器中调用此方法
  /// 根据滚动位置计算需要预取的帖子
  ///
  /// [scrollController] 滚动控制器
  /// [itemCount] 列表项数量
  /// [crossAxisCount] 网格列数（用于计算可见项）
  void onScroll(
    ScrollController scrollController, {
    required int itemCount,
    int crossAxisCount = 2,
  }) {
    if (!enabled || !ImageCacheService.isInitialized) return;
    if (_posts.isEmpty) return;

    // 计算当前可见的最后一个索引（估算）
    // 对于瀑布流布局，这是一个近似值
    final viewportHeight = scrollController.position.viewportDimension;
    final scrollOffset = scrollController.position.pixels;

    // 估算每行高度（假设平均高度为 300）
    const estimatedRowHeight = 300.0;
    final visibleRows = (viewportHeight / estimatedRowHeight).ceil();
    final scrolledRows = (scrollOffset / estimatedRowHeight).floor();

    // 计算当前可见的最后一个索引
    final lastVisibleIndex = ((scrolledRows + visibleRows) * crossAxisCount)
        .clamp(0, itemCount - 1);

    // 计算需要预取的索引范围
    final prefetchStartIndex = lastVisibleIndex + 1;
    final prefetchEndIndex = (lastVisibleIndex + prefetchAhead * crossAxisCount)
        .clamp(0, itemCount - 1);

    // 如果已经预取过这个范围，跳过
    if (prefetchEndIndex <= _lastPrefetchedEndIndex) return;

    // 更新预取状态
    final actualStartIndex = _lastPrefetchedEndIndex >= 0
        ? _lastPrefetchedEndIndex + 1
        : prefetchStartIndex;
    _lastPrefetchedEndIndex = prefetchEndIndex;

    // 执行预取
    _prefetchPosts(actualStartIndex, prefetchEndIndex);
  }

  /// 预取指定范围的帖子图片
  void _prefetchPosts(int startIndex, int endIndex) {
    if (startIndex > endIndex) return;
    if (startIndex >= _posts.length) return;

    final thumbnailKeys = <String>[];
    final originalKeys = <String>[];

    for (var i = startIndex; i <= endIndex && i < _posts.length; i++) {
      final post = _posts[i];
      final cacheKey = _buildCacheKey(post);
      if (cacheKey != null) {
        thumbnailKeys.add(cacheKey);
        originalKeys.add(cacheKey);
      }
    }

    if (thumbnailKeys.isEmpty) return;

    if (kDebugMode) {
      debugPrint(
        '[PostPrefetchManager] 预取帖子 $startIndex-$endIndex '
        '(${thumbnailKeys.length} 个)',
      );
    }

    // 先预取缩略图（优先级更高）
    ImageCacheService.instance.prefetch(
      thumbnailKeys,
      thumbnail: true,
      downloader: (key) => _downloadImage(key, thumbnail: true),
    );

    // 再预取原图（优先级较低）
    ImageCacheService.instance.prefetch(
      originalKeys,
      thumbnail: false,
      downloader: (key) => _downloadImage(key, thumbnail: false),
    );
  }

  /// 构建缓存 key
  String? _buildCacheKey(Post post) {
    final uuid = post.storageUuid;
    final username = post.authorUsername;
    if (post.coverImage.isEmpty ||
        uuid == null ||
        uuid.isEmpty ||
        username == null ||
        username.isEmpty) {
      return null;
    }

    return NasPathUtils.buildKey(
      storageUuid: uuid,
      username: username,
      path: post.coverImage,
    );
  }

  /// 下载图片
  Future<List<int>?> _downloadImage(String key, {required bool thumbnail}) {
    return api.downloadByKey(key, thumbnail: thumbnail);
  }

  /// 重置预取状态
  ///
  /// 在刷新列表时调用
  void reset() {
    _lastPrefetchedEndIndex = -1;
  }

  /// 处理滚动事件（直接传入索引）
  ///
  /// 用于 NestedScrollView 等无法直接获取 ScrollController 的场景
  /// 通过 ScrollNotification 计算出 lastVisibleIndex 后调用此方法
  ///
  /// [lastVisibleIndex] 当前可见的最后一个索引
  /// [itemCount] 列表项数量
  /// [crossAxisCount] 网格列数（用于计算可见项）
  void onScrollWithIndex({
    required int lastVisibleIndex,
    required int itemCount,
    int crossAxisCount = 2,
  }) {
    if (!enabled || !ImageCacheService.isInitialized) return;
    if (_posts.isEmpty) return;

    // 计算需要预取的索引范围
    final prefetchStartIndex = lastVisibleIndex + 1;
    final prefetchEndIndex = (lastVisibleIndex + prefetchAhead * crossAxisCount)
        .clamp(0, itemCount - 1);

    // 如果已经预取过这个范围，跳过
    if (prefetchEndIndex <= _lastPrefetchedEndIndex) return;

    // 更新预取状态
    final actualStartIndex = _lastPrefetchedEndIndex >= 0
        ? _lastPrefetchedEndIndex + 1
        : prefetchStartIndex;
    _lastPrefetchedEndIndex = prefetchEndIndex;

    // 执行预取
    _prefetchPosts(actualStartIndex, prefetchEndIndex);
  }

  /// 清理资源
  void dispose() {
    _posts = [];
    _lastPrefetchedEndIndex = -1;
  }
}
