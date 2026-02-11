import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/connection_provider.dart';
import '../data/repositories/community_repository.dart';
import '../models/public_post.dart';

/// 每页加载数量
const int _searchPageSize = 10;

/// 社区搜索状态
class CommunitySearchState {
  /// 搜索关键词
  final String keywords;

  /// 搜索结果列表
  final List<PublicPost> results;

  /// 是否正在搜索
  final bool isSearching;

  /// 是否正在加载更多
  final bool isLoadingMore;

  /// 是否还有更多数据
  final bool hasMore;

  /// 当前页码
  final int currentPage;

  /// 错误信息
  final String? error;

  const CommunitySearchState({
    this.keywords = '',
    this.results = const [],
    this.isSearching = false,
    this.isLoadingMore = false,
    this.hasMore = true,
    this.currentPage = 1,
    this.error,
  });

  CommunitySearchState copyWith({
    String? keywords,
    List<PublicPost>? results,
    bool? isSearching,
    bool? isLoadingMore,
    bool? hasMore,
    int? currentPage,
    String? error,
  }) {
    return CommunitySearchState(
      keywords: keywords ?? this.keywords,
      results: results ?? this.results,
      isSearching: isSearching ?? this.isSearching,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      hasMore: hasMore ?? this.hasMore,
      currentPage: currentPage ?? this.currentPage,
      error: error,
    );
  }

  /// 是否有搜索结果
  bool get hasResults => results.isNotEmpty;

  /// 是否为空搜索
  bool get isEmptySearch => keywords.isEmpty;
}

/// 社区搜索 Provider
final communitySearchProvider =
    NotifierProvider<CommunitySearchNotifier, CommunitySearchState>(
      () => CommunitySearchNotifier(),
    );

/// 社区搜索状态管理器
class CommunitySearchNotifier extends Notifier<CommunitySearchState> {
  late CommunityRepository _repository;

  @override
  CommunitySearchState build() {
    final api = ref.watch(connectionProvider.notifier).api;
    _repository = CommunityRepository(api);
    return const CommunitySearchState();
  }

  /// 执行搜索
  Future<void> search(String keywords) async {
    final trimmed = keywords.trim();
    if (trimmed.isEmpty) return;
    if (state.isSearching) return;

    state = state.copyWith(
      keywords: trimmed,
      isSearching: true,
      error: null,
      results: [],
      currentPage: 1,
      hasMore: true,
    );

    try {
      final response = await _repository.searchPosts(
        keywords: trimmed,
        page: 1,
      );

      if (response.success) {
        debugPrint(
          '[CommunitySearchNotifier] 搜索 "${trimmed}" 返回 ${response.posts.length} 条结果',
        );
        state = state.copyWith(
          results: response.posts,
          isSearching: false,
          hasMore: response.posts.length >= _searchPageSize,
          currentPage: 1,
        );
      } else {
        state = state.copyWith(isSearching: false, error: response.message);
      }
    } catch (e) {
      debugPrint('[CommunitySearchNotifier] search error: $e');
      state = state.copyWith(isSearching: false, error: '搜索失败: $e');
    }
  }

  /// 加载更多搜索结果
  Future<void> loadMore() async {
    if (state.isSearching || state.isLoadingMore || !state.hasMore) return;
    if (state.keywords.isEmpty) return;

    state = state.copyWith(isLoadingMore: true, error: null);

    try {
      final nextPage = state.currentPage + 1;
      final response = await _repository.searchPosts(
        keywords: state.keywords,
        page: nextPage,
      );

      if (response.success) {
        debugPrint(
          '[CommunitySearchNotifier] 加载更多: page=$nextPage, 新增 ${response.posts.length} 条',
        );
        state = state.copyWith(
          results: [...state.results, ...response.posts],
          isLoadingMore: false,
          hasMore: response.posts.length >= _searchPageSize,
          currentPage: nextPage,
        );
      } else {
        state = state.copyWith(isLoadingMore: false, error: response.message);
      }
    } catch (e) {
      debugPrint('[CommunitySearchNotifier] loadMore error: $e');
      state = state.copyWith(isLoadingMore: false, error: '加载更多失败: $e');
    }
  }

  /// 清除搜索
  void clear() {
    state = const CommunitySearchState();
  }
}
