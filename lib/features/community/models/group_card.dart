/// 群聊卡片模型
class GroupCard {
  final String id;
  final String name;
  final String description;
  final String coverImage;
  final String creatorAvatar;
  final String region;
  final int likes;
  final int memberCount;

  const GroupCard({
    required this.id,
    required this.name,
    this.description = '',
    this.coverImage = '',
    this.creatorAvatar = '',
    this.region = '',
    this.likes = 0,
    this.memberCount = 0,
  });

  factory GroupCard.fromJson(Map<String, dynamic> json) {
    return GroupCard(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      coverImage:
          json['cover_image']?.toString() ??
          json['coverImage']?.toString() ??
          '',
      creatorAvatar:
          json['creator_avatar']?.toString() ??
          json['creatorAvatar']?.toString() ??
          '',
      region: json['region']?.toString() ?? '',
      likes: json['likes'] is int
          ? json['likes']
          : int.tryParse(json['likes']?.toString() ?? '0') ?? 0,
      memberCount: json['member_count'] is int
          ? json['member_count']
          : json['memberCount'] is int
          ? json['memberCount']
          : int.tryParse(
                  json['member_count']?.toString() ??
                      json['memberCount']?.toString() ??
                      '0',
                ) ??
                0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'cover_image': coverImage,
      'creator_avatar': creatorAvatar,
      'region': region,
      'likes': likes,
      'member_count': memberCount,
    };
  }

  GroupCard copyWith({
    String? id,
    String? name,
    String? description,
    String? coverImage,
    String? creatorAvatar,
    String? region,
    int? likes,
    int? memberCount,
  }) {
    return GroupCard(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      coverImage: coverImage ?? this.coverImage,
      creatorAvatar: creatorAvatar ?? this.creatorAvatar,
      region: region ?? this.region,
      likes: likes ?? this.likes,
      memberCount: memberCount ?? this.memberCount,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is GroupCard && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    return 'GroupCard(id: $id, name: $name, memberCount: $memberCount)';
  }
}
