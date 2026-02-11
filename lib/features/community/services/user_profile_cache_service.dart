import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 用户资料缓存数据模型
class CachedUserProfile {
  /// 用户账号（唯一标识，用于登录）
  final String username;

  /// 昵称（显示名，可修改）
  final String? nickname;

  /// 头像路径
  final String? avatar;

  /// 简介
  final String? bio;

  /// PeerID
  final String? peerId;

  /// 缓存时间戳
  final int cachedAtMillis;

  const CachedUserProfile({
    required this.username,
    this.nickname,
    this.avatar,
    this.bio,
    this.peerId,
    required this.cachedAtMillis,
  });

  factory CachedUserProfile.fromJson(Map<String, dynamic> json) {
    return CachedUserProfile(
      username: json['username'] as String,
      nickname: json['nickname'] as String?,
      avatar: json['avatar'] as String?,
      bio: json['bio'] as String?,
      peerId: json['peerId'] as String?,
      cachedAtMillis: json['cachedAtMillis'] as int,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'username': username,
      'nickname': nickname,
      'avatar': avatar,
      'bio': bio,
      'peerId': peerId,
      'cachedAtMillis': cachedAtMillis,
    };
  }

  /// 缓存是否过期（默认 7 天）
  bool isExpired({Duration maxAge = const Duration(days: 7)}) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return now - cachedAtMillis > maxAge.inMilliseconds;
  }
}

/// 用户资料缓存服务
///
/// 使用 SharedPreferences 持久化用户资料，减少网络请求
///
/// 缓存更新时机：
/// 1. 首次进入个人主页（无缓存时从网络拉取并缓存）
/// 2. 编辑资料成功后（立即更新缓存）
/// 3. 下拉刷新（从网络拉取并更新缓存）
/// 4. 登出时（清除当前用户的缓存）
class UserProfileCacheService {
  static const String _keyPrefix = 'user_profile_cache_';

  /// 获取缓存的用户资料
  ///
  /// [username] 用户账号
  /// 返回缓存的资料，如果不存在或已过期则返回 null
  static Future<CachedUserProfile?> get(String username) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = '$_keyPrefix$username';
      final jsonStr = prefs.getString(key);

      if (jsonStr == null) {
        if (kDebugMode) {
          debugPrint('[UserProfileCache] 缓存不存在: $username');
        }
        return null;
      }

      final profile = CachedUserProfile.fromJson(
        jsonDecode(jsonStr) as Map<String, dynamic>,
      );

      // 检查是否过期
      if (profile.isExpired()) {
        if (kDebugMode) {
          debugPrint('[UserProfileCache] 缓存已过期: $username');
        }
        return null;
      }

      // 缓存缺少必要字段（peerId），视为无效
      if (profile.peerId == null || profile.peerId!.isEmpty) {
        if (kDebugMode) {
          debugPrint('[UserProfileCache] 缓存缺少 peerId，视为无效: $username');
        }
        return null;
      }

      if (kDebugMode) {
        debugPrint('[UserProfileCache] 命中缓存: $username');
      }
      return profile;
    } catch (e) {
      debugPrint('[UserProfileCache] 读取缓存失败: $e');
      return null;
    }
  }

  /// 保存用户资料到缓存
  ///
  /// [username] 用户账号（唯一标识）
  /// [nickname] 昵称（显示名）
  /// [avatar] 头像路径
  /// [bio] 简介
  /// [peerId] PeerID
  static Future<void> save({
    required String username,
    String? nickname,
    String? avatar,
    String? bio,
    String? peerId,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = '$_keyPrefix$username';

      final profile = CachedUserProfile(
        username: username,
        nickname: nickname,
        avatar: avatar,
        bio: bio,
        peerId: peerId,
        cachedAtMillis: DateTime.now().millisecondsSinceEpoch,
      );

      await prefs.setString(key, jsonEncode(profile.toJson()));

      if (kDebugMode) {
        debugPrint('[UserProfileCache] 已缓存: $username (昵称: $nickname)');
      }
    } catch (e) {
      debugPrint('[UserProfileCache] 保存缓存失败: $e');
    }
  }

  /// 删除指定用户的缓存
  ///
  /// [username] 用户账号
  static Future<void> remove(String username) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = '$_keyPrefix$username';
      await prefs.remove(key);

      if (kDebugMode) {
        debugPrint('[UserProfileCache] 已删除缓存: $username');
      }
    } catch (e) {
      debugPrint('[UserProfileCache] 删除缓存失败: $e');
    }
  }

  /// 清除所有用户资料缓存
  ///
  /// 通常在登出时调用
  static Future<void> clearAll() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final keys = prefs.getKeys().where((k) => k.startsWith(_keyPrefix));

      for (final key in keys) {
        await prefs.remove(key);
      }

      if (kDebugMode) {
        debugPrint('[UserProfileCache] 已清除所有缓存，共 ${keys.length} 条');
      }
    } catch (e) {
      debugPrint('[UserProfileCache] 清除缓存失败: $e');
    }
  }
}
