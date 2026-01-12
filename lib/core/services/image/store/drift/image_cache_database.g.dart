// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'image_cache_database.dart';

// ignore_for_file: type=lint
class $CacheEntriesTable extends CacheEntries
    with TableInfo<$CacheEntriesTable, CacheEntryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CacheEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _cacheKeyMeta = const VerificationMeta(
    'cacheKey',
  );
  @override
  late final GeneratedColumn<String> cacheKey = GeneratedColumn<String>(
    'cache_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sizeBytesMeta = const VerificationMeta(
    'sizeBytes',
  );
  @override
  late final GeneratedColumn<int> sizeBytes = GeneratedColumn<int>(
    'size_bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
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
  static const VerificationMeta _lastAccessedAtMillisMeta =
      const VerificationMeta('lastAccessedAtMillis');
  @override
  late final GeneratedColumn<int> lastAccessedAtMillis = GeneratedColumn<int>(
    'last_accessed_at_millis',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isThumbnailMeta = const VerificationMeta(
    'isThumbnail',
  );
  @override
  late final GeneratedColumn<bool> isThumbnail = GeneratedColumn<bool>(
    'is_thumbnail',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_thumbnail" IN (0, 1))',
    ),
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
  @override
  List<GeneratedColumn> get $columns => [
    cacheKey,
    sizeBytes,
    createdAtMillis,
    lastAccessedAtMillis,
    isThumbnail,
    fileName,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cache_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<CacheEntryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('cache_key')) {
      context.handle(
        _cacheKeyMeta,
        cacheKey.isAcceptableOrUnknown(data['cache_key']!, _cacheKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_cacheKeyMeta);
    }
    if (data.containsKey('size_bytes')) {
      context.handle(
        _sizeBytesMeta,
        sizeBytes.isAcceptableOrUnknown(data['size_bytes']!, _sizeBytesMeta),
      );
    } else if (isInserting) {
      context.missing(_sizeBytesMeta);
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
    if (data.containsKey('last_accessed_at_millis')) {
      context.handle(
        _lastAccessedAtMillisMeta,
        lastAccessedAtMillis.isAcceptableOrUnknown(
          data['last_accessed_at_millis']!,
          _lastAccessedAtMillisMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_lastAccessedAtMillisMeta);
    }
    if (data.containsKey('is_thumbnail')) {
      context.handle(
        _isThumbnailMeta,
        isThumbnail.isAcceptableOrUnknown(
          data['is_thumbnail']!,
          _isThumbnailMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_isThumbnailMeta);
    }
    if (data.containsKey('file_name')) {
      context.handle(
        _fileNameMeta,
        fileName.isAcceptableOrUnknown(data['file_name']!, _fileNameMeta),
      );
    } else if (isInserting) {
      context.missing(_fileNameMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {cacheKey};
  @override
  CacheEntryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CacheEntryRow(
      cacheKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cache_key'],
      )!,
      sizeBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}size_bytes'],
      )!,
      createdAtMillis: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_millis'],
      )!,
      lastAccessedAtMillis: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_accessed_at_millis'],
      )!,
      isThumbnail: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_thumbnail'],
      )!,
      fileName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_name'],
      )!,
    );
  }

  @override
  $CacheEntriesTable createAlias(String alias) {
    return $CacheEntriesTable(attachedDatabase, alias);
  }
}

class CacheEntryRow extends DataClass implements Insertable<CacheEntryRow> {
  /// 缓存键（主键）
  ///
  /// 格式：storageUuid/postUsername/path:thumbnail
  final String cacheKey;

  /// 文件大小（字节）
  final int sizeBytes;

  /// 创建时间（毫秒时间戳）
  ///
  /// 用于 TTL 过期判断
  final int createdAtMillis;

  /// 最后访问时间（毫秒时间戳）
  ///
  /// 用于 LRU 淘汰排序
  final int lastAccessedAtMillis;

  /// 是否为缩略图
  ///
  /// 缩略图和原图使用不同的 TTL
  final bool isThumbnail;

  /// 缓存文件名
  ///
  /// 由 cacheKey 的 MD5 生成
  final String fileName;
  const CacheEntryRow({
    required this.cacheKey,
    required this.sizeBytes,
    required this.createdAtMillis,
    required this.lastAccessedAtMillis,
    required this.isThumbnail,
    required this.fileName,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['cache_key'] = Variable<String>(cacheKey);
    map['size_bytes'] = Variable<int>(sizeBytes);
    map['created_at_millis'] = Variable<int>(createdAtMillis);
    map['last_accessed_at_millis'] = Variable<int>(lastAccessedAtMillis);
    map['is_thumbnail'] = Variable<bool>(isThumbnail);
    map['file_name'] = Variable<String>(fileName);
    return map;
  }

  CacheEntriesCompanion toCompanion(bool nullToAbsent) {
    return CacheEntriesCompanion(
      cacheKey: Value(cacheKey),
      sizeBytes: Value(sizeBytes),
      createdAtMillis: Value(createdAtMillis),
      lastAccessedAtMillis: Value(lastAccessedAtMillis),
      isThumbnail: Value(isThumbnail),
      fileName: Value(fileName),
    );
  }

  factory CacheEntryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CacheEntryRow(
      cacheKey: serializer.fromJson<String>(json['cacheKey']),
      sizeBytes: serializer.fromJson<int>(json['sizeBytes']),
      createdAtMillis: serializer.fromJson<int>(json['createdAtMillis']),
      lastAccessedAtMillis: serializer.fromJson<int>(
        json['lastAccessedAtMillis'],
      ),
      isThumbnail: serializer.fromJson<bool>(json['isThumbnail']),
      fileName: serializer.fromJson<String>(json['fileName']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'cacheKey': serializer.toJson<String>(cacheKey),
      'sizeBytes': serializer.toJson<int>(sizeBytes),
      'createdAtMillis': serializer.toJson<int>(createdAtMillis),
      'lastAccessedAtMillis': serializer.toJson<int>(lastAccessedAtMillis),
      'isThumbnail': serializer.toJson<bool>(isThumbnail),
      'fileName': serializer.toJson<String>(fileName),
    };
  }

  CacheEntryRow copyWith({
    String? cacheKey,
    int? sizeBytes,
    int? createdAtMillis,
    int? lastAccessedAtMillis,
    bool? isThumbnail,
    String? fileName,
  }) => CacheEntryRow(
    cacheKey: cacheKey ?? this.cacheKey,
    sizeBytes: sizeBytes ?? this.sizeBytes,
    createdAtMillis: createdAtMillis ?? this.createdAtMillis,
    lastAccessedAtMillis: lastAccessedAtMillis ?? this.lastAccessedAtMillis,
    isThumbnail: isThumbnail ?? this.isThumbnail,
    fileName: fileName ?? this.fileName,
  );
  CacheEntryRow copyWithCompanion(CacheEntriesCompanion data) {
    return CacheEntryRow(
      cacheKey: data.cacheKey.present ? data.cacheKey.value : this.cacheKey,
      sizeBytes: data.sizeBytes.present ? data.sizeBytes.value : this.sizeBytes,
      createdAtMillis: data.createdAtMillis.present
          ? data.createdAtMillis.value
          : this.createdAtMillis,
      lastAccessedAtMillis: data.lastAccessedAtMillis.present
          ? data.lastAccessedAtMillis.value
          : this.lastAccessedAtMillis,
      isThumbnail: data.isThumbnail.present
          ? data.isThumbnail.value
          : this.isThumbnail,
      fileName: data.fileName.present ? data.fileName.value : this.fileName,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CacheEntryRow(')
          ..write('cacheKey: $cacheKey, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('createdAtMillis: $createdAtMillis, ')
          ..write('lastAccessedAtMillis: $lastAccessedAtMillis, ')
          ..write('isThumbnail: $isThumbnail, ')
          ..write('fileName: $fileName')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    cacheKey,
    sizeBytes,
    createdAtMillis,
    lastAccessedAtMillis,
    isThumbnail,
    fileName,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CacheEntryRow &&
          other.cacheKey == this.cacheKey &&
          other.sizeBytes == this.sizeBytes &&
          other.createdAtMillis == this.createdAtMillis &&
          other.lastAccessedAtMillis == this.lastAccessedAtMillis &&
          other.isThumbnail == this.isThumbnail &&
          other.fileName == this.fileName);
}

class CacheEntriesCompanion extends UpdateCompanion<CacheEntryRow> {
  final Value<String> cacheKey;
  final Value<int> sizeBytes;
  final Value<int> createdAtMillis;
  final Value<int> lastAccessedAtMillis;
  final Value<bool> isThumbnail;
  final Value<String> fileName;
  final Value<int> rowid;
  const CacheEntriesCompanion({
    this.cacheKey = const Value.absent(),
    this.sizeBytes = const Value.absent(),
    this.createdAtMillis = const Value.absent(),
    this.lastAccessedAtMillis = const Value.absent(),
    this.isThumbnail = const Value.absent(),
    this.fileName = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CacheEntriesCompanion.insert({
    required String cacheKey,
    required int sizeBytes,
    required int createdAtMillis,
    required int lastAccessedAtMillis,
    required bool isThumbnail,
    required String fileName,
    this.rowid = const Value.absent(),
  }) : cacheKey = Value(cacheKey),
       sizeBytes = Value(sizeBytes),
       createdAtMillis = Value(createdAtMillis),
       lastAccessedAtMillis = Value(lastAccessedAtMillis),
       isThumbnail = Value(isThumbnail),
       fileName = Value(fileName);
  static Insertable<CacheEntryRow> custom({
    Expression<String>? cacheKey,
    Expression<int>? sizeBytes,
    Expression<int>? createdAtMillis,
    Expression<int>? lastAccessedAtMillis,
    Expression<bool>? isThumbnail,
    Expression<String>? fileName,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (cacheKey != null) 'cache_key': cacheKey,
      if (sizeBytes != null) 'size_bytes': sizeBytes,
      if (createdAtMillis != null) 'created_at_millis': createdAtMillis,
      if (lastAccessedAtMillis != null)
        'last_accessed_at_millis': lastAccessedAtMillis,
      if (isThumbnail != null) 'is_thumbnail': isThumbnail,
      if (fileName != null) 'file_name': fileName,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CacheEntriesCompanion copyWith({
    Value<String>? cacheKey,
    Value<int>? sizeBytes,
    Value<int>? createdAtMillis,
    Value<int>? lastAccessedAtMillis,
    Value<bool>? isThumbnail,
    Value<String>? fileName,
    Value<int>? rowid,
  }) {
    return CacheEntriesCompanion(
      cacheKey: cacheKey ?? this.cacheKey,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      createdAtMillis: createdAtMillis ?? this.createdAtMillis,
      lastAccessedAtMillis: lastAccessedAtMillis ?? this.lastAccessedAtMillis,
      isThumbnail: isThumbnail ?? this.isThumbnail,
      fileName: fileName ?? this.fileName,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (cacheKey.present) {
      map['cache_key'] = Variable<String>(cacheKey.value);
    }
    if (sizeBytes.present) {
      map['size_bytes'] = Variable<int>(sizeBytes.value);
    }
    if (createdAtMillis.present) {
      map['created_at_millis'] = Variable<int>(createdAtMillis.value);
    }
    if (lastAccessedAtMillis.present) {
      map['last_accessed_at_millis'] = Variable<int>(
        lastAccessedAtMillis.value,
      );
    }
    if (isThumbnail.present) {
      map['is_thumbnail'] = Variable<bool>(isThumbnail.value);
    }
    if (fileName.present) {
      map['file_name'] = Variable<String>(fileName.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CacheEntriesCompanion(')
          ..write('cacheKey: $cacheKey, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('createdAtMillis: $createdAtMillis, ')
          ..write('lastAccessedAtMillis: $lastAccessedAtMillis, ')
          ..write('isThumbnail: $isThumbnail, ')
          ..write('fileName: $fileName, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$ImageCacheDatabase extends GeneratedDatabase {
  _$ImageCacheDatabase(QueryExecutor e) : super(e);
  $ImageCacheDatabaseManager get managers => $ImageCacheDatabaseManager(this);
  late final $CacheEntriesTable cacheEntries = $CacheEntriesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [cacheEntries];
}

typedef $$CacheEntriesTableCreateCompanionBuilder =
    CacheEntriesCompanion Function({
      required String cacheKey,
      required int sizeBytes,
      required int createdAtMillis,
      required int lastAccessedAtMillis,
      required bool isThumbnail,
      required String fileName,
      Value<int> rowid,
    });
typedef $$CacheEntriesTableUpdateCompanionBuilder =
    CacheEntriesCompanion Function({
      Value<String> cacheKey,
      Value<int> sizeBytes,
      Value<int> createdAtMillis,
      Value<int> lastAccessedAtMillis,
      Value<bool> isThumbnail,
      Value<String> fileName,
      Value<int> rowid,
    });

class $$CacheEntriesTableFilterComposer
    extends Composer<_$ImageCacheDatabase, $CacheEntriesTable> {
  $$CacheEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get cacheKey => $composableBuilder(
    column: $table.cacheKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtMillis => $composableBuilder(
    column: $table.createdAtMillis,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastAccessedAtMillis => $composableBuilder(
    column: $table.lastAccessedAtMillis,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isThumbnail => $composableBuilder(
    column: $table.isThumbnail,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fileName => $composableBuilder(
    column: $table.fileName,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CacheEntriesTableOrderingComposer
    extends Composer<_$ImageCacheDatabase, $CacheEntriesTable> {
  $$CacheEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get cacheKey => $composableBuilder(
    column: $table.cacheKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtMillis => $composableBuilder(
    column: $table.createdAtMillis,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastAccessedAtMillis => $composableBuilder(
    column: $table.lastAccessedAtMillis,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isThumbnail => $composableBuilder(
    column: $table.isThumbnail,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fileName => $composableBuilder(
    column: $table.fileName,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CacheEntriesTableAnnotationComposer
    extends Composer<_$ImageCacheDatabase, $CacheEntriesTable> {
  $$CacheEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get cacheKey =>
      $composableBuilder(column: $table.cacheKey, builder: (column) => column);

  GeneratedColumn<int> get sizeBytes =>
      $composableBuilder(column: $table.sizeBytes, builder: (column) => column);

  GeneratedColumn<int> get createdAtMillis => $composableBuilder(
    column: $table.createdAtMillis,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lastAccessedAtMillis => $composableBuilder(
    column: $table.lastAccessedAtMillis,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isThumbnail => $composableBuilder(
    column: $table.isThumbnail,
    builder: (column) => column,
  );

  GeneratedColumn<String> get fileName =>
      $composableBuilder(column: $table.fileName, builder: (column) => column);
}

class $$CacheEntriesTableTableManager
    extends
        RootTableManager<
          _$ImageCacheDatabase,
          $CacheEntriesTable,
          CacheEntryRow,
          $$CacheEntriesTableFilterComposer,
          $$CacheEntriesTableOrderingComposer,
          $$CacheEntriesTableAnnotationComposer,
          $$CacheEntriesTableCreateCompanionBuilder,
          $$CacheEntriesTableUpdateCompanionBuilder,
          (
            CacheEntryRow,
            BaseReferences<
              _$ImageCacheDatabase,
              $CacheEntriesTable,
              CacheEntryRow
            >,
          ),
          CacheEntryRow,
          PrefetchHooks Function()
        > {
  $$CacheEntriesTableTableManager(
    _$ImageCacheDatabase db,
    $CacheEntriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CacheEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CacheEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CacheEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> cacheKey = const Value.absent(),
                Value<int> sizeBytes = const Value.absent(),
                Value<int> createdAtMillis = const Value.absent(),
                Value<int> lastAccessedAtMillis = const Value.absent(),
                Value<bool> isThumbnail = const Value.absent(),
                Value<String> fileName = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CacheEntriesCompanion(
                cacheKey: cacheKey,
                sizeBytes: sizeBytes,
                createdAtMillis: createdAtMillis,
                lastAccessedAtMillis: lastAccessedAtMillis,
                isThumbnail: isThumbnail,
                fileName: fileName,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String cacheKey,
                required int sizeBytes,
                required int createdAtMillis,
                required int lastAccessedAtMillis,
                required bool isThumbnail,
                required String fileName,
                Value<int> rowid = const Value.absent(),
              }) => CacheEntriesCompanion.insert(
                cacheKey: cacheKey,
                sizeBytes: sizeBytes,
                createdAtMillis: createdAtMillis,
                lastAccessedAtMillis: lastAccessedAtMillis,
                isThumbnail: isThumbnail,
                fileName: fileName,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CacheEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$ImageCacheDatabase,
      $CacheEntriesTable,
      CacheEntryRow,
      $$CacheEntriesTableFilterComposer,
      $$CacheEntriesTableOrderingComposer,
      $$CacheEntriesTableAnnotationComposer,
      $$CacheEntriesTableCreateCompanionBuilder,
      $$CacheEntriesTableUpdateCompanionBuilder,
      (
        CacheEntryRow,
        BaseReferences<_$ImageCacheDatabase, $CacheEntriesTable, CacheEntryRow>,
      ),
      CacheEntryRow,
      PrefetchHooks Function()
    >;

class $ImageCacheDatabaseManager {
  final _$ImageCacheDatabase _db;
  $ImageCacheDatabaseManager(this._db);
  $$CacheEntriesTableTableManager get cacheEntries =>
      $$CacheEntriesTableTableManager(_db, _db.cacheEntries);
}
