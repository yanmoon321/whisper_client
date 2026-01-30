// 草稿仓库
//
// 封装草稿的数据库操作和文件管理

import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/draft.dart';
import '../../models/post.dart';
import '../../models/post_attachment.dart';
import '../database/draft_database.dart';

/// 草稿仓库 Provider
final draftRepositoryProvider = Provider<DraftRepository>((ref) {
  return DraftRepository();
});

/// 草稿仓库
///
/// 封装草稿的数据库操作和缩略图文件管理
class DraftRepository {
  DraftDatabase? _db;
  String? _thumbnailDir;

  /// 获取数据库实例
  Future<DraftDatabase> _getDb() async {
    _db ??= DraftDatabase();
    return _db!;
  }

  /// 获取缩略图目录
  Future<String> _getThumbnailDir() async {
    if (_thumbnailDir == null) {
      final appDir = await getApplicationDocumentsDirectory();
      _thumbnailDir = p.join(appDir.path, 'drafts', 'thumbnails');
      await Directory(_thumbnailDir!).create(recursive: true);
    }
    return _thumbnailDir!;
  }

  /// 生成缩略图文件名
  String _generateThumbnailFileName(
    int draftId,
    int sortOrder,
    String originalName,
  ) {
    final ext = p.extension(originalName).toLowerCase();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    return '${draftId}_${sortOrder}_${timestamp}_thumb$ext';
  }

  // ==================== 草稿操作 ====================

  /// 保存草稿
  ///
  /// 如果 draftId 为 null，创建新草稿；否则更新现有草稿
  /// 轮播图和附件分开存储
  Future<int> saveDraft({
    int? draftId,
    required String title,
    required String content,
    required PostVisibility visibility,
    required List<String> visibleFriendIds,
    String? location,
    int? points,
    int? coverIndex,
    String? tempPostId,
    required List<int> attachmentIds,
    required List<int> carouselIds,
    required List<PostAttachment> carouselItems,
    required List<PostAttachment> attachmentItems,
  }) async {
    final db = await _getDb();
    final now = DateTime.now().millisecondsSinceEpoch;

    // 构建草稿数据
    final draftCompanion = DraftsCompanion(
      id: draftId != null ? Value(draftId) : const Value.absent(),
      title: Value(title),
      content: Value(content),
      visibility: Value(visibility.name),
      visibleFriendIds: Value(jsonEncode(visibleFriendIds)),
      location: Value(location),
      points: Value(points),
      coverIndex: Value(coverIndex),
      tempPostId: Value(tempPostId),
      attachmentIds: Value(jsonEncode(attachmentIds)),
      carouselIds: Value(jsonEncode(carouselIds)),
      createdAtMillis: draftId == null ? Value(now) : const Value.absent(),
      updatedAtMillis: Value(now),
    );

    // 保存草稿
    final savedDraftId = await db.upsertDraft(draftCompanion);

    // 删除旧的媒体记录
    await db.deleteMediaByDraftId(savedDraftId);

    // 合并所有媒体项并保存（带 usage 标记）
    final thumbnailDir = await _getThumbnailDir();
    final mediaCompanions = <DraftMediaCompanion>[];

    // 保存轮播图（usage = carousel）
    for (int i = 0; i < carouselItems.length; i++) {
      final item = carouselItems[i];
      String? thumbnailPath;

      if (item.thumbnailData != null) {
        final fileName = _generateThumbnailFileName(
          savedDraftId,
          i,
          item.fileName,
        );
        final filePath = p.join(thumbnailDir, fileName);
        try {
          await File(filePath).writeAsBytes(item.thumbnailData!);
          thumbnailPath = filePath;
        } catch (e) {
          debugPrint('[DraftRepository] 保存轮播图缩略图失败: $e');
        }
      }

      mediaCompanions.add(
        DraftMediaCompanion(
          draftId: Value(savedDraftId),
          mediaType: Value(item.mediaType.name),
          nasPath: Value(item.path),
          storageUuid: Value(item.storageUuid),
          fileName: Value(item.fileName),
          fileType: Value(item.fileType),
          thumbnailPath: Value(thumbnailPath),
          originalPath: Value(item.fullPath),
          width: Value(item.width),
          height: Value(item.height),
          sortOrder: Value(i),
          attachmentId: Value(item.id),
          usage: const Value('carousel'),
          source: Value(item.source.toJson()),
          fileUuidName: Value(item.fileUuidName),
          localFilePath: Value(item.localFilePath),
          hasUploadError: Value(
            item.hasUploadError ||
                item.isUploading ||
                (item.source == AttachmentSourceType.local &&
                    (item.fileUuidName == null || item.fileUuidName!.isEmpty)),
          ),
        ),
      );
    }

    // 保存附件（usage = attach）
    for (int i = 0; i < attachmentItems.length; i++) {
      final item = attachmentItems[i];
      String? thumbnailPath;

      if (item.thumbnailData != null) {
        final fileName = _generateThumbnailFileName(
          savedDraftId,
          carouselItems.length + i,
          item.fileName,
        );
        final filePath = p.join(thumbnailDir, fileName);
        try {
          await File(filePath).writeAsBytes(item.thumbnailData!);
          thumbnailPath = filePath;
        } catch (e) {
          debugPrint('[DraftRepository] 保存附件缩略图失败: $e');
        }
      }

      mediaCompanions.add(
        DraftMediaCompanion(
          draftId: Value(savedDraftId),
          mediaType: Value(item.mediaType.name),
          nasPath: Value(item.path),
          storageUuid: Value(item.storageUuid),
          fileName: Value(item.fileName),
          fileType: Value(item.fileType),
          thumbnailPath: Value(thumbnailPath),
          originalPath: Value(item.fullPath),
          width: Value(item.width),
          height: Value(item.height),
          sortOrder: Value(carouselItems.length + i),
          attachmentId: Value(item.id),
          usage: const Value('attach'),
          source: Value(item.source.toJson()),
          fileUuidName: Value(item.fileUuidName),
          localFilePath: Value(item.localFilePath),
          hasUploadError: Value(
            item.hasUploadError ||
                item.isUploading ||
                (item.source == AttachmentSourceType.local &&
                    (item.fileUuidName == null || item.fileUuidName!.isEmpty)),
          ),
        ),
      );
    }

    if (mediaCompanions.isNotEmpty) {
      await db.insertMediaList(mediaCompanions);
    }

    debugPrint(
      '[DraftRepository] 草稿保存成功: id=$savedDraftId, carouselCount=${carouselItems.length}, attachmentCount=${attachmentItems.length}',
    );
    return savedDraftId;
  }

  /// 加载草稿
  ///
  /// 根据ID加载草稿，包括轮播图和附件
  Future<Draft?> loadDraft(int draftId) async {
    final db = await _getDb();

    // 获取草稿
    final draftRow = await db.getDraftById(draftId);
    if (draftRow == null) return null;

    // 获取媒体
    final mediaRows = await db.getMediaByDraftId(draftId);

    // 分离轮播图和附件
    final carouselRows = mediaRows.where((r) => r.usage == 'carousel').toList();
    final attachmentRows = mediaRows.where((r) => r.usage == 'attach').toList();

    final carouselItems = await _convertMediaRows(carouselRows);
    final attachmentItems = await _convertMediaRows(attachmentRows);

    return Draft.fromDbRow(
      id: draftRow.id,
      title: draftRow.title,
      content: draftRow.content,
      visibility: draftRow.visibility,
      visibleFriendIds: draftRow.visibleFriendIds,
      location: draftRow.location,
      points: draftRow.points,
      coverIndex: draftRow.coverIndex,
      tempPostId: draftRow.tempPostId,
      attachmentIds: draftRow.attachmentIds,
      carouselIds: draftRow.carouselIds,
      createdAtMillis: draftRow.createdAtMillis,
      updatedAtMillis: draftRow.updatedAtMillis,
      carouselItems: carouselItems,
      attachmentItems: attachmentItems,
    );
  }

  /// 加载最新草稿（用于编辑器自动恢复）
  Future<Draft?> loadLatestDraft() async {
    final db = await _getDb();
    final drafts = await db.getAllDrafts();
    if (drafts.isEmpty) return null;

    final latestRow = drafts.first;
    return loadDraft(latestRow.id);
  }

  /// 获取所有草稿列表（不含媒体详情）
  Future<List<Draft>> getAllDrafts() async {
    final db = await _getDb();
    final rows = await db.getAllDrafts();

    final drafts = <Draft>[];
    for (final row in rows) {
      // 只加载第一张轮播图缩略图作为预览
      final mediaRows = await db.getMediaByDraftId(row.id);
      final carouselRows = mediaRows
          .where((r) => r.usage == 'carousel')
          .toList();
      List<PostAttachment> previewCarousel = [];
      if (carouselRows.isNotEmpty) {
        previewCarousel = await _convertMediaRows([carouselRows.first]);
      }

      drafts.add(
        Draft.fromDbRow(
          id: row.id,
          title: row.title,
          content: row.content,
          visibility: row.visibility,
          visibleFriendIds: row.visibleFriendIds,
          location: row.location,
          points: row.points,
          coverIndex: row.coverIndex,
          tempPostId: row.tempPostId,
          attachmentIds: row.attachmentIds,
          carouselIds: row.carouselIds,
          createdAtMillis: row.createdAtMillis,
          updatedAtMillis: row.updatedAtMillis,
          carouselItems: previewCarousel,
          attachmentItems: const [],
        ),
      );
    }

    return drafts;
  }

  /// 删除草稿
  Future<void> deleteDraft(int draftId) async {
    final db = await _getDb();

    // 先获取媒体记录，以便删除缩略图文件
    final mediaRows = await db.getMediaByDraftId(draftId);
    for (final row in mediaRows) {
      if (row.thumbnailPath != null) {
        try {
          await File(row.thumbnailPath!).delete();
        } catch (e) {
          debugPrint('[DraftRepository] 删除缩略图失败: $e');
        }
      }
    }

    // 删除数据库记录
    await db.deleteDraftById(draftId);
    debugPrint('[DraftRepository] 草稿删除成功: id=$draftId');
  }

  /// 清除所有草稿
  Future<void> clearAllDrafts() async {
    final drafts = await getAllDrafts();
    for (final draft in drafts) {
      if (draft.id != null) {
        await deleteDraft(draft.id!);
      }
    }
  }

  /// 获取草稿数量
  Future<int> getDraftCount() async {
    final db = await _getDb();
    return db.getDraftCount();
  }

  // ==================== 迁移旧数据 ====================

  /// 从 SharedPreferences 迁移旧草稿
  ///
  /// 首次升级时调用，将旧草稿迁移到 SQLite
  /// 旧版本的 mediaItems 会根据媒体类型分离到 carouselItems 和 attachmentItems
  Future<bool> migrateFromSharedPreferences() async {
    const draftKey = 'post_editor_draft';

    try {
      final prefs = await SharedPreferences.getInstance();
      final draftJson = prefs.getString(draftKey);
      if (draftJson == null) {
        debugPrint('[DraftRepository] 无旧草稿需要迁移');
        return true;
      }

      final draftData = jsonDecode(draftJson) as Map<String, dynamic>;

      final mediaItems =
          (draftData['mediaItems'] as List<dynamic>?)
              ?.map((e) => PostAttachment.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [];

      // 分离旧版 mediaItems 到 carouselItems 和 attachmentItems
      // 旧版本根据媒体类型判断：图片/视频 -> carousel，其他 -> attach
      final carouselItems = mediaItems
          .where(
            (item) =>
                item.mediaType == MediaType.image ||
                item.mediaType == MediaType.video,
          )
          .toList();
      final attachmentItems = mediaItems
          .where(
            (item) =>
                item.mediaType != MediaType.image &&
                item.mediaType != MediaType.video,
          )
          .toList();

      final attachmentIds =
          (draftData['attachmentIds'] as List<dynamic>?)
              ?.map((e) => e is int ? e : int.tryParse(e.toString()) ?? 0)
              .toList() ??
          [];

      final carouselIds =
          (draftData['carouselIds'] as List<dynamic>?)
              ?.map((e) => e is int ? e : int.tryParse(e.toString()) ?? 0)
              .toList() ??
          [];

      final visibilityStr = draftData['visibility'] as String?;
      final visibility = PostVisibility.fromString(visibilityStr);

      final visibleFriendIds =
          (draftData['visibleFriendIds'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [];

      // 保存到新数据库
      await saveDraft(
        title: draftData['title'] as String? ?? '',
        content: draftData['content'] as String? ?? '',
        visibility: visibility,
        visibleFriendIds: visibleFriendIds,
        location: draftData['location'] as String?,
        points: draftData['points'] as int?,
        coverIndex: draftData['coverIndex'] as int?,
        tempPostId: draftData['tempPostId'] as String?,
        attachmentIds: attachmentIds,
        carouselIds: carouselIds,
        carouselItems: carouselItems,
        attachmentItems: attachmentItems,
      );

      // 删除旧数据
      await prefs.remove(draftKey);
      debugPrint('[DraftRepository] 旧草稿迁移成功');
      return true;
    } catch (e) {
      debugPrint('[DraftRepository] 旧草稿迁移失败: $e');
      return false;
    }
  }

  // ==================== 私有方法 ====================

  /// 转换媒体行为 PostAttachment
  Future<List<PostAttachment>> _convertMediaRows(
    List<DraftMediaRow> rows,
  ) async {
    final items = <PostAttachment>[];

    for (final row in rows) {
      Uint8List? thumbnailData;

      // 读取缩略图
      if (row.thumbnailPath != null) {
        try {
          final file = File(row.thumbnailPath!);
          if (await file.exists()) {
            thumbnailData = await file.readAsBytes();
          }
        } catch (e) {
          debugPrint('[DraftRepository] 读取缩略图失败: $e');
        }
      }

      items.add(
        PostAttachment(
          id: row.attachmentId,
          path: row.nasPath,
          storageUuid: row.storageUuid,
          fileName: row.fileName,
          fileType: row.fileType,
          width: row.width,
          height: row.height,
          thumbnailData: thumbnailData,
          overrideMediaType: MediaType.fromString(row.mediaType),
          source: AttachmentSourceType.fromString(row.source),
          usage: AttachmentUsageType.fromString(row.usage),
          fileUuidName: row.fileUuidName,
          localFilePath: row.localFilePath,
          hasUploadError: row.hasUploadError,
        ),
      );
    }

    return items;
  }

  /// 关闭数据库
  Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}
