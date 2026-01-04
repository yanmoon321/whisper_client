/// JWT Token Payload 数据模型
///
/// 包含从 JWT Token 中解析出的用户信息
class TokenPayload {
  /// 用户 ID
  final int id;

  /// 用户名
  final String username;

  /// 用户角色 (superuser, admin, user)
  final String role;

  /// WebRTC Peer ID
  final String? webrtcPeerId;

  /// User Peer ID
  final String? userPeerId;

  /// Token 过期时间戳 (Unix timestamp in seconds)
  final int exp;

  /// Token 签发时间戳 (Unix timestamp in seconds)
  final int iat;

  const TokenPayload({
    required this.id,
    required this.username,
    required this.role,
    this.webrtcPeerId,
    this.userPeerId,
    required this.exp,
    required this.iat,
  });

  /// 是否为超级管理员
  bool get isSuperuser => role == 'superuser';

  /// Token 是否已过期
  bool get isExpired {
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    return now > exp;
  }

  /// 从 Map 创建 TokenPayload
  ///
  /// 如果必要字段缺失，返回 null
  factory TokenPayload.fromMap(Map<String, dynamic> map) {
    return TokenPayload(
      id: map['id'] as int? ?? 0,
      username: map['username'] as String? ?? '',
      role: map['role'] as String? ?? 'user',
      webrtcPeerId: map['webrtcPeerId'] as String?,
      userPeerId: map['userPeerId'] as String?,
      exp: map['exp'] as int? ?? 0,
      iat: map['iat'] as int? ?? 0,
    );
  }

  /// 转换为 Map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'username': username,
      'role': role,
      'webrtcPeerId': webrtcPeerId,
      'userPeerId': userPeerId,
      'exp': exp,
      'iat': iat,
    };
  }

  @override
  String toString() {
    return 'TokenPayload(id: $id, username: $username, role: $role, '
        'webrtcPeerId: $webrtcPeerId, userPeerId: $userPeerId, '
        'exp: $exp, iat: $iat)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is TokenPayload &&
        other.id == id &&
        other.username == username &&
        other.role == role &&
        other.webrtcPeerId == webrtcPeerId &&
        other.userPeerId == userPeerId &&
        other.exp == exp &&
        other.iat == iat;
  }

  @override
  int get hashCode {
    return Object.hash(id, username, role, webrtcPeerId, userPeerId, exp, iat);
  }
}
