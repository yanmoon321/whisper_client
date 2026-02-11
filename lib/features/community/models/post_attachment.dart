import 'dart:typed_data';

/// 媒体类型枚举
enum MediaType {
  image,
  video,
  audio,
  document;

  static MediaType fromString(String? value) {
    switch (value?.toLowerCase()) {
      case 'image':
        return MediaType.image;
      case 'video':
        return MediaType.video;
      case 'audio':
        return MediaType.audio;
      case 'document':
        return MediaType.document;
      default:
        return MediaType.document;
    }
  }

  String toJson() => name;
}

/// 附件来源类型
enum AttachmentSourceType {
  /// 本地文件（手机上传）
  local,

  /// NAS 文件
  nas;

  String toJson() => name;

  static AttachmentSourceType fromString(String? value) {
    switch (value?.toLowerCase()) {
      case 'local':
        return AttachmentSourceType.local;
      case 'nas':
        return AttachmentSourceType.nas;
      default:
        return AttachmentSourceType.nas;
    }
  }
}

/// 附件用途类型
enum AttachmentUsageType {
  /// 轮播图（图片/视频）
  carousel,

  /// 附件（文件）
  attach;

  String toJson() => name;

  static AttachmentUsageType fromString(String? value) {
    switch (value?.toLowerCase()) {
      case 'carousel':
        return AttachmentUsageType.carousel;
      case 'attach':
        return AttachmentUsageType.attach;
      default:
        return AttachmentUsageType.attach;
    }
  }
}

/// 帖子附件模型 - 匹配后端API返回格式
class PostAttachment {
  final String path;
  final String fileName;
  final String fileType;
  final int? id;
  final String? postId;
  final String? storageUuid;

  /// 附件来源：local（手机上传）或 nas（NAS 文件）
  final AttachmentSourceType source;

  /// 附件用途：carousel（轮播图）或 attach（附件）
  final AttachmentUsageType usage;

  /// 文件 UUID 名称
  /// - local 来源：由 uploadTempAttachment 接口返回
  /// - nas 来源：由后端 getDirs 接口返回（暂未实现）
  final String? fileUuidName;

  /// 本地文件路径（仅 local 来源使用，用于读取文件内容上传）
  final String? localFilePath;

  /// 图片宽度（像素，前端本地使用，用于瀑布流布局）
  final int? width;

  /// 图片高度（像素，前端本地使用，用于瀑布流布局）
  final int? height;

  /// 图片缩略图数据（前端本地缓存，用于编辑器预览）
  /// 使用 Uint8List 避免每次显示时都需要转换
  final Uint8List? thumbnailData;

  /// 强制覆盖的媒体类型（用于前端显示控制，例如强制将图片显示为文件）
  final MediaType? overrideMediaType;

  /// 是否正在上传（用于编辑器显示上传中状态）
  final bool isUploading;

  /// 是否上传失败（用于编辑器显示重试按钮）
  final bool hasUploadError;

  /// 是否使用绝对路径（公共帖子使用）
  final bool isAbsolutePath;

  /// 绝对路径前缀（公共帖子使用，如 /home/wxbnas/runtime）
  final String? absolutePathPrefix;

  const PostAttachment({
    required this.path,
    required this.fileName,
    required this.fileType,
    this.id,
    this.postId,
    this.storageUuid,
    this.source = AttachmentSourceType.nas,
    this.usage = AttachmentUsageType.attach,
    this.fileUuidName,
    this.localFilePath,
    this.width,
    this.height,
    this.thumbnailData,
    this.overrideMediaType,
    this.isUploading = false,
    this.hasUploadError = false,
    this.isAbsolutePath = false,
    this.absolutePathPrefix,
  });

  factory PostAttachment.fromJson(Map<String, dynamic> json) {
    return PostAttachment(
      path: json['path']?.toString() ?? '',
      fileName: json['file_name']?.toString() ?? '',
      fileType: json['file_type']?.toString() ?? '',
      id: json['id'] is int
          ? json['id']
          : int.tryParse(json['id']?.toString() ?? ''),
      postId: json['post_id']?.toString(),
      storageUuid: json['storage_uuid']?.toString(),
      source: AttachmentSourceType.fromString(json['source']?.toString()),
      usage: AttachmentUsageType.fromString(json['usage']?.toString()),
      fileUuidName: json['file_uuid_name']?.toString(),
      localFilePath: json['local_file_path']?.toString(),
      overrideMediaType: json['override_media_type'] != null
          ? MediaType.fromString(json['override_media_type'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'path': path,
      'file_name': fileName,
      'file_type': fileType,
      if (id != null) 'id': id,
      if (postId != null) 'post_id': postId,
      if (storageUuid != null) 'storage_uuid': storageUuid,
      'source': source.toJson(),
      'usage': usage.toJson(),
      if (fileUuidName != null) 'file_uuid_name': fileUuidName,
      if (localFilePath != null) 'local_file_path': localFilePath,
      if (overrideMediaType != null)
        'override_media_type': overrideMediaType!.name,
    };
  }

  /// 根据fileType判断媒体类型
  MediaType get mediaType {
    if (overrideMediaType != null) return overrideMediaType!;

    final type = fileType.toLowerCase();
    final name = fileName.toLowerCase();

    // 检查图片类型
    if (_isImageType(type) || _isImageExtension(name)) {
      return MediaType.image;
    }

    // 检查视频类型
    if (_isVideoType(type) || _isVideoExtension(name)) {
      return MediaType.video;
    }

    // 检查音频类型
    if (_isAudioType(type) || _isAudioExtension(name)) {
      return MediaType.audio;
    }

    // 默认为文档类型
    return MediaType.document;
  }

  static bool _isImageType(String type) {
    const imageTypes = [
      'jpg',
      'jpeg',
      'png',
      'gif',
      'webp',
      'bmp',
      'svg',
      'image',
      'jpegimage',
      'pngimage',
    ];
    return imageTypes.any((e) => type.contains(e));
  }

  static bool _isImageExtension(String name) {
    const imageExtensions = [
      '.jpg',
      '.jpeg',
      '.png',
      '.gif',
      '.webp',
      '.bmp',
      '.svg',
    ];
    return imageExtensions.any((e) => name.endsWith(e));
  }

  static bool _isVideoType(String type) {
    const videoTypes = ['mp4', 'mov', 'avi', 'mkv', 'wmv', 'flv', 'video'];
    return videoTypes.any((e) => type.contains(e));
  }

  static bool _isVideoExtension(String name) {
    const videoExtensions = ['.mp4', '.mov', '.avi', '.mkv', '.wmv', '.flv'];
    return videoExtensions.any((e) => name.endsWith(e));
  }

  static bool _isAudioType(String type) {
    const audioTypes = ['mp3', 'wav', 'aac', 'flac', 'ogg', 'wma', 'audio'];
    return audioTypes.any((e) => type.contains(e));
  }

  static bool _isAudioExtension(String name) {
    const audioExtensions = ['.mp3', '.wav', '.aac', '.flac', '.ogg', '.wma'];
    return audioExtensions.any((e) => name.endsWith(e));
  }

  /// 获取完整文件路径（用于下载）
  ///
  /// 优先使用 fileUuidName（后端存储的实际文件名），
  /// 如果没有则回退到 fileName
  /// 公共帖子使用绝对路径：path/fileName（不加前导 /）
  String get fullPath {
    final name = fileUuidName ?? fileName;

    // 公共帖子使用绝对路径（不加前导 /）
    if (isAbsolutePath) {
      // 移除 path 开头的 / （如果有）
      final cleanPath = path.startsWith('/') ? path.substring(1) : path;
      if (cleanPath.endsWith('/')) {
        return '$cleanPath$name';
      }
      return '$cleanPath/$name';
    }

    // 本地帖子使用相对路径
    if (path.endsWith('/')) {
      return '$path$name';
    }
    return '$path/$name';
  }

  PostAttachment copyWith({
    String? path,
    String? fileName,
    String? fileType,
    int? id,
    String? postId,
    String? storageUuid,
    AttachmentSourceType? source,
    AttachmentUsageType? usage,
    String? fileUuidName,
    String? localFilePath,
    int? width,
    int? height,
    Uint8List? thumbnailData,
    MediaType? overrideMediaType,
    bool? isUploading,
    bool? hasUploadError,
    bool? isAbsolutePath,
    String? absolutePathPrefix,
  }) {
    return PostAttachment(
      path: path ?? this.path,
      fileName: fileName ?? this.fileName,
      fileType: fileType ?? this.fileType,
      id: id ?? this.id,
      postId: postId ?? this.postId,
      storageUuid: storageUuid ?? this.storageUuid,
      source: source ?? this.source,
      usage: usage ?? this.usage,
      fileUuidName: fileUuidName ?? this.fileUuidName,
      localFilePath: localFilePath ?? this.localFilePath,
      width: width ?? this.width,
      height: height ?? this.height,
      thumbnailData: thumbnailData ?? this.thumbnailData,
      overrideMediaType: overrideMediaType ?? this.overrideMediaType,
      isUploading: isUploading ?? this.isUploading,
      hasUploadError: hasUploadError ?? this.hasUploadError,
      isAbsolutePath: isAbsolutePath ?? this.isAbsolutePath,
      absolutePathPrefix: absolutePathPrefix ?? this.absolutePathPrefix,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PostAttachment &&
        other.path == path &&
        other.fileName == fileName &&
        other.fileType == fileType &&
        other.id == id &&
        other.postId == postId &&
        other.storageUuid == storageUuid &&
        other.source == source &&
        other.usage == usage &&
        other.fileUuidName == fileUuidName &&
        other.localFilePath == localFilePath &&
        other.width == width &&
        other.height == height &&
        other.thumbnailData == thumbnailData &&
        other.overrideMediaType == overrideMediaType &&
        other.isUploading == isUploading &&
        other.hasUploadError == hasUploadError &&
        other.isAbsolutePath == isAbsolutePath &&
        other.absolutePathPrefix == absolutePathPrefix;
  }

  @override
  int get hashCode => Object.hash(
    path,
    fileName,
    fileType,
    id,
    postId,
    storageUuid,
    source,
    usage,
    fileUuidName,
    localFilePath,
    width,
    height,
    thumbnailData,
    overrideMediaType,
    isUploading,
    hasUploadError,
    isAbsolutePath,
    absolutePathPrefix,
  );

  @override
  String toString() {
    return 'PostAttachment(fileName: $fileName, fileType: $fileType, mediaType: $mediaType, overrideMediaType: $overrideMediaType)';
  }
}
