/// 用户管理页面状态模型
///
/// 管理用户管理页面的状态，包括用户列表、用户组列表、选中用户等
/// 满足需求 1.1
library;

import 'package:flutter/foundation.dart';
import '../models/user_model.dart';
import '../models/user_group_model.dart';

/// 用户管理页面状态
///
/// 包含页面所需的所有状态：
/// - users: 用户列表
/// - groups: 用户组列表
/// - selectedUser: 当前选中的用户
/// - isLoading: 是否正在加载
/// - error: 错误信息
/// - currentTabIndex: 当前 Tab 索引（0: 用户, 1: 用户组）
///
/// 满足需求 1.1
@immutable
class UserManagementState {
  /// 用户列表
  final List<UserModel> users;

  /// 用户组列表
  final List<UserGroupModel> groups;

  /// 当前选中的用户
  final UserModel? selectedUser;

  /// 是否正在加载
  final bool isLoading;

  /// 错误信息
  final String? error;

  /// 当前 Tab 索引（0: 用户, 1: 用户组）
  final int currentTabIndex;

  const UserManagementState({
    this.users = const [],
    this.groups = const [],
    this.selectedUser,
    this.isLoading = false,
    this.error,
    this.currentTabIndex = 0,
  });

  /// 创建初始状态
  factory UserManagementState.initial() {
    return const UserManagementState(
      users: [],
      groups: [],
      selectedUser: null,
      isLoading: true,
      error: null,
      currentTabIndex: 0,
    );
  }

  /// 创建加载中状态
  factory UserManagementState.loading() {
    return const UserManagementState(isLoading: true);
  }

  /// 创建状态副本
  UserManagementState copyWith({
    List<UserModel>? users,
    List<UserGroupModel>? groups,
    UserModel? selectedUser,
    bool? isLoading,
    String? error,
    int? currentTabIndex,
    bool clearSelectedUser = false,
    bool clearError = false,
  }) {
    return UserManagementState(
      users: users ?? this.users,
      groups: groups ?? this.groups,
      selectedUser: clearSelectedUser
          ? null
          : (selectedUser ?? this.selectedUser),
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
      currentTabIndex: currentTabIndex ?? this.currentTabIndex,
    );
  }

  /// 用户数量
  int get userCount => users.length;

  /// 用户组数量
  int get groupCount => groups.length;

  /// 是否有错误
  bool get hasError => error != null && error!.isNotEmpty;

  /// 是否显示用户 Tab
  bool get isUserTab => currentTabIndex == 0;

  /// 是否显示用户组 Tab
  bool get isGroupTab => currentTabIndex == 1;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UserManagementState &&
        listEquals(other.users, users) &&
        listEquals(other.groups, groups) &&
        other.selectedUser == selectedUser &&
        other.isLoading == isLoading &&
        other.error == error &&
        other.currentTabIndex == currentTabIndex;
  }

  @override
  int get hashCode => Object.hash(
    Object.hashAll(users),
    Object.hashAll(groups),
    selectedUser,
    isLoading,
    error,
    currentTabIndex,
  );

  @override
  String toString() =>
      'UserManagementState(users: $userCount, groups: $groupCount, selectedUser: ${selectedUser?.username}, isLoading: $isLoading, error: $error, currentTabIndex: $currentTabIndex)';
}
