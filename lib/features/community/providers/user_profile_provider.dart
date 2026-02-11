import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/auth_provider.dart';
import '../../../core/services/nas/nas_bridge.dart';
import '../data/repositories/community_repository.dart';
import '../services/user_profile_cache_service.dart';
import 'community_provider.dart';
import 'user_profile_state.dart';

/// 每页帖子数量
const int _pageSize = 10;

/// 用户个人主页 Provider
///
/// 管理用户个人主页的状态和操作
/// 满足需求 10.1, 11.1
final userProfileProvider =
    NotifierProvider<UserProfileNotifier, UserProfileState>(() {
      return UserProfileNotifier();
    });

/// 用户个人主页状态管理器
class UserProfileNotifier extends Notifier<UserProfileState> {
  late CommunityRepository _repository;
  String? _currentUserId;

  @override
  UserProfileState build() {
    _repository = ref.watch(communityRepositoryProvider);
    return const UserProfileState();
  }

  /// 设置当前用户ID并加载数据
  ///
  /// 加载策略：
  /// 1. 如果是同一用户且内存中已有数据，跳过加载
  /// 2. 如果本地有缓存，先显示缓存数据（避免骨架屏），再后台静默刷新
  /// 3. 如果无缓存，从网络加载并缓存
  ///
  /// [forceReload] 强制从网络刷新（下拉刷新时使用）
  Future<void> setUserId(String userId, {bool forceReload = false}) async {
    if (kDebugMode) {
      debugPrint(
        '[UserProfileNotifier] setUserId: old=$_currentUserId, new=$userId, '
        'hasProfile=${state.hasProfile}, forceReload=$forceReload',
      );
    }

    // 如果是同一个用户且已有数据，跳过加载
    if (!forceReload && _currentUserId == userId && state.hasProfile) {
      if (kDebugMode) {
        debugPrint('[UserProfileNotifier] setUserId: 同一用户且已有数据，跳过加载');
      }
      return;
    }

    // 用户ID变化时重置状态
    if (_currentUserId != userId) {
      _currentUserId = userId;
      state = const UserProfileState();
    }

    // 尝试从缓存加载（避免骨架屏）
    final cached = await UserProfileCacheService.get(userId);
    if (cached != null && !forceReload) {
      if (kDebugMode) {
        debugPrint('[UserProfileNotifier] 使用缓存数据: ${cached.nickname}');
      }
      // 先用缓存数据填充 UI
      state = state.copyWith(
        profile: UserProfile(
          username: cached.username,
          nickname: cached.nickname,
          avatar: cached.avatar,
          bio: cached.bio,
          peerId: cached.peerId,
          postsCount: 0, // 帖子数量需要从网络获取
        ),
      );
      // 后台静默刷新（不显示 loading）
      _loadProfileSilently();
    } else {
      // 无缓存，正常加载（显示骨架屏）
      await loadProfile();
    }
  }

  /// 获取当前用户ID
  String? get currentUserId => _currentUserId;

  void applyLocalProfileUpdate({
    String? nickname,
    String? avatarPath,
    String? intro,
  }) {
    final existing = state.profile;
    if (existing == null) return;

    final updatedProfile = existing.copyWith(
      nickname: (nickname == null || nickname.isEmpty)
          ? existing.nickname
          : nickname,
      avatar: avatarPath ?? existing.avatar,
      bio: intro ?? existing.bio,
    );

    state = state.copyWith(profile: updatedProfile);

    // 同步更新缓存
    if (_currentUserId != null) {
      UserProfileCacheService.save(
        username: _currentUserId!,
        nickname: updatedProfile.nickname,
        avatar: updatedProfile.avatar,
        bio: updatedProfile.bio,
        peerId: updatedProfile.peerId,
      );
    }
  }

  /// 后台静默刷新（不显示 loading 状态）
  ///
  /// 用于有缓存时的后台更新
  Future<void> _loadProfileSilently() async {
    if (_currentUserId == null) return;

    if (kDebugMode) {
      debugPrint('[UserProfileNotifier] 静默刷新: $_currentUserId');
    }

    try {
      final authState = ref.read(authProvider);
      var userPeerId = authState.userPeerId ?? NasBridge.appPeerId;

      // 获取用户资料
      final profileResponse = await _repository.getUserProfile(
        username: _currentUserId!,
      );

      if (profileResponse.success) {
        final profile = UserProfile(
          username: _currentUserId!,
          nickname: profileResponse.nickname,
          avatar: profileResponse.avatarPath,
          bio: profileResponse.intro,
          postsCount: state.profile?.postsCount ?? 0,
          peerId: profileResponse.userPeerId ?? userPeerId,
        );
        state = state.copyWith(profile: profile);
        userPeerId = profileResponse.userPeerId ?? userPeerId;

        // 更新缓存
        await UserProfileCacheService.save(
          username: _currentUserId!,
          nickname: profile.nickname,
          avatar: profile.avatar,
          bio: profile.bio,
          peerId: profile.peerId,
        );
      }

      // 加载帖子（静默模式下也需要加载帖子列表）
      await _loadPostsInternal(
        state.currentTab,
        updateProfile: true,
        userPeerId: userPeerId,
      );
    } catch (e) {
      debugPrint('[UserProfileNotifier] 静默刷新失败: $e');
      // 静默刷新失败不显示错误，继续使用缓存数据
    }
  }

  /// 加载用户资料
  /// 满足需求 10.1
  Future<void> loadProfile() async {
    if (_currentUserId == null || state.isLoading) {
      if (kDebugMode) {
        debugPrint(
          '[UserProfileNotifier] loadProfile skipped: '
          'userId=$_currentUserId, isLoading=${state.isLoading}',
        );
      }
      return;
    }

    if (kDebugMode) {
      debugPrint(
        '[UserProfileNotifier] loadProfile start: userId=$_currentUserId',
      );
    }
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final authState = ref.read(authProvider);
      var userPeerId = authState.userPeerId ?? NasBridge.appPeerId;

      try {
        final profileResponse = await _repository.getUserProfile(
          username: _currentUserId!,
        );
        if (profileResponse.success) {
          final profile = UserProfile(
            username: _currentUserId!,
            nickname: profileResponse.nickname,
            avatar: profileResponse.avatarPath,
            bio: profileResponse.intro,
            postsCount: state.profile?.postsCount ?? 0,
            peerId: profileResponse.userPeerId ?? userPeerId,
          );
          state = state.copyWith(profile: profile);
          userPeerId = profileResponse.userPeerId ?? userPeerId;

          // 更新缓存
          await UserProfileCacheService.save(
            username: _currentUserId!,
            nickname: profile.nickname,
            avatar: profile.avatar,
            bio: profile.bio,
            peerId: profile.peerId,
          );
        } else {
          debugPrint(
            '[UserProfileNotifier] getUserProfile failed: '
            '${profileResponse.message}',
          );
        }
      } catch (e) {
        debugPrint('[UserProfileNotifier] getUserProfile error: $e');
      }

      await _loadPostsInternal(
        state.currentTab,
        updateProfile: true,
        userPeerId: userPeerId,
      );

      state = state.copyWith(isLoading: false);
    } catch (e) {
      debugPrint('[UserProfileNotifier] loadProfile error: $e');
      state = state.copyWith(isLoading: false, error: '加载用户资料失败: $e');
    }
  }

  /// 加载帖子列表
  ///
  /// [tab] 标签页类型
  /// 满足需求 11.1
  ///
  /// 注意：由于帖子是从用户自己的 NAS 获取的，所以都是用户自己的帖子
  /// 只有"发布的" Tab 展示帖子，"收藏/喜欢" Tab 暂时显示空状态（待后续实现）
  Future<void> loadPosts(ProfileTab tab) async {
    await _loadPostsInternal(tab, updateProfile: false, userPeerId: null);
  }

  /// 内部加载帖子方法
  ///
  /// [updateProfile] 是否同时更新用户资料（帖子总数）
  /// [userPeerId] 用户 PeerID（仅在 updateProfile 为 true 时使用）
  Future<void> _loadPostsInternal(
    ProfileTab tab, {
    required bool updateProfile,
    String? userPeerId,
  }) async {
    if (_currentUserId == null || state.isLoadingPosts) return;

    // 如果切换了标签页，重置帖子列表
    final isTabChanged = tab != state.currentTab;

    state = state.copyWith(
      isLoadingPosts: true,
      clearError: true,
      currentTab: tab,
      posts: isTabChanged ? [] : state.posts,
      currentPage: isTabChanged ? 1 : state.currentPage,
      hasMorePosts: isTabChanged ? true : state.hasMorePosts,
    );

    try {
      // 只有"发布的" Tab 获取帖子，收藏和喜欢暂时显示空
      if (tab != ProfileTab.published) {
        state = state.copyWith(
          posts: [],
          isLoadingPosts: false,
          hasMorePosts: false,
          currentPage: 1,
          totalPosts: 0,
        );

        if (updateProfile) {
          final existing = state.profile;
          state = state.copyWith(
            profile: UserProfile(
              username: existing?.username ?? _currentUserId!,
              nickname: existing?.nickname,
              avatar: existing?.avatar,
              bio: existing?.bio,
              tags: existing?.tags ?? const [],
              followersCount: existing?.followersCount ?? 0,
              followingCount: existing?.followingCount ?? 0,
              postsCount: 0,
              peerId: userPeerId ?? existing?.peerId,
            ),
          );
        }
        return;
      }

      // 从 NAS 获取帖子，只获取当前用户的帖子
      final response = await _repository.getPosts(
        count: _pageSize,
        from: 1,
        postUsername: _currentUserId,
      );

      if (response.success) {
        final normalizedPosts = response.posts
            .map((post) => post.copyWith(authorUsername: _currentUserId))
            .toList();

        state = state.copyWith(
          posts: normalizedPosts,
          isLoadingPosts: false,
          hasMorePosts: response.posts.length >= _pageSize,
          currentPage: 1,
          totalPosts: response.total,
        );

        if (updateProfile) {
          final existing = state.profile;
          state = state.copyWith(
            profile: UserProfile(
              username: existing?.username ?? _currentUserId!,
              nickname: existing?.nickname,
              avatar: existing?.avatar,
              bio: existing?.bio,
              tags: existing?.tags ?? const [],
              followersCount: existing?.followersCount ?? 0,
              followingCount: existing?.followingCount ?? 0,
              postsCount: response.total,
              peerId: userPeerId ?? existing?.peerId,
            ),
          );
        }
      } else {
        state = state.copyWith(isLoadingPosts: false, error: response.message);
      }
    } catch (e) {
      debugPrint('[UserProfileNotifier] loadPosts error: $e');
      state = state.copyWith(isLoadingPosts: false, error: '加载帖子失败: $e');
    }
  }

  /// 加载更多帖子
  Future<void> loadMorePosts() async {
    // 只有"发布的" Tab 支持加载更多
    if (_currentUserId == null ||
        state.isLoadingPosts ||
        state.isLoadingMorePosts ||
        !state.hasMorePosts ||
        state.currentTab != ProfileTab.published) {
      return;
    }

    state = state.copyWith(isLoadingMorePosts: true, clearError: true);

    try {
      final nextPage = state.currentPage + 1;
      // 只获取当前用户的帖子
      final response = await _repository.getPosts(
        count: _pageSize,
        from: nextPage,
        postUsername: _currentUserId,
      );

      if (response.success) {
        final normalizedNewPosts = response.posts
            .map((post) => post.copyWith(authorUsername: _currentUserId))
            .toList();
        final newPosts = [...state.posts, ...normalizedNewPosts];
        state = state.copyWith(
          posts: newPosts,
          isLoadingMorePosts: false,
          hasMorePosts: response.posts.length >= _pageSize,
          currentPage: nextPage,
        );
      } else {
        state = state.copyWith(
          isLoadingMorePosts: false,
          error: response.message,
        );
      }
    } catch (e) {
      debugPrint('[UserProfileNotifier] loadMorePosts error: $e');
      state = state.copyWith(isLoadingMorePosts: false, error: '加载更多帖子失败: $e');
    }
  }

  /// 切换关注状态
  /// 满足需求 10.1
  void toggleFollow() {
    final newIsFollowing = !state.isFollowing;

    // 更新关注者数量
    final profile = state.profile;
    if (profile != null) {
      final newFollowersCount = newIsFollowing
          ? profile.followersCount + 1
          : (profile.followersCount > 0 ? profile.followersCount - 1 : 0);

      state = state.copyWith(
        isFollowing: newIsFollowing,
        profile: profile.copyWith(followersCount: newFollowersCount),
      );
    } else {
      state = state.copyWith(isFollowing: newIsFollowing);
    }

    // TODO: 调用API同步关注状态
  }

  /// 切换标签页
  void switchTab(ProfileTab tab) {
    if (state.currentTab == tab) return;

    if (tab == ProfileTab.published) {
      if (state.posts.isNotEmpty) {
        state = state.copyWith(currentTab: tab, clearError: true);
        return;
      }
      loadPosts(tab);
      return;
    }

    state = state.copyWith(currentTab: tab, clearError: true);
  }

  /// 刷新帖子列表（下拉刷新）
  ///
  /// 只刷新帖子，不重新加载头部资料
  Future<void> refresh() async {
    state = state.copyWith(currentPage: 1, hasMorePosts: true);
    await _loadPostsInternal(
      state.currentTab,
      updateProfile: false,
      userPeerId: null,
    );
  }

  /// 清除错误
  void clearError() {
    state = state.copyWith(clearError: true);
  }

  /// 重置状态
  void reset() {
    _currentUserId = null;
    state = const UserProfileState();
  }

  /// 从列表中移除帖子（删除成功后调用）
  ///
  /// [postId] 要移除的帖子 ID
  void removePost(String postId) {
    final newPosts = state.posts.where((post) => post.id != postId).toList();

    // 更新帖子列表和总数
    state = state.copyWith(
      posts: newPosts,
      totalPosts: state.totalPosts > 0 ? state.totalPosts - 1 : 0,
    );

    // 同时更新 profile 中的帖子数量
    final profile = state.profile;
    if (profile != null) {
      state = state.copyWith(
        profile: profile.copyWith(
          postsCount: profile.postsCount > 0 ? profile.postsCount - 1 : 0,
        ),
      );
    }

    debugPrint(
      '[UserProfileNotifier] removePost: $postId, 剩余 ${newPosts.length} 条',
    );
  }
}
