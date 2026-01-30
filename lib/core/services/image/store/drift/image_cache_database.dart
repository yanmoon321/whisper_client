// Drift 数据库定义 - 图片缓存索引
//
// 使用 SQLite 持久化缓存元数据，支持 LRU 淘汰和 TTL 过期
// Requirements: 12.3, 12.5, 12.6

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

part 'image_cache_database.g.dart';

/// 缓存条目表
///
/// 存储图片缓存的元数据信息，用于：
/// - LRU 淘汰（基于 lastAccessedAtMillis）
/// - TTL 过期判断（基于 createdAtMillis）
/// - 容量统计（sizeBytes）
@DataClassName('CacheEntryRow')
class CacheEntries extends Table {
  /// 缓存键（主键）
  ///
  /// 格式：storageUuid/postUsername/path:thumbnail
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
///
/// 用于记录迁移事件和结果
class MigrationResult {
  /// 迁移前版本
  final int fromVersion;

  /// 迁移后版本
  final int toVersion;

  /// 是否成功
  final bool success;

  /// 迁移消息
  final String message;

  /// 迁移时间
  final DateTime timestamp;

  const MigrationResult({
    required this.fromVersion,
    required this.toVersion,
    required this.success,
    required this.message,
    required this.timestamp,
  });

  @override
  String toString() {
    return 'MigrationResult(from: $fromVersion, to: $toVersion, '
        'success: $success, message: $message, timestamp: $timestamp)';
  }
}

/// 图片缓存数据库
///
/// 使用 Drift 封装 SQLite，提供类型安全的数据库操作
///
/// 版本迁移策略：
/// - 兼容升级：保留数据，执行增量迁移
/// - 不兼容升级：清理并重建数据库
///
/// Requirements: 12.5, 12.6
@DriftDatabase(tables: [CacheEntries])
class ImageCacheDatabase extends _$ImageCacheDatabase {
  static bool enableLogging = false;

  static void _log(String message) {
    if (!enableLogging) return;
    debugPrint(message);
  }

  ImageCacheDatabase([QueryExecutor? executor])
    : super(executor ?? _openConnection());

  /// 数据库 schema 版本
  ///
  /// 版本变更时触发迁移
  /// - v1: 初始版本，包含基本的缓存条目表
  ///
  /// 版本升级规则：
  /// - 添加新列（可空或有默认值）：小版本升级，兼容迁移
  /// - 修改列类型或删除列：大版本升级，可能需要重建
  @override
  int get schemaVersion => 1;

  /// 最近一次迁移结果（用于日志和调试）
  MigrationResult? _lastMigrationResult;

  /// 获取最近一次迁移结果
  MigrationResult? get lastMigrationResult => _lastMigrationResult;

  /// 打开数据库连接
  static QueryExecutor _openConnection() {
    return driftDatabase(
      name: 'image_cache',
      native: const DriftNativeOptions(
        // 启用 WAL 模式提升性能
        databasePath: _getDatabasePath,
      ),
    );
  }

  /// 获取数据库文件路径
  static Future<String> _getDatabasePath() async {
    final appDir = await getApplicationSupportDirectory();
    return p.join(appDir.path, 'databases', 'image_cache.db');
  }

  /// 数据库迁移策略
  ///
  /// 实现版本迁移框架：
  /// - onCreate: 首次创建数据库
  /// - onUpgrade: 版本升级迁移
  /// - beforeOpen: 打开前的准备工作
  ///
  /// Requirements: 12.5, 12.6
  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (Migrator m) async {
        _log('[ImageCacheDatabase] 创建新数据库，版本: $schemaVersion');
        await m.createAll();
        // 创建索引以优化 LRU 查询
        await _createIndexes();

        _lastMigrationResult = MigrationResult(
          fromVersion: 0,
          toVersion: schemaVersion,
          success: true,
          message: '数据库创建成功',
          timestamp: DateTime.now(),
        );
        _log('[ImageCacheDatabase] 数据库创建完成');
      },
      onUpgrade: (Migrator m, int from, int to) async {
        _log('[ImageCacheDatabase] 开始迁移: v$from -> v$to');

        try {
          // 执行版本迁移
          await _performMigration(m, from, to);

          _lastMigrationResult = MigrationResult(
            fromVersion: from,
            toVersion: to,
            success: true,
            message: '迁移成功',
            timestamp: DateTime.now(),
          );
          _log('[ImageCacheDatabase] 迁移完成: v$from -> v$to');
        } catch (e) {
          _log('[ImageCacheDatabase] 迁移失败: $e');

          // 迁移失败时的降级策略：清理并重建
          _log('[ImageCacheDatabase] 执行降级策略：清理并重建数据库');
          await _rebuildDatabase(m);

          _lastMigrationResult = MigrationResult(
            fromVersion: from,
            toVersion: to,
            success: false,
            message: '迁移失败，已重建数据库: $e',
            timestamp: DateTime.now(),
          );
        }
      },
      beforeOpen: (details) async {
        // 记录数据库打开信息
        _log(
          '[ImageCacheDatabase] 数据库打开: '
          'wasCreated=${details.wasCreated}, '
          'hadUpgrade=${details.hadUpgrade}, '
          'versionBefore=${details.versionBefore}, '
          'versionNow=${details.versionNow}',
        );

        // 验证数据库完整性（可选，用于调试）
        if (kDebugMode) {
          await _validateDatabaseIntegrity();
        }
      },
    );
  }

  /// 执行版本迁移
  ///
  /// 根据版本号执行对应的迁移逻辑
  /// 迁移应该是增量的，从 from 版本逐步升级到 to 版本
  Future<void> _performMigration(Migrator m, int from, int to) async {
    // 版本迁移示例（当前只有 v1，预留未来扩展）
    //
    // if (from < 2) {
    //   // v1 -> v2: 添加新列
    //   await m.addColumn(cacheEntries, cacheEntries.newColumn);
    //   debugPrint('[ImageCacheDatabase] 迁移 v1 -> v2: 添加 newColumn');
    // }
    //
    // if (from < 3) {
    //   // v2 -> v3: 添加新索引
    //   await customStatement('CREATE INDEX IF NOT EXISTS idx_new ON cache_entries(new_column)');
    //   debugPrint('[ImageCacheDatabase] 迁移 v2 -> v3: 添加索引');
    // }

    // 当前版本为 v1，无需迁移
    // 未来版本升级时在此添加迁移逻辑
    _log('[ImageCacheDatabase] 当前版本 v$from，目标版本 v$to');
  }

  /// 重建数据库
  ///
  /// 当迁移失败或版本不兼容时，清理并重建数据库
  /// 注意：这会丢失所有缓存索引数据，但不会丢失实际的缓存文件
  /// 缓存文件会在下次访问时重新建立索引
  Future<void> _rebuildDatabase(Migrator m) async {
    _log('[ImageCacheDatabase] 开始重建数据库');

    // 删除所有表
    await customStatement('DROP TABLE IF EXISTS cache_entries');

    // 重新创建所有表
    await m.createAll();

    // 重新创建索引
    await _createIndexes();

    _log('[ImageCacheDatabase] 数据库重建完成');
  }

  /// 创建数据库索引
  Future<void> _createIndexes() async {
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_cache_last_access '
      'ON cache_entries(last_accessed_at_millis)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_cache_created_at '
      'ON cache_entries(created_at_millis)',
    );
  }

  /// 验证数据库完整性（调试用）
  Future<void> _validateDatabaseIntegrity() async {
    try {
      final result = await customSelect('PRAGMA integrity_check').get();
      final status = result.first.data['integrity_check'] as String?;
      if (status != 'ok') {
        _log('[ImageCacheDatabase] 数据库完整性检查失败: $status');
      }
    } catch (e) {
      _log('[ImageCacheDatabase] 数据库完整性检查异常: $e');
    }
  }

  /// 计算所有条目的总大小
  Future<int> totalSizeBytes() async {
    final query = selectOnly(cacheEntries)
      ..addColumns([cacheEntries.sizeBytes.sum()]);
    final result = await query.getSingle();
    return result.read(cacheEntries.sizeBytes.sum()) ?? 0;
  }

  /// 获取条目数量
  Future<int> entryCount() async {
    final countExp = cacheEntries.cacheKey.count();
    final query = selectOnly(cacheEntries)..addColumns([countExp]);
    final result = await query.getSingle();
    return result.read(countExp) ?? 0;
  }

  /// 按 LRU 排序获取条目（最旧的在前）
  Future<List<CacheEntryRow>> getLruEntries({int? limit}) {
    final query = select(cacheEntries)
      ..orderBy([(t) => OrderingTerm.asc(t.lastAccessedAtMillis)]);
    if (limit != null) {
      query.limit(limit);
    }
    return query.get();
  }

  /// 批量删除条目
  Future<void> deleteByKeys(List<String> keys) async {
    if (keys.isEmpty) return;
    await (delete(cacheEntries)..where((t) => t.cacheKey.isIn(keys))).go();
  }

  /// 清空所有条目
  Future<void> clearAll() async {
    await delete(cacheEntries).go();
  }
}
