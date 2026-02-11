import 'package:flutter/material.dart';

/// 文件格式化工具类
///
/// 提供文件大小、日期格式化和文件图标获取功能
/// 实现文件图标缓存映射以避免重复的 switch 语句
class FileFormatUtils {
  FileFormatUtils._();

  /// 文件图标缓存映射
  /// key: 文件扩展名（小写）
  /// value: (IconData, Color) 元组
  static final Map<String, (IconData, Color)> _iconCache = {};

  /// 扩展名到图标的映射表
  static final Map<String, (IconData, Color)> _extensionIconMap = {
    // 图片文件
    'jpg': (Icons.image, const Color(0xFF4CAF50)),
    'jpeg': (Icons.image, const Color(0xFF4CAF50)),
    'png': (Icons.image, const Color(0xFF4CAF50)),
    'gif': (Icons.image, const Color(0xFF4CAF50)),
    'webp': (Icons.image, const Color(0xFF4CAF50)),
    // 视频文件
    'mp4': (Icons.video_file, const Color(0xFF9C27B0)),
    'avi': (Icons.video_file, const Color(0xFF9C27B0)),
    'mov': (Icons.video_file, const Color(0xFF9C27B0)),
    'mkv': (Icons.video_file, const Color(0xFF9C27B0)),
    // 音频文件
    'mp3': (Icons.audio_file, const Color(0xFFFF9800)),
    'wav': (Icons.audio_file, const Color(0xFFFF9800)),
    'flac': (Icons.audio_file, const Color(0xFFFF9800)),
    // 文档文件
    'pdf': (Icons.picture_as_pdf, const Color(0xFFF44336)),
    'doc': (Icons.description, const Color(0xFF2196F3)),
    'docx': (Icons.description, const Color(0xFF2196F3)),
    'xls': (Icons.table_chart, const Color(0xFF4CAF50)),
    'xlsx': (Icons.table_chart, const Color(0xFF4CAF50)),
    // 压缩文件
    'zip': (Icons.folder_zip, const Color(0xFF795548)),
    'rar': (Icons.folder_zip, const Color(0xFF795548)),
    '7z': (Icons.folder_zip, const Color(0xFF795548)),
  };

  /// 默认文件图标
  static const (IconData, Color) _defaultIcon = (
    Icons.insert_drive_file,
    Color(0xFF607D8B),
  );

  /// 格式化字节数为人类可读的大小字符串
  ///
  /// [bytes] 字节数，可为 null
  /// 返回格式化后的字符串，如 "1.95 GB"、"25.6 MB"、"256 KB"
  /// 如果 bytes 为 null，返回 "—"
  static String formatBytes(int? bytes) {
    if (bytes == null) return '—';
    const units = ['B', 'KB', 'MB', 'GB', 'TB'];
    double v = bytes.toDouble();
    int i = 0;
    while (v >= 1024 && i < units.length - 1) {
      v /= 1024;
      i++;
    }

    // 根据数值大小决定小数位数，避免 1.95 GB 被四舍五入成 2.0 GB
    int decimals;
    if (v >= 100) {
      decimals = 0; // 100+ 不显示小数
    } else if (v >= 10) {
      decimals = 1; // 10-99 显示 1 位小数
    } else {
      decimals = 2; // <10 显示 2 位小数（如 1.95 GB）
    }

    return '${v.toStringAsFixed(decimals)} ${units[i]}';
  }

  /// 格式化日期时间为字符串
  ///
  /// [dt] DateTime 对象，可为 null
  /// 返回格式化后的字符串，如 "2024.01.15 14:30"
  /// 如果 dt 为 null，返回 "—"
  static String formatDate(DateTime? dt) {
    if (dt == null) return '—';
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$y.$m.$d $hh:$mm';
  }

  /// 根据文件名获取对应的图标和颜色
  ///
  /// [fileName] 文件名
  /// 返回 (IconData, Color) 元组
  /// 使用缓存避免重复计算
  static (IconData, Color) getFileIcon(String fileName) {
    final ext = _getExtension(fileName);

    // 先从缓存中查找
    if (_iconCache.containsKey(ext)) {
      return _iconCache[ext]!;
    }

    // 从映射表中查找
    final icon = _extensionIconMap[ext] ?? _defaultIcon;

    // 缓存结果
    _iconCache[ext] = icon;

    return icon;
  }

  /// 获取文件扩展名（小写）
  static String _getExtension(String fileName) {
    final dotIndex = fileName.lastIndexOf('.');
    if (dotIndex == -1 || dotIndex == fileName.length - 1) {
      return '';
    }
    return fileName.substring(dotIndex + 1).toLowerCase();
  }

  /// 清除图标缓存（用于测试或内存优化）
  static void clearIconCache() {
    _iconCache.clear();
  }
}
