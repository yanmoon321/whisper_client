// Drift 数据库定义 - 文件管理图片缓存索引
//
// 使用 SQLite 持久化缓存元数据，支持 LRU 淘汰和 TTL 过期
// Requirements: 文件管理缓存方案 6.1

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

part 'file_image_cache_database.g.dart';

/// 缓存条目表
///
/// 存储图片缓存的元数据信息，用于：
/// - LRU 淘汰（基于 lastAccessedAtMillis）
/// - TTL 过期判断（基于 createdAtMillis）
/// - 容量统计（sizeBytes）
@DataClassName('FileCacheEntryRow')
class FileCacheEntries extends Table {
  /// 缓存键（主键）
  ///
  /// 格式：{storageUuid}/{fullPathWithoutLeadingSlash}:{isThumbnail}
  TextColumn get cacheKey => text()();

  /// 文件大小（字节）
  IntColumn get sizeBytes => integer()();

  /// 创建时间（毫秒时间戳）
  ///
  /// 用于 TTL 过期判断
  IntColumn get createdAtMillis => integer()();

  /// 最后访问时间（毫秒时间戳）
  ///
  /// 用于 LRU 淘汰排序
  IntColumn get lastAccessedAtMillis => integer()();

  /// 是否为缩略图
  ///
  /// 缩略图和原图使用不同的 TTL
  BoolColumn get isThumbnail => boolean()();

  /// 缓存文件名
  ///
  /// 由 cacheKey 的 MD5 生成
  TextColumn get fileName => text()();

  @override
  Set<Column> get primaryKey => {cacheKey};
}

/// 数据库迁移结果
class FileCacheMigrationResult {
  final int fromVersion;
  final int toVersion;
  final bool success;
  final String message;
  final DateTime timestamp;

  const FileCacheMigrationResult({
    required this.fromVersion,
    required this.toVersion,
    required this.success,
    required this.message,
    required this.timestamp,
  });

  @override
  String toString() {
    return 'FileCacheMigrationResult(from: $fromVersion, to: $toVersion, '
        'success: $success, message: $message, timestamp: $timestamp)';
  }
}

/// 文件管理图片缓存数据库
///
/// 使用 Drift 封装 SQLite，提供类型安全的数据库操作
///
/// Requirements: 文件管理缓存方案 6.1
@DriftDatabase(tables: [FileCacheEntries])
class FileImageCacheDatabase extends _$FileImageCacheDatabase {
  static bool enableLogging = false;

  static void _log(String message) {
    if (!enableLogging) return;
    debugPrint(message);
  }

  FileImageCacheDatabase([QueryExecutor? executor])
    : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 1;

  FileCacheMigrationResult? _lastMigrationResult;
  FileCacheMigrationResult? get lastMigrationResult => _lastMigrationResult;

  static QueryExecutor _openConnection() {
    return driftDatabase(
      name: 'file_image_cache',
      native: const DriftNativeOptions(databasePath: _getDatabasePath),
    );
  }

  static Future<String> _getDatabasePath() async {
    final appDir = await getApplicationSupportDirectory();
    return p.join(appDir.path, 'databases', 'file_image_cache.db');
  }

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (Migrator m) async {
        _log('[FileImageCacheDatabase] 创建新数据库，版本: $schemaVersion');
        await m.createAll();
        await _createIndexes();

        _lastMigrationResult = FileCacheMigrationResult(
          fromVersion: 0,
          toVersion: schemaVersion,
          success: true,
          message: '数据库创建成功',
          timestamp: DateTime.now(),
        );
        _log('[FileImageCacheDatabase] 数据库创建完成');
      },
      onUpgrade: (Migrator m, int from, int to) async {
        _log('[FileImageCacheDatabase] 开始迁移: v$from -> v$to');

        try {
          // 当前只有 v1，暂无迁移逻辑
          _log('[FileImageCacheDatabase] 当前版本 v$from，目标版本 v$to');

          _lastMigrationResult = FileCacheMigrationResult(
            fromVersion: from,
            toVersion: to,
            success: true,
            message: '迁移成功',
            timestamp: DateTime.now(),
          );
          _log('[FileImageCacheDatabase] 迁移完成: v$from -> v$to');
        } catch (e) {
          _log('[FileImageCacheDatabase] 迁移失败: $e');
          _log('[FileImageCacheDatabase] 执行降级策略：清理并重建数据库');
          await _rebuildDatabase(m);

          _lastMigrationResult = FileCacheMigrationResult(
            fromVersion: from,
            toVersion: to,
            success: false,
            message: '迁移失败，已重建数据库: $e',
            timestamp: DateTime.now(),
          );
        }
      },
      beforeOpen: (details) async {
        _log(
          '[FileImageCacheDatabase] 数据库打开: '
          'wasCreated=${details.wasCreated}, '
          'hadUpgrade=${details.hadUpgrade}, '
          'versionBefore=${details.versionBefore}, '
          'versionNow=${details.versionNow}',
        );
        if (kDebugMode) {
          await _validateDatabaseIntegrity();
        }
      },
    );
  }

  Future<void> _rebuildDatabase(Migrator m) async {
    _log('[FileImageCacheDatabase] 开始重建数据库');
    await customStatement('DROP TABLE IF EXISTS file_cache_entries');
    await m.createAll();
    await _createIndexes();
    _log('[FileImageCacheDatabase] 数据库重建完成');
  }

  Future<void> _createIndexes() async {
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_file_cache_last_access '
      'ON file_cache_entries(last_accessed_at_millis)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_file_cache_created_at '
      'ON file_cache_entries(created_at_millis)',
    );
  }

  Future<void> _validateDatabaseIntegrity() async {
    try {
      final result = await customSelect('PRAGMA integrity_check').get();
      final status = result.first.data['integrity_check'] as String?;
      if (status != 'ok') {
        _log('[FileImageCacheDatabase] 数据库完整性检查失败: $status');
      }
    } catch (e) {
      _log('[FileImageCacheDatabase] 数据库完整性检查异常: $e');
    }
  }

  Future<int> totalSizeBytes() async {
    final query = selectOnly(fileCacheEntries)
      ..addColumns([fileCacheEntries.sizeBytes.sum()]);
    final result = await query.getSingle();
    return result.read(fileCacheEntries.sizeBytes.sum()) ?? 0;
  }

  Future<int> entryCount() async {
    final countExp = fileCacheEntries.cacheKey.count();
    final query = selectOnly(fileCacheEntries)..addColumns([countExp]);
    final result = await query.getSingle();
    return result.read(countExp) ?? 0;
  }

  Future<List<FileCacheEntryRow>> getLruEntries({int? limit}) {
    final query = select(fileCacheEntries)
      ..orderBy([(t) => OrderingTerm.asc(t.lastAccessedAtMillis)]);
    if (limit != null) {
      query.limit(limit);
    }
    return query.get();
  }

  Future<void> deleteByKeys(List<String> keys) async {
    if (keys.isEmpty) return;
    await (delete(fileCacheEntries)..where((t) => t.cacheKey.isIn(keys))).go();
  }

  Future<void> clearAll() async {
    await delete(fileCacheEntries).go();
  }
}
