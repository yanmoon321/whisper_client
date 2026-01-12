// 应用级别 Drift 数据库
//
// 统一管理应用的 SQLite 持久化存储，包括：
// - 传输任务（TransferTask）
// - 搜索历史（SearchHistory）
//
// 设计原则：
// - 单一数据库文件，避免多个 SQLite 连接
// - 按 peerId + username 隔离用户数据
// - 支持版本迁移

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

part 'app_database.g.dart';

/// 传输任务表
///
/// 存储上传/下载任务的持久化数据
/// 按 peerId + username 隔离不同用户的任务
@DataClassName('TransferTaskRow')
class TransferTasks extends Table {
  /// 任务 ID（主键）
  TextColumn get id => text()();

  /// NAS PeerID（用于隔离不同 NAS 的数据）
  TextColumn get peerId => text()();

  /// 用户名（用于隔离不同用户的数据）
  TextColumn get username => text()();

  /// 任务类型：upload / download
  TextColumn get type => text()();

  /// 源文件路径（上传时为本地路径，下载时为 NAS 路径）
  TextColumn get filePath => text()();

  /// 目标路径（上传时为 NAS 路径，下载时为本地路径）
  TextColumn get targetPath => text()();

  /// 文件名
  TextColumn get fileName => text()();

  /// 文件大小（字节）
  IntColumn get fileSize => integer()();

  /// 创建时间（毫秒时间戳）
  IntColumn get createdAtMillis => integer()();

  /// 存储空间名称
  TextColumn get storageName => text()();

  /// MIME 类型（可空）
  TextColumn get mimeType => text().nullable()();

  /// 任务状态：pending / uploading / completed / failed / paused
  TextColumn get status => text()();

  /// 进度（0.0 - 1.0）
  RealColumn get progress => real().withDefault(const Constant(0.0))();

  /// 传输速度描述
  TextColumn get speed => text().withDefault(const Constant('0 KB/s'))();

  /// 状态消息
  TextColumn get message => text().withDefault(const Constant('等待中...'))();

  /// 已完成分片数
  IntColumn get completedChunks => integer().withDefault(const Constant(0))();

  /// 总分片数
  IntColumn get totalChunks => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

/// 搜索历史表
///
/// 存储用户的文件搜索历史
/// 全局共享，不按用户隔离
@DataClassName('SearchHistoryRow')
class SearchHistories extends Table {
  /// 自增主键
  IntColumn get id => integer().autoIncrement()();

  /// 搜索关键词
  TextColumn get keyword => text()();

  /// 添加时间（毫秒时间戳）
  ///
  /// 用于排序（最新的在前）
  IntColumn get addedAtMillis => integer()();
}

/// 应用数据库
///
/// 统一管理应用的 SQLite 持久化存储
@DriftDatabase(tables: [TransferTasks, SearchHistories])
class AppDatabase extends _$AppDatabase {
  /// 单例实例
  static AppDatabase? _instance;

  /// 获取单例实例
  static AppDatabase get instance {
    _instance ??= AppDatabase._();
    return _instance!;
  }

  AppDatabase._([QueryExecutor? executor])
    : super(executor ?? _openConnection());

  /// 用于测试的构造函数
  @visibleForTesting
  AppDatabase.forTesting(QueryExecutor executor) : super(executor);

  @override
  int get schemaVersion => 1;

  /// 打开数据库连接
  static QueryExecutor _openConnection() {
    return driftDatabase(
      name: 'app_data',
      native: const DriftNativeOptions(databasePath: _getDatabasePath),
    );
  }

  /// 获取数据库文件路径
  static Future<String> _getDatabasePath() async {
    final appDir = await getApplicationSupportDirectory();
    return p.join(appDir.path, 'databases', 'app_data.db');
  }

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (Migrator m) async {
        debugPrint('[AppDatabase] 创建新数据库，版本: $schemaVersion');
        await m.createAll();
        await _createIndexes();
        debugPrint('[AppDatabase] 数据库创建完成');
      },
      onUpgrade: (Migrator m, int from, int to) async {
        debugPrint('[AppDatabase] 开始迁移: v$from -> v$to');
        // 未来版本迁移逻辑
      },
      beforeOpen: (details) async {
        debugPrint(
          '[AppDatabase] 数据库打开: '
          'wasCreated=${details.wasCreated}, '
          'hadUpgrade=${details.hadUpgrade}',
        );
      },
    );
  }

  /// 创建索引
  Future<void> _createIndexes() async {
    // 传输任务索引：按 peerId + username 查询
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_transfer_peer_user '
      'ON transfer_tasks(peer_id, username)',
    );
    // 传输任务索引：按创建时间排序
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_transfer_created '
      'ON transfer_tasks(created_at_millis DESC)',
    );
    // 搜索历史索引：按添加时间排序
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_search_added '
      'ON search_histories(added_at_millis DESC)',
    );
    // 搜索历史索引：按关键词查询（用于去重）
    await customStatement(
      'CREATE UNIQUE INDEX IF NOT EXISTS idx_search_keyword '
      'ON search_histories(keyword)',
    );
  }

  // ==================== 传输任务操作 ====================

  /// 获取指定用户的所有传输任务
  Future<List<TransferTaskRow>> getTasksForUser(
    String peerId,
    String username,
  ) async {
    return (select(transferTasks)
          ..where((t) => t.peerId.equals(peerId) & t.username.equals(username))
          ..orderBy([(t) => OrderingTerm.desc(t.createdAtMillis)]))
        .get();
  }

  /// 插入或更新传输任务
  Future<void> upsertTask(TransferTaskRow task) async {
    await into(transferTasks).insertOnConflictUpdate(task);
  }

  /// 更新任务状态
  Future<void> updateTaskStatus(
    String taskId, {
    required String status,
    double? progress,
    String? speed,
    String? message,
    int? completedChunks,
    int? totalChunks,
  }) async {
    await (update(transferTasks)..where((t) => t.id.equals(taskId))).write(
      TransferTasksCompanion(
        status: Value(status),
        progress: progress != null ? Value(progress) : const Value.absent(),
        speed: speed != null ? Value(speed) : const Value.absent(),
        message: message != null ? Value(message) : const Value.absent(),
        completedChunks: completedChunks != null
            ? Value(completedChunks)
            : const Value.absent(),
        totalChunks: totalChunks != null
            ? Value(totalChunks)
            : const Value.absent(),
      ),
    );
  }

  /// 删除任务
  Future<void> deleteTask(String taskId) async {
    await (delete(transferTasks)..where((t) => t.id.equals(taskId))).go();
  }

  /// 批量删除任务
  Future<void> deleteTasks(List<String> taskIds) async {
    if (taskIds.isEmpty) return;
    await (delete(transferTasks)..where((t) => t.id.isIn(taskIds))).go();
  }

  /// 删除指定用户的所有任务
  Future<void> deleteAllTasksForUser(String peerId, String username) async {
    await (delete(transferTasks)
          ..where((t) => t.peerId.equals(peerId) & t.username.equals(username)))
        .go();
  }

  // ==================== 搜索历史操作 ====================

  /// 获取所有搜索历史（按添加时间降序）
  Future<List<String>> getSearchHistory({int? limit}) async {
    final query = select(searchHistories)
      ..orderBy([(t) => OrderingTerm.desc(t.addedAtMillis)]);
    if (limit != null) {
      query.limit(limit);
    }
    final rows = await query.get();
    return rows.map((r) => r.keyword).toList();
  }

  /// 添加搜索关键词
  ///
  /// 如果关键词已存在，更新其添加时间（移到最前）
  Future<void> addSearchKeyword(String keyword) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await into(searchHistories).insertOnConflictUpdate(
      SearchHistoriesCompanion.insert(keyword: keyword, addedAtMillis: now),
    );
  }

  /// 删除搜索关键词
  Future<void> removeSearchKeyword(String keyword) async {
    await (delete(
      searchHistories,
    )..where((t) => t.keyword.equals(keyword))).go();
  }

  /// 清空搜索历史
  Future<void> clearSearchHistory() async {
    await delete(searchHistories).go();
  }

  /// 截断搜索历史到指定数量
  ///
  /// 保留最新的 maxItems 条记录
  Future<void> truncateSearchHistory(int maxItems) async {
    // 获取需要保留的记录 ID
    final keepQuery = select(searchHistories)
      ..orderBy([(t) => OrderingTerm.desc(t.addedAtMillis)])
      ..limit(maxItems);
    final keepRows = await keepQuery.get();
    final keepIds = keepRows.map((r) => r.id).toSet();

    if (keepIds.isEmpty) {
      // 如果 maxItems 为 0，清空所有
      await delete(searchHistories).go();
      return;
    }

    // 删除不在保留列表中的记录
    await (delete(searchHistories)..where((t) => t.id.isNotIn(keepIds))).go();
  }
}
