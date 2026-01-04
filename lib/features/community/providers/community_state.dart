import '../models/post.dart';
import '../models/group_card.dart';

/// 社区主页状态
///
/// 包含帖子列表、加载状态、分页信息等
/// 使用 copyWith 模式保证不可变性
class CommunityState {
  /// 内容列表（Post 或 GroupCard）
  final List<dynamic> items;

  /// 是否正在加载
  final bool isLoading;

  /// 是否正在加载更多
  final bool isLoadingMore;

  /// 是否还有更多数据
  final bool hasMore;

  /// 错误信息
  final String? error;

  /// 排序方式
  final String sortBy;

  /// 区域筛选
  final String? region;

  /// 当前页码
  final int currentPage;

  /// 总数量
  final int total;

  /// 已点赞的帖子ID集合
  final Set<String> likedPostIds;

  const CommunityState({
    this.items = const [],
    this.isLoading = false,
    this.isLoadingMore = false,
    this.hasMore = true,
    this.error,
    this.sortBy = '综合',
    this.region,
    this.currentPage = 1,
    this.total = 0,
    this.likedPostIds = const {},
  });

  /// 创建新实例，使用 copyWith 模式保证不可变性
  CommunityState copyWith({
    List<dynamic>? items,
    bool? isLoading,
    bool? isLoadingMore,
    bool? hasMore,
    String? error,
    String? sortBy,
    String? region,
    int? currentPage,
    int? total,
    Set<String>? likedPostIds,
  }) {
    return CommunityState(
      items: items ?? this.items,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      hasMore: hasMore ?? this.hasMore,
      error: error,
      sortBy: sortBy ?? this.sortBy,
      region: region ?? this.region,
      currentPage: currentPage ?? this.currentPage,
      total: total ?? this.total,
      likedPostIds: likedPostIds ?? this.likedPostIds,
    );
  }

  /// 获取帖子列表（过滤掉 GroupCard）
  List<Post> get posts => items.whereType<Post>().toList();

  /// 获取群聊卡片列表（过滤掉 Post）
  List<GroupCard> get groupCards => items.whereType<GroupCard>().toList();

  /// 是否为空
  bool get isEmpty => items.isEmpty;

  /// 是否有错误
  bool get hasError => error != null && error!.isNotEmpty;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CommunityState &&
        other.isLoading == isLoading &&
        other.isLoadingMore == isLoadingMore &&
        other.hasMore == hasMore &&
        other.error == error &&
        other.sortBy == sortBy &&
        other.region == region &&
        other.currentPage == currentPage &&
        other.total == total &&
        _listEquals(other.items, items) &&
        _setEquals(other.likedPostIds, likedPostIds);
  }

  @override
  int get hashCode {
    return Object.hash(
      isLoading,
      isLoadingMore,
      hasMore,
      error,
      sortBy,
      region,
      currentPage,
      total,
      Object.hashAll(items),
      Object.hashAll(likedPostIds),
    );
  }

  @override
  String toString() {
    return 'CommunityState(items: ${items.length}, isLoading: $isLoading, hasMore: $hasMore, page: $currentPage)';
  }
}

/// 列表相等性比较
bool _listEquals<T>(List<T> a, List<T> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (int i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// 集合相等性比较
bool _setEquals<T>(Set<T> a, Set<T> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  return a.containsAll(b);
}
