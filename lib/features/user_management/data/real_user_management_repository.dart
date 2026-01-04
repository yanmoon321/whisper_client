import '../../../core/services/nas/nas_api.dart';
import '../models/models.dart';
import 'user_management_repository.dart';
import 'mock_user_management_repository.dart';

/// 真实用户管理仓库实现
///
/// 对于有真实 API 的操作使用真实 API，
/// 对于没有真实 API 的操作委托给 MockUserManagementRepository
class RealUserManagementRepository implements UserManagementRepository {
  final Api _api;
  final MockUserManagementRepository _mockRepo;
  final String? _host;

  /// 当前登录用户信息
  final int? _currentUserId;
  final String? _currentUsername;
  final String? _currentUserRole;

  RealUserManagementRepository({
    required Api api,
    String? host,
    int? currentUserId,
    String? currentUsername,
    String? currentUserRole,
  }) : _api = api,
       _host = host,
       _currentUserId = currentUserId,
       _currentUsername = currentUsername,
       _currentUserRole = currentUserRole,
       _mockRepo = MockUserManagementRepository();

  // ==================== 用户操作 ====================

  @override
  Future<List<UserModel>> getUsers() async {
    // 目前没有真实 API，使用模拟数据
    final mockUsers = await _mockRepo.getUsers();

    // 如果有当前登录用户信息，将其添加到列表中（如果不存在）
    if (_currentUserId != null && _currentUsername != null) {
      final currentUserId = _currentUserId;
      final currentUsername = _currentUsername;

      final currentUserExists = mockUsers.any(
        (user) => user.id == currentUserId || user.username == currentUsername,
      );

      if (!currentUserExists) {
        final now = DateTime.now();
        final currentUser = UserModel(
          id: currentUserId,
          username: currentUsername,
          role: _currentUserRole == 'superuser'
              ? UserRole.superuser
              : UserRole.user,
          permissions: _currentUserRole == 'superuser' ? ['SSH'] : [],
          status: AccountStatus.normal,
          note: '当前登录用户',
          groupIds: [],
          createdAt: now,
          updatedAt: now,
        );

        // 将当前用户放在列表最前面
        return [currentUser, ...mockUsers];
      }
    }

    return mockUsers;
  }

  @override
  Future<UserModel?> getUserById(int userId) async {
    // 先检查是否是当前登录用户
    if (_currentUserId != null &&
        _currentUsername != null &&
        userId == _currentUserId) {
      final currentUserId = _currentUserId;
      final currentUsername = _currentUsername;
      final now = DateTime.now();
      return UserModel(
        id: currentUserId,
        username: currentUsername,
        role: _currentUserRole == 'superuser'
            ? UserRole.superuser
            : UserRole.user,
        permissions: _currentUserRole == 'superuser' ? ['SSH'] : [],
        status: AccountStatus.normal,
        note: '当前登录用户',
        groupIds: [],
        createdAt: now,
        updatedAt: now,
      );
    }

    // 否则从模拟数据中查找
    return _mockRepo.getUserById(userId);
  }

  @override
  Future<UserModel> createUser(
    CreateUserRequest request, {
    String? token,
  }) async {
    if (token == null) {
      throw const UserManagementException(
        '创建用户需要授权 token',
        code: 'TOKEN_REQUIRED',
      );
    }

    try {
      // 调用真实 API 创建用户
      final response = await _api.normalUserCreate(
        username: request.username,
        password: request.password,
        token: token,
        host: _host,
      );

      // 检查 HTTP 状态码
      final statusCode = response.statusCode ?? 0;
      if (statusCode == 401) {
        throw const UserManagementException('授权失败，请重新登录', code: 'UNAUTHORIZED');
      }
      if (statusCode < 200 || statusCode >= 300) {
        throw UserManagementException(
          '请求失败，状态码: $statusCode',
          code: 'HTTP_ERROR',
        );
      }

      // 解析响应
      final data = response.data;

      // 如果响应是字符串，检查是否包含成功信息
      if (data is String) {
        if (data.contains('created successfully') || data.contains('✅')) {
          // 创建成功
          final now = DateTime.now();
          return UserModel(
            id: DateTime.now().millisecondsSinceEpoch,
            username: request.username,
            role: request.isAdmin ? UserRole.superuser : UserRole.user,
            permissions: [],
            status: AccountStatus.normal,
            note: request.note,
            groupIds: request.groupIds ?? [],
            createdAt: now,
            updatedAt: now,
          );
        }
        // 检查是否是用户名已存在的错误
        if (data.contains('已存在') || data.contains('exist')) {
          throw UsernameExistsException(request.username);
        }
        throw UserManagementException(data);
      }

      if (data is Map<String, dynamic>) {
        final success = data['success'] as bool? ?? false;
        if (!success) {
          final message = data['message'] as String? ?? '创建用户失败';
          // 检查是否是用户名已存在的错误
          if (message.contains('已存在') || message.contains('exist')) {
            throw UsernameExistsException(request.username);
          }
          throw UserManagementException(message);
        }

        // 创建成功，构建 UserModel
        // 注意：真实 API 可能返回用户 ID，这里假设返回格式
        final userId =
            data['userId'] as int? ??
            data['data']?['id'] as int? ??
            DateTime.now().millisecondsSinceEpoch;

        final now = DateTime.now();
        return UserModel(
          id: userId,
          username: request.username,
          role: request.isAdmin ? UserRole.superuser : UserRole.user,
          permissions: [],
          status: AccountStatus.normal,
          note: request.note,
          groupIds: request.groupIds ?? [],
          createdAt: now,
          updatedAt: now,
        );
      }

      throw const UserManagementException('API 响应格式错误');
    } catch (e) {
      if (e is UserManagementException) rethrow;
      // 检查是否是 Dio 的 401 错误
      final errorStr = e.toString().toLowerCase();
      if (errorStr.contains('401') || errorStr.contains('unauthorized')) {
        throw const UserManagementException('授权失败，请重新登录', code: 'UNAUTHORIZED');
      }
      throw UserManagementException(
        '创建用户失败: ${e.toString()}',
        originalError: e,
      );
    }
  }

  @override
  Future<UserModel> updateUser(int userId, UpdateUserRequest request) async {
    // 目前没有真实 API，使用模拟数据
    return _mockRepo.updateUser(userId, request);
  }

  @override
  Future<void> deleteUser(int userId) async {
    // 目前没有真实 API，使用模拟数据
    return _mockRepo.deleteUser(userId);
  }

  // ==================== 用户组操作 ====================

  @override
  Future<List<UserGroupModel>> getGroups() async {
    // 目前没有真实 API，使用模拟数据
    return _mockRepo.getGroups();
  }

  @override
  Future<UserGroupModel?> getGroupById(String groupId) async {
    // 目前没有真实 API，使用模拟数据
    return _mockRepo.getGroupById(groupId);
  }

  @override
  Future<UserGroupModel> createGroup(CreateGroupRequest request) async {
    // 目前没有真实 API，使用模拟数据
    return _mockRepo.createGroup(request);
  }

  @override
  Future<UserGroupModel> updateGroup(
    String groupId, {
    String? name,
    String? description,
    List<int>? memberIds,
  }) async {
    // 目前没有真实 API，使用模拟数据
    return _mockRepo.updateGroup(
      groupId,
      name: name,
      description: description,
      memberIds: memberIds,
    );
  }

  @override
  Future<void> deleteGroup(String groupId) async {
    // 目前没有真实 API，使用模拟数据
    return _mockRepo.deleteGroup(groupId);
  }

  // ==================== 存储分配操作 ====================

  @override
  Future<List<StorageAllocation>> getUserStorageAllocations(int userId) async {
    // 如果是当前登录用户，默认返回第一个存储空间（存储空间1）
    if (_currentUserId != null && userId == _currentUserId) {
      final allStorages = await getAvailableStorages();
      // 只返回第一个存储空间
      if (allStorages.isNotEmpty) {
        return [allStorages.first];
      }
      return [];
    }

    // 否则使用模拟数据
    return _mockRepo.getUserStorageAllocations(userId);
  }

  @override
  Future<void> updateStorageAllocation(
    int userId,
    List<StorageAllocation> allocations,
  ) async {
    // 目前没有真实 API，使用模拟数据
    return _mockRepo.updateStorageAllocation(userId, allocations);
  }

  @override
  Future<List<StorageAllocation>> getAvailableStorages() async {
    // 尝试从真实 API 获取存储信息
    try {
      final response = await _api.getStorageInfo(host: _host);
      final data = response.data;

      if (data is Map<String, dynamic>) {
        final success = data['success'] as bool? ?? false;
        if (success && data['data'] != null) {
          final storageList = data['data'] as List<dynamic>? ?? [];
          return storageList.map((item) {
            final storage = item as Map<String, dynamic>;
            // 尝试多种可能的字段名
            final totalSize =
                storage['totalsize'] ??
                storage['total'] ??
                storage['size'] ??
                0;
            final usedSize = storage['usedsize'] ?? storage['used'] ?? 0;

            return StorageAllocation(
              storageId: storage['uuid']?.toString() ?? '',
              storageName: storage['name']?.toString() ?? '',
              totalCapacityBytes: _parseBytes(totalSize),
              usedBytes: _parseBytes(usedSize),
            );
          }).toList();
        }
      }
    } catch (e) {
      // 如果真实 API 失败，回退到模拟数据
    }

    return _mockRepo.getAvailableStorages();
  }

  /// 解析字节数（支持字符串格式如 "1TB", "500GB", "20G", "28K"）
  int _parseBytes(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is double) return value.toInt();

    final str = value.toString().toUpperCase().trim();
    final numMatch = RegExp(r'^([\d.]+)').firstMatch(str);
    if (numMatch == null) return 0;

    final num = double.tryParse(numMatch.group(1)!) ?? 0;

    // 支持 TB/T, GB/G, MB/M, KB/K 格式
    if (str.contains('TB') || str.endsWith('T')) {
      return (num * 1024 * 1024 * 1024 * 1024).toInt();
    } else if (str.contains('GB') || str.endsWith('G')) {
      return (num * 1024 * 1024 * 1024).toInt();
    } else if (str.contains('MB') || str.endsWith('M')) {
      return (num * 1024 * 1024).toInt();
    } else if (str.contains('KB') || str.endsWith('K')) {
      return (num * 1024).toInt();
    }

    return num.toInt();
  }
}
