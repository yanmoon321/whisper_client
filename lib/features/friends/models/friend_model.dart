/// 好友模型
class FriendModel {
  final String peerId;
  final String nickname;

  const FriendModel({required this.peerId, required this.nickname});

  factory FriendModel.fromJson(Map<String, dynamic> json) {
    return FriendModel(
      peerId: json['peer_id'] as String? ?? '',
      nickname: json['nickname'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {'peer_id': peerId, 'nickname': nickname};
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is FriendModel && other.peerId == peerId;
  }

  @override
  int get hashCode => peerId.hashCode;

  @override
  String toString() => 'FriendModel(peerId: $peerId, nickname: $nickname)';
}
