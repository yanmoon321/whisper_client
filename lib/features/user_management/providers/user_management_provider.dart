/// 用户管理状态管理 Provider
///
/// 管理用户管理页面的状态和业务逻辑
/// 满足需求 1.1, 2.1
library;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/auth_provider.dart';

import '../data/user_management_repository.dart';
import '../data/user_management_repository_provider.dart';
import '../models/models.dart';
import 'user_management_state.dart';

/// 用户管理状态 Provider
///
/// 管理用户管理页面的所有状态和业务逻辑
final userManagementProvider =
    NotifierProvider<UserManagementNotifier, UserManagementState>(() {
      return UserManagementNotifier();
    });

/// 用户管理状态通知器
///
/// 实现用户管理的所有业务逻辑：
/// - loadUsers: 加载用户列表
/// - loadGroups: 加载用户组列表
/// - createUser: 创建新用户
/// - updateUser: 更新用户信息
/// - deleteUser: 删除用户
/// - selectUser: 选择用户
/// - setTabIndex: 切换 Tab
///
/// 满足需求 1.1, 2.1
class UserManagementNotifier extends Notifier<UserManagementState> {
  /// 获取仓库实例
  UserManagementRepository get _repository =>
      ref.read(userManagementRepositoryProvider);

  /// 获取认证状态
  AuthState get _authState => ref.read(authProvider);

  @override
  UserManagementState build() {
    return UserManagementState.initial();
  }

  // ==================== 数据加载方法 ====================

  /// 加载用户列表
  ///
  /// 从仓库获取所有用户数据并更新状态
  /// 满足需求 1.1
  Future<void> loadUsers() async {
    debugPrint('[UserManagementProvider] 开始加载用户列表');

    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final users = await _repository.getUsers();
      state = state.copyWith(users: users, isLoading: false);
      debugPrint('[UserManagementProvider] 用户列表加载成功，共 ${users.length} 个用户');
    } catch (e) {
      debugPrint('[UserManagementProvider] 加载用户列表失败: $e');
      state = state.copyWith(isLoading: false, error: _getErrorMessage(e));
    }
  }

  /// 加载用户组列表
  ///
  /// 从仓库获取所有用户组数据并更新状态
  /// 仅超级管理员可访问
  /// 满足需求 5.1
  Future<void> loadGroups() async {
    debugPrint('[UserManagementProvider] 开始加载用户组列表');

    // 权限检查：仅超级管理员可加载用户组
    if (!_authState.isSuperuser) {
      debugPrint('[UserManagementProvider] 非超级管理员，跳过加载用户组');
      return;
    }

    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final groups = await _repository.getGroups();
      state = state.copyWith(groups: groups, isLoading: false);
      debugPrint('[UserManagementProvider] 用户组列表加载成功，共 ${groups.length} 个用户组');
    } catch (e) {
      debugPrint('[UserManagementProvider] 加载用户组列表失败: $e');
      state = state.copyWith(isLoading: false, error: _getErrorMessage(e));
    }
  }

  /// 加载所有数据（用户和用户组）
  ///
  /// 同时加载用户列表和用户组列表
  Future<void> loadAll() async {
    debugPrint('[UserManagementProvider] 开始加载所有数据');

    state = state.copyWith(isLoading: true, clearError: true);

    try {
      // 并行加载用户和用户组
      final usersFuture = _repository.getUsers();
      final groupsFuture = _authState.isSuperuser
          ? _repository.getGroups()
          : Future.value(<UserGroupModel>[]);

      final results = await Future.wait([usersFuture, groupsFuture]);

      state = state.copyWith(
        users: results[0] as List<UserModel>,
        groups: results[1] as List<UserGroupModel>,
        isLoading: false,
      );

      debugPrint(
        '[UserManagementProvider] 数据加载完成，用户: ${state.userCount}，用户组: ${state.groupCount}',
      );
    } catch (e) {
      debugPrint('[UserManagementProvider] 加载数据失败: $e');
      state = state.copyWith(isLoading: false, error: _getErrorMessage(e));
    }
  }

  // ==================== 用户操作方法 ====================

  /// 创建新用户
  ///
  /// [request] 创建用户请求数据
  /// 返回创建成功的用户对象，失败时抛出异常
  /// 满足需求 2.1, 2.7, 2.8
  Future<UserModel> createUser(CreateUserRequest request) async {
    debugPrint('[UserManagementProvider] 开始创建用户: ${request.username}');

    // 权限检查：仅超级管理员可创建用户
    if (!_authState.isSuperuser) {
      debugPrint('[UserManagementProvider] 非超级管理员，无法创建用户');
      throw const UserManagementException('权限不足，无法创建用户');
    }

    try {
      // 获取当前 token 用于 API 调用
      final token = _authState.token;

      final newUser = await _repository.createUser(request, token: token);

      // 更新用户列表
      state = state.copyWith(users: [...state.users, newUser]);

      debugPrint('[UserManagementProvider] 用户创建成功: ${newUser.username}');
      return newUser;
    } on UsernameExistsException {
      debugPrint('[UserManagementProvider] 用户名已存在: ${request.username}');
      rethrow;
    } catch (e) {
      debugPrint('[UserManagementProvider] 创建用户失败: $e');
      rethrow;
    }
  }

  /// 更新用户信息
  ///
  /// [userId] 用户 ID
  /// [request] 更新用户请求数据
  /// 返回更新后的用户对象，失败时返回 null
  /// 满足需求 3.3, 3.4
  Future<UserModel?> updateUser(int userId, UpdateUserRequest request) async {
    debugPrint('[UserManagementProvider] 开始更新用户: $userId');

    // 权限检查：仅超级管理员可更新用户
    if (!_authState.isSuperuser) {
      debugPrint('[UserManagementProvider] 非超级管理员，无法更新用户');
      state = state.copyWith(error: '权限不足，无法更新用户');
      return null;
    }

    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final updatedUser = await _repository.updateUser(userId, request);

      // 更新用户列表中的对应用户
      final updatedUsers = state.users.map((user) {
        return user.id == userId ? updatedUser : user;
      }).toList();

      // 如果当前选中的用户被更新，也更新 selectedUser
      final updatedSelectedUser = state.selectedUser?.id == userId
          ? updatedUser
          : state.selectedUser;

      state = state.copyWith(
        users: updatedUsers,
        selectedUser: updatedSelectedUser,
        isLoading: false,
      );

      debugPrint('[UserManagementProvider] 用户更新成功: ${updatedUser.username}');
      return updatedUser;
    } on UserNotFoundException catch (e) {
      debugPrint('[UserManagementProvider] 用户不存在: ${e.userId}');
      state = state.copyWith(isLoading: false, error: '用户不存在');
      return null;
    } on UsernameExistsException catch (e) {
      debugPrint('[UserManagementProvider] 用户名已存在: ${e.username}');
      state = state.copyWith(isLoading: false, error: '用户名已存在');
      return null;
    } catch (e) {
      debugPrint('[UserManagementProvider] 更新用户失败: $e');
      state = state.copyWith(isLoading: false, error: _getErrorMessage(e));
      return null;
    }
  }

  /// 删除用户
  ///
  /// [userId] 用户 ID
  /// 返回是否删除成功
  /// 满足需求 3.6
  Future<bool> deleteUser(int userId) async {
    debugPrint('[UserManagementProvider] 开始删除用户: $userId');

    // 权限检查：仅超级管理员可删除用户
    if (!_authState.isSuperuser) {
      debugPrint('[UserManagementProvider] 非超级管理员，无法删除用户');
      state = state.copyWith(error: '权限不足，无法删除用户');
      return false;
    }

    state = state.copyWith(isLoading: true, clearError: true);

    try {
      await _repository.deleteUser(userId);

      // 从用户列表中移除
      final updatedUsers = state.users
          .where((user) => user.id != userId)
          .toList();

      // 如果删除的是当前选中的用户，清除选中状态
      final shouldClearSelected = state.selectedUser?.id == userId;

      state = state.copyWith(
        users: updatedUsers,
        isLoading: false,
        clearSelectedUser: shouldClearSelected,
      );

      debugPrint('[UserManagementProvider] 用户删除成功');
      return true;
    } on UserNotFoundException catch (e) {
      debugPrint('[UserManagementProvider] 用户不存在: ${e.userId}');
      state = state.copyWith(isLoading: false, error: '用户不存在');
      return false;
    } catch (e) {
      debugPrint('[UserManagementProvider] 删除用户失败: $e');
      state = state.copyWith(isLoading: false, error: _getErrorMessage(e));
      return false;
    }
  }

  // ==================== 用户组操作方法 ====================

  /// 创建新用户组
  ///
  /// [request] 创建用户组请求数据
  /// 返回创建成功的用户组对象，失败时返回 null
  /// 满足需求 5.2
  Future<UserGroupModel?> createGroup(CreateGroupRequest request) async {
    debugPrint('[UserManagementProvider] 开始创建用户组: ${request.name}');

    // 权限检查：仅超级管理员可创建用户组
    if (!_authState.isSuperuser) {
      debugPrint('[UserManagementProvider] 非超级管理员，无法创建用户组');
      state = state.copyWith(error: '权限不足，无法创建用户组');
      return null;
    }

    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final newGroup = await _repository.createGroup(request);

      // 更新用户组列表
      state = state.copyWith(
        groups: [...state.groups, newGroup],
        isLoading: false,
      );

      debugPrint('[UserManagementProvider] 用户组创建成功: ${newGroup.name}');
      return newGroup;
    } catch (e) {
      debugPrint('[UserManagementProvider] 创建用户组失败: $e');
      state = state.copyWith(isLoading: false, error: _getErrorMessage(e));
      return null;
    }
  }

  // ==================== UI 状态方法 ====================

  /// 选择用户
  ///
  /// [user] 要选择的用户，传 null 清除选择
  /// 满足需求 1.5
  void selectUser(UserModel? user) {
    debugPrint('[UserManagementProvider] 选择用户: ${user?.username}');

    if (user == null) {
      state = state.copyWith(clearSelectedUser: true);
    } else {
      state = state.copyWith(selectedUser: user);
    }
  }

  /// 根据 ID 选择用户
  ///
  /// [userId] 用户 ID
  void selectUserById(int userId) {
    final user = state.users.firstWhere(
      (u) => u.id == userId,
      orElse: () => state.users.first,
    );
    selectUser(user);
  }

  /// 设置当前 Tab 索引
  ///
  /// [index] Tab 索引（0: 用户, 1: 用户组）
  /// 满足需求 1.2, 1.3
  void setTabIndex(int index) {
    debugPrint('[UserManagementProvider] 切换 Tab: $index');

    // 非超级管理员只能访问用户 Tab
    if (!_authState.isSuperuser && index != 0) {
      debugPrint('[UserManagementProvider] 非超级管理员，无法访问用户组 Tab');
      return;
    }

    state = state.copyWith(currentTabIndex: index);
  }

  /// 清除错误信息
  void clearError() {
    state = state.copyWith(clearError: true);
  }

  /// 刷新数据
  ///
  /// 根据当前 Tab 刷新对应的数据
  Future<void> refresh() async {
    if (state.isUserTab) {
      await loadUsers();
    } else {
      await loadGroups();
    }
  }

  // ==================== 辅助方法 ====================

  /// 获取错误信息
  String _getErrorMessage(dynamic error) {
    if (error is UserManagementException) {
      return error.message;
    }
    return '操作失败，请稍后重试';
  }
}
