// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $TransferTasksTable extends TransferTasks
    with TableInfo<$TransferTasksTable, TransferTaskRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TransferTasksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _peerIdMeta = const VerificationMeta('peerId');
  @override
  late final GeneratedColumn<String> peerId = GeneratedColumn<String>(
    'peer_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _usernameMeta = const VerificationMeta(
    'username',
  );
  @override
  late final GeneratedColumn<String> username = GeneratedColumn<String>(
    'username',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _filePathMeta = const VerificationMeta(
    'filePath',
  );
  @override
  late final GeneratedColumn<String> filePath = GeneratedColumn<String>(
    'file_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _targetPathMeta = const VerificationMeta(
    'targetPath',
  );
  @override
  late final GeneratedColumn<String> targetPath = GeneratedColumn<String>(
    'target_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  static const VerificationMeta _fileSizeMeta = const VerificationMeta(
    'fileSize',
  );
  @override
  late final GeneratedColumn<int> fileSize = GeneratedColumn<int>(
    'file_size',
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
  static const VerificationMeta _storageNameMeta = const VerificationMeta(
    'storageName',
  );
  @override
  late final GeneratedColumn<String> storageName = GeneratedColumn<String>(
    'storage_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _mimeTypeMeta = const VerificationMeta(
    'mimeType',
  );
  @override
  late final GeneratedColumn<String> mimeType = GeneratedColumn<String>(
    'mime_type',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _progressMeta = const VerificationMeta(
    'progress',
  );
  @override
  late final GeneratedColumn<double> progress = GeneratedColumn<double>(
    'progress',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0.0),
  );
  static const VerificationMeta _speedMeta = const VerificationMeta('speed');
  @override
  late final GeneratedColumn<String> speed = GeneratedColumn<String>(
    'speed',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('0 KB/s'),
  );
  static const VerificationMeta _messageMeta = const VerificationMeta(
    'message',
  );
  @override
  late final GeneratedColumn<String> message = GeneratedColumn<String>(
    'message',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('等待中...'),
  );
  static const VerificationMeta _completedChunksMeta = const VerificationMeta(
    'completedChunks',
  );
  @override
  late final GeneratedColumn<int> completedChunks = GeneratedColumn<int>(
    'completed_chunks',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _totalChunksMeta = const VerificationMeta(
    'totalChunks',
  );
  @override
  late final GeneratedColumn<int> totalChunks = GeneratedColumn<int>(
    'total_chunks',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    peerId,
    username,
    type,
    filePath,
    targetPath,
    fileName,
    fileSize,
    createdAtMillis,
    storageName,
    mimeType,
    status,
    progress,
    speed,
    message,
    completedChunks,
    totalChunks,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'transfer_tasks';
  @override
  VerificationContext validateIntegrity(
    Insertable<TransferTaskRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('peer_id')) {
      context.handle(
        _peerIdMeta,
        peerId.isAcceptableOrUnknown(data['peer_id']!, _peerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_peerIdMeta);
    }
    if (data.containsKey('username')) {
      context.handle(
        _usernameMeta,
        username.isAcceptableOrUnknown(data['username']!, _usernameMeta),
      );
    } else if (isInserting) {
      context.missing(_usernameMeta);
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('file_path')) {
      context.handle(
        _filePathMeta,
        filePath.isAcceptableOrUnknown(data['file_path']!, _filePathMeta),
      );
    } else if (isInserting) {
      context.missing(_filePathMeta);
    }
    if (data.containsKey('target_path')) {
      context.handle(
        _targetPathMeta,
        targetPath.isAcceptableOrUnknown(data['target_path']!, _targetPathMeta),
      );
    } else if (isInserting) {
      context.missing(_targetPathMeta);
    }
    if (data.containsKey('file_name')) {
      context.handle(
        _fileNameMeta,
        fileName.isAcceptableOrUnknown(data['file_name']!, _fileNameMeta),
      );
    } else if (isInserting) {
      context.missing(_fileNameMeta);
    }
    if (data.containsKey('file_size')) {
      context.handle(
        _fileSizeMeta,
        fileSize.isAcceptableOrUnknown(data['file_size']!, _fileSizeMeta),
      );
    } else if (isInserting) {
      context.missing(_fileSizeMeta);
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
    if (data.containsKey('storage_name')) {
      context.handle(
        _storageNameMeta,
        storageName.isAcceptableOrUnknown(
          data['storage_name']!,
          _storageNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_storageNameMeta);
    }
    if (data.containsKey('mime_type')) {
      context.handle(
        _mimeTypeMeta,
        mimeType.isAcceptableOrUnknown(data['mime_type']!, _mimeTypeMeta),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('progress')) {
      context.handle(
        _progressMeta,
        progress.isAcceptableOrUnknown(data['progress']!, _progressMeta),
      );
    }
    if (data.containsKey('speed')) {
      context.handle(
        _speedMeta,
        speed.isAcceptableOrUnknown(data['speed']!, _speedMeta),
      );
    }
    if (data.containsKey('message')) {
      context.handle(
        _messageMeta,
        message.isAcceptableOrUnknown(data['message']!, _messageMeta),
      );
    }
    if (data.containsKey('completed_chunks')) {
      context.handle(
        _completedChunksMeta,
        completedChunks.isAcceptableOrUnknown(
          data['completed_chunks']!,
          _completedChunksMeta,
        ),
      );
    }
    if (data.containsKey('total_chunks')) {
      context.handle(
        _totalChunksMeta,
        totalChunks.isAcceptableOrUnknown(
          data['total_chunks']!,
          _totalChunksMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TransferTaskRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TransferTaskRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      peerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}peer_id'],
      )!,
      username: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}username'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      filePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_path'],
      )!,
      targetPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target_path'],
      )!,
      fileName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_name'],
      )!,
      fileSize: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}file_size'],
      )!,
      createdAtMillis: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_millis'],
      )!,
      storageName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}storage_name'],
      )!,
      mimeType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mime_type'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      progress: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}progress'],
      )!,
      speed: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}speed'],
      )!,
      message: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}message'],
      )!,
      completedChunks: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}completed_chunks'],
      )!,
      totalChunks: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_chunks'],
      )!,
    );
  }

  @override
  $TransferTasksTable createAlias(String alias) {
    return $TransferTasksTable(attachedDatabase, alias);
  }
}

class TransferTaskRow extends DataClass implements Insertable<TransferTaskRow> {
  /// 任务 ID（主键）
  final String id;

  /// NAS PeerID（用于隔离不同 NAS 的数据）
  final String peerId;

  /// 用户名（用于隔离不同用户的数据）
  final String username;

  /// 任务类型：upload / download
  final String type;

  /// 源文件路径（上传时为本地路径，下载时为 NAS 路径）
  final String filePath;

  /// 目标路径（上传时为 NAS 路径，下载时为本地路径）
  final String targetPath;

  /// 文件名
  final String fileName;

  /// 文件大小（字节）
  final int fileSize;

  /// 创建时间（毫秒时间戳）
  final int createdAtMillis;

  /// 存储空间名称
  final String storageName;

  /// MIME 类型（可空）
  final String? mimeType;

  /// 任务状态：pending / uploading / completed / failed / paused
  final String status;

  /// 进度（0.0 - 1.0）
  final double progress;

  /// 传输速度描述
  final String speed;

  /// 状态消息
  final String message;

  /// 已完成分片数
  final int completedChunks;

  /// 总分片数
  final int totalChunks;
  const TransferTaskRow({
    required this.id,
    required this.peerId,
    required this.username,
    required this.type,
    required this.filePath,
    required this.targetPath,
    required this.fileName,
    required this.fileSize,
    required this.createdAtMillis,
    required this.storageName,
    this.mimeType,
    required this.status,
    required this.progress,
    required this.speed,
    required this.message,
    required this.completedChunks,
    required this.totalChunks,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['peer_id'] = Variable<String>(peerId);
    map['username'] = Variable<String>(username);
    map['type'] = Variable<String>(type);
    map['file_path'] = Variable<String>(filePath);
    map['target_path'] = Variable<String>(targetPath);
    map['file_name'] = Variable<String>(fileName);
    map['file_size'] = Variable<int>(fileSize);
    map['created_at_millis'] = Variable<int>(createdAtMillis);
    map['storage_name'] = Variable<String>(storageName);
    if (!nullToAbsent || mimeType != null) {
      map['mime_type'] = Variable<String>(mimeType);
    }
    map['status'] = Variable<String>(status);
    map['progress'] = Variable<double>(progress);
    map['speed'] = Variable<String>(speed);
    map['message'] = Variable<String>(message);
    map['completed_chunks'] = Variable<int>(completedChunks);
    map['total_chunks'] = Variable<int>(totalChunks);
    return map;
  }

  TransferTasksCompanion toCompanion(bool nullToAbsent) {
    return TransferTasksCompanion(
      id: Value(id),
      peerId: Value(peerId),
      username: Value(username),
      type: Value(type),
      filePath: Value(filePath),
      targetPath: Value(targetPath),
      fileName: Value(fileName),
      fileSize: Value(fileSize),
      createdAtMillis: Value(createdAtMillis),
      storageName: Value(storageName),
      mimeType: mimeType == null && nullToAbsent
          ? const Value.absent()
          : Value(mimeType),
      status: Value(status),
      progress: Value(progress),
      speed: Value(speed),
      message: Value(message),
      completedChunks: Value(completedChunks),
      totalChunks: Value(totalChunks),
    );
  }

  factory TransferTaskRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TransferTaskRow(
      id: serializer.fromJson<String>(json['id']),
      peerId: serializer.fromJson<String>(json['peerId']),
      username: serializer.fromJson<String>(json['username']),
      type: serializer.fromJson<String>(json['type']),
      filePath: serializer.fromJson<String>(json['filePath']),
      targetPath: serializer.fromJson<String>(json['targetPath']),
      fileName: serializer.fromJson<String>(json['fileName']),
      fileSize: serializer.fromJson<int>(json['fileSize']),
      createdAtMillis: serializer.fromJson<int>(json['createdAtMillis']),
      storageName: serializer.fromJson<String>(json['storageName']),
      mimeType: serializer.fromJson<String?>(json['mimeType']),
      status: serializer.fromJson<String>(json['status']),
      progress: serializer.fromJson<double>(json['progress']),
      speed: serializer.fromJson<String>(json['speed']),
      message: serializer.fromJson<String>(json['message']),
      completedChunks: serializer.fromJson<int>(json['completedChunks']),
      totalChunks: serializer.fromJson<int>(json['totalChunks']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'peerId': serializer.toJson<String>(peerId),
      'username': serializer.toJson<String>(username),
      'type': serializer.toJson<String>(type),
      'filePath': serializer.toJson<String>(filePath),
      'targetPath': serializer.toJson<String>(targetPath),
      'fileName': serializer.toJson<String>(fileName),
      'fileSize': serializer.toJson<int>(fileSize),
      'createdAtMillis': serializer.toJson<int>(createdAtMillis),
      'storageName': serializer.toJson<String>(storageName),
      'mimeType': serializer.toJson<String?>(mimeType),
      'status': serializer.toJson<String>(status),
      'progress': serializer.toJson<double>(progress),
      'speed': serializer.toJson<String>(speed),
      'message': serializer.toJson<String>(message),
      'completedChunks': serializer.toJson<int>(completedChunks),
      'totalChunks': serializer.toJson<int>(totalChunks),
    };
  }

  TransferTaskRow copyWith({
    String? id,
    String? peerId,
    String? username,
    String? type,
    String? filePath,
    String? targetPath,
    String? fileName,
    int? fileSize,
    int? createdAtMillis,
    String? storageName,
    Value<String?> mimeType = const Value.absent(),
    String? status,
    double? progress,
    String? speed,
    String? message,
    int? completedChunks,
    int? totalChunks,
  }) => TransferTaskRow(
    id: id ?? this.id,
    peerId: peerId ?? this.peerId,
    username: username ?? this.username,
    type: type ?? this.type,
    filePath: filePath ?? this.filePath,
    targetPath: targetPath ?? this.targetPath,
    fileName: fileName ?? this.fileName,
    fileSize: fileSize ?? this.fileSize,
    createdAtMillis: createdAtMillis ?? this.createdAtMillis,
    storageName: storageName ?? this.storageName,
    mimeType: mimeType.present ? mimeType.value : this.mimeType,
    status: status ?? this.status,
    progress: progress ?? this.progress,
    speed: speed ?? this.speed,
    message: message ?? this.message,
    completedChunks: completedChunks ?? this.completedChunks,
    totalChunks: totalChunks ?? this.totalChunks,
  );
  TransferTaskRow copyWithCompanion(TransferTasksCompanion data) {
    return TransferTaskRow(
      id: data.id.present ? data.id.value : this.id,
      peerId: data.peerId.present ? data.peerId.value : this.peerId,
      username: data.username.present ? data.username.value : this.username,
      type: data.type.present ? data.type.value : this.type,
      filePath: data.filePath.present ? data.filePath.value : this.filePath,
      targetPath: data.targetPath.present
          ? data.targetPath.value
          : this.targetPath,
      fileName: data.fileName.present ? data.fileName.value : this.fileName,
      fileSize: data.fileSize.present ? data.fileSize.value : this.fileSize,
      createdAtMillis: data.createdAtMillis.present
          ? data.createdAtMillis.value
          : this.createdAtMillis,
      storageName: data.storageName.present
          ? data.storageName.value
          : this.storageName,
      mimeType: data.mimeType.present ? data.mimeType.value : this.mimeType,
      status: data.status.present ? data.status.value : this.status,
      progress: data.progress.present ? data.progress.value : this.progress,
      speed: data.speed.present ? data.speed.value : this.speed,
      message: data.message.present ? data.message.value : this.message,
      completedChunks: data.completedChunks.present
          ? data.completedChunks.value
          : this.completedChunks,
      totalChunks: data.totalChunks.present
          ? data.totalChunks.value
          : this.totalChunks,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TransferTaskRow(')
          ..write('id: $id, ')
          ..write('peerId: $peerId, ')
          ..write('username: $username, ')
          ..write('type: $type, ')
          ..write('filePath: $filePath, ')
          ..write('targetPath: $targetPath, ')
          ..write('fileName: $fileName, ')
          ..write('fileSize: $fileSize, ')
          ..write('createdAtMillis: $createdAtMillis, ')
          ..write('storageName: $storageName, ')
          ..write('mimeType: $mimeType, ')
          ..write('status: $status, ')
          ..write('progress: $progress, ')
          ..write('speed: $speed, ')
          ..write('message: $message, ')
          ..write('completedChunks: $completedChunks, ')
          ..write('totalChunks: $totalChunks')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    peerId,
    username,
    type,
    filePath,
    targetPath,
    fileName,
    fileSize,
    createdAtMillis,
    storageName,
    mimeType,
    status,
    progress,
    speed,
    message,
    completedChunks,
    totalChunks,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TransferTaskRow &&
          other.id == this.id &&
          other.peerId == this.peerId &&
          other.username == this.username &&
          other.type == this.type &&
          other.filePath == this.filePath &&
          other.targetPath == this.targetPath &&
          other.fileName == this.fileName &&
          other.fileSize == this.fileSize &&
          other.createdAtMillis == this.createdAtMillis &&
          other.storageName == this.storageName &&
          other.mimeType == this.mimeType &&
          other.status == this.status &&
          other.progress == this.progress &&
          other.speed == this.speed &&
          other.message == this.message &&
          other.completedChunks == this.completedChunks &&
          other.totalChunks == this.totalChunks);
}

class TransferTasksCompanion extends UpdateCompanion<TransferTaskRow> {
  final Value<String> id;
  final Value<String> peerId;
  final Value<String> username;
  final Value<String> type;
  final Value<String> filePath;
  final Value<String> targetPath;
  final Value<String> fileName;
  final Value<int> fileSize;
  final Value<int> createdAtMillis;
  final Value<String> storageName;
  final Value<String?> mimeType;
  final Value<String> status;
  final Value<double> progress;
  final Value<String> speed;
  final Value<String> message;
  final Value<int> completedChunks;
  final Value<int> totalChunks;
  final Value<int> rowid;
  const TransferTasksCompanion({
    this.id = const Value.absent(),
    this.peerId = const Value.absent(),
    this.username = const Value.absent(),
    this.type = const Value.absent(),
    this.filePath = const Value.absent(),
    this.targetPath = const Value.absent(),
    this.fileName = const Value.absent(),
    this.fileSize = const Value.absent(),
    this.createdAtMillis = const Value.absent(),
    this.storageName = const Value.absent(),
    this.mimeType = const Value.absent(),
    this.status = const Value.absent(),
    this.progress = const Value.absent(),
    this.speed = const Value.absent(),
    this.message = const Value.absent(),
    this.completedChunks = const Value.absent(),
    this.totalChunks = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TransferTasksCompanion.insert({
    required String id,
    required String peerId,
    required String username,
    required String type,
    required String filePath,
    required String targetPath,
    required String fileName,
    required int fileSize,
    required int createdAtMillis,
    required String storageName,
    this.mimeType = const Value.absent(),
    required String status,
    this.progress = const Value.absent(),
    this.speed = const Value.absent(),
    this.message = const Value.absent(),
    this.completedChunks = const Value.absent(),
    this.totalChunks = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       peerId = Value(peerId),
       username = Value(username),
       type = Value(type),
       filePath = Value(filePath),
       targetPath = Value(targetPath),
       fileName = Value(fileName),
       fileSize = Value(fileSize),
       createdAtMillis = Value(createdAtMillis),
       storageName = Value(storageName),
       status = Value(status);
  static Insertable<TransferTaskRow> custom({
    Expression<String>? id,
    Expression<String>? peerId,
    Expression<String>? username,
    Expression<String>? type,
    Expression<String>? filePath,
    Expression<String>? targetPath,
    Expression<String>? fileName,
    Expression<int>? fileSize,
    Expression<int>? createdAtMillis,
    Expression<String>? storageName,
    Expression<String>? mimeType,
    Expression<String>? status,
    Expression<double>? progress,
    Expression<String>? speed,
    Expression<String>? message,
    Expression<int>? completedChunks,
    Expression<int>? totalChunks,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (peerId != null) 'peer_id': peerId,
      if (username != null) 'username': username,
      if (type != null) 'type': type,
      if (filePath != null) 'file_path': filePath,
      if (targetPath != null) 'target_path': targetPath,
      if (fileName != null) 'file_name': fileName,
      if (fileSize != null) 'file_size': fileSize,
      if (createdAtMillis != null) 'created_at_millis': createdAtMillis,
      if (storageName != null) 'storage_name': storageName,
      if (mimeType != null) 'mime_type': mimeType,
      if (status != null) 'status': status,
      if (progress != null) 'progress': progress,
      if (speed != null) 'speed': speed,
      if (message != null) 'message': message,
      if (completedChunks != null) 'completed_chunks': completedChunks,
      if (totalChunks != null) 'total_chunks': totalChunks,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TransferTasksCompanion copyWith({
    Value<String>? id,
    Value<String>? peerId,
    Value<String>? username,
    Value<String>? type,
    Value<String>? filePath,
    Value<String>? targetPath,
    Value<String>? fileName,
    Value<int>? fileSize,
    Value<int>? createdAtMillis,
    Value<String>? storageName,
    Value<String?>? mimeType,
    Value<String>? status,
    Value<double>? progress,
    Value<String>? speed,
    Value<String>? message,
    Value<int>? completedChunks,
    Value<int>? totalChunks,
    Value<int>? rowid,
  }) {
    return TransferTasksCompanion(
      id: id ?? this.id,
      peerId: peerId ?? this.peerId,
      username: username ?? this.username,
      type: type ?? this.type,
      filePath: filePath ?? this.filePath,
      targetPath: targetPath ?? this.targetPath,
      fileName: fileName ?? this.fileName,
      fileSize: fileSize ?? this.fileSize,
      createdAtMillis: createdAtMillis ?? this.createdAtMillis,
      storageName: storageName ?? this.storageName,
      mimeType: mimeType ?? this.mimeType,
      status: status ?? this.status,
      progress: progress ?? this.progress,
      speed: speed ?? this.speed,
      message: message ?? this.message,
      completedChunks: completedChunks ?? this.completedChunks,
      totalChunks: totalChunks ?? this.totalChunks,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (peerId.present) {
      map['peer_id'] = Variable<String>(peerId.value);
    }
    if (username.present) {
      map['username'] = Variable<String>(username.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (filePath.present) {
      map['file_path'] = Variable<String>(filePath.value);
    }
    if (targetPath.present) {
      map['target_path'] = Variable<String>(targetPath.value);
    }
    if (fileName.present) {
      map['file_name'] = Variable<String>(fileName.value);
    }
    if (fileSize.present) {
      map['file_size'] = Variable<int>(fileSize.value);
    }
    if (createdAtMillis.present) {
      map['created_at_millis'] = Variable<int>(createdAtMillis.value);
    }
    if (storageName.present) {
      map['storage_name'] = Variable<String>(storageName.value);
    }
    if (mimeType.present) {
      map['mime_type'] = Variable<String>(mimeType.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (progress.present) {
      map['progress'] = Variable<double>(progress.value);
    }
    if (speed.present) {
      map['speed'] = Variable<String>(speed.value);
    }
    if (message.present) {
      map['message'] = Variable<String>(message.value);
    }
    if (completedChunks.present) {
      map['completed_chunks'] = Variable<int>(completedChunks.value);
    }
    if (totalChunks.present) {
      map['total_chunks'] = Variable<int>(totalChunks.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TransferTasksCompanion(')
          ..write('id: $id, ')
          ..write('peerId: $peerId, ')
          ..write('username: $username, ')
          ..write('type: $type, ')
          ..write('filePath: $filePath, ')
          ..write('targetPath: $targetPath, ')
          ..write('fileName: $fileName, ')
          ..write('fileSize: $fileSize, ')
          ..write('createdAtMillis: $createdAtMillis, ')
          ..write('storageName: $storageName, ')
          ..write('mimeType: $mimeType, ')
          ..write('status: $status, ')
          ..write('progress: $progress, ')
          ..write('speed: $speed, ')
          ..write('message: $message, ')
          ..write('completedChunks: $completedChunks, ')
          ..write('totalChunks: $totalChunks, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SearchHistoriesTable extends SearchHistories
    with TableInfo<$SearchHistoriesTable, SearchHistoryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SearchHistoriesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _keywordMeta = const VerificationMeta(
    'keyword',
  );
  @override
  late final GeneratedColumn<String> keyword = GeneratedColumn<String>(
    'keyword',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _addedAtMillisMeta = const VerificationMeta(
    'addedAtMillis',
  );
  @override
  late final GeneratedColumn<int> addedAtMillis = GeneratedColumn<int>(
    'added_at_millis',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, keyword, addedAtMillis];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'search_histories';
  @override
  VerificationContext validateIntegrity(
    Insertable<SearchHistoryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('keyword')) {
      context.handle(
        _keywordMeta,
        keyword.isAcceptableOrUnknown(data['keyword']!, _keywordMeta),
      );
    } else if (isInserting) {
      context.missing(_keywordMeta);
    }
    if (data.containsKey('added_at_millis')) {
      context.handle(
        _addedAtMillisMeta,
        addedAtMillis.isAcceptableOrUnknown(
          data['added_at_millis']!,
          _addedAtMillisMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_addedAtMillisMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SearchHistoryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SearchHistoryRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      keyword: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}keyword'],
      )!,
      addedAtMillis: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}added_at_millis'],
      )!,
    );
  }

  @override
  $SearchHistoriesTable createAlias(String alias) {
    return $SearchHistoriesTable(attachedDatabase, alias);
  }
}

class SearchHistoryRow extends DataClass
    implements Insertable<SearchHistoryRow> {
  /// 自增主键
  final int id;

  /// 搜索关键词
  final String keyword;

  /// 添加时间（毫秒时间戳）
  ///
  /// 用于排序（最新的在前）
  final int addedAtMillis;
  const SearchHistoryRow({
    required this.id,
    required this.keyword,
    required this.addedAtMillis,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['keyword'] = Variable<String>(keyword);
    map['added_at_millis'] = Variable<int>(addedAtMillis);
    return map;
  }

  SearchHistoriesCompanion toCompanion(bool nullToAbsent) {
    return SearchHistoriesCompanion(
      id: Value(id),
      keyword: Value(keyword),
      addedAtMillis: Value(addedAtMillis),
    );
  }

  factory SearchHistoryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SearchHistoryRow(
      id: serializer.fromJson<int>(json['id']),
      keyword: serializer.fromJson<String>(json['keyword']),
      addedAtMillis: serializer.fromJson<int>(json['addedAtMillis']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'keyword': serializer.toJson<String>(keyword),
      'addedAtMillis': serializer.toJson<int>(addedAtMillis),
    };
  }

  SearchHistoryRow copyWith({int? id, String? keyword, int? addedAtMillis}) =>
      SearchHistoryRow(
        id: id ?? this.id,
        keyword: keyword ?? this.keyword,
        addedAtMillis: addedAtMillis ?? this.addedAtMillis,
      );
  SearchHistoryRow copyWithCompanion(SearchHistoriesCompanion data) {
    return SearchHistoryRow(
      id: data.id.present ? data.id.value : this.id,
      keyword: data.keyword.present ? data.keyword.value : this.keyword,
      addedAtMillis: data.addedAtMillis.present
          ? data.addedAtMillis.value
          : this.addedAtMillis,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SearchHistoryRow(')
          ..write('id: $id, ')
          ..write('keyword: $keyword, ')
          ..write('addedAtMillis: $addedAtMillis')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, keyword, addedAtMillis);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SearchHistoryRow &&
          other.id == this.id &&
          other.keyword == this.keyword &&
          other.addedAtMillis == this.addedAtMillis);
}

class SearchHistoriesCompanion extends UpdateCompanion<SearchHistoryRow> {
  final Value<int> id;
  final Value<String> keyword;
  final Value<int> addedAtMillis;
  const SearchHistoriesCompanion({
    this.id = const Value.absent(),
    this.keyword = const Value.absent(),
    this.addedAtMillis = const Value.absent(),
  });
  SearchHistoriesCompanion.insert({
    this.id = const Value.absent(),
    required String keyword,
    required int addedAtMillis,
  }) : keyword = Value(keyword),
       addedAtMillis = Value(addedAtMillis);
  static Insertable<SearchHistoryRow> custom({
    Expression<int>? id,
    Expression<String>? keyword,
    Expression<int>? addedAtMillis,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (keyword != null) 'keyword': keyword,
      if (addedAtMillis != null) 'added_at_millis': addedAtMillis,
    });
  }

  SearchHistoriesCompanion copyWith({
    Value<int>? id,
    Value<String>? keyword,
    Value<int>? addedAtMillis,
  }) {
    return SearchHistoriesCompanion(
      id: id ?? this.id,
      keyword: keyword ?? this.keyword,
      addedAtMillis: addedAtMillis ?? this.addedAtMillis,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (keyword.present) {
      map['keyword'] = Variable<String>(keyword.value);
    }
    if (addedAtMillis.present) {
      map['added_at_millis'] = Variable<int>(addedAtMillis.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SearchHistoriesCompanion(')
          ..write('id: $id, ')
          ..write('keyword: $keyword, ')
          ..write('addedAtMillis: $addedAtMillis')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $TransferTasksTable transferTasks = $TransferTasksTable(this);
  late final $SearchHistoriesTable searchHistories = $SearchHistoriesTable(
    this,
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    transferTasks,
    searchHistories,
  ];
}

typedef $$TransferTasksTableCreateCompanionBuilder =
    TransferTasksCompanion Function({
      required String id,
      required String peerId,
      required String username,
      required String type,
      required String filePath,
      required String targetPath,
      required String fileName,
      required int fileSize,
      required int createdAtMillis,
      required String storageName,
      Value<String?> mimeType,
      required String status,
      Value<double> progress,
      Value<String> speed,
      Value<String> message,
      Value<int> completedChunks,
      Value<int> totalChunks,
      Value<int> rowid,
    });
typedef $$TransferTasksTableUpdateCompanionBuilder =
    TransferTasksCompanion Function({
      Value<String> id,
      Value<String> peerId,
      Value<String> username,
      Value<String> type,
      Value<String> filePath,
      Value<String> targetPath,
      Value<String> fileName,
      Value<int> fileSize,
      Value<int> createdAtMillis,
      Value<String> storageName,
      Value<String?> mimeType,
      Value<String> status,
      Value<double> progress,
      Value<String> speed,
      Value<String> message,
      Value<int> completedChunks,
      Value<int> totalChunks,
      Value<int> rowid,
    });

class $$TransferTasksTableFilterComposer
    extends Composer<_$AppDatabase, $TransferTasksTable> {
  $$TransferTasksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get peerId => $composableBuilder(
    column: $table.peerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get username => $composableBuilder(
    column: $table.username,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get filePath => $composableBuilder(
    column: $table.filePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get targetPath => $composableBuilder(
    column: $table.targetPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fileName => $composableBuilder(
    column: $table.fileName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get fileSize => $composableBuilder(
    column: $table.fileSize,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtMillis => $composableBuilder(
    column: $table.createdAtMillis,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get storageName => $composableBuilder(
    column: $table.storageName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mimeType => $composableBuilder(
    column: $table.mimeType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get progress => $composableBuilder(
    column: $table.progress,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get speed => $composableBuilder(
    column: $table.speed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get message => $composableBuilder(
    column: $table.message,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get completedChunks => $composableBuilder(
    column: $table.completedChunks,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalChunks => $composableBuilder(
    column: $table.totalChunks,
    builder: (column) => ColumnFilters(column),
  );
}

class $$TransferTasksTableOrderingComposer
    extends Composer<_$AppDatabase, $TransferTasksTable> {
  $$TransferTasksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get peerId => $composableBuilder(
    column: $table.peerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get username => $composableBuilder(
    column: $table.username,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get filePath => $composableBuilder(
    column: $table.filePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get targetPath => $composableBuilder(
    column: $table.targetPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fileName => $composableBuilder(
    column: $table.fileName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fileSize => $composableBuilder(
    column: $table.fileSize,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtMillis => $composableBuilder(
    column: $table.createdAtMillis,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get storageName => $composableBuilder(
    column: $table.storageName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mimeType => $composableBuilder(
    column: $table.mimeType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get progress => $composableBuilder(
    column: $table.progress,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get speed => $composableBuilder(
    column: $table.speed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get message => $composableBuilder(
    column: $table.message,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get completedChunks => $composableBuilder(
    column: $table.completedChunks,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalChunks => $composableBuilder(
    column: $table.totalChunks,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TransferTasksTableAnnotationComposer
    extends Composer<_$AppDatabase, $TransferTasksTable> {
  $$TransferTasksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get peerId =>
      $composableBuilder(column: $table.peerId, builder: (column) => column);

  GeneratedColumn<String> get username =>
      $composableBuilder(column: $table.username, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get filePath =>
      $composableBuilder(column: $table.filePath, builder: (column) => column);

  GeneratedColumn<String> get targetPath => $composableBuilder(
    column: $table.targetPath,
    builder: (column) => column,
  );

  GeneratedColumn<String> get fileName =>
      $composableBuilder(column: $table.fileName, builder: (column) => column);

  GeneratedColumn<int> get fileSize =>
      $composableBuilder(column: $table.fileSize, builder: (column) => column);

  GeneratedColumn<int> get createdAtMillis => $composableBuilder(
    column: $table.createdAtMillis,
    builder: (column) => column,
  );

  GeneratedColumn<String> get storageName => $composableBuilder(
    column: $table.storageName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get mimeType =>
      $composableBuilder(column: $table.mimeType, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<double> get progress =>
      $composableBuilder(column: $table.progress, builder: (column) => column);

  GeneratedColumn<String> get speed =>
      $composableBuilder(column: $table.speed, builder: (column) => column);

  GeneratedColumn<String> get message =>
      $composableBuilder(column: $table.message, builder: (column) => column);

  GeneratedColumn<int> get completedChunks => $composableBuilder(
    column: $table.completedChunks,
    builder: (column) => column,
  );

  GeneratedColumn<int> get totalChunks => $composableBuilder(
    column: $table.totalChunks,
    builder: (column) => column,
  );
}

class $$TransferTasksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TransferTasksTable,
          TransferTaskRow,
          $$TransferTasksTableFilterComposer,
          $$TransferTasksTableOrderingComposer,
          $$TransferTasksTableAnnotationComposer,
          $$TransferTasksTableCreateCompanionBuilder,
          $$TransferTasksTableUpdateCompanionBuilder,
          (
            TransferTaskRow,
            BaseReferences<_$AppDatabase, $TransferTasksTable, TransferTaskRow>,
          ),
          TransferTaskRow,
          PrefetchHooks Function()
        > {
  $$TransferTasksTableTableManager(_$AppDatabase db, $TransferTasksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TransferTasksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TransferTasksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TransferTasksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> peerId = const Value.absent(),
                Value<String> username = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String> filePath = const Value.absent(),
                Value<String> targetPath = const Value.absent(),
                Value<String> fileName = const Value.absent(),
                Value<int> fileSize = const Value.absent(),
                Value<int> createdAtMillis = const Value.absent(),
                Value<String> storageName = const Value.absent(),
                Value<String?> mimeType = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<double> progress = const Value.absent(),
                Value<String> speed = const Value.absent(),
                Value<String> message = const Value.absent(),
                Value<int> completedChunks = const Value.absent(),
                Value<int> totalChunks = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TransferTasksCompanion(
                id: id,
                peerId: peerId,
                username: username,
                type: type,
                filePath: filePath,
                targetPath: targetPath,
                fileName: fileName,
                fileSize: fileSize,
                createdAtMillis: createdAtMillis,
                storageName: storageName,
                mimeType: mimeType,
                status: status,
                progress: progress,
                speed: speed,
                message: message,
                completedChunks: completedChunks,
                totalChunks: totalChunks,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String peerId,
                required String username,
                required String type,
                required String filePath,
                required String targetPath,
                required String fileName,
                required int fileSize,
                required int createdAtMillis,
                required String storageName,
                Value<String?> mimeType = const Value.absent(),
                required String status,
                Value<double> progress = const Value.absent(),
                Value<String> speed = const Value.absent(),
                Value<String> message = const Value.absent(),
                Value<int> completedChunks = const Value.absent(),
                Value<int> totalChunks = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TransferTasksCompanion.insert(
                id: id,
                peerId: peerId,
                username: username,
                type: type,
                filePath: filePath,
                targetPath: targetPath,
                fileName: fileName,
                fileSize: fileSize,
                createdAtMillis: createdAtMillis,
                storageName: storageName,
                mimeType: mimeType,
                status: status,
                progress: progress,
                speed: speed,
                message: message,
                completedChunks: completedChunks,
                totalChunks: totalChunks,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$TransferTasksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TransferTasksTable,
      TransferTaskRow,
      $$TransferTasksTableFilterComposer,
      $$TransferTasksTableOrderingComposer,
      $$TransferTasksTableAnnotationComposer,
      $$TransferTasksTableCreateCompanionBuilder,
      $$TransferTasksTableUpdateCompanionBuilder,
      (
        TransferTaskRow,
        BaseReferences<_$AppDatabase, $TransferTasksTable, TransferTaskRow>,
      ),
      TransferTaskRow,
      PrefetchHooks Function()
    >;
typedef $$SearchHistoriesTableCreateCompanionBuilder =
    SearchHistoriesCompanion Function({
      Value<int> id,
      required String keyword,
      required int addedAtMillis,
    });
typedef $$SearchHistoriesTableUpdateCompanionBuilder =
    SearchHistoriesCompanion Function({
      Value<int> id,
      Value<String> keyword,
      Value<int> addedAtMillis,
    });

class $$SearchHistoriesTableFilterComposer
    extends Composer<_$AppDatabase, $SearchHistoriesTable> {
  $$SearchHistoriesTableFilterComposer({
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

  ColumnFilters<String> get keyword => $composableBuilder(
    column: $table.keyword,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get addedAtMillis => $composableBuilder(
    column: $table.addedAtMillis,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SearchHistoriesTableOrderingComposer
    extends Composer<_$AppDatabase, $SearchHistoriesTable> {
  $$SearchHistoriesTableOrderingComposer({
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

  ColumnOrderings<String> get keyword => $composableBuilder(
    column: $table.keyword,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get addedAtMillis => $composableBuilder(
    column: $table.addedAtMillis,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SearchHistoriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $SearchHistoriesTable> {
  $$SearchHistoriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get keyword =>
      $composableBuilder(column: $table.keyword, builder: (column) => column);

  GeneratedColumn<int> get addedAtMillis => $composableBuilder(
    column: $table.addedAtMillis,
    builder: (column) => column,
  );
}

class $$SearchHistoriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SearchHistoriesTable,
          SearchHistoryRow,
          $$SearchHistoriesTableFilterComposer,
          $$SearchHistoriesTableOrderingComposer,
          $$SearchHistoriesTableAnnotationComposer,
          $$SearchHistoriesTableCreateCompanionBuilder,
          $$SearchHistoriesTableUpdateCompanionBuilder,
          (
            SearchHistoryRow,
            BaseReferences<
              _$AppDatabase,
              $SearchHistoriesTable,
              SearchHistoryRow
            >,
          ),
          SearchHistoryRow,
          PrefetchHooks Function()
        > {
  $$SearchHistoriesTableTableManager(
    _$AppDatabase db,
    $SearchHistoriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SearchHistoriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SearchHistoriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SearchHistoriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> keyword = const Value.absent(),
                Value<int> addedAtMillis = const Value.absent(),
              }) => SearchHistoriesCompanion(
                id: id,
                keyword: keyword,
                addedAtMillis: addedAtMillis,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String keyword,
                required int addedAtMillis,
              }) => SearchHistoriesCompanion.insert(
                id: id,
                keyword: keyword,
                addedAtMillis: addedAtMillis,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SearchHistoriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SearchHistoriesTable,
      SearchHistoryRow,
      $$SearchHistoriesTableFilterComposer,
      $$SearchHistoriesTableOrderingComposer,
      $$SearchHistoriesTableAnnotationComposer,
      $$SearchHistoriesTableCreateCompanionBuilder,
      $$SearchHistoriesTableUpdateCompanionBuilder,
      (
        SearchHistoryRow,
        BaseReferences<_$AppDatabase, $SearchHistoriesTable, SearchHistoryRow>,
      ),
      SearchHistoryRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$TransferTasksTableTableManager get transferTasks =>
      $$TransferTasksTableTableManager(_db, _db.transferTasks);
  $$SearchHistoriesTableTableManager get searchHistories =>
      $$SearchHistoriesTableTableManager(_db, _db.searchHistories);
}
