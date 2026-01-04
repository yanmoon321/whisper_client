import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/connection_provider.dart';
import '../../../core/services/nas/nas_bridge.dart';
import '../data/repositories/community_repository.dart';
import '../models/post.dart';
import '../models/post_attachment.dart';
import 'community_provider.dart';
import 'post_editor_state.dart';

/// 草稿存储键
const String _draftKey = 'post_editor_draft';

/// 帖子编辑器 Provider
///
/// 管理帖子编辑相关的状态和操作
/// 满足需求 5.1, 6.6, 7.1, 8.1, 9.1
final postEditorProvider =
    NotifierProvider<PostEditorNotifier, PostEditorState>(() {
      return PostEditorNotifier();
    });

/// 帖子编辑器状态管理器
class PostEditorNotifier extends Notifier<PostEditorState> {
  late CommunityRepository _repository;

  @override
  PostEditorState build() {
    _repository = ref.watch(communityRepositoryProvider);
    return const PostEditorState();
  }

  /// 设置标题
  /// 满足需求 7.1
  void setTitle(String title) {
    state = state.copyWith(title: title, hasUnsavedChanges: true);
  }

  /// 设置内容
  /// 满足需求 7.1
  void setContent(String content) {
    state = state.copyWith(content: content, hasUnsavedChanges: true);
  }

  /// 添加媒体附件（异步，会调用 createAttachment 接口）
  /// 满足需求 6.6
  ///
  /// 添加附件时会立即调用后端接口创建附件信息：
  /// - 第一次添加时 tempPostId 为 null，后端返回新的 tempPostId
  /// - 之后添加时传入已有的 tempPostId，保持不变
  Future<bool> addMedia(PostAttachment item) async {
    return addMediaList([item]);
  }

  /// 批量添加媒体附件（异步，会调用 createAttachment 接口）
  ///
  /// 添加附件时会立即调用后端接口创建附件信息
  /// 同时下载图片缩略图并解析宽高，用于编辑器预览和瀑布流布局
  Future<bool> addMediaList(List<PostAttachment> items) async {
    if (items.isEmpty) return true;

    // 先更新 UI，显示新添加的媒体
    final newItems = [...state.mediaItems, ...items];
    state = state.copyWith(
      mediaItems: newItems,
      hasUnsavedChanges: true,
      // 如果之前没有媒体，自动设第一个为封面
      coverIndex: state.coverIndex ?? 0,
      isUploadingAttachment: true,
      clearError: true,
    );

    try {
      // 获取用户名和存储空间 UUID
      final currentUsername = ref.read(authProvider).username ?? '';
      final tree = NasBridge.dirTree;
      String storageUuid = '';
      if (tree != null && tree.isNotEmpty) {
        final rootEntry = tree.firstWhere(
          (e) => e['parentid'] == 0,
          orElse: () => <String, dynamic>{},
        );
        storageUuid = (rootEntry['uuid']?.toString()) ?? '';
      }

      if (storageUuid.isEmpty || currentUsername.isEmpty) {
        debugPrint('[PostEditorNotifier] addMediaList: 无法获取存储空间或用户信息');
        state = state.copyWith(
          isUploadingAttachment: false,
          error: '无法获取存储空间或用户信息',
        );
        return false;
      }

      // 下载图片并解析宽高（仅对图片类型）
      final updatedItems = await _downloadAndParseImages(
        items,
        storageUuid,
        currentUsername,
      );

      // 更新 mediaItems 中的图片数据
      final allItems = [...state.mediaItems];
      final startIndex = allItems.length - items.length;
      for (int i = 0; i < updatedItems.length; i++) {
        allItems[startIndex + i] = updatedItems[i];
      }
      state = state.copyWith(mediaItems: allItems);

      // 构建附件信息（只上传新添加的）
      final attachmentInfos = items
          .map(
            (e) => AttachmentInfo(
              path: e.path,
              fileName: e.fileName,
              fileType: e.fileType,
            ),
          )
          .toList();

      debugPrint('[PostEditorNotifier] 调用 createAttachment...');
      debugPrint('  tempPostId: ${state.tempPostId}');
      debugPrint('  attachments: ${attachmentInfos.length} 个');

      // 调用 createAttachment 接口
      final response = await _repository.createAttachment(
        storageUuid: storageUuid,
        username: currentUsername,
        attachments: attachmentInfos,
        tempPostId: state.tempPostId,
      );

      if (!response.success) {
        debugPrint(
          '[PostEditorNotifier] createAttachment 失败: ${response.message}',
        );
        // 回滚 UI 状态，移除刚添加的媒体
        final rollbackItems = state.mediaItems
            .where((item) => !items.contains(item))
            .toList();
        state = state.copyWith(
          mediaItems: rollbackItems,
          isUploadingAttachment: false,
          error: '添加附件失败: ${response.message}',
          coverIndex: rollbackItems.isEmpty ? null : state.coverIndex,
          clearCoverIndex: rollbackItems.isEmpty,
        );
        return false;
      }

      // 更新 tempPostId 和 attachmentIds
      final newAttachmentIds = [...state.attachmentIds, ...response.ids];
      state = state.copyWith(
        tempPostId: response.tempPostId,
        attachmentIds: newAttachmentIds,
        isUploadingAttachment: false,
      );

      debugPrint('[PostEditorNotifier] createAttachment 成功');
      debugPrint('  tempPostId: ${response.tempPostId}');
      debugPrint('  新增 ids: ${response.ids}');
      debugPrint('  总 attachmentIds: $newAttachmentIds');

      return true;
    } catch (e) {
      debugPrint('[PostEditorNotifier] addMediaList error: $e');
      // 回滚 UI 状态
      final rollbackItems = state.mediaItems
          .where((item) => !items.contains(item))
          .toList();
      state = state.copyWith(
        mediaItems: rollbackItems,
        isUploadingAttachment: false,
        error: '添加附件失败: $e',
        coverIndex: rollbackItems.isEmpty ? null : state.coverIndex,
        clearCoverIndex: rollbackItems.isEmpty,
      );
      return false;
    }
  }

  /// 下载图片并解析宽高
  ///
  /// 对于图片类型的附件，下载原图并解析宽高
  /// 返回更新后的附件列表（包含 width、height、thumbnailData）
  Future<List<PostAttachment>> _downloadAndParseImages(
    List<PostAttachment> items,
    String storageUuid,
    String username,
  ) async {
    final api = ref.read(connectionProvider.notifier).api;

    final updatedItems = <PostAttachment>[];

    for (final item in items) {
      // 只处理图片类型
      if (item.mediaType != MediaType.image) {
        updatedItems.add(item);
        continue;
      }

      try {
        debugPrint('[PostEditorNotifier] 下载图片: ${item.fullPath}');

        // 下载原图（thumbnail=false）用于获取真实宽高和预览
        final imageData = await api.downloadNormalFile(
          storageUuid: storageUuid,
          postUsername: username,
          path: item.fullPath,
          thumbnail: false, // 下载原图
        );

        if (imageData != null && imageData.isNotEmpty) {
          final bytes = Uint8List.fromList(imageData);

          // 解析图片宽高
          int? width;
          int? height;
          try {
            final codec = await ui.instantiateImageCodec(bytes);
            final frame = await codec.getNextFrame();
            final image = frame.image;
            width = image.width;
            height = image.height;
            image.dispose();
            debugPrint('[PostEditorNotifier] 图片尺寸: $width x $height');
          } catch (e) {
            debugPrint('[PostEditorNotifier] 解析图片尺寸失败: $e');
          }

          // 更新附件信息
          updatedItems.add(
            item.copyWith(
              width: width,
              height: height,
              thumbnailData: imageData,
            ),
          );
        } else {
          debugPrint('[PostEditorNotifier] 下载图片失败: ${item.fullPath}');
          updatedItems.add(item);
        }
      } catch (e) {
        debugPrint('[PostEditorNotifier] 下载图片异常: $e');
        updatedItems.add(item);
      }
    }

    return updatedItems;
  }

  /// 移除媒体附件
  /// 满足需求 6.6
  ///
  /// 移除附件时会同步更新 attachmentIds 列表
  void removeMedia(int index) {
    if (index < 0 || index >= state.mediaItems.length) return;

    final newItems = List<PostAttachment>.from(state.mediaItems);
    newItems.removeAt(index);

    // 同步移除对应的 attachmentId
    final newAttachmentIds = List<int>.from(state.attachmentIds);
    if (index < newAttachmentIds.length) {
      newAttachmentIds.removeAt(index);
    }

    // 更新封面索引
    int? newCoverIndex = state.coverIndex;
    if (newItems.isEmpty) {
      newCoverIndex = null;
    } else if (state.coverIndex != null) {
      if (index == state.coverIndex) {
        // 删除的是封面，重置为第一个
        newCoverIndex = 0;
      } else if (index < state.coverIndex!) {
        // 删除的在封面之前，索引减1
        newCoverIndex = state.coverIndex! - 1;
      }
    }

    state = state.copyWith(
      mediaItems: newItems,
      attachmentIds: newAttachmentIds,
      coverIndex: newCoverIndex,
      clearCoverIndex: newItems.isEmpty,
      hasUnsavedChanges: true,
    );

    debugPrint('[PostEditorNotifier] removeMedia: index=$index');
    debugPrint('  剩余 mediaItems: ${newItems.length}');
    debugPrint('  剩余 attachmentIds: $newAttachmentIds');
  }

  /// 设置封面
  /// 满足需求 5.3
  void setCover(int index) {
    if (index < 0 || index >= state.mediaItems.length) return;
    state = state.copyWith(coverIndex: index, hasUnsavedChanges: true);
  }

  /// 设置可见性
  /// 满足需求 8.1
  void setVisibility(PostVisibility visibility) {
    state = state.copyWith(
      visibility: visibility,
      // 如果不是好友可见，清空好友列表
      visibleFriendIds: visibility == PostVisibility.friends
          ? state.visibleFriendIds
          : [],
      hasUnsavedChanges: true,
    );
  }

  /// 设置可见好友列表
  /// 满足需求 8.1
  void setVisibleFriends(List<String> friendIds) {
    state = state.copyWith(
      visibleFriendIds: friendIds,
      visibility: PostVisibility.friends,
      hasUnsavedChanges: true,
    );
  }

  /// 设置位置
  /// 满足需求 8.1
  void setLocation(String? location) {
    state = state.copyWith(
      location: location,
      clearLocation: location == null,
      hasUnsavedChanges: true,
    );
  }

  /// 设置积分
  /// 满足需求 8.1
  void setPoints(int? points) {
    state = state.copyWith(
      points: points,
      clearPoints: points == null,
      hasUnsavedChanges: true,
    );
  }

  /// 更新光标位置
  void updateCursorPosition(int position) {
    state = state.copyWith(cursorPosition: position);
  }

  /// 插入话题标签
  ///
  /// 在内容的光标位置插入 "#"
  /// 满足需求 7.3, 7.4
  void insertTopicTag(String topic) {
    final position = state.cursorPosition;
    final content = state.content;

    // 在光标位置插入 #topic
    final tagText = '#$topic ';
    final newContent =
        content.substring(0, position) + tagText + content.substring(position);

    state = state.copyWith(
      content: newContent,
      cursorPosition: position + tagText.length,
      hasUnsavedChanges: true,
    );
  }

  /// 保存草稿
  /// 满足需求 9.1
  Future<bool> saveDraft() async {
    if (state.isEmpty) return false;

    state = state.copyWith(isSavingDraft: true, clearError: true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final draftData = {
        'title': state.title,
        'content': state.content,
        'mediaItems': state.mediaItems.map((e) => e.toJson()).toList(),
        'coverIndex': state.coverIndex,
        'visibility': state.visibility.name,
        'visibleFriendIds': state.visibleFriendIds,
        'location': state.location,
        'points': state.points,
        'savedAt': DateTime.now().toIso8601String(),
      };

      await prefs.setString(_draftKey, jsonEncode(draftData));

      state = state.copyWith(isSavingDraft: false, hasUnsavedChanges: false);
      return true;
    } catch (e) {
      debugPrint('[PostEditorNotifier] saveDraft error: $e');
      state = state.copyWith(isSavingDraft: false, error: '保存草稿失败: $e');
      return false;
    }
  }

  /// 加载草稿
  Future<bool> loadDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final draftJson = prefs.getString(_draftKey);
      if (draftJson == null) return false;

      final draftData = jsonDecode(draftJson) as Map<String, dynamic>;

      final mediaItems =
          (draftData['mediaItems'] as List<dynamic>?)
              ?.map((e) => PostAttachment.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [];

      state = state.copyWith(
        title: draftData['title'] as String? ?? '',
        content: draftData['content'] as String? ?? '',
        mediaItems: mediaItems,
        coverIndex: draftData['coverIndex'] as int?,
        visibility: PostVisibility.fromString(
          draftData['visibility'] as String?,
        ),
        visibleFriendIds:
            (draftData['visibleFriendIds'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            [],
        location: draftData['location'] as String?,
        points: draftData['points'] as int?,
        hasUnsavedChanges: false,
      );
      return true;
    } catch (e) {
      debugPrint('[PostEditorNotifier] loadDraft error: $e');
      return false;
    }
  }

  /// 清除草稿
  Future<void> clearDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_draftKey);
    } catch (e) {
      debugPrint('[PostEditorNotifier] clearDraft error: $e');
    }
  }

  /// 丢弃草稿（清除存储并重置状态）
  Future<void> discardDraft() async {
    await clearDraft();
    state = const PostEditorState();
  }

  /// 发布帖子
  ///
  /// 发布流程：
  /// 1. 获取/创建标签
  /// 2. 发表帖子（传入已有的 attachmentIds 和 tempPostId）
  /// 满足需求 9.2, 9.4, 9.5, 9.6
  ///
  /// 注意：附件信息已在 addMedia/addMediaList 时上传，发布时直接使用已有的 ids
  Future<bool> publish() async {
    // 验证：必须有媒体和标题
    if (!state.canPublish) {
      state = state.copyWith(error: '请添加媒体文件和标题');
      return false;
    }

    state = state.copyWith(isPublishing: true, clearError: true);

    try {
      // 0. 获取用户名和存储空间 UUID
      final currentUsername = ref.read(authProvider).username ?? '';

      // 从 dirTree 获取第一个存储空间的 UUID
      final tree = NasBridge.dirTree;
      String storageUuid = '';
      if (tree != null && tree.isNotEmpty) {
        final rootEntry = tree.firstWhere(
          (e) => e['parentid'] == 0,
          orElse: () => <String, dynamic>{},
        );
        storageUuid = (rootEntry['uuid']?.toString()) ?? '';
      }

      if (storageUuid.isEmpty) {
        state = state.copyWith(isPublishing: false, error: '无法获取存储空间信息');
        return false;
      }

      if (currentUsername.isEmpty) {
        state = state.copyWith(isPublishing: false, error: '无法获取用户信息');
        return false;
      }

      // 1. 解析内容中的话题标签并获取/创建标签ID
      final tagIds = await _processContentTags();

      // 2. 发表帖子（使用已有的 attachmentIds 和 tempPostId）
      final coverImage = state.coverMedia?.fullPath;
      final coverWidth = state.coverMedia?.width;
      final coverHeight = state.coverMedia?.height;
      final tempPostId = state.tempPostId;
      final attachmentIds = state.attachmentIds;

      debugPrint('[PostEditorNotifier] 准备发表帖子...');
      debugPrint('  attachmentIds: $attachmentIds');
      debugPrint('  tempPostId: $tempPostId');
      debugPrint('  coverImage: $coverImage');
      debugPrint('  coverWidth: $coverWidth');
      debugPrint('  coverHeight: $coverHeight');

      final postId = await _repository.createPost(
        privilege: state.visibility == PostVisibility.public
            ? 'public'
            : 'private',
        username: currentUsername,
        title: state.title,
        storageUuid: storageUuid,
        content: state.content.isNotEmpty ? state.content : null,
        isPublish: true,
        coverImage: coverImage,
        coverWidth: coverWidth,
        coverHeight: coverHeight,
        attachmentCost: state.points,
        postPosition: state.location,
        tagIds: tagIds.isNotEmpty ? tagIds : null,
        attachmentIds: attachmentIds.isNotEmpty ? attachmentIds : null,
        tempPostId: (tempPostId != null && tempPostId.isNotEmpty)
            ? tempPostId
            : null,
      );

      if (postId == null) {
        state = state.copyWith(isPublishing: false, error: '发表帖子失败');
        return false;
      }

      // 发布成功，清除草稿并重置编辑器状态
      await clearDraft();
      state = const PostEditorState();

      return true;
    } catch (e) {
      debugPrint('[PostEditorNotifier] publish error: $e');
      state = state.copyWith(isPublishing: false, error: '发布失败: $e');
      return false;
    }
  }

  /// 处理内容中的话题标签
  ///
  /// 解析 #xxx 格式的标签，获取或创建对应的标签ID
  Future<List<int>> _processContentTags() async {
    final tagIds = <int>[];

    // 使用正则匹配 #xxx 格式的标签
    final tagRegex = RegExp(r'#(\S+)');
    final matches = tagRegex.allMatches(state.content);

    if (matches.isEmpty) return tagIds;

    // 获取现有标签列表
    final existingTags = await _repository.listTags();
    final tagMap = {for (var tag in existingTags) tag.tagName: tag.id};

    for (final match in matches) {
      final tagName = match.group(1);
      if (tagName == null || tagName.isEmpty) continue;

      // 检查标签是否已存在
      if (tagMap.containsKey(tagName)) {
        tagIds.add(tagMap[tagName]!);
      } else {
        // 创建新标签
        final newTagId = await _repository.createTag(tagName: tagName);
        if (newTagId != null) {
          tagIds.add(newTagId);
          tagMap[tagName] = newTagId;
        }
      }
    }

    return tagIds;
  }

  /// 重置编辑器状态
  void reset() {
    state = const PostEditorState();
  }

  /// 清除错误
  void clearError() {
    state = state.copyWith(clearError: true);
  }
}
