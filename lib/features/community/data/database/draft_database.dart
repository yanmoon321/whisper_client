// 草稿数据库定义（Drift）
//
// 使用 SQLite 持久化草稿数据，支持：
// - 多草稿管理
// - 媒体文件持久化
// - 缩略图预加载

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

part 'draft_database.g.dart';

/// 草稿主表
///
/// 存储草稿的基本信息
@DataClassName('DraftRow')
class Drafts extends Table {
  /// 草稿 ID（主键，自增）
  IntColumn get id => integer().autoIncrement()();

  /// 标题
  TextColumn get title => text().withDefault(const Constant(''))();

  /// 正文（含话题）
  TextColumn get content => text().withDefault(const Constant(''))();

  /// 可见性（public/friends/private）
  TextColumn get visibility => text().withDefault(const Constant('public'))();

  /// 可见好友ID列表（JSON 数组字符串）
  TextColumn get visibleFriendIds => text().withDefault(const Constant('[]'))();

  /// 位置
  TextColumn get location => text().nullable()();

  /// 积分
  IntColumn get points => integer().nullable()();

  /// 封面索引
  IntColumn get coverIndex => integer().nullable()();

  /// 临时帖子ID（用于关联已上传的附件）
  TextColumn get tempPostId => text().nullable()();

  /// 附件ID列表（JSON 数组字符串，文件类型）
  TextColumn get attachmentIds => text().withDefault(const Constant('[]'))();

  /// 轮播图ID列表（JSON 数组字符串，图片/视频类型）
  TextColumn get carouselIds => text().withDefault(const Constant('[]'))();

  /// 创建时间戳（毫秒）
  IntColumn get createdAtMillis => integer()();

  /// 更新时间戳（毫秒）
  IntColumn get updatedAtMillis => integer()();
}

/// 草稿媒体表
///
/// 存储草稿关联的媒体文件信息
@DataClassName('DraftMediaRow')
class DraftMedia extends Table {
  /// 媒体 ID（主键，自增）
  IntColumn get id => integer().autoIncrement()();

  /// 外键，关联 drafts.id
  IntColumn get draftId => integer().references(Drafts, #id)();

  /// 媒体类型（image/video/document）
  TextColumn get mediaType => text()();

  /// NAS 上的文件路径
  TextColumn get nasPath => text()();

  TextColumn get storageUuid => text().nullable()();

  /// 文件名
  TextColumn get fileName => text()();

  /// 文件类型（MIME 或自定义格式如 JPEGImage）
  TextColumn get fileType => text()();

  /// 沙盒中的缩略图路径
  TextColumn get thumbnailPath => text().nullable()();

  /// 原始 NAS 路径（用于恢复）
  TextColumn get originalPath => text().nullable()();

  /// 宽度（像素）
  IntColumn get width => integer().nullable()();

  /// 高度（像素）
  IntColumn get height => integer().nullable()();

  /// 视频时长（秒）
  IntColumn get duration => integer().nullable()();

  /// 文件大小（字节）
  IntColumn get fileSize => integer().nullable()();

  /// 排序顺序
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  /// 附件ID（后端返回的）
  IntColumn get attachmentId => integer().nullable()();

  /// 用途类型（carousel=轮播图, attach=附件）
  TextColumn get usage => text().withDefault(const Constant('carousel'))();

  TextColumn get source => text().withDefault(const Constant('nas'))();

  TextColumn get fileUuidName => text().nullable()();

  TextColumn get localFilePath => text().nullable()();

  BoolColumn get hasUploadError =>
      boolean().withDefault(const Constant(false))();
}

/// 草稿数据库
///
/// 使用 Drift 封装 SQLite，提供类型安全的数据库操作
@DriftDatabase(tables: [Drafts, DraftMedia])
class DraftDatabase extends _$DraftDatabase {
  DraftDatabase([QueryExecutor? executor])
    : super(executor ?? _openConnection());

  /// 数据库 schema 版本
  @override
  int get schemaVersion => 4;

  /// 打开数据库连接
  static QueryExecutor _openConnection() {
    return driftDatabase(
      name: 'post_drafts',
      native: const DriftNativeOptions(databasePath: _getDatabasePath),
    );
  }

  /// 获取数据库文件路径
  static Future<String> _getDatabasePath() async {
    final appDir = await getApplicationSupportDirectory();
    return p.join(appDir.path, 'databases', 'post_drafts.db');
  }

  /// 数据库迁移策略
  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (Migrator m) async {
        debugPrint('[DraftDatabase] 创建新数据库，版本: $schemaVersion');
        await m.createAll();
        await _createIndexes();
        debugPrint('[DraftDatabase] 数据库创建完成');
      },
      onUpgrade: (Migrator m, int from, int to) async {
        debugPrint('[DraftDatabase] 开始迁移: v$from -> v$to');
        // v1 -> v2: 添加 carouselIds 字段
        if (from < 2) {
          await customStatement(
            "ALTER TABLE drafts ADD COLUMN carousel_ids TEXT NOT NULL DEFAULT '[]'",
          );
          debugPrint('[DraftDatabase] 迁移完成: 添加 carousel_ids 字段');
        }
        // v2 -> v3: 添加 usage 字段（区分轮播图和附件）
        if (from < 3) {
          await customStatement(
            "ALTER TABLE draft_media ADD COLUMN usage TEXT NOT NULL DEFAULT 'carousel'",
          );
          debugPrint('[DraftDatabase] 迁移完成: 添加 usage 字段');
        }
        if (from < 4) {
          await customStatement(
            "ALTER TABLE draft_media ADD COLUMN storage_uuid TEXT",
          );
          await customStatement(
            "ALTER TABLE draft_media ADD COLUMN source TEXT NOT NULL DEFAULT 'nas'",
          );
          await customStatement(
            "ALTER TABLE draft_media ADD COLUMN file_uuid_name TEXT",
          );
          await customStatement(
            "ALTER TABLE draft_media ADD COLUMN local_file_path TEXT",
          );
          await customStatement(
            'ALTER TABLE draft_media ADD COLUMN has_upload_error INTEGER NOT NULL DEFAULT 0',
          );
          debugPrint(
            '[DraftDatabase] 迁移完成: 添加 storage_uuid/source/file_uuid_name/local_file_path/has_upload_error 字段',
          );
        }
      },
      beforeOpen: (details) async {
        debugPrint(
          '[DraftDatabase] 数据库打开: '
          'wasCreated=${details.wasCreated}, '
          'hadUpgrade=${details.hadUpgrade}',
        );
      },
    );
  }

  /// 创建数据库索引
  Future<void> _createIndexes() async {
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_draft_updated '
      'ON drafts(updated_at_millis DESC)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_draft_media_draft_id '
      'ON draft_media(draft_id)',
    );
  }

  // ==================== 草稿操作 ====================

  /// 插入或更新草稿
  Future<int> upsertDraft(DraftsCompanion draft) async {
    // 检查是否是更新现有草稿
    if (draft.id.present) {
      final existingId = draft.id.value;
      final existing = await (select(
        drafts,
      )..where((t) => t.id.equals(existingId))).getSingleOrNull();

      if (existing != null) {
        await (update(
          drafts,
        )..where((t) => t.id.equals(existingId))).write(draft);
        return existingId;
      }
    }

    // 新建草稿
    return into(drafts).insert(draft);
  }

  /// 获取所有草稿（按更新时间倒序）
  Future<List<DraftRow>> getAllDrafts() {
    return (select(
      drafts,
    )..orderBy([(t) => OrderingTerm.desc(t.updatedAtMillis)])).get();
  }

  /// 根据ID获取草稿
  Future<DraftRow?> getDraftById(int id) {
    return (select(drafts)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  /// 删除草稿
  Future<void> deleteDraftById(int id) async {
    // 先删除关联的媒体
    await (delete(draftMedia)..where((t) => t.draftId.equals(id))).go();
    // 再删除草稿
    await (delete(drafts)..where((t) => t.id.equals(id))).go();
  }

  /// 获取草稿数量
  Future<int> getDraftCount() async {
    final countExp = drafts.id.count();
    final query = selectOnly(drafts)..addColumns([countExp]);
    final result = await query.getSingle();
    return result.read(countExp) ?? 0;
  }

  // ==================== 媒体操作 ====================

  /// 批量插入媒体
  Future<void> insertMediaList(List<DraftMediaCompanion> mediaList) async {
    await batch((batch) {
      batch.insertAll(draftMedia, mediaList);
    });
  }

  /// 获取草稿的所有媒体（按排序顺序）
  Future<List<DraftMediaRow>> getMediaByDraftId(int draftId) {
    return (select(draftMedia)
          ..where((t) => t.draftId.equals(draftId))
          ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
        .get();
  }

  /// 删除草稿的所有媒体
  Future<void> deleteMediaByDraftId(int draftId) async {
    await (delete(draftMedia)..where((t) => t.draftId.equals(draftId))).go();
  }

  /// 更新媒体的缩略图路径
  Future<void> updateMediaThumbnailPath(int mediaId, String path) async {
    await (update(draftMedia)..where((t) => t.id.equals(mediaId))).write(
      DraftMediaCompanion(thumbnailPath: Value(path)),
    );
  }
}
