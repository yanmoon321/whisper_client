/// 文件数据工具类
///
/// 封装文件管理相关的通用操作，避免代码重复
library;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/auth_provider.dart';
import '../providers/connection_provider.dart';
import '../services/nas/nas_bridge.dart';

/// 文件数据工具类
///
/// 提供文件管理相关的通用方法：
/// - 刷新目录树数据
/// - 获取当前用户名
class FileDataUtils {
  FileDataUtils._();

  /// 刷新目录树数据
  ///
  /// 从服务器拉取最新的目录树数据并缓存到 NasBridge
  /// [ref] Riverpod WidgetRef 或 Ref
  /// [username] 用户名，如果未传入则从 AuthProvider 获取
  ///
  /// 返回是否刷新成功
  static Future<bool> refreshDirTree(WidgetRef ref, {String? username}) async {
    try {
      final user = username ?? ref.read(authProvider).username;
      if (user == null || user.isEmpty) {
        debugPrint('[FileDataUtils] 无法获取用户名，跳过刷新');
        return false;
      }

      final api = ref.read(connectionProvider.notifier).api;
      final resDirs = await api.getDirs(username: user);
      final parsed = api.jsonOrNull<List>(resDirs);
      final arr = (parsed ?? const <dynamic>[]).cast<Map<String, dynamic>>();
      await NasBridge.setDirTree(arr);
      debugPrint('[FileDataUtils] 目录树刷新成功，目录数量: ${arr.length}');
      return true;
    } catch (e) {
      debugPrint('[FileDataUtils] 目录树刷新失败: $e');
      return false;
    }
  }

  /// 刷新目录树数据（使用 Ref，适用于 Provider 内部）
  ///
  /// [ref] Riverpod Ref
  /// [username] 用户名，如果未传入则从 AuthProvider 获取
  ///
  /// 返回是否刷新成功
  static Future<bool> refreshDirTreeWithRef(Ref ref, {String? username}) async {
    try {
      final user = username ?? ref.read(authProvider).username;
      if (user == null || user.isEmpty) {
        debugPrint('[FileDataUtils] 无法获取用户名，跳过刷新');
        return false;
      }

      final api = ref.read(connectionProvider.notifier).api;
      final resDirs = await api.getDirs(username: user);
      final parsed = api.jsonOrNull<List>(resDirs);
      final arr = (parsed ?? const <dynamic>[]).cast<Map<String, dynamic>>();
      await NasBridge.setDirTree(arr);
      return true;
    } catch (e) {
      debugPrint('[FileDataUtils] 目录树刷新失败: $e');
      return false;
    }
  }

  /// 获取当前用户名
  ///
  /// 从 AuthProvider 获取当前登录用户名
  /// [ref] Riverpod WidgetRef
  /// 返回用户名，如果未登录则返回 null
  static String? getCurrentUsername(WidgetRef ref) {
    return ref.read(authProvider).username;
  }

  /// 获取当前用户名（使用 Ref，适用于 Provider 内部）
  ///
  /// [ref] Riverpod Ref
  /// 返回用户名，如果未登录则返回 null
  static String? getCurrentUsernameWithRef(Ref ref) {
    return ref.read(authProvider).username;
  }
}
