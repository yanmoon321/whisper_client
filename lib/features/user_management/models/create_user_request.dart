import 'storage_allocation.dart';

/// 创建用户请求数据模型
class CreateUserRequest {
  /// 用户名
  final String username;

  /// 密码
  final String password;

  /// 是否设置为管理员
  final bool isAdmin;

  /// 备注
  final String? note;

  /// 存储空间分配列表
  final List<StorageAllocation>? storageAllocations;

  /// 所在用户组 ID 列表
  final List<String>? groupIds;

  const CreateUserRequest({
    required this.username,
    required this.password,
    this.isAdmin = false,
    this.note,
    this.storageAllocations,
    this.groupIds,
  });

  /// 转换为 API 请求 JSON
  Map<String, dynamic> toJson() {
    return {
      'username': username,
      'password': password,
      'isAdmin': isAdmin,
      if (note != null) 'note': note,
      if (storageAllocations != null)
        'storageAllocations': storageAllocations!
            .map((e) => e.toJson())
            .toList(),
      if (groupIds != null) 'groupIds': groupIds,
    };
  }

  /// 复制并修改
  CreateUserRequest copyWith({
    String? username,
    String? password,
    bool? isAdmin,
    String? note,
    List<StorageAllocation>? storageAllocations,
    List<String>? groupIds,
  }) {
    return CreateUserRequest(
      username: username ?? this.username,
      password: password ?? this.password,
      isAdmin: isAdmin ?? this.isAdmin,
      note: note ?? this.note,
      storageAllocations: storageAllocations ?? this.storageAllocations,
      groupIds: groupIds ?? this.groupIds,
    );
  }

  @override
  String toString() {
    return 'CreateUserRequest(username: $username, isAdmin: $isAdmin)';
  }
}

/// 更新用户请求数据模型
class UpdateUserRequest {
  /// 用户名（可选更新）
  final String? username;

  /// 密码（可选更新）
  final String? password;

  /// 是否设置为管理员
  final bool? isAdmin;

  /// 备注
  final String? note;

  /// 存储空间分配列表
  final List<StorageAllocation>? storageAllocations;

  /// 所在用户组 ID 列表
  final List<String>? groupIds;

  /// 账号状态
  final String? status;

  /// 账号到期时间
  final DateTime? expiresAt;

  const UpdateUserRequest({
    this.username,
    this.password,
    this.isAdmin,
    this.note,
    this.storageAllocations,
    this.groupIds,
    this.status,
    this.expiresAt,
  });

  /// 转换为 API 请求 JSON
  Map<String, dynamic> toJson() {
    return {
      if (username != null) 'username': username,
      if (password != null) 'password': password,
      if (isAdmin != null) 'isAdmin': isAdmin,
      if (note != null) 'note': note,
      if (storageAllocations != null)
        'storageAllocations': storageAllocations!
            .map((e) => e.toJson())
            .toList(),
      if (groupIds != null) 'groupIds': groupIds,
      if (status != null) 'status': status,
      if (expiresAt != null) 'expiresAt': expiresAt!.toIso8601String(),
    };
  }

  @override
  String toString() {
    return 'UpdateUserRequest(username: $username, isAdmin: $isAdmin, status: $status)';
  }
}

/// 创建用户组请求数据模型
class CreateGroupRequest {
  /// 用户组名称
  final String name;

  /// 用户组描述
  final String? description;

  /// 初始成员用户 ID 列表
  final List<int>? memberIds;

  const CreateGroupRequest({
    required this.name,
    this.description,
    this.memberIds,
  });

  /// 转换为 API 请求 JSON
  Map<String, dynamic> toJson() {
    return {
      'name': name,
      if (description != null) 'description': description,
      if (memberIds != null) 'memberIds': memberIds,
    };
  }

  @override
  String toString() {
    return 'CreateGroupRequest(name: $name)';
  }
}
