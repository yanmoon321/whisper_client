import '../models/models.dart';

/// 用户管理仓库接口
///
/// 定义用户管理相关的所有数据操作接口，
/// 支持模拟数据和真实 API 两种实现方式
abstract class UserManagementRepository {
  // ==================== 用户操作 ====================

  /// 获取用户列表
  ///
  /// 返回系统中所有用户的列表
  Future<List<UserModel>> getUsers();

  /// 根据 ID 获取单个用户
  ///
  /// [userId] 用户 ID
  /// 如果用户不存在，返回 null
  Future<UserModel?> getUserById(int userId);

  /// 创建新用户
  ///
  /// [request] 创建用户请求数据
  /// [token] 授权 token（用于真实 API 调用）
  /// 返回创建成功的用户对象
  Future<UserModel> createUser(CreateUserRequest request, {String? token});

  /// 更新用户信息
  ///
  /// [userId] 用户 ID
  /// [request] 更新用户请求数据
  /// 返回更新后的用户对象
  Future<UserModel> updateUser(int userId, UpdateUserRequest request);

  /// 删除用户
  ///
  /// [userId] 用户 ID
  Future<void> deleteUser(int userId);

  // ==================== 用户组操作 ====================

  /// 获取用户组列表
  ///
  /// 返回系统中所有用户组的列表
  Future<List<UserGroupModel>> getGroups();

  /// 根据 ID 获取单个用户组
  ///
  /// [groupId] 用户组 ID
  /// 如果用户组不存在，返回 null
  Future<UserGroupModel?> getGroupById(String groupId);

  /// 创建新用户组
  ///
  /// [request] 创建用户组请求数据
  /// 返回创建成功的用户组对象
  Future<UserGroupModel> createGroup(CreateGroupRequest request);

  /// 更新用户组
  ///
  /// [groupId] 用户组 ID
  /// [name] 新名称
  /// [description] 新描述
  /// [memberIds] 新成员列表
  Future<UserGroupModel> updateGroup(
    String groupId, {
    String? name,
    String? description,
    List<int>? memberIds,
  });

  /// 删除用户组
  ///
  /// [groupId] 用户组 ID
  Future<void> deleteGroup(String groupId);

  // ==================== 存储分配操作 ====================

  /// 获取用户的存储分配列表
  ///
  /// [userId] 用户 ID
  Future<List<StorageAllocation>> getUserStorageAllocations(int userId);

  /// 更新用户的存储分配
  ///
  /// [userId] 用户 ID
  /// [allocations] 新的存储分配列表
  Future<void> updateStorageAllocation(
    int userId,
    List<StorageAllocation> allocations,
  );

  /// 获取可用的存储空间列表
  ///
  /// 返回系统中所有可分配的存储空间
  Future<List<StorageAllocation>> getAvailableStorages();
}

/// 用户管理异常
class UserManagementException implements Exception {
  final String message;
  final String? code;
  final dynamic originalError;

  const UserManagementException(this.message, {this.code, this.originalError});

  @override
  String toString() => 'UserManagementException: $message';
}

/// 用户不存在异常
class UserNotFoundException extends UserManagementException {
  final int userId;

  UserNotFoundException(this.userId)
    : super('用户不存在: $userId', code: 'USER_NOT_FOUND');
}

/// 用户组不存在异常
class GroupNotFoundException extends UserManagementException {
  final String groupId;

  GroupNotFoundException(this.groupId)
    : super('用户组不存在: $groupId', code: 'GROUP_NOT_FOUND');
}

/// 用户名已存在异常
class UsernameExistsException extends UserManagementException {
  final String username;

  UsernameExistsException(this.username)
    : super('用户名已存在: $username', code: 'USERNAME_EXISTS');
}
