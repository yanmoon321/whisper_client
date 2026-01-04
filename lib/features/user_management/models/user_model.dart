/// 用户角色枚举
/// 只有两种角色：superuser（管理员）和 user（用户）
enum UserRole {
  superuser,
  user;

  /// 从字符串解析角色
  static UserRole fromString(String? value) {
    switch (value?.toLowerCase()) {
      case 'superuser':
        return UserRole.superuser;
      default:
        return UserRole.user;
    }
  }

  /// 获取显示名称
  String get displayName {
    switch (this) {
      case UserRole.superuser:
        return '管理员';
      case UserRole.user:
        return '用户';
    }
  }
}

/// 账号状态枚举
enum AccountStatus {
  normal,
  disabled,
  expired;

  /// 从字符串解析状态
  static AccountStatus fromString(String? value) {
    switch (value?.toLowerCase()) {
      case 'disabled':
        return AccountStatus.disabled;
      case 'expired':
        return AccountStatus.expired;
      default:
        return AccountStatus.normal;
    }
  }

  /// 获取显示名称
  String get displayName {
    switch (this) {
      case AccountStatus.normal:
        return '正常';
      case AccountStatus.disabled:
        return '停用';
      case AccountStatus.expired:
        return '已到期';
    }
  }
}

/// 用户数据模型
class UserModel {
  /// 用户 ID
  final int id;

  /// 用户名
  final String username;

  /// 头像 URL
  final String? avatarUrl;

  /// 用户角色
  final UserRole role;

  /// 权限列表 (SSH, FTP, etc.)
  final List<String> permissions;

  /// 账号状态
  final AccountStatus status;

  /// 账号到期时间
  final DateTime? expiresAt;

  /// 备注
  final String? note;

  /// 存储空间分配列表
  final List<String> storageAllocationIds;

  /// 所属用户组 ID 列表
  final List<String> groupIds;

  /// 创建时间
  final DateTime createdAt;

  /// 更新时间
  final DateTime updatedAt;

  const UserModel({
    required this.id,
    required this.username,
    this.avatarUrl,
    required this.role,
    this.permissions = const [],
    this.status = AccountStatus.normal,
    this.expiresAt,
    this.note,
    this.storageAllocationIds = const [],
    this.groupIds = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  /// 是否为超级管理员
  bool get isSuperuser => role == UserRole.superuser;

  /// 是否为管理员（等同于超级管理员）
  bool get isAdmin => role == UserRole.superuser;

  /// 从 JSON 创建 UserModel
  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as int? ?? 0,
      username: json['username'] as String? ?? '',
      avatarUrl: json['avatarUrl'] as String?,
      role: UserRole.fromString(json['role'] as String?),
      permissions:
          (json['permissions'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      status: AccountStatus.fromString(json['status'] as String?),
      expiresAt: json['expiresAt'] != null
          ? DateTime.tryParse(json['expiresAt'] as String)
          : null,
      note: json['note'] as String?,
      storageAllocationIds:
          (json['storageAllocationIds'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      groupIds:
          (json['groupIds'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : DateTime.now(),
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'] as String)
          : DateTime.now(),
    );
  }

  /// 转换为 JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'avatarUrl': avatarUrl,
      'role': role.name,
      'permissions': permissions,
      'status': status.name,
      'expiresAt': expiresAt?.toIso8601String(),
      'note': note,
      'storageAllocationIds': storageAllocationIds,
      'groupIds': groupIds,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  /// 复制并修改
  UserModel copyWith({
    int? id,
    String? username,
    String? avatarUrl,
    UserRole? role,
    List<String>? permissions,
    AccountStatus? status,
    DateTime? expiresAt,
    String? note,
    List<String>? storageAllocationIds,
    List<String>? groupIds,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserModel(
      id: id ?? this.id,
      username: username ?? this.username,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      role: role ?? this.role,
      permissions: permissions ?? this.permissions,
      status: status ?? this.status,
      expiresAt: expiresAt ?? this.expiresAt,
      note: note ?? this.note,
      storageAllocationIds: storageAllocationIds ?? this.storageAllocationIds,
      groupIds: groupIds ?? this.groupIds,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  String toString() {
    return 'UserModel(id: $id, username: $username, role: $role, status: $status)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UserModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
