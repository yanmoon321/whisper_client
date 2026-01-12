// 草稿数据模型
//
// 封装 DraftRow 为业务层使用的模型

import 'dart:convert';

import 'post.dart';
import 'post_attachment.dart';

// 从 post.dart 导出 PostVisibility，这里不再重复定义

/// 草稿模型
///
/// 用于业务层的草稿数据表示
/// 轮播图和附件彻底分离存储
class Draft {
  /// 草稿ID
  final int? id;

  /// 标题
  final String title;

  /// 内容
  final String content;

  /// 可见性
  final PostVisibility visibility;

  /// 可见好友ID列表
  final List<String> visibleFriendIds;

  /// 位置
  final String? location;

  /// 积分
  final int? points;

  /// 封面索引（在 carouselItems 中的索引）
  final int? coverIndex;

  /// 临时帖子ID
  final String? tempPostId;

  /// 附件ID列表（attach 类型）
  final List<int> attachmentIds;

  /// 轮播图ID列表（carousel 类型）
  final List<int> carouselIds;

  /// 轮播图列表（仅图片/视频）
  final List<PostAttachment> carouselItems;

  /// 附件列表（所有格式）
  final List<PostAttachment> attachmentItems;

  /// 创建时间
  final DateTime createdAt;

  /// 更新时间
  final DateTime updatedAt;

  const Draft({
    this.id,
    this.title = '',
    this.content = '',
    this.visibility = PostVisibility.public,
    this.visibleFriendIds = const [],
    this.location,
    this.points,
    this.coverIndex,
    this.tempPostId,
    this.attachmentIds = const [],
    this.carouselIds = const [],
    this.carouselItems = const [],
    this.attachmentItems = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  /// 从数据库行创建
  factory Draft.fromDbRow({
    required int id,
    required String title,
    required String content,
    required String visibility,
    required String visibleFriendIds,
    String? location,
    int? points,
    int? coverIndex,
    String? tempPostId,
    required String attachmentIds,
    String? carouselIds,
    required int createdAtMillis,
    required int updatedAtMillis,
    List<PostAttachment> carouselItems = const [],
    List<PostAttachment> attachmentItems = const [],
  }) {
    return Draft(
      id: id,
      title: title,
      content: content,
      visibility: PostVisibility.fromString(visibility),
      visibleFriendIds: _parseStringList(visibleFriendIds),
      location: location,
      points: points,
      coverIndex: coverIndex,
      tempPostId: tempPostId,
      attachmentIds: _parseIntList(attachmentIds),
      carouselIds: _parseIntList(carouselIds ?? '[]'),
      carouselItems: carouselItems,
      attachmentItems: attachmentItems,
      createdAt: DateTime.fromMillisecondsSinceEpoch(createdAtMillis),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(updatedAtMillis),
    );
  }

  /// 解析字符串列表
  static List<String> _parseStringList(String json) {
    try {
      return (jsonDecode(json) as List<dynamic>)
          .map((e) => e.toString())
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// 解析整数列表
  static List<int> _parseIntList(String json) {
    try {
      return (jsonDecode(json) as List<dynamic>)
          .map((e) => e is int ? e : int.tryParse(e.toString()) ?? 0)
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// 是否为空草稿
  bool get isEmpty =>
      title.isEmpty &&
      content.isEmpty &&
      carouselItems.isEmpty &&
      attachmentItems.isEmpty;

  /// 是否有内容
  bool get hasContent => !isEmpty;

  /// 复制并修改
  Draft copyWith({
    int? id,
    String? title,
    String? content,
    PostVisibility? visibility,
    List<String>? visibleFriendIds,
    String? location,
    int? points,
    int? coverIndex,
    String? tempPostId,
    List<int>? attachmentIds,
    List<int>? carouselIds,
    List<PostAttachment>? carouselItems,
    List<PostAttachment>? attachmentItems,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Draft(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      visibility: visibility ?? this.visibility,
      visibleFriendIds: visibleFriendIds ?? this.visibleFriendIds,
      location: location ?? this.location,
      points: points ?? this.points,
      coverIndex: coverIndex ?? this.coverIndex,
      tempPostId: tempPostId ?? this.tempPostId,
      attachmentIds: attachmentIds ?? this.attachmentIds,
      carouselIds: carouselIds ?? this.carouselIds,
      carouselItems: carouselItems ?? this.carouselItems,
      attachmentItems: attachmentItems ?? this.attachmentItems,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  String toString() {
    return 'Draft(id: $id, title: $title, carouselCount: ${carouselItems.length}, attachmentCount: ${attachmentItems.length}, updatedAt: $updatedAt)';
  }
}
