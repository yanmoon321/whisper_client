/// 好友模型 - 用于可见性选择
class Friend {
  final String id;
  final String name;
  final String avatar;
  final String webrtcId;
  final String peerId;

  const Friend({
    required this.id,
    required this.name,
    required this.avatar,
    required this.webrtcId,
    required this.peerId,
  });

  factory Friend.fromJson(Map<String, dynamic> json) {
    return Friend(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? json['nickname']?.toString() ?? '',
      avatar: json['avatar']?.toString() ?? '',
      webrtcId:
          json['webrtc_id']?.toString() ?? json['webrtcId']?.toString() ?? '',
      peerId: json['peer_id']?.toString() ?? json['peerId']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'avatar': avatar,
      'webrtc_id': webrtcId,
      'peer_id': peerId,
    };
  }

  Friend copyWith({
    String? id,
    String? name,
    String? avatar,
    String? webrtcId,
    String? peerId,
  }) {
    return Friend(
      id: id ?? this.id,
      name: name ?? this.name,
      avatar: avatar ?? this.avatar,
      webrtcId: webrtcId ?? this.webrtcId,
      peerId: peerId ?? this.peerId,
    );
  }

  /// 生成Mock好友数据
  static List<Friend> getMockFriends() {
    return [
      const Friend(
        id: '1',
        name: '张三',
        avatar: 'https://picsum.photos/100/100?random=1',
        webrtcId: 'webrtc_mock_001',
        peerId: 'peer_mock_001',
      ),
      const Friend(
        id: '2',
        name: '李四',
        avatar: 'https://picsum.photos/100/100?random=2',
        webrtcId: 'webrtc_mock_002',
        peerId: 'peer_mock_002',
      ),
      const Friend(
        id: '3',
        name: '王五',
        avatar: 'https://picsum.photos/100/100?random=3',
        webrtcId: 'webrtc_mock_003',
        peerId: 'peer_mock_003',
      ),
      const Friend(
        id: '4',
        name: '赵六',
        avatar: 'https://picsum.photos/100/100?random=4',
        webrtcId: 'webrtc_mock_004',
        peerId: 'peer_mock_004',
      ),
      const Friend(
        id: '5',
        name: '钱七',
        avatar: 'https://picsum.photos/100/100?random=5',
        webrtcId: 'webrtc_mock_005',
        peerId: 'peer_mock_005',
      ),
      const Friend(
        id: '6',
        name: '孙八',
        avatar: 'https://picsum.photos/100/100?random=6',
        webrtcId: 'webrtc_mock_006',
        peerId: 'peer_mock_006',
      ),
      const Friend(
        id: '7',
        name: '周九',
        avatar: 'https://picsum.photos/100/100?random=7',
        webrtcId: 'webrtc_mock_007',
        peerId: 'peer_mock_007',
      ),
      const Friend(
        id: '8',
        name: '吴十',
        avatar: 'https://picsum.photos/100/100?random=8',
        webrtcId: 'webrtc_mock_008',
        peerId: 'peer_mock_008',
      ),
    ];
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Friend && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    return 'Friend(id: $id, name: $name, peerId: $peerId)';
  }
}
