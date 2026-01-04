import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/connection_provider.dart';
import '../data/friends_repository.dart';
import '../models/friend_model.dart';

/// 好友仓库 Provider
final friendsRepositoryProvider = Provider<FriendsRepository>((ref) {
  final api = ref.watch(connectionProvider.notifier).api;
  return RealFriendsRepository(api: api);
});

/// 好友列表状态
class FriendsState {
  final List<FriendModel> friends;
  final bool isLoading;
  final String? error;

  const FriendsState({
    this.friends = const [],
    this.isLoading = false,
    this.error,
  });

  FriendsState copyWith({
    List<FriendModel>? friends,
    bool? isLoading,
    String? error,
  }) {
    return FriendsState(
      friends: friends ?? this.friends,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

/// 好友列表 Notifier（Riverpod 3 手写方式）
class FriendsNotifier extends Notifier<FriendsState> {
  int? _userId;

  FriendsRepository get _repository => ref.read(friendsRepositoryProvider);

  @override
  FriendsState build() {
    return const FriendsState();
  }

  /// 设置用户 ID 并加载好友列表
  Future<void> init(int userId) async {
    _userId = userId;
    await loadFriends();
  }

  /// 加载好友列表
  Future<void> loadFriends() async {
    if (_userId == null) {
      debugPrint('[FriendsNotifier] loadFriends: userId is null');
      return;
    }

    state = state.copyWith(isLoading: true, error: null);
    try {
      final friends = await _repository.getFriendsList(_userId!);
      state = state.copyWith(friends: friends, isLoading: false);
      debugPrint('[FriendsNotifier] loadFriends: count=${friends.length}');
    } catch (e) {
      debugPrint('[FriendsNotifier] loadFriends error: $e');
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  /// 添加好友
  Future<bool> addFriend(String peerId, String nickname) async {
    if (_userId == null) return false;

    try {
      await _repository.addFriend(
        userId: _userId!,
        peerId: peerId,
        nickname: nickname,
      );
      await loadFriends();
      debugPrint('[FriendsNotifier] addFriend success: $nickname');
      return true;
    } catch (e) {
      debugPrint('[FriendsNotifier] addFriend error: $e');
      state = state.copyWith(error: e.toString());
      return false;
    }
  }

  /// 删除好友
  Future<bool> removeFriend(String peerId) async {
    if (_userId == null) return false;

    try {
      await _repository.removeFriend(userId: _userId!, peerId: peerId);
      final updatedFriends = state.friends
          .where((f) => f.peerId != peerId)
          .toList();
      state = state.copyWith(friends: updatedFriends);
      debugPrint('[FriendsNotifier] removeFriend success: $peerId');
      return true;
    } catch (e) {
      debugPrint('[FriendsNotifier] removeFriend error: $e');
      state = state.copyWith(error: e.toString());
      return false;
    }
  }

  /// 根据 peerId 查找好友
  FriendModel? findByPeerId(String peerId) {
    try {
      return state.friends.firstWhere((f) => f.peerId == peerId);
    } catch (_) {
      return null;
    }
  }

  /// 清除错误
  void clearError() {
    state = state.copyWith(error: null);
  }

  /// 重置状态
  void reset() {
    _userId = null;
    state = const FriendsState();
  }
}

/// 好友列表 Provider（Riverpod 3）
final friendsProvider = NotifierProvider<FriendsNotifier, FriendsState>(() {
  return FriendsNotifier();
});
