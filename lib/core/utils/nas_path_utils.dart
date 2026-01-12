/// NAS 路径工具类
///
/// 统一处理 NAS 文件路径的构建和解析，避免各处重复代码
class NasPathUtils {
  NasPathUtils._();

  /// 构建缓存 key / 完整路径
  ///
  /// 格式: `storageUuid/username/path`
  ///
  /// 参数：
  /// - storageUuid: 存储空间 UUID
  /// - username: 用户名
  /// - path: 相对路径（可带或不带前导斜杠）
  ///
  /// 示例：
  /// ```dart
  /// NasPathUtils.buildKey('uuid-123', 'suzy', '/777/photo.png')
  /// // 返回: 'uuid-123/suzy/777/photo.png'
  /// ```
  static String buildKey({
    required String storageUuid,
    required String username,
    required String path,
  }) {
    final normalizedPath = path.startsWith('/') ? path.substring(1) : path;
    return '$storageUuid/$username/$normalizedPath';
  }

  /// 从缓存 key 解析出路径组件
  ///
  /// 输入格式: `storageUuid/username/path/to/file`
  ///
  /// 返回 null 如果格式不正确（少于 3 个部分）
  ///
  /// 示例：
  /// ```dart
  /// final parsed = NasPathUtils.parseKey('uuid-123/suzy/777/photo.png');
  /// // parsed.storageUuid = 'uuid-123'
  /// // parsed.username = 'suzy'
  /// // parsed.path = '777/photo.png'
  /// ```
  static NasPathComponents? parseKey(String key) {
    final parts = key.split('/');
    if (parts.length < 3) return null;

    return NasPathComponents(
      storageUuid: parts[0],
      username: parts[1],
      path: parts.sublist(2).join('/'),
    );
  }

  /// 从完整路径（带前导斜杠）解析
  ///
  /// 输入格式: `/storageUuid/username/path/to/file`
  ///
  /// 示例：
  /// ```dart
  /// final parsed = NasPathUtils.parseFullPath('/uuid-123/suzy/777/photo.png');
  /// ```
  static NasPathComponents? parseFullPath(String fullPath) {
    final normalized = fullPath.startsWith('/')
        ? fullPath.substring(1)
        : fullPath;
    return parseKey(normalized);
  }
}

/// NAS 路径组件
class NasPathComponents {
  final String storageUuid;
  final String username;
  final String path;

  const NasPathComponents({
    required this.storageUuid,
    required this.username,
    required this.path,
  });

  /// 转换为缓存 key 格式
  String toKey() => '$storageUuid/$username/$path';

  /// 转换为完整路径格式（带前导斜杠）
  String toFullPath() => '/$storageUuid/$username/$path';

  @override
  String toString() =>
      'NasPathComponents(storageUuid: $storageUuid, username: $username, path: $path)';
}
