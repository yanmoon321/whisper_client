// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'draft_database.dart';

// ignore_for_file: type=lint
class $DraftsTable extends Drafts with TableInfo<$DraftsTable, DraftRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DraftsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _contentMeta = const VerificationMeta(
    'content',
  );
  @override
  late final GeneratedColumn<String> content = GeneratedColumn<String>(
    'content',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _visibilityMeta = const VerificationMeta(
    'visibility',
  );
  @override
  late final GeneratedColumn<String> visibility = GeneratedColumn<String>(
    'visibility',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('public'),
  );
  static const VerificationMeta _visibleFriendIdsMeta = const VerificationMeta(
    'visibleFriendIds',
  );
  @override
  late final GeneratedColumn<String> visibleFriendIds = GeneratedColumn<String>(
    'visible_friend_ids',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _locationMeta = const VerificationMeta(
    'location',
  );
  @override
  late final GeneratedColumn<String> location = GeneratedColumn<String>(
    'location',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _pointsMeta = const VerificationMeta('points');
  @override
  late final GeneratedColumn<int> points = GeneratedColumn<int>(
    'points',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _coverIndexMeta = const VerificationMeta(
    'coverIndex',
  );
  @override
  late final GeneratedColumn<int> coverIndex = GeneratedColumn<int>(
    'cover_index',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tempPostIdMeta = const VerificationMeta(
    'tempPostId',
  );
  @override
  late final GeneratedColumn<String> tempPostId = GeneratedColumn<String>(
    'temp_post_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _attachmentIdsMeta = const VerificationMeta(
    'attachmentIds',
  );
  @override
  late final GeneratedColumn<String> attachmentIds = GeneratedColumn<String>(
    'attachment_ids',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _carouselIdsMeta = const VerificationMeta(
    'carouselIds',
  );
  @override
  late final GeneratedColumn<String> carouselIds = GeneratedColumn<String>(
    'carousel_ids',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _createdAtMillisMeta = const VerificationMeta(
    'createdAtMillis',
  );
  @override
  late final GeneratedColumn<int> createdAtMillis = GeneratedColumn<int>(
    'created_at_millis',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMillisMeta = const VerificationMeta(
    'updatedAtMillis',
  );
  @override
  late final GeneratedColumn<int> updatedAtMillis = GeneratedColumn<int>(
    'updated_at_millis',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    title,
    content,
    visibility,
    visibleFriendIds,
    location,
    points,
    coverIndex,
    tempPostId,
    attachmentIds,
    carouselIds,
    createdAtMillis,
    updatedAtMillis,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'drafts';
  @override
  VerificationContext validateIntegrity(
    Insertable<DraftRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    }
    if (data.containsKey('content')) {
      context.handle(
        _contentMeta,
        content.isAcceptableOrUnknown(data['content']!, _contentMeta),
      );
    }
    if (data.containsKey('visibility')) {
      context.handle(
        _visibilityMeta,
        visibility.isAcceptableOrUnknown(data['visibility']!, _visibilityMeta),
      );
    }
    if (data.containsKey('visible_friend_ids')) {
      context.handle(
        _visibleFriendIdsMeta,
        visibleFriendIds.isAcceptableOrUnknown(
          data['visible_friend_ids']!,
          _visibleFriendIdsMeta,
        ),
      );
    }
    if (data.containsKey('location')) {
      context.handle(
        _locationMeta,
        location.isAcceptableOrUnknown(data['location']!, _locationMeta),
      );
    }
    if (data.containsKey('points')) {
      context.handle(
        _pointsMeta,
        points.isAcceptableOrUnknown(data['points']!, _pointsMeta),
      );
    }
    if (data.containsKey('cover_index')) {
      context.handle(
        _coverIndexMeta,
        coverIndex.isAcceptableOrUnknown(data['cover_index']!, _coverIndexMeta),
      );
    }
    if (data.containsKey('temp_post_id')) {
      context.handle(
        _tempPostIdMeta,
        tempPostId.isAcceptableOrUnknown(
          data['temp_post_id']!,
          _tempPostIdMeta,
        ),
      );
    }
    if (data.containsKey('attachment_ids')) {
      context.handle(
        _attachmentIdsMeta,
        attachmentIds.isAcceptableOrUnknown(
          data['attachment_ids']!,
          _attachmentIdsMeta,
        ),
      );
    }
    if (data.containsKey('carousel_ids')) {
      context.handle(
        _carouselIdsMeta,
        carouselIds.isAcceptableOrUnknown(
          data['carousel_ids']!,
          _carouselIdsMeta,
        ),
      );
    }
    if (data.containsKey('created_at_millis')) {
      context.handle(
        _createdAtMillisMeta,
        createdAtMillis.isAcceptableOrUnknown(
          data['created_at_millis']!,
          _createdAtMillisMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtMillisMeta);
    }
    if (data.containsKey('updated_at_millis')) {
      context.handle(
        _updatedAtMillisMeta,
        updatedAtMillis.isAcceptableOrUnknown(
          data['updated_at_millis']!,
          _updatedAtMillisMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMillisMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DraftRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DraftRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      content: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}content'],
      )!,
      visibility: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}visibility'],
      )!,
      visibleFriendIds: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}visible_friend_ids'],
      )!,
      location: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}location'],
      ),
      points: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}points'],
      ),
      coverIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}cover_index'],
      ),
      tempPostId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}temp_post_id'],
      ),
      attachmentIds: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}attachment_ids'],
      )!,
      carouselIds: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}carousel_ids'],
      )!,
      createdAtMillis: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_millis'],
      )!,
      updatedAtMillis: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at_millis'],
      )!,
    );
  }

  @override
  $DraftsTable createAlias(String alias) {
    return $DraftsTable(attachedDatabase, alias);
  }
}

class DraftRow extends DataClass implements Insertable<DraftRow> {
  /// 草稿 ID（主键，自增）
  final int id;

  /// 标题
  final String title;

  /// 正文（含话题）
  final String content;

  /// 可见性（public/friends/private）
  final String visibility;

  /// 可见好友ID列表（JSON 数组字符串）
  final String visibleFriendIds;

  /// 位置
  final String? location;

  /// 积分
  final int? points;

  /// 封面索引
  final int? coverIndex;

  /// 临时帖子ID（用于关联已上传的附件）
  final String? tempPostId;

  /// 附件ID列表（JSON 数组字符串，文件类型）
  final String attachmentIds;

  /// 轮播图ID列表（JSON 数组字符串，图片/视频类型）
  final String carouselIds;

  /// 创建时间戳（毫秒）
  final int createdAtMillis;

  /// 更新时间戳（毫秒）
  final int updatedAtMillis;
  const DraftRow({
    required this.id,
    required this.title,
    required this.content,
    required this.visibility,
    required this.visibleFriendIds,
    this.location,
    this.points,
    this.coverIndex,
    this.tempPostId,
    required this.attachmentIds,
    required this.carouselIds,
    required this.createdAtMillis,
    required this.updatedAtMillis,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['title'] = Variable<String>(title);
    map['content'] = Variable<String>(content);
    map['visibility'] = Variable<String>(visibility);
    map['visible_friend_ids'] = Variable<String>(visibleFriendIds);
    if (!nullToAbsent || location != null) {
      map['location'] = Variable<String>(location);
    }
    if (!nullToAbsent || points != null) {
      map['points'] = Variable<int>(points);
    }
    if (!nullToAbsent || coverIndex != null) {
      map['cover_index'] = Variable<int>(coverIndex);
    }
    if (!nullToAbsent || tempPostId != null) {
      map['temp_post_id'] = Variable<String>(tempPostId);
    }
    map['attachment_ids'] = Variable<String>(attachmentIds);
    map['carousel_ids'] = Variable<String>(carouselIds);
    map['created_at_millis'] = Variable<int>(createdAtMillis);
    map['updated_at_millis'] = Variable<int>(updatedAtMillis);
    return map;
  }

  DraftsCompanion toCompanion(bool nullToAbsent) {
    return DraftsCompanion(
      id: Value(id),
      title: Value(title),
      content: Value(content),
      visibility: Value(visibility),
      visibleFriendIds: Value(visibleFriendIds),
      location: location == null && nullToAbsent
          ? const Value.absent()
          : Value(location),
      points: points == null && nullToAbsent
          ? const Value.absent()
          : Value(points),
      coverIndex: coverIndex == null && nullToAbsent
          ? const Value.absent()
          : Value(coverIndex),
      tempPostId: tempPostId == null && nullToAbsent
          ? const Value.absent()
          : Value(tempPostId),
      attachmentIds: Value(attachmentIds),
      carouselIds: Value(carouselIds),
      createdAtMillis: Value(createdAtMillis),
      updatedAtMillis: Value(updatedAtMillis),
    );
  }

  factory DraftRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DraftRow(
      id: serializer.fromJson<int>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      content: serializer.fromJson<String>(json['content']),
      visibility: serializer.fromJson<String>(json['visibility']),
      visibleFriendIds: serializer.fromJson<String>(json['visibleFriendIds']),
      location: serializer.fromJson<String?>(json['location']),
      points: serializer.fromJson<int?>(json['points']),
      coverIndex: serializer.fromJson<int?>(json['coverIndex']),
      tempPostId: serializer.fromJson<String?>(json['tempPostId']),
      attachmentIds: serializer.fromJson<String>(json['attachmentIds']),
      carouselIds: serializer.fromJson<String>(json['carouselIds']),
      createdAtMillis: serializer.fromJson<int>(json['createdAtMillis']),
      updatedAtMillis: serializer.fromJson<int>(json['updatedAtMillis']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'title': serializer.toJson<String>(title),
      'content': serializer.toJson<String>(content),
      'visibility': serializer.toJson<String>(visibility),
      'visibleFriendIds': serializer.toJson<String>(visibleFriendIds),
      'location': serializer.toJson<String?>(location),
      'points': serializer.toJson<int?>(points),
      'coverIndex': serializer.toJson<int?>(coverIndex),
      'tempPostId': serializer.toJson<String?>(tempPostId),
      'attachmentIds': serializer.toJson<String>(attachmentIds),
      'carouselIds': serializer.toJson<String>(carouselIds),
      'createdAtMillis': serializer.toJson<int>(createdAtMillis),
      'updatedAtMillis': serializer.toJson<int>(updatedAtMillis),
    };
  }

  DraftRow copyWith({
    int? id,
    String? title,
    String? content,
    String? visibility,
    String? visibleFriendIds,
    Value<String?> location = const Value.absent(),
    Value<int?> points = const Value.absent(),
    Value<int?> coverIndex = const Value.absent(),
    Value<String?> tempPostId = const Value.absent(),
    String? attachmentIds,
    String? carouselIds,
    int? createdAtMillis,
    int? updatedAtMillis,
  }) => DraftRow(
    id: id ?? this.id,
    title: title ?? this.title,
    content: content ?? this.content,
    visibility: visibility ?? this.visibility,
    visibleFriendIds: visibleFriendIds ?? this.visibleFriendIds,
    location: location.present ? location.value : this.location,
    points: points.present ? points.value : this.points,
    coverIndex: coverIndex.present ? coverIndex.value : this.coverIndex,
    tempPostId: tempPostId.present ? tempPostId.value : this.tempPostId,
    attachmentIds: attachmentIds ?? this.attachmentIds,
    carouselIds: carouselIds ?? this.carouselIds,
    createdAtMillis: createdAtMillis ?? this.createdAtMillis,
    updatedAtMillis: updatedAtMillis ?? this.updatedAtMillis,
  );
  DraftRow copyWithCompanion(DraftsCompanion data) {
    return DraftRow(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      content: data.content.present ? data.content.value : this.content,
      visibility: data.visibility.present
          ? data.visibility.value
          : this.visibility,
      visibleFriendIds: data.visibleFriendIds.present
          ? data.visibleFriendIds.value
          : this.visibleFriendIds,
      location: data.location.present ? data.location.value : this.location,
      points: data.points.present ? data.points.value : this.points,
      coverIndex: data.coverIndex.present
          ? data.coverIndex.value
          : this.coverIndex,
      tempPostId: data.tempPostId.present
          ? data.tempPostId.value
          : this.tempPostId,
      attachmentIds: data.attachmentIds.present
          ? data.attachmentIds.value
          : this.attachmentIds,
      carouselIds: data.carouselIds.present
          ? data.carouselIds.value
          : this.carouselIds,
      createdAtMillis: data.createdAtMillis.present
          ? data.createdAtMillis.value
          : this.createdAtMillis,
      updatedAtMillis: data.updatedAtMillis.present
          ? data.updatedAtMillis.value
          : this.updatedAtMillis,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DraftRow(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('content: $content, ')
          ..write('visibility: $visibility, ')
          ..write('visibleFriendIds: $visibleFriendIds, ')
          ..write('location: $location, ')
          ..write('points: $points, ')
          ..write('coverIndex: $coverIndex, ')
          ..write('tempPostId: $tempPostId, ')
          ..write('attachmentIds: $attachmentIds, ')
          ..write('carouselIds: $carouselIds, ')
          ..write('createdAtMillis: $createdAtMillis, ')
          ..write('updatedAtMillis: $updatedAtMillis')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    title,
    content,
    visibility,
    visibleFriendIds,
    location,
    points,
    coverIndex,
    tempPostId,
    attachmentIds,
    carouselIds,
    createdAtMillis,
    updatedAtMillis,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DraftRow &&
          other.id == this.id &&
          other.title == this.title &&
          other.content == this.content &&
          other.visibility == this.visibility &&
          other.visibleFriendIds == this.visibleFriendIds &&
          other.location == this.location &&
          other.points == this.points &&
          other.coverIndex == this.coverIndex &&
          other.tempPostId == this.tempPostId &&
          other.attachmentIds == this.attachmentIds &&
          other.carouselIds == this.carouselIds &&
          other.createdAtMillis == this.createdAtMillis &&
          other.updatedAtMillis == this.updatedAtMillis);
}

class DraftsCompanion extends UpdateCompanion<DraftRow> {
  final Value<int> id;
  final Value<String> title;
  final Value<String> content;
  final Value<String> visibility;
  final Value<String> visibleFriendIds;
  final Value<String?> location;
  final Value<int?> points;
  final Value<int?> coverIndex;
  final Value<String?> tempPostId;
  final Value<String> attachmentIds;
  final Value<String> carouselIds;
  final Value<int> createdAtMillis;
  final Value<int> updatedAtMillis;
  const DraftsCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.content = const Value.absent(),
    this.visibility = const Value.absent(),
    this.visibleFriendIds = const Value.absent(),
    this.location = const Value.absent(),
    this.points = const Value.absent(),
    this.coverIndex = const Value.absent(),
    this.tempPostId = const Value.absent(),
    this.attachmentIds = const Value.absent(),
    this.carouselIds = const Value.absent(),
    this.createdAtMillis = const Value.absent(),
    this.updatedAtMillis = const Value.absent(),
  });
  DraftsCompanion.insert({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.content = const Value.absent(),
    this.visibility = const Value.absent(),
    this.visibleFriendIds = const Value.absent(),
    this.location = const Value.absent(),
    this.points = const Value.absent(),
    this.coverIndex = const Value.absent(),
    this.tempPostId = const Value.absent(),
    this.attachmentIds = const Value.absent(),
    this.carouselIds = const Value.absent(),
    required int createdAtMillis,
    required int updatedAtMillis,
  }) : createdAtMillis = Value(createdAtMillis),
       updatedAtMillis = Value(updatedAtMillis);
  static Insertable<DraftRow> custom({
    Expression<int>? id,
    Expression<String>? title,
    Expression<String>? content,
    Expression<String>? visibility,
    Expression<String>? visibleFriendIds,
    Expression<String>? location,
    Expression<int>? points,
    Expression<int>? coverIndex,
    Expression<String>? tempPostId,
    Expression<String>? attachmentIds,
    Expression<String>? carouselIds,
    Expression<int>? createdAtMillis,
    Expression<int>? updatedAtMillis,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (content != null) 'content': content,
      if (visibility != null) 'visibility': visibility,
      if (visibleFriendIds != null) 'visible_friend_ids': visibleFriendIds,
      if (location != null) 'location': location,
      if (points != null) 'points': points,
      if (coverIndex != null) 'cover_index': coverIndex,
      if (tempPostId != null) 'temp_post_id': tempPostId,
      if (attachmentIds != null) 'attachment_ids': attachmentIds,
      if (carouselIds != null) 'carousel_ids': carouselIds,
      if (createdAtMillis != null) 'created_at_millis': createdAtMillis,
      if (updatedAtMillis != null) 'updated_at_millis': updatedAtMillis,
    });
  }

  DraftsCompanion copyWith({
    Value<int>? id,
    Value<String>? title,
    Value<String>? content,
    Value<String>? visibility,
    Value<String>? visibleFriendIds,
    Value<String?>? location,
    Value<int?>? points,
    Value<int?>? coverIndex,
    Value<String?>? tempPostId,
    Value<String>? attachmentIds,
    Value<String>? carouselIds,
    Value<int>? createdAtMillis,
    Value<int>? updatedAtMillis,
  }) {
    return DraftsCompanion(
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
      createdAtMillis: createdAtMillis ?? this.createdAtMillis,
      updatedAtMillis: updatedAtMillis ?? this.updatedAtMillis,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (content.present) {
      map['content'] = Variable<String>(content.value);
    }
    if (visibility.present) {
      map['visibility'] = Variable<String>(visibility.value);
    }
    if (visibleFriendIds.present) {
      map['visible_friend_ids'] = Variable<String>(visibleFriendIds.value);
    }
    if (location.present) {
      map['location'] = Variable<String>(location.value);
    }
    if (points.present) {
      map['points'] = Variable<int>(points.value);
    }
    if (coverIndex.present) {
      map['cover_index'] = Variable<int>(coverIndex.value);
    }
    if (tempPostId.present) {
      map['temp_post_id'] = Variable<String>(tempPostId.value);
    }
    if (attachmentIds.present) {
      map['attachment_ids'] = Variable<String>(attachmentIds.value);
    }
    if (carouselIds.present) {
      map['carousel_ids'] = Variable<String>(carouselIds.value);
    }
    if (createdAtMillis.present) {
      map['created_at_millis'] = Variable<int>(createdAtMillis.value);
    }
    if (updatedAtMillis.present) {
      map['updated_at_millis'] = Variable<int>(updatedAtMillis.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DraftsCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('content: $content, ')
          ..write('visibility: $visibility, ')
          ..write('visibleFriendIds: $visibleFriendIds, ')
          ..write('location: $location, ')
          ..write('points: $points, ')
          ..write('coverIndex: $coverIndex, ')
          ..write('tempPostId: $tempPostId, ')
          ..write('attachmentIds: $attachmentIds, ')
          ..write('carouselIds: $carouselIds, ')
          ..write('createdAtMillis: $createdAtMillis, ')
          ..write('updatedAtMillis: $updatedAtMillis')
          ..write(')'))
        .toString();
  }
}

class $DraftMediaTable extends DraftMedia
    with TableInfo<$DraftMediaTable, DraftMediaRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DraftMediaTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _draftIdMeta = const VerificationMeta(
    'draftId',
  );
  @override
  late final GeneratedColumn<int> draftId = GeneratedColumn<int>(
    'draft_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES drafts (id)',
    ),
  );
  static const VerificationMeta _mediaTypeMeta = const VerificationMeta(
    'mediaType',
  );
  @override
  late final GeneratedColumn<String> mediaType = GeneratedColumn<String>(
    'media_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nasPathMeta = const VerificationMeta(
    'nasPath',
  );
  @override
  late final GeneratedColumn<String> nasPath = GeneratedColumn<String>(
    'nas_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _storageUuidMeta = const VerificationMeta(
    'storageUuid',
  );
  @override
  late final GeneratedColumn<String> storageUuid = GeneratedColumn<String>(
    'storage_uuid',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fileNameMeta = const VerificationMeta(
    'fileName',
  );
  @override
  late final GeneratedColumn<String> fileName = GeneratedColumn<String>(
    'file_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fileTypeMeta = const VerificationMeta(
    'fileType',
  );
  @override
  late final GeneratedColumn<String> fileType = GeneratedColumn<String>(
    'file_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _thumbnailPathMeta = const VerificationMeta(
    'thumbnailPath',
  );
  @override
  late final GeneratedColumn<String> thumbnailPath = GeneratedColumn<String>(
    'thumbnail_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _originalPathMeta = const VerificationMeta(
    'originalPath',
  );
  @override
  late final GeneratedColumn<String> originalPath = GeneratedColumn<String>(
    'original_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _widthMeta = const VerificationMeta('width');
  @override
  late final GeneratedColumn<int> width = GeneratedColumn<int>(
    'width',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _heightMeta = const VerificationMeta('height');
  @override
  late final GeneratedColumn<int> height = GeneratedColumn<int>(
    'height',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _durationMeta = const VerificationMeta(
    'duration',
  );
  @override
  late final GeneratedColumn<int> duration = GeneratedColumn<int>(
    'duration',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fileSizeMeta = const VerificationMeta(
    'fileSize',
  );
  @override
  late final GeneratedColumn<int> fileSize = GeneratedColumn<int>(
    'file_size',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _attachmentIdMeta = const VerificationMeta(
    'attachmentId',
  );
  @override
  late final GeneratedColumn<int> attachmentId = GeneratedColumn<int>(
    'attachment_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _usageMeta = const VerificationMeta('usage');
  @override
  late final GeneratedColumn<String> usage = GeneratedColumn<String>(
    'usage',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('carousel'),
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('nas'),
  );
  static const VerificationMeta _fileUuidNameMeta = const VerificationMeta(
    'fileUuidName',
  );
  @override
  late final GeneratedColumn<String> fileUuidName = GeneratedColumn<String>(
    'file_uuid_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _localFilePathMeta = const VerificationMeta(
    'localFilePath',
  );
  @override
  late final GeneratedColumn<String> localFilePath = GeneratedColumn<String>(
    'local_file_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _hasUploadErrorMeta = const VerificationMeta(
    'hasUploadError',
  );
  @override
  late final GeneratedColumn<bool> hasUploadError = GeneratedColumn<bool>(
    'has_upload_error',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("has_upload_error" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    draftId,
    mediaType,
    nasPath,
    storageUuid,
    fileName,
    fileType,
    thumbnailPath,
    originalPath,
    width,
    height,
    duration,
    fileSize,
    sortOrder,
    attachmentId,
    usage,
    source,
    fileUuidName,
    localFilePath,
    hasUploadError,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'draft_media';
  @override
  VerificationContext validateIntegrity(
    Insertable<DraftMediaRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('draft_id')) {
      context.handle(
        _draftIdMeta,
        draftId.isAcceptableOrUnknown(data['draft_id']!, _draftIdMeta),
      );
    } else if (isInserting) {
      context.missing(_draftIdMeta);
    }
    if (data.containsKey('media_type')) {
      context.handle(
        _mediaTypeMeta,
        mediaType.isAcceptableOrUnknown(data['media_type']!, _mediaTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_mediaTypeMeta);
    }
    if (data.containsKey('nas_path')) {
      context.handle(
        _nasPathMeta,
        nasPath.isAcceptableOrUnknown(data['nas_path']!, _nasPathMeta),
      );
    } else if (isInserting) {
      context.missing(_nasPathMeta);
    }
    if (data.containsKey('storage_uuid')) {
      context.handle(
        _storageUuidMeta,
        storageUuid.isAcceptableOrUnknown(
          data['storage_uuid']!,
          _storageUuidMeta,
        ),
      );
    }
    if (data.containsKey('file_name')) {
      context.handle(
        _fileNameMeta,
        fileName.isAcceptableOrUnknown(data['file_name']!, _fileNameMeta),
      );
    } else if (isInserting) {
      context.missing(_fileNameMeta);
    }
    if (data.containsKey('file_type')) {
      context.handle(
        _fileTypeMeta,
        fileType.isAcceptableOrUnknown(data['file_type']!, _fileTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_fileTypeMeta);
    }
    if (data.containsKey('thumbnail_path')) {
      context.handle(
        _thumbnailPathMeta,
        thumbnailPath.isAcceptableOrUnknown(
          data['thumbnail_path']!,
          _thumbnailPathMeta,
        ),
      );
    }
    if (data.containsKey('original_path')) {
      context.handle(
        _originalPathMeta,
        originalPath.isAcceptableOrUnknown(
          data['original_path']!,
          _originalPathMeta,
        ),
      );
    }
    if (data.containsKey('width')) {
      context.handle(
        _widthMeta,
        width.isAcceptableOrUnknown(data['width']!, _widthMeta),
      );
    }
    if (data.containsKey('height')) {
      context.handle(
        _heightMeta,
        height.isAcceptableOrUnknown(data['height']!, _heightMeta),
      );
    }
    if (data.containsKey('duration')) {
      context.handle(
        _durationMeta,
        duration.isAcceptableOrUnknown(data['duration']!, _durationMeta),
      );
    }
    if (data.containsKey('file_size')) {
      context.handle(
        _fileSizeMeta,
        fileSize.isAcceptableOrUnknown(data['file_size']!, _fileSizeMeta),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    if (data.containsKey('attachment_id')) {
      context.handle(
        _attachmentIdMeta,
        attachmentId.isAcceptableOrUnknown(
          data['attachment_id']!,
          _attachmentIdMeta,
        ),
      );
    }
    if (data.containsKey('usage')) {
      context.handle(
        _usageMeta,
        usage.isAcceptableOrUnknown(data['usage']!, _usageMeta),
      );
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    }
    if (data.containsKey('file_uuid_name')) {
      context.handle(
        _fileUuidNameMeta,
        fileUuidName.isAcceptableOrUnknown(
          data['file_uuid_name']!,
          _fileUuidNameMeta,
        ),
      );
    }
    if (data.containsKey('local_file_path')) {
      context.handle(
        _localFilePathMeta,
        localFilePath.isAcceptableOrUnknown(
          data['local_file_path']!,
          _localFilePathMeta,
        ),
      );
    }
    if (data.containsKey('has_upload_error')) {
      context.handle(
        _hasUploadErrorMeta,
        hasUploadError.isAcceptableOrUnknown(
          data['has_upload_error']!,
          _hasUploadErrorMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DraftMediaRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DraftMediaRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      draftId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}draft_id'],
      )!,
      mediaType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}media_type'],
      )!,
      nasPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nas_path'],
      )!,
      storageUuid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}storage_uuid'],
      ),
      fileName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_name'],
      )!,
      fileType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_type'],
      )!,
      thumbnailPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}thumbnail_path'],
      ),
      originalPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}original_path'],
      ),
      width: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}width'],
      ),
      height: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}height'],
      ),
      duration: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}duration'],
      ),
      fileSize: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}file_size'],
      ),
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      attachmentId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}attachment_id'],
      ),
      usage: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}usage'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      fileUuidName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_uuid_name'],
      ),
      localFilePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}local_file_path'],
      ),
      hasUploadError: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}has_upload_error'],
      )!,
    );
  }

  @override
  $DraftMediaTable createAlias(String alias) {
    return $DraftMediaTable(attachedDatabase, alias);
  }
}

class DraftMediaRow extends DataClass implements Insertable<DraftMediaRow> {
  /// 媒体 ID（主键，自增）
  final int id;

  /// 外键，关联 drafts.id
  final int draftId;

  /// 媒体类型（image/video/document）
  final String mediaType;

  /// NAS 上的文件路径
  final String nasPath;
  final String? storageUuid;

  /// 文件名
  final String fileName;

  /// 文件类型（MIME 或自定义格式如 JPEGImage）
  final String fileType;

  /// 沙盒中的缩略图路径
  final String? thumbnailPath;

  /// 原始 NAS 路径（用于恢复）
  final String? originalPath;

  /// 宽度（像素）
  final int? width;

  /// 高度（像素）
  final int? height;

  /// 视频时长（秒）
  final int? duration;

  /// 文件大小（字节）
  final int? fileSize;

  /// 排序顺序
  final int sortOrder;

  /// 附件ID（后端返回的）
  final int? attachmentId;

  /// 用途类型（carousel=轮播图, attach=附件）
  final String usage;
  final String source;
  final String? fileUuidName;
  final String? localFilePath;
  final bool hasUploadError;
  const DraftMediaRow({
    required this.id,
    required this.draftId,
    required this.mediaType,
    required this.nasPath,
    this.storageUuid,
    required this.fileName,
    required this.fileType,
    this.thumbnailPath,
    this.originalPath,
    this.width,
    this.height,
    this.duration,
    this.fileSize,
    required this.sortOrder,
    this.attachmentId,
    required this.usage,
    required this.source,
    this.fileUuidName,
    this.localFilePath,
    required this.hasUploadError,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['draft_id'] = Variable<int>(draftId);
    map['media_type'] = Variable<String>(mediaType);
    map['nas_path'] = Variable<String>(nasPath);
    if (!nullToAbsent || storageUuid != null) {
      map['storage_uuid'] = Variable<String>(storageUuid);
    }
    map['file_name'] = Variable<String>(fileName);
    map['file_type'] = Variable<String>(fileType);
    if (!nullToAbsent || thumbnailPath != null) {
      map['thumbnail_path'] = Variable<String>(thumbnailPath);
    }
    if (!nullToAbsent || originalPath != null) {
      map['original_path'] = Variable<String>(originalPath);
    }
    if (!nullToAbsent || width != null) {
      map['width'] = Variable<int>(width);
    }
    if (!nullToAbsent || height != null) {
      map['height'] = Variable<int>(height);
    }
    if (!nullToAbsent || duration != null) {
      map['duration'] = Variable<int>(duration);
    }
    if (!nullToAbsent || fileSize != null) {
      map['file_size'] = Variable<int>(fileSize);
    }
    map['sort_order'] = Variable<int>(sortOrder);
    if (!nullToAbsent || attachmentId != null) {
      map['attachment_id'] = Variable<int>(attachmentId);
    }
    map['usage'] = Variable<String>(usage);
    map['source'] = Variable<String>(source);
    if (!nullToAbsent || fileUuidName != null) {
      map['file_uuid_name'] = Variable<String>(fileUuidName);
    }
    if (!nullToAbsent || localFilePath != null) {
      map['local_file_path'] = Variable<String>(localFilePath);
    }
    map['has_upload_error'] = Variable<bool>(hasUploadError);
    return map;
  }

  DraftMediaCompanion toCompanion(bool nullToAbsent) {
    return DraftMediaCompanion(
      id: Value(id),
      draftId: Value(draftId),
      mediaType: Value(mediaType),
      nasPath: Value(nasPath),
      storageUuid: storageUuid == null && nullToAbsent
          ? const Value.absent()
          : Value(storageUuid),
      fileName: Value(fileName),
      fileType: Value(fileType),
      thumbnailPath: thumbnailPath == null && nullToAbsent
          ? const Value.absent()
          : Value(thumbnailPath),
      originalPath: originalPath == null && nullToAbsent
          ? const Value.absent()
          : Value(originalPath),
      width: width == null && nullToAbsent
          ? const Value.absent()
          : Value(width),
      height: height == null && nullToAbsent
          ? const Value.absent()
          : Value(height),
      duration: duration == null && nullToAbsent
          ? const Value.absent()
          : Value(duration),
      fileSize: fileSize == null && nullToAbsent
          ? const Value.absent()
          : Value(fileSize),
      sortOrder: Value(sortOrder),
      attachmentId: attachmentId == null && nullToAbsent
          ? const Value.absent()
          : Value(attachmentId),
      usage: Value(usage),
      source: Value(source),
      fileUuidName: fileUuidName == null && nullToAbsent
          ? const Value.absent()
          : Value(fileUuidName),
      localFilePath: localFilePath == null && nullToAbsent
          ? const Value.absent()
          : Value(localFilePath),
      hasUploadError: Value(hasUploadError),
    );
  }

  factory DraftMediaRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DraftMediaRow(
      id: serializer.fromJson<int>(json['id']),
      draftId: serializer.fromJson<int>(json['draftId']),
      mediaType: serializer.fromJson<String>(json['mediaType']),
      nasPath: serializer.fromJson<String>(json['nasPath']),
      storageUuid: serializer.fromJson<String?>(json['storageUuid']),
      fileName: serializer.fromJson<String>(json['fileName']),
      fileType: serializer.fromJson<String>(json['fileType']),
      thumbnailPath: serializer.fromJson<String?>(json['thumbnailPath']),
      originalPath: serializer.fromJson<String?>(json['originalPath']),
      width: serializer.fromJson<int?>(json['width']),
      height: serializer.fromJson<int?>(json['height']),
      duration: serializer.fromJson<int?>(json['duration']),
      fileSize: serializer.fromJson<int?>(json['fileSize']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      attachmentId: serializer.fromJson<int?>(json['attachmentId']),
      usage: serializer.fromJson<String>(json['usage']),
      source: serializer.fromJson<String>(json['source']),
      fileUuidName: serializer.fromJson<String?>(json['fileUuidName']),
      localFilePath: serializer.fromJson<String?>(json['localFilePath']),
      hasUploadError: serializer.fromJson<bool>(json['hasUploadError']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'draftId': serializer.toJson<int>(draftId),
      'mediaType': serializer.toJson<String>(mediaType),
      'nasPath': serializer.toJson<String>(nasPath),
      'storageUuid': serializer.toJson<String?>(storageUuid),
      'fileName': serializer.toJson<String>(fileName),
      'fileType': serializer.toJson<String>(fileType),
      'thumbnailPath': serializer.toJson<String?>(thumbnailPath),
      'originalPath': serializer.toJson<String?>(originalPath),
      'width': serializer.toJson<int?>(width),
      'height': serializer.toJson<int?>(height),
      'duration': serializer.toJson<int?>(duration),
      'fileSize': serializer.toJson<int?>(fileSize),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'attachmentId': serializer.toJson<int?>(attachmentId),
      'usage': serializer.toJson<String>(usage),
      'source': serializer.toJson<String>(source),
      'fileUuidName': serializer.toJson<String?>(fileUuidName),
      'localFilePath': serializer.toJson<String?>(localFilePath),
      'hasUploadError': serializer.toJson<bool>(hasUploadError),
    };
  }

  DraftMediaRow copyWith({
    int? id,
    int? draftId,
    String? mediaType,
    String? nasPath,
    Value<String?> storageUuid = const Value.absent(),
    String? fileName,
    String? fileType,
    Value<String?> thumbnailPath = const Value.absent(),
    Value<String?> originalPath = const Value.absent(),
    Value<int?> width = const Value.absent(),
    Value<int?> height = const Value.absent(),
    Value<int?> duration = const Value.absent(),
    Value<int?> fileSize = const Value.absent(),
    int? sortOrder,
    Value<int?> attachmentId = const Value.absent(),
    String? usage,
    String? source,
    Value<String?> fileUuidName = const Value.absent(),
    Value<String?> localFilePath = const Value.absent(),
    bool? hasUploadError,
  }) => DraftMediaRow(
    id: id ?? this.id,
    draftId: draftId ?? this.draftId,
    mediaType: mediaType ?? this.mediaType,
    nasPath: nasPath ?? this.nasPath,
    storageUuid: storageUuid.present ? storageUuid.value : this.storageUuid,
    fileName: fileName ?? this.fileName,
    fileType: fileType ?? this.fileType,
    thumbnailPath: thumbnailPath.present
        ? thumbnailPath.value
        : this.thumbnailPath,
    originalPath: originalPath.present ? originalPath.value : this.originalPath,
    width: width.present ? width.value : this.width,
    height: height.present ? height.value : this.height,
    duration: duration.present ? duration.value : this.duration,
    fileSize: fileSize.present ? fileSize.value : this.fileSize,
    sortOrder: sortOrder ?? this.sortOrder,
    attachmentId: attachmentId.present ? attachmentId.value : this.attachmentId,
    usage: usage ?? this.usage,
    source: source ?? this.source,
    fileUuidName: fileUuidName.present ? fileUuidName.value : this.fileUuidName,
    localFilePath: localFilePath.present
        ? localFilePath.value
        : this.localFilePath,
    hasUploadError: hasUploadError ?? this.hasUploadError,
  );
  DraftMediaRow copyWithCompanion(DraftMediaCompanion data) {
    return DraftMediaRow(
      id: data.id.present ? data.id.value : this.id,
      draftId: data.draftId.present ? data.draftId.value : this.draftId,
      mediaType: data.mediaType.present ? data.mediaType.value : this.mediaType,
      nasPath: data.nasPath.present ? data.nasPath.value : this.nasPath,
      storageUuid: data.storageUuid.present
          ? data.storageUuid.value
          : this.storageUuid,
      fileName: data.fileName.present ? data.fileName.value : this.fileName,
      fileType: data.fileType.present ? data.fileType.value : this.fileType,
      thumbnailPath: data.thumbnailPath.present
          ? data.thumbnailPath.value
          : this.thumbnailPath,
      originalPath: data.originalPath.present
          ? data.originalPath.value
          : this.originalPath,
      width: data.width.present ? data.width.value : this.width,
      height: data.height.present ? data.height.value : this.height,
      duration: data.duration.present ? data.duration.value : this.duration,
      fileSize: data.fileSize.present ? data.fileSize.value : this.fileSize,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      attachmentId: data.attachmentId.present
          ? data.attachmentId.value
          : this.attachmentId,
      usage: data.usage.present ? data.usage.value : this.usage,
      source: data.source.present ? data.source.value : this.source,
      fileUuidName: data.fileUuidName.present
          ? data.fileUuidName.value
          : this.fileUuidName,
      localFilePath: data.localFilePath.present
          ? data.localFilePath.value
          : this.localFilePath,
      hasUploadError: data.hasUploadError.present
          ? data.hasUploadError.value
          : this.hasUploadError,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DraftMediaRow(')
          ..write('id: $id, ')
          ..write('draftId: $draftId, ')
          ..write('mediaType: $mediaType, ')
          ..write('nasPath: $nasPath, ')
          ..write('storageUuid: $storageUuid, ')
          ..write('fileName: $fileName, ')
          ..write('fileType: $fileType, ')
          ..write('thumbnailPath: $thumbnailPath, ')
          ..write('originalPath: $originalPath, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('duration: $duration, ')
          ..write('fileSize: $fileSize, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('attachmentId: $attachmentId, ')
          ..write('usage: $usage, ')
          ..write('source: $source, ')
          ..write('fileUuidName: $fileUuidName, ')
          ..write('localFilePath: $localFilePath, ')
          ..write('hasUploadError: $hasUploadError')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    draftId,
    mediaType,
    nasPath,
    storageUuid,
    fileName,
    fileType,
    thumbnailPath,
    originalPath,
    width,
    height,
    duration,
    fileSize,
    sortOrder,
    attachmentId,
    usage,
    source,
    fileUuidName,
    localFilePath,
    hasUploadError,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DraftMediaRow &&
          other.id == this.id &&
          other.draftId == this.draftId &&
          other.mediaType == this.mediaType &&
          other.nasPath == this.nasPath &&
          other.storageUuid == this.storageUuid &&
          other.fileName == this.fileName &&
          other.fileType == this.fileType &&
          other.thumbnailPath == this.thumbnailPath &&
          other.originalPath == this.originalPath &&
          other.width == this.width &&
          other.height == this.height &&
          other.duration == this.duration &&
          other.fileSize == this.fileSize &&
          other.sortOrder == this.sortOrder &&
          other.attachmentId == this.attachmentId &&
          other.usage == this.usage &&
          other.source == this.source &&
          other.fileUuidName == this.fileUuidName &&
          other.localFilePath == this.localFilePath &&
          other.hasUploadError == this.hasUploadError);
}

class DraftMediaCompanion extends UpdateCompanion<DraftMediaRow> {
  final Value<int> id;
  final Value<int> draftId;
  final Value<String> mediaType;
  final Value<String> nasPath;
  final Value<String?> storageUuid;
  final Value<String> fileName;
  final Value<String> fileType;
  final Value<String?> thumbnailPath;
  final Value<String?> originalPath;
  final Value<int?> width;
  final Value<int?> height;
  final Value<int?> duration;
  final Value<int?> fileSize;
  final Value<int> sortOrder;
  final Value<int?> attachmentId;
  final Value<String> usage;
  final Value<String> source;
  final Value<String?> fileUuidName;
  final Value<String?> localFilePath;
  final Value<bool> hasUploadError;
  const DraftMediaCompanion({
    this.id = const Value.absent(),
    this.draftId = const Value.absent(),
    this.mediaType = const Value.absent(),
    this.nasPath = const Value.absent(),
    this.storageUuid = const Value.absent(),
    this.fileName = const Value.absent(),
    this.fileType = const Value.absent(),
    this.thumbnailPath = const Value.absent(),
    this.originalPath = const Value.absent(),
    this.width = const Value.absent(),
    this.height = const Value.absent(),
    this.duration = const Value.absent(),
    this.fileSize = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.attachmentId = const Value.absent(),
    this.usage = const Value.absent(),
    this.source = const Value.absent(),
    this.fileUuidName = const Value.absent(),
    this.localFilePath = const Value.absent(),
    this.hasUploadError = const Value.absent(),
  });
  DraftMediaCompanion.insert({
    this.id = const Value.absent(),
    required int draftId,
    required String mediaType,
    required String nasPath,
    this.storageUuid = const Value.absent(),
    required String fileName,
    required String fileType,
    this.thumbnailPath = const Value.absent(),
    this.originalPath = const Value.absent(),
    this.width = const Value.absent(),
    this.height = const Value.absent(),
    this.duration = const Value.absent(),
    this.fileSize = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.attachmentId = const Value.absent(),
    this.usage = const Value.absent(),
    this.source = const Value.absent(),
    this.fileUuidName = const Value.absent(),
    this.localFilePath = const Value.absent(),
    this.hasUploadError = const Value.absent(),
  }) : draftId = Value(draftId),
       mediaType = Value(mediaType),
       nasPath = Value(nasPath),
       fileName = Value(fileName),
       fileType = Value(fileType);
  static Insertable<DraftMediaRow> custom({
    Expression<int>? id,
    Expression<int>? draftId,
    Expression<String>? mediaType,
    Expression<String>? nasPath,
    Expression<String>? storageUuid,
    Expression<String>? fileName,
    Expression<String>? fileType,
    Expression<String>? thumbnailPath,
    Expression<String>? originalPath,
    Expression<int>? width,
    Expression<int>? height,
    Expression<int>? duration,
    Expression<int>? fileSize,
    Expression<int>? sortOrder,
    Expression<int>? attachmentId,
    Expression<String>? usage,
    Expression<String>? source,
    Expression<String>? fileUuidName,
    Expression<String>? localFilePath,
    Expression<bool>? hasUploadError,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (draftId != null) 'draft_id': draftId,
      if (mediaType != null) 'media_type': mediaType,
      if (nasPath != null) 'nas_path': nasPath,
      if (storageUuid != null) 'storage_uuid': storageUuid,
      if (fileName != null) 'file_name': fileName,
      if (fileType != null) 'file_type': fileType,
      if (thumbnailPath != null) 'thumbnail_path': thumbnailPath,
      if (originalPath != null) 'original_path': originalPath,
      if (width != null) 'width': width,
      if (height != null) 'height': height,
      if (duration != null) 'duration': duration,
      if (fileSize != null) 'file_size': fileSize,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (attachmentId != null) 'attachment_id': attachmentId,
      if (usage != null) 'usage': usage,
      if (source != null) 'source': source,
      if (fileUuidName != null) 'file_uuid_name': fileUuidName,
      if (localFilePath != null) 'local_file_path': localFilePath,
      if (hasUploadError != null) 'has_upload_error': hasUploadError,
    });
  }

  DraftMediaCompanion copyWith({
    Value<int>? id,
    Value<int>? draftId,
    Value<String>? mediaType,
    Value<String>? nasPath,
    Value<String?>? storageUuid,
    Value<String>? fileName,
    Value<String>? fileType,
    Value<String?>? thumbnailPath,
    Value<String?>? originalPath,
    Value<int?>? width,
    Value<int?>? height,
    Value<int?>? duration,
    Value<int?>? fileSize,
    Value<int>? sortOrder,
    Value<int?>? attachmentId,
    Value<String>? usage,
    Value<String>? source,
    Value<String?>? fileUuidName,
    Value<String?>? localFilePath,
    Value<bool>? hasUploadError,
  }) {
    return DraftMediaCompanion(
      id: id ?? this.id,
      draftId: draftId ?? this.draftId,
      mediaType: mediaType ?? this.mediaType,
      nasPath: nasPath ?? this.nasPath,
      storageUuid: storageUuid ?? this.storageUuid,
      fileName: fileName ?? this.fileName,
      fileType: fileType ?? this.fileType,
      thumbnailPath: thumbnailPath ?? this.thumbnailPath,
      originalPath: originalPath ?? this.originalPath,
      width: width ?? this.width,
      height: height ?? this.height,
      duration: duration ?? this.duration,
      fileSize: fileSize ?? this.fileSize,
      sortOrder: sortOrder ?? this.sortOrder,
      attachmentId: attachmentId ?? this.attachmentId,
      usage: usage ?? this.usage,
      source: source ?? this.source,
      fileUuidName: fileUuidName ?? this.fileUuidName,
      localFilePath: localFilePath ?? this.localFilePath,
      hasUploadError: hasUploadError ?? this.hasUploadError,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (draftId.present) {
      map['draft_id'] = Variable<int>(draftId.value);
    }
    if (mediaType.present) {
      map['media_type'] = Variable<String>(mediaType.value);
    }
    if (nasPath.present) {
      map['nas_path'] = Variable<String>(nasPath.value);
    }
    if (storageUuid.present) {
      map['storage_uuid'] = Variable<String>(storageUuid.value);
    }
    if (fileName.present) {
      map['file_name'] = Variable<String>(fileName.value);
    }
    if (fileType.present) {
      map['file_type'] = Variable<String>(fileType.value);
    }
    if (thumbnailPath.present) {
      map['thumbnail_path'] = Variable<String>(thumbnailPath.value);
    }
    if (originalPath.present) {
      map['original_path'] = Variable<String>(originalPath.value);
    }
    if (width.present) {
      map['width'] = Variable<int>(width.value);
    }
    if (height.present) {
      map['height'] = Variable<int>(height.value);
    }
    if (duration.present) {
      map['duration'] = Variable<int>(duration.value);
    }
    if (fileSize.present) {
      map['file_size'] = Variable<int>(fileSize.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (attachmentId.present) {
      map['attachment_id'] = Variable<int>(attachmentId.value);
    }
    if (usage.present) {
      map['usage'] = Variable<String>(usage.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (fileUuidName.present) {
      map['file_uuid_name'] = Variable<String>(fileUuidName.value);
    }
    if (localFilePath.present) {
      map['local_file_path'] = Variable<String>(localFilePath.value);
    }
    if (hasUploadError.present) {
      map['has_upload_error'] = Variable<bool>(hasUploadError.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DraftMediaCompanion(')
          ..write('id: $id, ')
          ..write('draftId: $draftId, ')
          ..write('mediaType: $mediaType, ')
          ..write('nasPath: $nasPath, ')
          ..write('storageUuid: $storageUuid, ')
          ..write('fileName: $fileName, ')
          ..write('fileType: $fileType, ')
          ..write('thumbnailPath: $thumbnailPath, ')
          ..write('originalPath: $originalPath, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('duration: $duration, ')
          ..write('fileSize: $fileSize, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('attachmentId: $attachmentId, ')
          ..write('usage: $usage, ')
          ..write('source: $source, ')
          ..write('fileUuidName: $fileUuidName, ')
          ..write('localFilePath: $localFilePath, ')
          ..write('hasUploadError: $hasUploadError')
          ..write(')'))
        .toString();
  }
}

abstract class _$DraftDatabase extends GeneratedDatabase {
  _$DraftDatabase(QueryExecutor e) : super(e);
  $DraftDatabaseManager get managers => $DraftDatabaseManager(this);
  late final $DraftsTable drafts = $DraftsTable(this);
  late final $DraftMediaTable draftMedia = $DraftMediaTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [drafts, draftMedia];
}

typedef $$DraftsTableCreateCompanionBuilder =
    DraftsCompanion Function({
      Value<int> id,
      Value<String> title,
      Value<String> content,
      Value<String> visibility,
      Value<String> visibleFriendIds,
      Value<String?> location,
      Value<int?> points,
      Value<int?> coverIndex,
      Value<String?> tempPostId,
      Value<String> attachmentIds,
      Value<String> carouselIds,
      required int createdAtMillis,
      required int updatedAtMillis,
    });
typedef $$DraftsTableUpdateCompanionBuilder =
    DraftsCompanion Function({
      Value<int> id,
      Value<String> title,
      Value<String> content,
      Value<String> visibility,
      Value<String> visibleFriendIds,
      Value<String?> location,
      Value<int?> points,
      Value<int?> coverIndex,
      Value<String?> tempPostId,
      Value<String> attachmentIds,
      Value<String> carouselIds,
      Value<int> createdAtMillis,
      Value<int> updatedAtMillis,
    });

final class $$DraftsTableReferences
    extends BaseReferences<_$DraftDatabase, $DraftsTable, DraftRow> {
  $$DraftsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$DraftMediaTable, List<DraftMediaRow>>
  _draftMediaRefsTable(_$DraftDatabase db) => MultiTypedResultKey.fromTable(
    db.draftMedia,
    aliasName: $_aliasNameGenerator(db.drafts.id, db.draftMedia.draftId),
  );

  $$DraftMediaTableProcessedTableManager get draftMediaRefs {
    final manager = $$DraftMediaTableTableManager(
      $_db,
      $_db.draftMedia,
    ).filter((f) => f.draftId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_draftMediaRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$DraftsTableFilterComposer
    extends Composer<_$DraftDatabase, $DraftsTable> {
  $$DraftsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get content => $composableBuilder(
    column: $table.content,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get visibility => $composableBuilder(
    column: $table.visibility,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get visibleFriendIds => $composableBuilder(
    column: $table.visibleFriendIds,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get location => $composableBuilder(
    column: $table.location,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get points => $composableBuilder(
    column: $table.points,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get coverIndex => $composableBuilder(
    column: $table.coverIndex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tempPostId => $composableBuilder(
    column: $table.tempPostId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get attachmentIds => $composableBuilder(
    column: $table.attachmentIds,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get carouselIds => $composableBuilder(
    column: $table.carouselIds,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtMillis => $composableBuilder(
    column: $table.createdAtMillis,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAtMillis => $composableBuilder(
    column: $table.updatedAtMillis,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> draftMediaRefs(
    Expression<bool> Function($$DraftMediaTableFilterComposer f) f,
  ) {
    final $$DraftMediaTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.draftMedia,
      getReferencedColumn: (t) => t.draftId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DraftMediaTableFilterComposer(
            $db: $db,
            $table: $db.draftMedia,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$DraftsTableOrderingComposer
    extends Composer<_$DraftDatabase, $DraftsTable> {
  $$DraftsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get content => $composableBuilder(
    column: $table.content,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get visibility => $composableBuilder(
    column: $table.visibility,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get visibleFriendIds => $composableBuilder(
    column: $table.visibleFriendIds,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get location => $composableBuilder(
    column: $table.location,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get points => $composableBuilder(
    column: $table.points,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get coverIndex => $composableBuilder(
    column: $table.coverIndex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tempPostId => $composableBuilder(
    column: $table.tempPostId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get attachmentIds => $composableBuilder(
    column: $table.attachmentIds,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get carouselIds => $composableBuilder(
    column: $table.carouselIds,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtMillis => $composableBuilder(
    column: $table.createdAtMillis,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAtMillis => $composableBuilder(
    column: $table.updatedAtMillis,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DraftsTableAnnotationComposer
    extends Composer<_$DraftDatabase, $DraftsTable> {
  $$DraftsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get content =>
      $composableBuilder(column: $table.content, builder: (column) => column);

  GeneratedColumn<String> get visibility => $composableBuilder(
    column: $table.visibility,
    builder: (column) => column,
  );

  GeneratedColumn<String> get visibleFriendIds => $composableBuilder(
    column: $table.visibleFriendIds,
    builder: (column) => column,
  );

  GeneratedColumn<String> get location =>
      $composableBuilder(column: $table.location, builder: (column) => column);

  GeneratedColumn<int> get points =>
      $composableBuilder(column: $table.points, builder: (column) => column);

  GeneratedColumn<int> get coverIndex => $composableBuilder(
    column: $table.coverIndex,
    builder: (column) => column,
  );

  GeneratedColumn<String> get tempPostId => $composableBuilder(
    column: $table.tempPostId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get attachmentIds => $composableBuilder(
    column: $table.attachmentIds,
    builder: (column) => column,
  );

  GeneratedColumn<String> get carouselIds => $composableBuilder(
    column: $table.carouselIds,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAtMillis => $composableBuilder(
    column: $table.createdAtMillis,
    builder: (column) => column,
  );

  GeneratedColumn<int> get updatedAtMillis => $composableBuilder(
    column: $table.updatedAtMillis,
    builder: (column) => column,
  );

  Expression<T> draftMediaRefs<T extends Object>(
    Expression<T> Function($$DraftMediaTableAnnotationComposer a) f,
  ) {
    final $$DraftMediaTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.draftMedia,
      getReferencedColumn: (t) => t.draftId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DraftMediaTableAnnotationComposer(
            $db: $db,
            $table: $db.draftMedia,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$DraftsTableTableManager
    extends
        RootTableManager<
          _$DraftDatabase,
          $DraftsTable,
          DraftRow,
          $$DraftsTableFilterComposer,
          $$DraftsTableOrderingComposer,
          $$DraftsTableAnnotationComposer,
          $$DraftsTableCreateCompanionBuilder,
          $$DraftsTableUpdateCompanionBuilder,
          (DraftRow, $$DraftsTableReferences),
          DraftRow,
          PrefetchHooks Function({bool draftMediaRefs})
        > {
  $$DraftsTableTableManager(_$DraftDatabase db, $DraftsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DraftsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DraftsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DraftsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> content = const Value.absent(),
                Value<String> visibility = const Value.absent(),
                Value<String> visibleFriendIds = const Value.absent(),
                Value<String?> location = const Value.absent(),
                Value<int?> points = const Value.absent(),
                Value<int?> coverIndex = const Value.absent(),
                Value<String?> tempPostId = const Value.absent(),
                Value<String> attachmentIds = const Value.absent(),
                Value<String> carouselIds = const Value.absent(),
                Value<int> createdAtMillis = const Value.absent(),
                Value<int> updatedAtMillis = const Value.absent(),
              }) => DraftsCompanion(
                id: id,
                title: title,
                content: content,
                visibility: visibility,
                visibleFriendIds: visibleFriendIds,
                location: location,
                points: points,
                coverIndex: coverIndex,
                tempPostId: tempPostId,
                attachmentIds: attachmentIds,
                carouselIds: carouselIds,
                createdAtMillis: createdAtMillis,
                updatedAtMillis: updatedAtMillis,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> content = const Value.absent(),
                Value<String> visibility = const Value.absent(),
                Value<String> visibleFriendIds = const Value.absent(),
                Value<String?> location = const Value.absent(),
                Value<int?> points = const Value.absent(),
                Value<int?> coverIndex = const Value.absent(),
                Value<String?> tempPostId = const Value.absent(),
                Value<String> attachmentIds = const Value.absent(),
                Value<String> carouselIds = const Value.absent(),
                required int createdAtMillis,
                required int updatedAtMillis,
              }) => DraftsCompanion.insert(
                id: id,
                title: title,
                content: content,
                visibility: visibility,
                visibleFriendIds: visibleFriendIds,
                location: location,
                points: points,
                coverIndex: coverIndex,
                tempPostId: tempPostId,
                attachmentIds: attachmentIds,
                carouselIds: carouselIds,
                createdAtMillis: createdAtMillis,
                updatedAtMillis: updatedAtMillis,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) =>
                    (e.readTable(table), $$DraftsTableReferences(db, table, e)),
              )
              .toList(),
          prefetchHooksCallback: ({draftMediaRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (draftMediaRefs) db.draftMedia],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (draftMediaRefs)
                    await $_getPrefetchedData<
                      DraftRow,
                      $DraftsTable,
                      DraftMediaRow
                    >(
                      currentTable: table,
                      referencedTable: $$DraftsTableReferences
                          ._draftMediaRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$DraftsTableReferences(db, table, p0).draftMediaRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.draftId == item.id),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$DraftsTableProcessedTableManager =
    ProcessedTableManager<
      _$DraftDatabase,
      $DraftsTable,
      DraftRow,
      $$DraftsTableFilterComposer,
      $$DraftsTableOrderingComposer,
      $$DraftsTableAnnotationComposer,
      $$DraftsTableCreateCompanionBuilder,
      $$DraftsTableUpdateCompanionBuilder,
      (DraftRow, $$DraftsTableReferences),
      DraftRow,
      PrefetchHooks Function({bool draftMediaRefs})
    >;
typedef $$DraftMediaTableCreateCompanionBuilder =
    DraftMediaCompanion Function({
      Value<int> id,
      required int draftId,
      required String mediaType,
      required String nasPath,
      Value<String?> storageUuid,
      required String fileName,
      required String fileType,
      Value<String?> thumbnailPath,
      Value<String?> originalPath,
      Value<int?> width,
      Value<int?> height,
      Value<int?> duration,
      Value<int?> fileSize,
      Value<int> sortOrder,
      Value<int?> attachmentId,
      Value<String> usage,
      Value<String> source,
      Value<String?> fileUuidName,
      Value<String?> localFilePath,
      Value<bool> hasUploadError,
    });
typedef $$DraftMediaTableUpdateCompanionBuilder =
    DraftMediaCompanion Function({
      Value<int> id,
      Value<int> draftId,
      Value<String> mediaType,
      Value<String> nasPath,
      Value<String?> storageUuid,
      Value<String> fileName,
      Value<String> fileType,
      Value<String?> thumbnailPath,
      Value<String?> originalPath,
      Value<int?> width,
      Value<int?> height,
      Value<int?> duration,
      Value<int?> fileSize,
      Value<int> sortOrder,
      Value<int?> attachmentId,
      Value<String> usage,
      Value<String> source,
      Value<String?> fileUuidName,
      Value<String?> localFilePath,
      Value<bool> hasUploadError,
    });

final class $$DraftMediaTableReferences
    extends BaseReferences<_$DraftDatabase, $DraftMediaTable, DraftMediaRow> {
  $$DraftMediaTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $DraftsTable _draftIdTable(_$DraftDatabase db) => db.drafts
      .createAlias($_aliasNameGenerator(db.draftMedia.draftId, db.drafts.id));

  $$DraftsTableProcessedTableManager get draftId {
    final $_column = $_itemColumn<int>('draft_id')!;

    final manager = $$DraftsTableTableManager(
      $_db,
      $_db.drafts,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_draftIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$DraftMediaTableFilterComposer
    extends Composer<_$DraftDatabase, $DraftMediaTable> {
  $$DraftMediaTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mediaType => $composableBuilder(
    column: $table.mediaType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nasPath => $composableBuilder(
    column: $table.nasPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get storageUuid => $composableBuilder(
    column: $table.storageUuid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fileName => $composableBuilder(
    column: $table.fileName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fileType => $composableBuilder(
    column: $table.fileType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get thumbnailPath => $composableBuilder(
    column: $table.thumbnailPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get originalPath => $composableBuilder(
    column: $table.originalPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get width => $composableBuilder(
    column: $table.width,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get height => $composableBuilder(
    column: $table.height,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get duration => $composableBuilder(
    column: $table.duration,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get fileSize => $composableBuilder(
    column: $table.fileSize,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get attachmentId => $composableBuilder(
    column: $table.attachmentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get usage => $composableBuilder(
    column: $table.usage,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fileUuidName => $composableBuilder(
    column: $table.fileUuidName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get localFilePath => $composableBuilder(
    column: $table.localFilePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hasUploadError => $composableBuilder(
    column: $table.hasUploadError,
    builder: (column) => ColumnFilters(column),
  );

  $$DraftsTableFilterComposer get draftId {
    final $$DraftsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.draftId,
      referencedTable: $db.drafts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DraftsTableFilterComposer(
            $db: $db,
            $table: $db.drafts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DraftMediaTableOrderingComposer
    extends Composer<_$DraftDatabase, $DraftMediaTable> {
  $$DraftMediaTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mediaType => $composableBuilder(
    column: $table.mediaType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nasPath => $composableBuilder(
    column: $table.nasPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get storageUuid => $composableBuilder(
    column: $table.storageUuid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fileName => $composableBuilder(
    column: $table.fileName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fileType => $composableBuilder(
    column: $table.fileType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get thumbnailPath => $composableBuilder(
    column: $table.thumbnailPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get originalPath => $composableBuilder(
    column: $table.originalPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get width => $composableBuilder(
    column: $table.width,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get height => $composableBuilder(
    column: $table.height,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get duration => $composableBuilder(
    column: $table.duration,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fileSize => $composableBuilder(
    column: $table.fileSize,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get attachmentId => $composableBuilder(
    column: $table.attachmentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get usage => $composableBuilder(
    column: $table.usage,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fileUuidName => $composableBuilder(
    column: $table.fileUuidName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get localFilePath => $composableBuilder(
    column: $table.localFilePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hasUploadError => $composableBuilder(
    column: $table.hasUploadError,
    builder: (column) => ColumnOrderings(column),
  );

  $$DraftsTableOrderingComposer get draftId {
    final $$DraftsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.draftId,
      referencedTable: $db.drafts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DraftsTableOrderingComposer(
            $db: $db,
            $table: $db.drafts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DraftMediaTableAnnotationComposer
    extends Composer<_$DraftDatabase, $DraftMediaTable> {
  $$DraftMediaTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get mediaType =>
      $composableBuilder(column: $table.mediaType, builder: (column) => column);

  GeneratedColumn<String> get nasPath =>
      $composableBuilder(column: $table.nasPath, builder: (column) => column);

  GeneratedColumn<String> get storageUuid => $composableBuilder(
    column: $table.storageUuid,
    builder: (column) => column,
  );

  GeneratedColumn<String> get fileName =>
      $composableBuilder(column: $table.fileName, builder: (column) => column);

  GeneratedColumn<String> get fileType =>
      $composableBuilder(column: $table.fileType, builder: (column) => column);

  GeneratedColumn<String> get thumbnailPath => $composableBuilder(
    column: $table.thumbnailPath,
    builder: (column) => column,
  );

  GeneratedColumn<String> get originalPath => $composableBuilder(
    column: $table.originalPath,
    builder: (column) => column,
  );

  GeneratedColumn<int> get width =>
      $composableBuilder(column: $table.width, builder: (column) => column);

  GeneratedColumn<int> get height =>
      $composableBuilder(column: $table.height, builder: (column) => column);

  GeneratedColumn<int> get duration =>
      $composableBuilder(column: $table.duration, builder: (column) => column);

  GeneratedColumn<int> get fileSize =>
      $composableBuilder(column: $table.fileSize, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<int> get attachmentId => $composableBuilder(
    column: $table.attachmentId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get usage =>
      $composableBuilder(column: $table.usage, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get fileUuidName => $composableBuilder(
    column: $table.fileUuidName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get localFilePath => $composableBuilder(
    column: $table.localFilePath,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get hasUploadError => $composableBuilder(
    column: $table.hasUploadError,
    builder: (column) => column,
  );

  $$DraftsTableAnnotationComposer get draftId {
    final $$DraftsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.draftId,
      referencedTable: $db.drafts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DraftsTableAnnotationComposer(
            $db: $db,
            $table: $db.drafts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DraftMediaTableTableManager
    extends
        RootTableManager<
          _$DraftDatabase,
          $DraftMediaTable,
          DraftMediaRow,
          $$DraftMediaTableFilterComposer,
          $$DraftMediaTableOrderingComposer,
          $$DraftMediaTableAnnotationComposer,
          $$DraftMediaTableCreateCompanionBuilder,
          $$DraftMediaTableUpdateCompanionBuilder,
          (DraftMediaRow, $$DraftMediaTableReferences),
          DraftMediaRow,
          PrefetchHooks Function({bool draftId})
        > {
  $$DraftMediaTableTableManager(_$DraftDatabase db, $DraftMediaTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DraftMediaTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DraftMediaTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DraftMediaTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> draftId = const Value.absent(),
                Value<String> mediaType = const Value.absent(),
                Value<String> nasPath = const Value.absent(),
                Value<String?> storageUuid = const Value.absent(),
                Value<String> fileName = const Value.absent(),
                Value<String> fileType = const Value.absent(),
                Value<String?> thumbnailPath = const Value.absent(),
                Value<String?> originalPath = const Value.absent(),
                Value<int?> width = const Value.absent(),
                Value<int?> height = const Value.absent(),
                Value<int?> duration = const Value.absent(),
                Value<int?> fileSize = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<int?> attachmentId = const Value.absent(),
                Value<String> usage = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<String?> fileUuidName = const Value.absent(),
                Value<String?> localFilePath = const Value.absent(),
                Value<bool> hasUploadError = const Value.absent(),
              }) => DraftMediaCompanion(
                id: id,
                draftId: draftId,
                mediaType: mediaType,
                nasPath: nasPath,
                storageUuid: storageUuid,
                fileName: fileName,
                fileType: fileType,
                thumbnailPath: thumbnailPath,
                originalPath: originalPath,
                width: width,
                height: height,
                duration: duration,
                fileSize: fileSize,
                sortOrder: sortOrder,
                attachmentId: attachmentId,
                usage: usage,
                source: source,
                fileUuidName: fileUuidName,
                localFilePath: localFilePath,
                hasUploadError: hasUploadError,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int draftId,
                required String mediaType,
                required String nasPath,
                Value<String?> storageUuid = const Value.absent(),
                required String fileName,
                required String fileType,
                Value<String?> thumbnailPath = const Value.absent(),
                Value<String?> originalPath = const Value.absent(),
                Value<int?> width = const Value.absent(),
                Value<int?> height = const Value.absent(),
                Value<int?> duration = const Value.absent(),
                Value<int?> fileSize = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<int?> attachmentId = const Value.absent(),
                Value<String> usage = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<String?> fileUuidName = const Value.absent(),
                Value<String?> localFilePath = const Value.absent(),
                Value<bool> hasUploadError = const Value.absent(),
              }) => DraftMediaCompanion.insert(
                id: id,
                draftId: draftId,
                mediaType: mediaType,
                nasPath: nasPath,
                storageUuid: storageUuid,
                fileName: fileName,
                fileType: fileType,
                thumbnailPath: thumbnailPath,
                originalPath: originalPath,
                width: width,
                height: height,
                duration: duration,
                fileSize: fileSize,
                sortOrder: sortOrder,
                attachmentId: attachmentId,
                usage: usage,
                source: source,
                fileUuidName: fileUuidName,
                localFilePath: localFilePath,
                hasUploadError: hasUploadError,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$DraftMediaTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({draftId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (draftId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.draftId,
                                referencedTable: $$DraftMediaTableReferences
                                    ._draftIdTable(db),
                                referencedColumn: $$DraftMediaTableReferences
                                    ._draftIdTable(db)
                                    .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$DraftMediaTableProcessedTableManager =
    ProcessedTableManager<
      _$DraftDatabase,
      $DraftMediaTable,
      DraftMediaRow,
      $$DraftMediaTableFilterComposer,
      $$DraftMediaTableOrderingComposer,
      $$DraftMediaTableAnnotationComposer,
      $$DraftMediaTableCreateCompanionBuilder,
      $$DraftMediaTableUpdateCompanionBuilder,
      (DraftMediaRow, $$DraftMediaTableReferences),
      DraftMediaRow,
      PrefetchHooks Function({bool draftId})
    >;

class $DraftDatabaseManager {
  final _$DraftDatabase _db;
  $DraftDatabaseManager(this._db);
  $$DraftsTableTableManager get drafts =>
      $$DraftsTableTableManager(_db, _db.drafts);
  $$DraftMediaTableTableManager get draftMedia =>
      $$DraftMediaTableTableManager(_db, _db.draftMedia);
}
