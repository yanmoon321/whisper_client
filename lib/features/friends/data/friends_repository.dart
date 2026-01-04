import '../../../core/services/nas/nas_api.dart';
import '../models/friend_model.dart';

/// 好友仓库异常
class FriendsException implements Exception {
  final String message;
  final String? code;
  final dynamic originalError;

  const FriendsException(this.message, {this.code, this.originalError});

  @override
  String toString() => message;
}

/// 好友仓库接口
abstract class FriendsRepository {
  /// 获取好友列表
  Future<List<FriendModel>> getFriendsList(int userId);

  /// 添加好友
  Future<void> addFriend({
    required int userId,
    required String peerId,
    required String nickname,
  });

  /// 删除好友
  Future<void> removeFriend({required int userId, required String peerId});
}

/// 真实好友仓库实现
class RealFriendsRepository implements FriendsRepository {
  final Api _api;
  final String? _host;

  RealFriendsRepository({required Api api, String? host})
    : _api = api,
      _host = host;

  @override
  Future<List<FriendModel>> getFriendsList(int userId) async {
    try {
      final response = await _api.getFriendsList(userId: userId, host: _host);
      final data = response.data;

      if (data is Map<String, dynamic>) {
        final success = data['success'] as bool? ?? false;
        if (success) {
          final friendsList = data['friends'] as List<dynamic>? ?? [];
          return friendsList
              .map((item) => FriendModel.fromJson(item as Map<String, dynamic>))
              .toList();
        }
        throw FriendsException(data['message'] as String? ?? '获取好友列表失败');
      }

      throw const FriendsException('API 响应格式错误');
    } catch (e) {
      if (e is FriendsException) rethrow;
      throw FriendsException('获取好友列表失败: $e', originalError: e);
    }
  }

  @override
  Future<void> addFriend({
    required int userId,
    required String peerId,
    required String nickname,
  }) async {
    try {
      final response = await _api.addFriend(
        userId: userId,
        peerId: peerId,
        nickname: nickname,
        host: _host,
      );
      final data = response.data;

      if (data is Map<String, dynamic>) {
        final success = data['success'] as bool? ?? false;
        if (!success) {
          throw FriendsException(data['message'] as String? ?? '添加好友失败');
        }
        return;
      }

      throw const FriendsException('API 响应格式错误');
    } catch (e) {
      if (e is FriendsException) rethrow;
      throw FriendsException('添加好友失败: $e', originalError: e);
    }
  }

  @override
  Future<void> removeFriend({
    required int userId,
    required String peerId,
  }) async {
    try {
      final response = await _api.removeFriend(
        userId: userId,
        peerId: peerId,
        host: _host,
      );
      final data = response.data;

      if (data is Map<String, dynamic>) {
        final success = data['success'] as bool? ?? false;
        if (!success) {
          throw FriendsException(data['message'] as String? ?? '删除好友失败');
        }
        return;
      }

      throw const FriendsException('API 响应格式错误');
    } catch (e) {
      if (e is FriendsException) rethrow;
      throw FriendsException('删除好友失败: $e', originalError: e);
    }
  }
}
