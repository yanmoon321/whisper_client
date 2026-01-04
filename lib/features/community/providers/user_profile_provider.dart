import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/auth_provider.dart';
import '../../../core/services/nas/nas_bridge.dart';
import '../data/repositories/community_repository.dart';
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
  Future<void> setUserId(String userId) async {
    if (_currentUserId == userId && state.hasProfile) {
      return; // 已经加载过该用户
    }
    _currentUserId = userId;
    // 重置状态
    state = const UserProfileState();
    await loadProfile();
  }

  /// 获取当前用户ID
  String? get currentUserId => _currentUserId;

  /// 加载用户资料
  /// 满足需求 10.1
  Future<void> loadProfile() async {
    if (_currentUserId == null || state.isLoading) return;

    state = state.copyWith(isLoading: true, clearError: true);

    try {
      // 获取用户 PeerID：优先从 AuthProvider 获取，否则从 NasBridge 获取本机 PeerID
      final authState = ref.read(authProvider);
      final userPeerId = authState.userPeerId ?? NasBridge.appPeerId;

      debugPrint(
        '[UserProfileNotifier] userPeerId from auth: ${authState.userPeerId}',
      );
      debugPrint(
        '[UserProfileNotifier] appPeerId from NasBridge: ${NasBridge.appPeerId}',
      );
      debugPrint('[UserProfileNotifier] final userPeerId: $userPeerId');

      // 直接加载帖子列表，从返回结果中获取帖子总数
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

        // 如果需要更新用户资料，创建一个空的 profile
        if (updateProfile) {
          state = state.copyWith(
            profile: UserProfile(
              id: _currentUserId!,
              username: _currentUserId!,
              postsCount: 0,
              peerId: userPeerId,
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
        state = state.copyWith(
          posts: response.posts,
          isLoadingPosts: false,
          hasMorePosts: response.posts.length >= _pageSize,
          currentPage: 1,
          totalPosts: response.total,
        );

        // 如果需要更新用户资料，从帖子响应中获取总数
        if (updateProfile) {
          state = state.copyWith(
            profile: UserProfile(
              id: _currentUserId!,
              username: _currentUserId!,
              postsCount: response.total,
              peerId: userPeerId,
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
        final newPosts = [...state.posts, ...response.posts];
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
    if (state.currentTab != tab) {
      loadPosts(tab);
    }
  }

  /// 刷新数据
  Future<void> refresh() async {
    state = state.copyWith(currentPage: 1, hasMorePosts: true);
    await loadProfile();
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
}
