/// 用户组数据模型
class UserGroupModel {
  /// 用户组 ID
  final String id;

  /// 用户组名称
  final String name;

  /// 用户组头像 URL
  final String? avatarUrl;

  /// 成员用户 ID 列表
  final List<int> memberIds;

  /// 用户组描述
  final String? description;

  /// 创建时间
  final DateTime createdAt;

  /// 更新时间
  final DateTime updatedAt;

  const UserGroupModel({
    required this.id,
    required this.name,
    this.avatarUrl,
    this.memberIds = const [],
    this.description,
    required this.createdAt,
    required this.updatedAt,
  });

  /// 成员数量
  int get memberCount => memberIds.length;

  /// 从 JSON 创建 UserGroupModel
  factory UserGroupModel.fromJson(Map<String, dynamic> json) {
    return UserGroupModel(
      id: json['id']?.toString() ?? '',
      name: json['name'] as String? ?? '',
      avatarUrl: json['avatarUrl'] as String?,
      memberIds:
          (json['memberIds'] as List<dynamic>?)
              ?.map((e) => e as int)
              .toList() ??
          [],
      description: json['description'] as String?,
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
      'name': name,
      'avatarUrl': avatarUrl,
      'memberIds': memberIds,
      'description': description,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  /// 复制并修改
  UserGroupModel copyWith({
    String? id,
    String? name,
    String? avatarUrl,
    List<int>? memberIds,
    String? description,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserGroupModel(
      id: id ?? this.id,
      name: name ?? this.name,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      memberIds: memberIds ?? this.memberIds,
      description: description ?? this.description,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  String toString() {
    return 'UserGroupModel(id: $id, name: $name, memberCount: $memberCount)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UserGroupModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
