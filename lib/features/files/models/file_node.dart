/// 文件类型大类，用于 UI 展示和筛选
enum FileType {
  folder,
  image,
  video,
  audio,
  document,
  archive,
  code,
  text,
  other,
}

/// 文档子类型（细分 Word/Excel/PPT/PDF）
enum DocumentKind { word, excel, powerpoint, pdf, other }

/// 统一的文件节点模型（文件/文件夹）
class FileNode {
  /// 节点ID（整数，对应后端 nodeid）
  final int nodeid;

  /// 字符串ID（为了兼容性保留，通常是 nodeid 的字符串形式）
  final String id;
  final String name;
  final String path; // 绝对/卷内路径
  final bool isDirectory;
  final String? parentId;

  /// 存储空间 UUID
  final String? storageUuid;

  /// 存储空间名称
  final String? storageName;

  /// 文件 UUID 名称（用于社区附件上传）
  final String? fileUuidName;

  /// 字节大小（文件夹可为 null 或 0）
  final int? sizeBytes;
  final DateTime? createdAt;
  final DateTime? modifiedAt;

  /// 文件 MIME 类型，例如 "image/jpeg"、"application/pdf" 等
  final String? fileType;

  /// 文件扩展名（不含点），例如 "jpg"、"mp4"、"pdf"
  final String? extension;

  /// 文件类型（基于 mime/扩展名推断）
  final FileType type;

  /// 对文档类型进行细分（Word/Excel/PPT/PDF）
  final DocumentKind? documentKind;

  const FileNode({
    required this.nodeid,
    required this.id,
    required this.name,
    required this.path,
    required this.isDirectory,
    this.parentId,
    this.storageUuid,
    this.storageName,
    this.fileUuidName,
    this.sizeBytes,
    this.createdAt,
    this.modifiedAt,
    this.fileType,
    this.extension,
    required this.type,
    this.documentKind,
  });

  /// 便捷构造：文件夹
  factory FileNode.folder({
    required String id,
    required String name,
    required String path,
    int? nodeid,
    String? parentId,
    String? storageUuid,
    String? storageName,
    DateTime? createdAt,
    DateTime? modifiedAt,
  }) {
    return FileNode(
      nodeid: nodeid ?? int.tryParse(id) ?? 0,
      id: id,
      name: name,
      path: path,
      isDirectory: true,
      parentId: parentId,
      storageUuid: storageUuid,
      storageName: storageName,
      sizeBytes: null,
      createdAt: createdAt,
      modifiedAt: modifiedAt,
      fileType: null,
      extension: null,
      type: FileType.folder,
      documentKind: null,
    );
  }

  /// 便捷构造：文件（自动根据扩展名/ mime 推断类型）
  factory FileNode.file({
    required String id,
    required String name,
    required String path,
    int? nodeid,
    String? parentId,
    String? storageUuid,
    String? storageName,
    String? fileUuidName,
    int? sizeBytes,
    DateTime? createdAt,
    DateTime? modifiedAt,
    String? fileType,
  }) {
    final ext = _extensionFromName(name);
    final classification = _classify(mimeType: fileType, extension: ext);
    return FileNode(
      nodeid: nodeid ?? int.tryParse(id) ?? 0,
      id: id,
      name: name,
      path: path,
      isDirectory: false,
      parentId: parentId,
      storageUuid: storageUuid,
      storageName: storageName,
      fileUuidName: fileUuidName,
      sizeBytes: sizeBytes,
      createdAt: createdAt,
      modifiedAt: modifiedAt,
      fileType: fileType,
      extension: ext,
      type: classification.type,
      documentKind: classification.documentKind,
    );
  }

  FileNode copyWith({
    int? nodeid,
    String? id,
    String? name,
    String? path,
    bool? isDirectory,
    String? parentId,
    String? storageUuid,
    String? storageName,
    String? fileUuidName,
    int? sizeBytes,
    DateTime? createdAt,
    DateTime? modifiedAt,
    String? fileType,
    String? extension,
    FileType? type,
    DocumentKind? documentKind,
  }) {
    return FileNode(
      nodeid: nodeid ?? this.nodeid,
      id: id ?? this.id,
      name: name ?? this.name,
      path: path ?? this.path,
      isDirectory: isDirectory ?? this.isDirectory,
      parentId: parentId ?? this.parentId,
      storageUuid: storageUuid ?? this.storageUuid,
      storageName: storageName ?? this.storageName,
      fileUuidName: fileUuidName ?? this.fileUuidName,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      createdAt: createdAt ?? this.createdAt,
      modifiedAt: modifiedAt ?? this.modifiedAt,
      fileType: fileType ?? this.fileType,
      extension: extension ?? this.extension,
      type: type ?? this.type,
      documentKind: documentKind ?? this.documentKind,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'nodeid': nodeid,
      'id': id,
      'name': name,
      'path': path,
      'isDirectory': isDirectory,
      'parentId': parentId,
      'storage_uuid': storageUuid,
      'storageName': storageName,
      'file_uuid_name': fileUuidName,
      'sizeBytes': sizeBytes,
      'createdAt': createdAt?.toIso8601String(),
      'modifiedAt': modifiedAt?.toIso8601String(),
      'file_type': fileType,
      'extension': extension,
      'type': type.name,
      'documentKind': documentKind?.name,
    };
  }

  factory FileNode.fromJson(Map<String, dynamic> json) {
    final typeName = json['type'] as String?;
    final docKindName = json['documentKind'] as String?;
    final nodeid =
        json['nodeid'] as int? ??
        int.tryParse(json['id']?.toString() ?? '0') ??
        0;
    return FileNode(
      nodeid: nodeid,
      id: json['id']?.toString() ?? nodeid.toString(),
      name: json['name'] as String,
      path: json['path'] as String,
      isDirectory: json['isDirectory'] as bool,
      parentId: json['parentId'] as String?,
      storageUuid: json['storage_uuid'] as String?,
      storageName: json['storageName'] as String?,
      fileUuidName: json['file_uuid_name'] as String?,
      sizeBytes: json['sizeBytes'] as int?,
      createdAt: (json['createdAt'] as String?) != null
          ? DateTime.parse(json['createdAt'] as String)
          : null,
      modifiedAt: (json['modifiedAt'] as String?) != null
          ? DateTime.parse(json['modifiedAt'] as String)
          : null,
      fileType: json['file_type'] as String?,
      extension: json['extension'] as String?,
      type: _fileTypeFromName(typeName),
      documentKind: _docKindFromName(docKindName),
    );
  }

  static FileType _fileTypeFromName(String? name) {
    switch (name) {
      case 'folder':
        return FileType.folder;
      case 'image':
        return FileType.image;
      case 'video':
        return FileType.video;
      case 'audio':
        return FileType.audio;
      case 'document':
        return FileType.document;
      case 'archive':
        return FileType.archive;
      case 'code':
        return FileType.code;
      case 'text':
        return FileType.text;
      default:
        return FileType.other;
    }
  }

  //返回文档类型
  static DocumentKind? _docKindFromName(String? name) {
    switch (name) {
      case 'word':
        return DocumentKind.word;
      case 'excel':
        return DocumentKind.excel;
      case 'powerpoint':
        return DocumentKind.powerpoint;
      case 'pdf':
        return DocumentKind.pdf;
      case 'other':
        return DocumentKind.other;
      default:
        return null;
    }
  }
}

class _Classification {
  final FileType type;
  final DocumentKind? documentKind;
  const _Classification(this.type, this.documentKind);
}

_Classification _classify({String? mimeType, String? extension}) {
  final ext = (extension ?? '').toLowerCase();
  final mime = (mimeType ?? '').toLowerCase();

  if (mime.startsWith('image/') || _images.contains(ext)) {
    return const _Classification(FileType.image, null);
  }
  if (mime.startsWith('video/') || _videos.contains(ext)) {
    return const _Classification(FileType.video, null);
  }
  if (mime.startsWith('audio/') || _audios.contains(ext)) {
    return const _Classification(FileType.audio, null);
  }

  if (mime == 'application/pdf' || ext == 'pdf') {
    return const _Classification(FileType.document, DocumentKind.pdf);
  }

  if (_words.contains(ext) ||
      mime == 'application/msword' ||
      mime ==
          'application/vnd.openxmlformats-officedocument.wordprocessingml.document') {
    return const _Classification(FileType.document, DocumentKind.word);
  }
  if (_excels.contains(ext) ||
      mime == 'application/vnd.ms-excel' ||
      mime ==
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet') {
    return const _Classification(FileType.document, DocumentKind.excel);
  }
  if (_ppts.contains(ext) ||
      mime == 'application/vnd.ms-powerpoint' ||
      mime ==
          'application/vnd.openxmlformats-officedocument.presentationml.presentation') {
    return const _Classification(FileType.document, DocumentKind.powerpoint);
  }

  if (_texts.contains(ext) || mime.startsWith('text/')) {
    return const _Classification(FileType.text, null);
  }

  if (_codes.contains(ext)) {
    return const _Classification(FileType.code, null);
  }

  if (_archives.contains(ext) ||
      mime == 'application/zip' ||
      mime == 'application/x-7z-compressed' ||
      mime == 'application/x-tar' ||
      mime == 'application/gzip') {
    return const _Classification(FileType.archive, null);
  }

  return const _Classification(FileType.other, null);
}

String? _extensionFromName(String name) {
  final idx = name.lastIndexOf('.');
  if (idx <= 0 || idx == name.length - 1) return null;
  return name.substring(idx + 1).toLowerCase();
}

const Set<String> _images = {
  'jpg',
  'jpeg',
  'png',
  'gif',
  'webp',
  'bmp',
  'tiff',
  'svg',
};
const Set<String> _videos = {'mp4', 'mov', 'avi', 'mkv', 'webm'};
const Set<String> _audios = {'mp3', 'wav', 'flac', 'aac', 'ogg', 'm4a'};
const Set<String> _words = {'doc', 'docx'};
const Set<String> _excels = {'xls', 'xlsx'};
const Set<String> _ppts = {'ppt', 'pptx'};
const Set<String> _texts = {'txt', 'md', 'json', 'yaml', 'yml', 'csv', 'log'};
const Set<String> _codes = {
  'dart',
  'js',
  'ts',
  'java',
  'kt',
  'swift',
  'py',
  'c',
  'cpp',
  'h',
  'cs',
  'go',
  'rs',
  'html',
  'css',
};
const Set<String> _archives = {'zip', 'rar', '7z', 'tar', 'gz', 'bz2'};
