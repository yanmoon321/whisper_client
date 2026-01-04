import 'dart:io';
import 'package:flutter/foundation.dart';
import '../models/models.dart';

/// 本地文件服务
///
/// 提供访问设备文件系统的功能（权限由调用方处理）
class LocalFileService {
  /// 列出目录内容
  ///
  /// [path] 目录路径
  /// [showHidden] 是否显示隐藏文件
  Future<List<LocalFile>> listDirectory(
    String path, {
    bool showHidden = false,
  }) async {
    final dir = Directory(path);
    if (!await dir.exists()) {
      throw Exception('目录不存在: $path');
    }

    final files = <LocalFile>[];

    try {
      await for (final entity in dir.list(followLinks: false)) {
        final name = entity.path.split(Platform.pathSeparator).last;

        // 过滤隐藏文件
        if (!showHidden && name.startsWith('.')) {
          continue;
        }

        // 更稳健的类型识别
        final type = FileSystemEntity.typeSync(entity.path, followLinks: false);
        final isDir = type == FileSystemEntityType.directory;
        final dotIndex = name.lastIndexOf('.');
        final ext = (!isDir && dotIndex > 0 && dotIndex < name.length - 1)
            ? name.substring(dotIndex + 1).toLowerCase()
            : '';

        // 获取文件详情（大小、修改时间）
        final stat = await entity.stat();

        files.add(
          LocalFile(
            path: entity.path,
            name: name,
            isDirectory: isDir,
            extension: ext,
            size: isDir ? 0 : stat.size,
            modifiedTime: stat.modified,
          ),
        );
      }
    } catch (e) {
      debugPrint('列出目录失败: $e');
      rethrow;
    }

    // 排序：文件夹在前，然后按名称排序
    files.sort((a, b) {
      if (a.isDirectory && !b.isDirectory) return -1;
      if (!a.isDirectory && b.isDirectory) return 1;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });

    return files;
  }

  /// 获取文件详细信息（大小、修改时间）
  Future<LocalFile> getFileDetails(LocalFile file) async {
    final entity = file.isDirectory ? Directory(file.path) : File(file.path);
    return LocalFile.fromEntity(entity);
  }

  /// 获取父目录路径
  String? getParentPath(String path) {
    final parent = Directory(path).parent;
    if (parent.path == path || parent.path == '/') {
      return null;
    }
    return parent.path;
  }

  /// 检查路径是否可访问
  Future<bool> canAccess(String path) async {
    try {
      final dir = Directory(path);
      await dir.list().first;
      return true;
    } catch (e) {
      return false;
    }
  }
}
