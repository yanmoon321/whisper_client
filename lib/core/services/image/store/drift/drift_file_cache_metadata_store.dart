// Drift(SQLite) 实现的文件管理缓存元数据存储
//
// Requirements: 文件管理缓存方案 6.2

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../../models/cache_entry_metadata.dart';
import '../cache_metadata_store.dart';
import 'file_image_cache_database.dart';

/// Drift(SQLite) 实现的文件管理缓存元数据存储
class DriftFileCacheMetadataStore implements CacheMetadataStore {
  static bool enableLogging = false;

  static void _log(String message) {
    if (!enableLogging) return;
    debugPrint(message);
  }

  static const int _schemaVersion = 1;

  late final FileImageCacheDatabase _db;
  int _cachedTotalBytes = 0;
  bool _initialized = false;
  final QueryExecutor? _executor;
  FileCacheMigrationResult? _lastMigrationResult;

  DriftFileCacheMetadataStore({QueryExecutor? executor}) : _executor = executor;

  @override
  int get schemaVersion => _schemaVersion;

  FileCacheMigrationResult? get lastMigrationResult => _lastMigrationResult;
  bool get hadMigration => _lastMigrationResult != null;

  @override
  Future<void> initialize() async {
    if (_initialized) return;

    _db = FileImageCacheDatabase(_executor);
    _cachedTotalBytes = await _db.totalSizeBytes();
    _lastMigrationResult = _db.lastMigrationResult;
    _initialized = true;

    _logInitialization();
  }

  void _logInitialization() {
    _log(
      '[DriftFileCacheMetadataStore] 初始化完成，'
      '总大小: ${(_cachedTotalBytes / 1024 / 1024).toStringAsFixed(2)} MB',
    );

    if (_lastMigrationResult != null) {
      final result = _lastMigrationResult!;
      _log(
        '[DriftFileCacheMetadataStore] 迁移记录: '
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

  void _ensureInitialized() {
    if (!_initialized) {
      throw StateError('DriftFileCacheMetadataStore 未初始化，请先调用 initialize()');
    }
  }

  @override
  Future<CacheEntryMetadata?> get(String key) async {
    _ensureInitialized();

    final row = await (_db.select(
      _db.fileCacheEntries,
    )..where((t) => t.cacheKey.equals(key))).getSingleOrNull();

    if (row == null) return null;
    return _rowToDomain(row);
  }

  @override
  Future<void> upsert(CacheEntryMetadata metadata) async {
    _ensureInitialized();

    final existing = await get(metadata.key);
    if (existing != null) {
      _cachedTotalBytes -= existing.sizeBytes;
    }

    await _db
        .into(_db.fileCacheEntries)
        .insertOnConflictUpdate(_domainToCompanion(metadata));

    _cachedTotalBytes += metadata.sizeBytes;
  }

  @override
  Future<void> touchLastAccess(String key, DateTime time) async {
    _ensureInitialized();

    await (_db.update(
      _db.fileCacheEntries,
    )..where((t) => t.cacheKey.equals(key))).write(
      FileCacheEntriesCompanion(
        lastAccessedAtMillis: Value(time.millisecondsSinceEpoch),
      ),
    );
  }

  @override
  Future<void> delete(String key) async {
    _ensureInitialized();

    final existing = await get(key);
    if (existing != null) {
      _cachedTotalBytes -= existing.sizeBytes;
    }

    await (_db.delete(
      _db.fileCacheEntries,
    )..where((t) => t.cacheKey.equals(key))).go();
  }

  @override
  Future<void> deleteAll(List<String> keys) async {
    _ensureInitialized();
    if (keys.isEmpty) return;

    final rows = await (_db.select(
      _db.fileCacheEntries,
    )..where((t) => t.cacheKey.isIn(keys))).get();

    for (final row in rows) {
      _cachedTotalBytes -= row.sizeBytes;
    }

    await _db.deleteByKeys(keys);
  }

  @override
  Future<List<CacheEntryMetadata>> getAll() async {
    _ensureInitialized();
    final rows = await _db.select(_db.fileCacheEntries).get();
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

  CacheEntryMetadata _rowToDomain(FileCacheEntryRow row) {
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

  FileCacheEntriesCompanion _domainToCompanion(CacheEntryMetadata metadata) {
    return FileCacheEntriesCompanion.insert(
      cacheKey: metadata.key,
      sizeBytes: metadata.sizeBytes,
      createdAtMillis: metadata.createdAt.millisecondsSinceEpoch,
      lastAccessedAtMillis: metadata.lastAccessedAt.millisecondsSinceEpoch,
      isThumbnail: metadata.isThumbnail,
      fileName: metadata.fileName,
    );
  }
}
