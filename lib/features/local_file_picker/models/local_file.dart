import 'dart:io';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'local_file.freezed.dart';

/// 本地文件模型
@freezed
sealed class LocalFile with _$LocalFile {
  const factory LocalFile({
    /// 文件完整路径
    required String path,

    /// 文件名
    required String name,

    /// 是否是目录
    required bool isDirectory,

    /// 文件大小（字节），目录为 0
    @Default(0) int size,

    /// 修改时间
    DateTime? modifiedTime,

    /// 文件扩展名（小写，不含点）
    @Default('') String extension,
  }) = _LocalFile;

  const LocalFile._();

  /// 从 FileSystemEntity 创建
  static Future<LocalFile> fromEntity(FileSystemEntity entity) async {
    final stat = await entity.stat();
    final name = entity.path.split(Platform.pathSeparator).last;
    final isDir = entity is Directory;

    String ext = '';
    if (!isDir && name.contains('.')) {
      ext = name.split('.').last.toLowerCase();
    }

    return LocalFile(
      path: entity.path,
      name: name,
      isDirectory: isDir,
      size: isDir ? 0 : stat.size,
      modifiedTime: stat.modified,
      extension: ext,
    );
  }

  /// 同步创建（用于快速显示，不获取详细信息）
  static LocalFile fromEntitySync(FileSystemEntity entity) {
    final name = entity.path.split(Platform.pathSeparator).last;
    final type = FileSystemEntity.typeSync(entity.path, followLinks: false);
    final isDir = type == FileSystemEntityType.directory;

    String ext = '';
    final dotIndex = name.lastIndexOf('.');
    if (!isDir && dotIndex > 0 && dotIndex < name.length - 1) {
      ext = name.substring(dotIndex + 1).toLowerCase();
    }

    return LocalFile(
      path: entity.path,
      name: name,
      isDirectory: isDir,
      extension: ext,
    );
  }

  /// 是否是图片
  bool get isImage {
    const imageExts = {
      'jpg',
      'jpeg',
      'png',
      'gif',
      'webp',
      'bmp',
      'heic',
      'heif',
    };
    return imageExts.contains(extension);
  }

  /// 是否是视频
  bool get isVideo {
    const videoExts = {'mp4', 'mov', 'avi', 'mkv', 'wmv', 'flv', 'webm', '3gp'};
    return videoExts.contains(extension);
  }

  /// 是否是音频
  bool get isAudio {
    const audioExts = {'mp3', 'wav', 'flac', 'aac', 'ogg', 'm4a', 'wma'};
    return audioExts.contains(extension);
  }

  /// 是否是文档
  bool get isDocument {
    const docExts = {
      'pdf',
      'doc',
      'docx',
      'xls',
      'xlsx',
      'ppt',
      'pptx',
      'txt',
      'md',
    };
    return docExts.contains(extension);
  }

  /// 是否是压缩包
  bool get isArchive {
    const archiveExts = {'zip', 'rar', '7z', 'tar', 'gz', 'bz2'};
    return archiveExts.contains(extension);
  }
}
