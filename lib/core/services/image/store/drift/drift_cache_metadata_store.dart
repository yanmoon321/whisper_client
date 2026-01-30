// Drift(SQLite) 实现的缓存元数据存储
//
// 使用 SQLite 持久化缓存索引，支持 LRU 淘汰和 TTL 过期
// Requirements: 12.1, 12.2, 12.3, 12.5, 12.6

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../../models/cache_entry_metadata.dart';
import '../cache_metadata_store.dart';
import 'image_cache_database.dart';

/// Drift(SQLite) 实现的缓存元数据存储
///
/// 特点：
/// - 使用 SQLite 持久化缓存索引
/// - 通过 _cachedTotalBytes 增量维护总大小，避免频繁全量扫描
/// - 提供 Domain ↔ Drift Row 的转换方法
/// - 支持版本迁移和迁移结果查询
///
/// Requirements: 12.1, 12.2, 12.3, 12.5, 12.6
class DriftCacheMetadataStore implements CacheMetadataStore {
  static bool enableLogging = false;

  static void _log(String message) {
    if (!enableLogging) return;
    debugPrint(message);
  }

  /// 数据库 schema 版本
  ///
  /// 与 ImageCacheDatabase.schemaVersion 保持一致
  static const int _schemaVersion = 1;

  /// 数据库实例
  late final ImageCacheDatabase _db;

  /// 缓存的总字节数（增量维护，避免频繁全量扫描）
  int _cachedTotalBytes = 0;

  /// 是否已初始化
  bool _initialized = false;

  /// 可选的数据库执行器（用于测试注入）
  final QueryExecutor? _executor;

  /// 最近一次迁移结果
  MigrationResult? _lastMigrationResult;

  /// 创建 DriftCacheMetadataStore
  ///
  /// [executor] 可选的数据库执行器，用于测试时注入内存数据库
  DriftCacheMetadataStore({QueryExecutor? executor}) : _executor = executor;

  @override
  int get schemaVersion => _schemaVersion;

  /// 获取最近一次迁移结果
  ///
  /// 用于日志记录和调试
  /// Requirements: 7.4
  MigrationResult? get lastMigrationResult => _lastMigrationResult;

  /// 检查是否发生了迁移
  bool get hadMigration => _lastMigrationResult != null;

  @override
  Future<void> initialize() async {
    if (_initialized) return;

    _db = ImageCacheDatabase(_executor);

    // 触发数据库打开（会执行迁移）
    // 通过执行一个简单查询来确保数据库已打开
    _cachedTotalBytes = await _db.totalSizeBytes();

    // 获取迁移结果
    _lastMigrationResult = _db.lastMigrationResult;

    _initialized = true;

    // 记录初始化和迁移日志
    _logInitialization();
  }

  /// 记录初始化日志
  void _logInitialization() {
    _log(
      '[DriftCacheMetadataStore] 初始化完成，'
      '总大小: ${(_cachedTotalBytes / 1024 / 1024).toStringAsFixed(2)} MB',
    );

    if (_lastMigrationResult != null) {
      final result = _lastMigrationResult!;
      _log(
        '[DriftCacheMetadataStore] 迁移记录: '
        'v${result.fromVersion} -> v${result.toVersion}, '
        '成功: ${result.success}, '
        '消息: ${result.message}',
      );
    }
  }

  @override
  Future<void> close() async {
    if (!_initialized) return;
    await _db.close();
    _initialized = false;
  }

  /// 确保已初始化
  void _ensureInitialized() {
    if (!_initialized) {
      throw StateError('DriftCacheMetadataStore 未初始化，请先调用 initialize()');
    }
  }

  @override
  Future<CacheEntryMetadata?> get(String key) async {
    _ensureInitialized();

    final row = await (_db.select(
      _db.cacheEntries,
    )..where((t) => t.cacheKey.equals(key))).getSingleOrNull();

    if (row == null) return null;
    return _rowToDomain(row);
  }

  @override
  Future<void> upsert(CacheEntryMetadata metadata) async {
    _ensureInitialized();

    // 检查是否已存在，用于更新 _cachedTotalBytes
    final existing = await get(metadata.key);
    if (existing != null) {
      _cachedTotalBytes -= existing.sizeBytes;
    }

    // 插入或更新
    await _db
        .into(_db.cacheEntries)
        .insertOnConflictUpdate(_domainToCompanion(metadata));

    _cachedTotalBytes += metadata.sizeBytes;
  }

  @override
  Future<void> touchLastAccess(String key, DateTime time) async {
    _ensureInitialized();

    await (_db.update(
      _db.cacheEntries,
    )..where((t) => t.cacheKey.equals(key))).write(
      CacheEntriesCompanion(
        lastAccessedAtMillis: Value(time.millisecondsSinceEpoch),
      ),
    );
  }

  @override
  Future<void> delete(String key) async {
    _ensureInitialized();

    // 获取条目大小用于更新 _cachedTotalBytes
    final existing = await get(key);
    if (existing != null) {
      _cachedTotalBytes -= existing.sizeBytes;
    }

    await (_db.delete(
      _db.cacheEntries,
    )..where((t) => t.cacheKey.equals(key))).go();
  }

  @override
  Future<void> deleteAll(List<String> keys) async {
    _ensureInitialized();
    if (keys.isEmpty) return;

    // 获取所有条目大小用于更新 _cachedTotalBytes
    final rows = await (_db.select(
      _db.cacheEntries,
    )..where((t) => t.cacheKey.isIn(keys))).get();

    for (final row in rows) {
      _cachedTotalBytes -= row.sizeBytes;
    }

    await _db.deleteByKeys(keys);
  }

  @override
  Future<List<CacheEntryMetadata>> getAll() async {
    _ensureInitialized();

    final rows = await _db.select(_db.cacheEntries).get();
    return rows.map(_rowToDomain).toList();
  }

  @override
  Future<List<CacheEntryMetadata>> getLruCandidates({int? limit}) async {
    _ensureInitialized();

    final rows = await _db.getLruEntries(limit: limit);
    return rows.map(_rowToDomain).toList();
  }

  @override
  Future<int> getTotalBytes() async {
    _ensureInitialized();
    return _cachedTotalBytes;
  }

  @override
  Future<int> getEntryCount() async {
    _ensureInitialized();
    return await _db.entryCount();
  }

  @override
  Future<void> clear() async {
    _ensureInitialized();

    await _db.clearAll();
    _cachedTotalBytes = 0;
  }

  // === Domain ↔ Drift Row 转换方法 ===

  /// 将 Drift Row 转换为领域模型
  CacheEntryMetadata _rowToDomain(CacheEntryRow row) {
    return CacheEntryMetadata(
      key: row.cacheKey,
      sizeBytes: row.sizeBytes,
      createdAt: DateTime.fromMillisecondsSinceEpoch(row.createdAtMillis),
      lastAccessedAt: DateTime.fromMillisecondsSinceEpoch(
        row.lastAccessedAtMillis,
      ),
      isThumbnail: row.isThumbnail,
      fileName: row.fileName,
    );
  }

  /// 将领域模型转换为 Drift Companion（用于插入/更新）
  CacheEntriesCompanion _domainToCompanion(CacheEntryMetadata metadata) {
    return CacheEntriesCompanion.insert(
      cacheKey: metadata.key,
      sizeBytes: metadata.sizeBytes,
      createdAtMillis: metadata.createdAt.millisecondsSinceEpoch,
      lastAccessedAtMillis: metadata.lastAccessedAt.millisecondsSinceEpoch,
      isThumbnail: metadata.isThumbnail,
      fileName: metadata.fileName,
    );
  }
}
