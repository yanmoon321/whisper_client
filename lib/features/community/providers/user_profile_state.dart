import '../models/post.dart';

/// 个人主页标签页枚举
enum ProfileTab {
  /// 发布的帖子
  published,

  /// 收藏的帖子
  saved,

  /// 喜欢的帖子
  liked;

  String get displayName {
    switch (this) {
      case ProfileTab.published:
        return '发布的';
      case ProfileTab.saved:
        return '收藏';
      case ProfileTab.liked:
        return '喜欢';
    }
  }
}

/// 用户资料模型
class UserProfile {
  /// 用户账号（唯一标识，用于登录）
  final String username;

  /// 昵称（显示名，可修改）
  final String? nickname;

  /// 头像路径
  final String? avatar;

  /// 简介
  final String? bio;

  /// 标签
  final List<String> tags;

  /// 粉丝数
  final int followersCount;

  /// 关注数
  final int followingCount;

  /// 帖子数
  final int postsCount;

  /// 用户 PeerID（用于显示）
  final String? peerId;

  const UserProfile({
    required this.username,
    this.nickname,
    this.avatar,
    this.bio,
    this.tags = const [],
    this.followersCount = 0,
    this.followingCount = 0,
    this.postsCount = 0,
    this.peerId,
  });

  /// 显示名称（优先昵称，无则用账号）
  String get displayName => nickname?.isNotEmpty == true ? nickname! : username;

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      username: json['username']?.toString() ?? json['id']?.toString() ?? '',
      nickname: json['nickname']?.toString() ?? json['name']?.toString(),
      avatar: json['avatar']?.toString(),
      bio: json['bio']?.toString(),
      tags:
          (json['tags'] as List<dynamic>?)?.map((e) => e.toString()).toList() ??
          [],
      followersCount: json['followers_count'] is int
          ? json['followers_count']
          : int.tryParse(json['followers_count']?.toString() ?? '0') ?? 0,
      followingCount: json['following_count'] is int
          ? json['following_count']
          : int.tryParse(json['following_count']?.toString() ?? '0') ?? 0,
      postsCount: json['posts_count'] is int
          ? json['posts_count']
          : int.tryParse(json['posts_count']?.toString() ?? '0') ?? 0,
      peerId: json['peer_id']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'username': username,
      'nickname': nickname,
      'avatar': avatar,
      'bio': bio,
      'tags': tags,
      'followers_count': followersCount,
      'following_count': followingCount,
      'posts_count': postsCount,
      'peer_id': peerId,
    };
  }

  UserProfile copyWith({
    String? username,
    String? nickname,
    String? avatar,
    String? bio,
    List<String>? tags,
    int? followersCount,
    int? followingCount,
    int? postsCount,
    String? peerId,
  }) {
    return UserProfile(
      username: username ?? this.username,
      nickname: nickname ?? this.nickname,
      avatar: avatar ?? this.avatar,
      bio: bio ?? this.bio,
      tags: tags ?? this.tags,
      followersCount: followersCount ?? this.followersCount,
      followingCount: followingCount ?? this.followingCount,
      postsCount: postsCount ?? this.postsCount,
      peerId: peerId ?? this.peerId,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UserProfile && other.username == username;
  }

  @override
  int get hashCode => username.hashCode;

  @override
  String toString() {
    return 'UserProfile(username: $username, nickname: $nickname)';
  }
}

/// 用户个人主页状态
///
/// 包含用户资料、帖子列表、关注状态等
/// 使用 copyWith 模式保证不可变性
/// 满足需求 10.1, 11.1
class UserProfileState {
  /// 用户资料
  final UserProfile? profile;

  /// 帖子列表
  final List<Post> posts;

  /// 当前标签页
  final ProfileTab currentTab;

  /// 是否已关注
  final bool isFollowing;

  /// 是否正在加载资料
  final bool isLoading;

  /// 是否正在加载帖子
  final bool isLoadingPosts;

  /// 是否正在加载更多帖子
  final bool isLoadingMorePosts;

  /// 是否还有更多帖子
  final bool hasMorePosts;

  /// 错误信息
  final String? error;

  /// 当前帖子页码
  final int currentPage;

  /// 帖子总数
  final int totalPosts;

  const UserProfileState({
    this.profile,
    this.posts = const [],
    this.currentTab = ProfileTab.published,
    this.isFollowing = false,
    this.isLoading = false,
    this.isLoadingPosts = false,
    this.isLoadingMorePosts = false,
    this.hasMorePosts = true,
    this.error,
    this.currentPage = 1,
    this.totalPosts = 0,
  });

  /// 创建新实例，使用 copyWith 模式保证不可变性
  UserProfileState copyWith({
    UserProfile? profile,
    List<Post>? posts,
    ProfileTab? currentTab,
    bool? isFollowing,
    bool? isLoading,
    bool? isLoadingPosts,
    bool? isLoadingMorePosts,
    bool? hasMorePosts,
    String? error,
    bool clearError = false,
    int? currentPage,
    int? totalPosts,
  }) {
    return UserProfileState(
      profile: profile ?? this.profile,
      posts: posts ?? this.posts,
      currentTab: currentTab ?? this.currentTab,
      isFollowing: isFollowing ?? this.isFollowing,
      isLoading: isLoading ?? this.isLoading,
      isLoadingPosts: isLoadingPosts ?? this.isLoadingPosts,
      isLoadingMorePosts: isLoadingMorePosts ?? this.isLoadingMorePosts,
      hasMorePosts: hasMorePosts ?? this.hasMorePosts,
      error: clearError ? null : (error ?? this.error),
      currentPage: currentPage ?? this.currentPage,
      totalPosts: totalPosts ?? this.totalPosts,
    );
  }

  /// 是否有用户资料
  bool get hasProfile => profile != null;

  /// 是否有帖子
  bool get hasPosts => posts.isNotEmpty;

  /// 是否有错误
  bool get hasError => error != null && error!.isNotEmpty;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UserProfileState &&
        other.profile == profile &&
        other.currentTab == currentTab &&
        other.isFollowing == isFollowing &&
        other.isLoading == isLoading &&
        other.isLoadingPosts == isLoadingPosts &&
        other.isLoadingMorePosts == isLoadingMorePosts &&
        other.hasMorePosts == hasMorePosts &&
        other.error == error &&
        other.currentPage == currentPage &&
        other.totalPosts == totalPosts &&
        _listEquals(other.posts, posts);
  }

  @override
  int get hashCode {
    return Object.hash(
      profile,
      currentTab,
      isFollowing,
      isLoading,
      isLoadingPosts,
      isLoadingMorePosts,
      hasMorePosts,
      error,
      currentPage,
      totalPosts,
      Object.hashAll(posts),
    );
  }

  @override
  String toString() {
    return 'UserProfileState(profile: ${profile?.displayName}, posts: ${posts.length}, tab: $currentTab, isFollowing: $isFollowing)';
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
