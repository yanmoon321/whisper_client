import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../../core/providers/connection_provider.dart';
import '../data/repositories/community_repository.dart';
import '../models/post.dart';
import '../models/public_post.dart';
import 'community_state.dart';

/// 每页加载数量
const int _pageSize = 10;

/// 社区刷新触发器 Provider
/// 用于从外部触发社区页面的刷新动画
final communityRefreshTriggerProvider = StateProvider<int>((ref) => 0);

/// 社区数据仓库 Provider
final communityRepositoryProvider = Provider<CommunityRepository>((ref) {
  final api = ref.watch(connectionProvider.notifier).api;
  return CommunityRepository(api);
});

/// 社区主页 Provider
///
/// 管理社区主页的帖子列表、加载状态、分页等
/// 满足需求 3.1, 3.8
final communityProvider = NotifierProvider<CommunityNotifier, CommunityState>(
  () {
    return CommunityNotifier();
  },
);

/// 社区主页状态管理器
class CommunityNotifier extends Notifier<CommunityState> {
  late CommunityRepository _repository;

  @override
  CommunityState build() {
    _repository = ref.watch(communityRepositoryProvider);
    return const CommunityState();
  }

  /// 加载帖子列表
  ///
  /// [sort] 排序方式
  /// [region] 区域筛选
  /// 满足需求 3.1
  ///
  /// 使用公共帖子接口获取 P2P 网络广播的帖子
  Future<void> loadPosts({String? sort, String? region}) async {
    // 如果正在加载，跳过
    if (state.isLoading) return;

    state = state.copyWith(
      isLoading: true,
      error: null,
      sortBy: sort ?? state.sortBy,
      region: region ?? state.region,
    );

    try {
      // 使用公共帖子接口获取 P2P 网络广播的帖子
      final response = await _repository.getPublicPosts(page: 1);
      debugPrint("getPublicPosts response: ${response.posts}");
      if (response.success) {
        // 批量获取每个帖子的附件和评论数
        final postsWithExtras = await _loadPostExtras(response.posts);
        state = state.copyWith(
          items: postsWithExtras,
          isLoading: false,
          hasMore: response.posts.length >= _pageSize,
          currentPage: 1,
          total: response.total,
        );
      } else {
        state = state.copyWith(isLoading: false, error: response.message);
      }
    } catch (e) {
      debugPrint('[CommunityNotifier] loadPosts error: $e');
      state = state.copyWith(isLoading: false, error: '加载失败: $e');
    }
  }

  /// 刷新帖子列表
  ///
  /// 重新从第一页加载数据
  /// 满足需求 3.1
  Future<void> refreshPosts() async {
    // 重置页码并重新加载
    state = state.copyWith(currentPage: 1, hasMore: true);
    await loadPosts(sort: state.sortBy, region: state.region);
  }

  /// 加载更多帖子
  ///
  /// 分页加载下一页数据
  /// 满足需求 3.1
  Future<void> loadMorePosts() async {
    // 如果正在加载或没有更多数据，跳过
    if (state.isLoading || state.isLoadingMore || !state.hasMore) return;

    state = state.copyWith(isLoadingMore: true, error: null);

    try {
      final nextPage = state.currentPage + 1;
      // 使用公共帖子接口加载更多
      final response = await _repository.getPublicPosts(page: nextPage);

      if (response.success) {
        // 批量获取新帖子的附件和评论数
        final postsWithExtras = await _loadPostExtras(response.posts);
        final newItems = [...state.items, ...postsWithExtras];
        state = state.copyWith(
          items: newItems,
          isLoadingMore: false,
          hasMore: response.posts.length >= _pageSize,
          currentPage: nextPage,
          total: response.total,
        );
        debugPrint(
          '[CommunityNotifier] 加载了 ${response.posts.length} 条帖子, total=${response.total}, hasMore=${response.posts.length >= _pageSize}',
        );
      } else {
        state = state.copyWith(isLoadingMore: false, error: response.message);
      }
    } catch (e) {
      debugPrint('[CommunityNotifier] loadMorePosts error: $e');
      state = state.copyWith(isLoadingMore: false, error: '加载更多失败: $e');
    }
  }

  /// 批量获取公共帖子的附件和评论数
  ///
  /// 并发请求每个帖子的附件和评论，更新到 PublicPost 对象中
  Future<List<PublicPost>> _loadPostExtras(List<PublicPost> posts) async {
    if (posts.isEmpty) return posts;

    try {
      // 并发获取所有帖子的附件和评论
      final futures = posts.map((post) async {
        try {
          final results = await Future.wait([
            _repository.getPublicPostAttachments(postId: post.id),
            _repository.getPublicPostComments(postId: post.id),
          ]);

          final attResponse = results[0] as PublicPostAttachmentListResponse;
          final commentResponse = results[1] as PublicPostCommentListResponse;

          return post.copyWith(
            attachments: attResponse.success
                ? attResponse.attachments
                : const [],
            commentCount: commentResponse.success ? commentResponse.total : 0,
          );
        } catch (e) {
          debugPrint('[CommunityNotifier] 获取帖子 ${post.id} 附件/评论失败: $e');
          return post;
        }
      });

      return Future.wait(futures);
    } catch (e) {
      debugPrint('[CommunityNotifier] _loadPostExtras 异常: $e');
      return posts;
    }
  }

  /// 切换帖子点赞状态
  ///
  /// [postId] 帖子ID
  /// 满足需求 3.8
  void toggleLike(String postId) {
    final likedIds = Set<String>.from(state.likedPostIds);
    final items = List<dynamic>.from(state.items);

    // 查找帖子并更新点赞数
    for (int i = 0; i < items.length; i++) {
      final item = items[i];
      String? itemId;
      if (item is Post) {
        itemId = item.id;
      } else if (item is PublicPost) {
        itemId = item.id;
      }

      if (itemId == postId) {
        final isLiked = likedIds.contains(postId);
        if (isLiked) {
          likedIds.remove(postId);
          if (item is Post) {
            items[i] = item.copyWith(likes: item.likes - 1);
          } else if (item is PublicPost) {
            items[i] = item.copyWith(likes: item.likes - 1);
          }
        } else {
          likedIds.add(postId);
          if (item is Post) {
            items[i] = item.copyWith(likes: item.likes + 1);
          } else if (item is PublicPost) {
            items[i] = item.copyWith(likes: item.likes + 1);
          }
        }
        break;
      }
    }

    state = state.copyWith(items: items, likedPostIds: likedIds);
  }

  /// 检查帖子是否已点赞
  bool isPostLiked(String postId) {
    return state.likedPostIds.contains(postId);
  }

  /// 设置排序方式
  void setSortBy(String sort) {
    if (state.sortBy != sort) {
      state = state.copyWith(sortBy: sort);
      loadPosts(sort: sort);
    }
  }

  /// 设置区域筛选
  void setRegion(String? region) {
    if (state.region != region) {
      state = state.copyWith(region: region);
      loadPosts(region: region);
    }
  }

  /// 清除错误
  void clearError() {
    state = state.copyWith(error: null);
  }

  /// 从列表中移除帖子（删除成功后调用）
  ///
  /// [postId] 要移除的帖子 ID
  void removePost(String postId) {
    final newItems = state.items.where((item) {
      if (item is Post) {
        return item.id != postId;
      }
      if (item is PublicPost) {
        return item.id != postId;
      }
      return true;
    }).toList();

    state = state.copyWith(
      items: newItems,
      total: state.total > 0 ? state.total - 1 : 0,
    );

    debugPrint(
      '[CommunityNotifier] removePost: $postId, 剩余 ${newItems.length} 条',
    );
  }
}
