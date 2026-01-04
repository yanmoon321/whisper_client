import '../models/models.dart';
import 'user_management_repository.dart';

/// 模拟用户管理仓库实现
///
/// 使用内存中的模拟数据实现用户管理功能，
/// 用于后端 API 未完成时的开发和测试
class MockUserManagementRepository implements UserManagementRepository {
  /// 模拟用户数据
  final List<UserModel> _users = [];

  /// 模拟用户组数据
  final List<UserGroupModel> _groups = [];

  /// 模拟存储分配数据
  final Map<int, List<StorageAllocation>> _userStorageAllocations = {};

  /// 模拟可用存储空间
  final List<StorageAllocation> _availableStorages = [];

  /// 用户 ID 计数器
  int _userIdCounter = 100;

  /// 用户组 ID 计数器
  int _groupIdCounter = 100;

  /// 构造函数，初始化模拟数据
  MockUserManagementRepository() {
    _initMockData();
  }

  /// 初始化模拟数据
  void _initMockData() {
    final now = DateTime.now();

    // 初始化模拟用户（只保留一个普通用户用于测试）
    _users.addAll([
      UserModel(
        id: 2,
        username: 'test_user',
        role: UserRole.user,
        permissions: [],
        status: AccountStatus.normal,
        note: '测试普通用户',
        groupIds: ['2'],
        createdAt: now.subtract(const Duration(days: 30)),
        updatedAt: now,
      ),
    ]);

    // 初始化模拟用户组
    _groups.addAll([
      UserGroupModel(
        id: '1',
        name: '管理员组',
        description: '系统管理员用户组',
        memberIds: [],
        createdAt: now.subtract(const Duration(days: 365)),
        updatedAt: now,
      ),
      UserGroupModel(
        id: '2',
        name: '普通用户组',
        description: '普通用户用户组',
        memberIds: [2],
        createdAt: now.subtract(const Duration(days: 300)),
        updatedAt: now,
      ),
    ]);

    // 初始化模拟可用存储空间
    _availableStorages.addAll([
      StorageAllocation(
        storageId: 'storage_1',
        storageName: '主存储空间',
        totalCapacityBytes: 1024 * 1024 * 1024 * 1024, // 1TB
        usedBytes: 512 * 1024 * 1024 * 1024, // 512GB
      ),
      StorageAllocation(
        storageId: 'storage_2',
        storageName: '备份存储空间',
        totalCapacityBytes: 2 * 1024 * 1024 * 1024 * 1024, // 2TB
        usedBytes: 256 * 1024 * 1024 * 1024, // 256GB
      ),
      StorageAllocation(
        storageId: 'storage_3',
        storageName: '媒体存储空间',
        totalCapacityBytes: 4 * 1024 * 1024 * 1024 * 1024, // 4TB
        usedBytes: 1024 * 1024 * 1024 * 1024, // 1TB
      ),
    ]);

    // 初始化用户存储分配
    _userStorageAllocations[2] = [
      _availableStorages[0].copyWith(
        quotaBytes: 100 * 1024 * 1024 * 1024,
      ), // 100GB
    ];
  }

  // ==================== 用户操作 ====================

  @override
  Future<List<UserModel>> getUsers() async {
    // 模拟网络延迟
    await Future.delayed(const Duration(milliseconds: 300));
    return List.unmodifiable(_users);
  }

  @override
  Future<UserModel?> getUserById(int userId) async {
    await Future.delayed(const Duration(milliseconds: 100));
    try {
      return _users.firstWhere((user) => user.id == userId);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<UserModel> createUser(
    CreateUserRequest request, {
    String? token,
  }) async {
    await Future.delayed(const Duration(milliseconds: 500));

    // 检查用户名是否已存在
    final exists = _users.any(
      (user) => user.username.toLowerCase() == request.username.toLowerCase(),
    );
    if (exists) {
      throw UsernameExistsException(request.username);
    }

    final now = DateTime.now();
    final newUser = UserModel(
      id: ++_userIdCounter,
      username: request.username,
      role: request.isAdmin ? UserRole.superuser : UserRole.user,
      permissions: [],
      status: AccountStatus.normal,
      note: request.note,
      groupIds: request.groupIds ?? [],
      createdAt: now,
      updatedAt: now,
    );

    _users.add(newUser);

    // 如果有存储分配，保存
    if (request.storageAllocations != null &&
        request.storageAllocations!.isNotEmpty) {
      _userStorageAllocations[newUser.id] = List.from(
        request.storageAllocations!,
      );
    }

    return newUser;
  }

  @override
  Future<UserModel> updateUser(int userId, UpdateUserRequest request) async {
    await Future.delayed(const Duration(milliseconds: 300));

    final index = _users.indexWhere((user) => user.id == userId);
    if (index == -1) {
      throw UserNotFoundException(userId);
    }

    final existingUser = _users[index];
    final now = DateTime.now();

    // 如果更新用户名，检查是否与其他用户冲突
    if (request.username != null && request.username != existingUser.username) {
      final exists = _users.any(
        (user) =>
            user.id != userId &&
            user.username.toLowerCase() == request.username!.toLowerCase(),
      );
      if (exists) {
        throw UsernameExistsException(request.username!);
      }
    }

    final updatedUser = existingUser.copyWith(
      username: request.username,
      role: request.isAdmin != null
          ? (request.isAdmin! ? UserRole.superuser : UserRole.user)
          : null,
      note: request.note,
      groupIds: request.groupIds,
      status: request.status != null
          ? AccountStatus.fromString(request.status)
          : null,
      expiresAt: request.expiresAt,
      updatedAt: now,
    );

    _users[index] = updatedUser;

    // 更新存储分配
    if (request.storageAllocations != null) {
      _userStorageAllocations[userId] = List.from(request.storageAllocations!);
    }

    return updatedUser;
  }

  @override
  Future<void> deleteUser(int userId) async {
    await Future.delayed(const Duration(milliseconds: 300));

    final index = _users.indexWhere((user) => user.id == userId);
    if (index == -1) {
      throw UserNotFoundException(userId);
    }

    _users.removeAt(index);
    _userStorageAllocations.remove(userId);

    // 从所有用户组中移除该用户
    for (var i = 0; i < _groups.length; i++) {
      if (_groups[i].memberIds.contains(userId)) {
        _groups[i] = _groups[i].copyWith(
          memberIds: _groups[i].memberIds.where((id) => id != userId).toList(),
          updatedAt: DateTime.now(),
        );
      }
    }
  }

  // ==================== 用户组操作 ====================

  @override
  Future<List<UserGroupModel>> getGroups() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return List.unmodifiable(_groups);
  }

  @override
  Future<UserGroupModel?> getGroupById(String groupId) async {
    await Future.delayed(const Duration(milliseconds: 100));
    try {
      return _groups.firstWhere((group) => group.id == groupId);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<UserGroupModel> createGroup(CreateGroupRequest request) async {
    await Future.delayed(const Duration(milliseconds: 500));

    final now = DateTime.now();
    final newGroup = UserGroupModel(
      id: (++_groupIdCounter).toString(),
      name: request.name,
      description: request.description,
      memberIds: request.memberIds ?? [],
      createdAt: now,
      updatedAt: now,
    );

    _groups.add(newGroup);

    // 更新成员用户的 groupIds
    if (request.memberIds != null) {
      for (final memberId in request.memberIds!) {
        final userIndex = _users.indexWhere((user) => user.id == memberId);
        if (userIndex != -1) {
          final user = _users[userIndex];
          if (!user.groupIds.contains(newGroup.id)) {
            _users[userIndex] = user.copyWith(
              groupIds: [...user.groupIds, newGroup.id],
              updatedAt: now,
            );
          }
        }
      }
    }

    return newGroup;
  }

  @override
  Future<UserGroupModel> updateGroup(
    String groupId, {
    String? name,
    String? description,
    List<int>? memberIds,
  }) async {
    await Future.delayed(const Duration(milliseconds: 300));

    final index = _groups.indexWhere((group) => group.id == groupId);
    if (index == -1) {
      throw GroupNotFoundException(groupId);
    }

    final existingGroup = _groups[index];
    final now = DateTime.now();

    // 如果更新成员列表，需要同步更新用户的 groupIds
    if (memberIds != null) {
      // 移除旧成员的 groupId
      for (final oldMemberId in existingGroup.memberIds) {
        if (!memberIds.contains(oldMemberId)) {
          final userIndex = _users.indexWhere((user) => user.id == oldMemberId);
          if (userIndex != -1) {
            final user = _users[userIndex];
            _users[userIndex] = user.copyWith(
              groupIds: user.groupIds.where((id) => id != groupId).toList(),
              updatedAt: now,
            );
          }
        }
      }

      // 添加新成员的 groupId
      for (final newMemberId in memberIds) {
        if (!existingGroup.memberIds.contains(newMemberId)) {
          final userIndex = _users.indexWhere((user) => user.id == newMemberId);
          if (userIndex != -1) {
            final user = _users[userIndex];
            if (!user.groupIds.contains(groupId)) {
              _users[userIndex] = user.copyWith(
                groupIds: [...user.groupIds, groupId],
                updatedAt: now,
              );
            }
          }
        }
      }
    }

    final updatedGroup = existingGroup.copyWith(
      name: name,
      description: description,
      memberIds: memberIds,
      updatedAt: now,
    );

    _groups[index] = updatedGroup;
    return updatedGroup;
  }

  @override
  Future<void> deleteGroup(String groupId) async {
    await Future.delayed(const Duration(milliseconds: 300));

    final index = _groups.indexWhere((group) => group.id == groupId);
    if (index == -1) {
      throw GroupNotFoundException(groupId);
    }

    final group = _groups[index];
    final now = DateTime.now();

    // 从所有成员用户中移除该用户组
    for (final memberId in group.memberIds) {
      final userIndex = _users.indexWhere((user) => user.id == memberId);
      if (userIndex != -1) {
        final user = _users[userIndex];
        _users[userIndex] = user.copyWith(
          groupIds: user.groupIds.where((id) => id != groupId).toList(),
          updatedAt: now,
        );
      }
    }

    _groups.removeAt(index);
  }

  // ==================== 存储分配操作 ====================

  @override
  Future<List<StorageAllocation>> getUserStorageAllocations(int userId) async {
    await Future.delayed(const Duration(milliseconds: 100));
    return List.unmodifiable(_userStorageAllocations[userId] ?? []);
  }

  @override
  Future<void> updateStorageAllocation(
    int userId,
    List<StorageAllocation> allocations,
  ) async {
    await Future.delayed(const Duration(milliseconds: 300));

    // 验证用户存在
    final userExists = _users.any((user) => user.id == userId);
    if (!userExists) {
      throw UserNotFoundException(userId);
    }

    _userStorageAllocations[userId] = List.from(allocations);
  }

  @override
  Future<List<StorageAllocation>> getAvailableStorages() async {
    await Future.delayed(const Duration(milliseconds: 200));
    return List.unmodifiable(_availableStorages);
  }
}
