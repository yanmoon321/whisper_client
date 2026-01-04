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

/// 帖子附件模型 - 匹配后端API返回格式
class PostAttachment {
  final String path;
  final String fileName;
  final String fileType;
  final int? id;
  final String? postId;
  final String? storageUuid;

  /// 图片宽度（像素，前端本地使用，用于瀑布流布局）
  final int? width;

  /// 图片高度（像素，前端本地使用，用于瀑布流布局）
  final int? height;

  /// 图片缩略图数据（前端本地缓存，用于编辑器预览）
  final List<int>? thumbnailData;

  const PostAttachment({
    required this.path,
    required this.fileName,
    required this.fileType,
    this.id,
    this.postId,
    this.storageUuid,
    this.width,
    this.height,
    this.thumbnailData,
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
    };
  }

  /// 根据fileType判断媒体类型
  MediaType get mediaType {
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

  /// 获取完整文件路径
  String get fullPath {
    if (path.endsWith('/')) {
      return '$path$fileName';
    }
    return '$path/$fileName';
  }

  PostAttachment copyWith({
    String? path,
    String? fileName,
    String? fileType,
    int? id,
    String? postId,
    String? storageUuid,
    int? width,
    int? height,
    List<int>? thumbnailData,
  }) {
    return PostAttachment(
      path: path ?? this.path,
      fileName: fileName ?? this.fileName,
      fileType: fileType ?? this.fileType,
      id: id ?? this.id,
      postId: postId ?? this.postId,
      storageUuid: storageUuid ?? this.storageUuid,
      width: width ?? this.width,
      height: height ?? this.height,
      thumbnailData: thumbnailData ?? this.thumbnailData,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PostAttachment &&
        other.path == path &&
        other.fileName == fileName;
  }

  @override
  int get hashCode => Object.hash(path, fileName);

  @override
  String toString() {
    return 'PostAttachment(fileName: $fileName, fileType: $fileType, mediaType: $mediaType)';
  }
}
