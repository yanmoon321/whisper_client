import 'package:mime/mime.dart';

/// MIME 类型工具类
///
/// 封装 mime 包，并补充常见但未注册的扩展名映射
class MimeUtils {
  MimeUtils._();

  /// 根据文件名获取 MIME 类型
  ///
  /// 优先使用 mime 包查找，找不到则使用补充映射
  /// 都找不到返回 application/octet-stream
  static String getMimeType(String fileName) {
    // 先用 mime 包查找
    final mimeType = lookupMimeType(fileName);
    if (mimeType != null) return mimeType;

    // 补充常见但未注册的类型
    final dotIndex = fileName.lastIndexOf('.');
    if (dotIndex <= 0 || dotIndex == fileName.length - 1) {
      return 'application/octet-stream';
    }
    final ext = fileName.substring(dotIndex + 1).toLowerCase();

    return _extraMimeTypes[ext] ?? 'application/octet-stream';
  }

  /// 补充的 MIME 类型映射（mime 包未包含的常见类型）
  static const Map<String, String> _extraMimeTypes = {
    // 字幕/歌词
    'lrc': 'text/plain',
    'ass': 'text/plain',
    'srt': 'text/plain',
    'vtt': 'text/vtt',

    // 配置文件
    'ini': 'text/plain',
    'conf': 'text/plain',
    'cfg': 'text/plain',

    // 开发相关
    'gradle': 'text/plain',
    'properties': 'text/plain',
    'gitignore': 'text/plain',
    'dockerignore': 'text/plain',
    'editorconfig': 'text/plain',

    // 其他
    'log': 'text/plain',
    'nfo': 'text/plain',
  };
}
