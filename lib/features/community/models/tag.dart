/// 标签模型 - 匹配后端API返回格式
class Tag {
  final int id;
  final String tagName;

  const Tag({required this.id, required this.tagName});

  factory Tag.fromJson(Map<String, dynamic> json) {
    return Tag(
      id: json['id'] is int
          ? json['id']
          : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      tagName: json['tag_name']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {'id': id, 'tag_name': tagName};
  }

  Tag copyWith({int? id, String? tagName}) {
    return Tag(id: id ?? this.id, tagName: tagName ?? this.tagName);
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Tag && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    return 'Tag(id: $id, tagName: $tagName)';
  }
}
