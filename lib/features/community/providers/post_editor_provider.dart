import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/connection_provider.dart';
import '../../../core/services/nas/nas_bridge.dart';
import '../../files/data/repositories/file_repository.dart';
import '../data/repositories/community_repository.dart';
import '../data/repositories/draft_repository.dart';
import '../models/post.dart';
import '../models/post_attachment.dart';
import 'community_provider.dart';
import 'post_editor_state.dart';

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
  late DraftRepository _draftRepository;

  /// 当前编辑的草稿ID（用于更新已有草稿）
  int? _currentDraftId;

  @override
  PostEditorState build() {
    _repository = ref.watch(communityRepositoryProvider);
    _draftRepository = ref.watch(draftRepositoryProvider);
    return const PostEditorState();
  }

  String _resolveStorageUuid() {
    final volumes = ref.read(fileRepositoryProvider).getStorageVolumes();
    if (volumes.isNotEmpty) {
      return volumes.first['uuid']?.toString() ?? '';
    }

    final tree = NasBridge.dirTree;
    if (tree != null && tree.isNotEmpty) {
      final rootEntry = tree.firstWhere(
        (e) => e['parentid'] == 0,
        orElse: () => <String, dynamic>{},
      );
      return rootEntry['uuid']?.toString() ?? '';
    }

    return '';
  }

  /// 加载推荐话题列表
  ///
  /// 从后端获取话题列表，用于话题标签栏展示
  /// 满足需求 7.2
  Future<void> loadSuggestedTags() async {
    // 如果已经加载过或正在加载，跳过
    if (state.suggestedTags.isNotEmpty || state.isLoadingTags) {
      return;
    }

    state = state.copyWith(isLoadingTags: true);

    try {
      final tags = await _repository.listTags();
      state = state.copyWith(suggestedTags: tags, isLoadingTags: false);
      debugPrint('[PostEditorNotifier] 加载话题成功: ${tags.length} 个');
    } catch (e) {
      debugPrint('[PostEditorNotifier] 加载话题失败: $e');
      state = state.copyWith(isLoadingTags: false);
    }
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

  /// 添加轮播图（仅图片/视频）
  ///
  /// 添加到轮播图区域，usage = carousel
  /// 第一个轮播图自动成为封面
  Future<bool> addCarousel(PostAttachment item) async {
    return addCarouselList([item]);
  }

  /// 批量添加轮播图（仅图片/视频）
  ///
  /// 添加到轮播图区域，usage = carousel
  /// 会调用 createAttachment 接口创建附件信息
  ///
  /// 流程：
  /// 1. 先将待上传项添加到 carouselItems（标记 isUploading: true）
  /// 2. 执行上传和创建附件
  /// 3. 上传完成后更新对应项（标记 isUploading: false，填充数据）
  Future<bool> addCarouselList(List<PostAttachment> items) async {
    if (items.isEmpty) return true;

    // 验证：轮播图只能是图片或视频
    for (final item in items) {
      if (item.mediaType != MediaType.image &&
          item.mediaType != MediaType.video) {
        debugPrint('[PostEditorNotifier] 轮播图只能是图片或视频: ${item.fileName}');
        state = state.copyWith(error: '轮播图只能添加图片或视频');
        return false;
      }
    }

    // 1. 先将待上传项添加到列表（标记为上传中）
    final uploadingItems = items
        .map((item) => item.copyWith(isUploading: true))
        .toList();
    final startIndex = state.carouselItems.length;

    // 如果是第一批轮播图，自动设为封面
    final newCoverIndex =
        state.coverIndex ?? (state.carouselItems.isEmpty ? 0 : null);

    state = state.copyWith(
      carouselItems: [...state.carouselItems, ...uploadingItems],
      coverIndex: newCoverIndex,
      isUploadingCarousel: true,
      clearError: true,
    );

    try {
      final currentUsername = ref.read(authProvider).username ?? '';
      if (currentUsername.isEmpty) {
        // 上传失败，移除之前添加的上传中项
        _removeUploadingItems(startIndex);
        state = state.copyWith(isUploadingCarousel: false, error: '无法获取用户信息');
        return false;
      }

      // 处理本地文件上传
      final processedItems = await _uploadLocalFiles(items);
      if (processedItems == null) {
        // 上传失败，移除之前添加的上传中项
        _removeUploadingItems(startIndex);
        return false;
      }

      // 构建附件信息（全部使用 carousel）
      final attachmentInfos = <AttachmentInfo>[];
      for (final item in processedItems) {
        if (item.source == AttachmentSourceType.local) {
          attachmentInfos.add(
            AttachmentInfo.local(
              usage: AttachmentUsage.carousel,
              fileUuidName: item.fileUuidName!,
              fileName: item.fileName,
              fileType: item.fileType,
            ),
          );
        } else {
          final nasPath = _buildNasAttachmentPath(
            storageUuid: item.storageUuid ?? '',
            username: currentUsername,
            filePath: item.path,
          );
          attachmentInfos.add(
            AttachmentInfo.nas(
              usage: AttachmentUsage.carousel,
              fileUuidName: item.fileUuidName ?? '',
              fileName: item.fileName,
              fileType: item.fileType,
              path: nasPath,
            ),
          );
        }
      }

      debugPrint('[PostEditorNotifier] 调用 createAttachment (carousel)...');
      debugPrint('  tempPostId: ${state.tempPostId}');
      debugPrint('  attachments: ${attachmentInfos.length} 个');

      final response = await _repository.createAttachment(
        username: currentUsername,
        attachments: attachmentInfos,
        tempPostId: state.tempPostId,
      );

      if (!response.success) {
        debugPrint(
          '[PostEditorNotifier] createAttachment 失败: ${response.message}',
        );
        state = state.copyWith(
          isUploadingCarousel: false,
          error: '添加轮播图失败: ${response.message}',
        );
        return false;
      }

      debugPrint('[PostEditorNotifier] createAttachment (carousel) 成功');
      debugPrint('  tempPostId: ${response.tempPostId}');
      debugPrint('  新增 carouselIds: ${response.carouselIds}');

      // 下载图片并解析宽高
      final updatedItems = await _downloadAndParseImages(
        processedItems,
        currentUsername,
      );

      // 原地更新 carouselItems 中对应的项（从 startIndex 开始）
      // 将 isUploading 设为 false，并填充上传后的数据
      final newCarouselItems = List<PostAttachment>.from(state.carouselItems);
      for (int i = 0; i < updatedItems.length; i++) {
        final targetIndex = startIndex + i;
        if (targetIndex < newCarouselItems.length) {
          // 原地更新：保留原始项的基本信息，更新上传后的数据
          newCarouselItems[targetIndex] = updatedItems[i].copyWith(
            isUploading: false,
          );
        }
      }

      final newCarouselIds = [...state.carouselIds, ...response.carouselIds];

      state = state.copyWith(
        carouselItems: newCarouselItems,
        carouselIds: newCarouselIds,
        tempPostId: response.tempPostId,
        hasUnsavedChanges: true,
        isUploadingCarousel: false,
      );

      debugPrint('  总 carouselItems: ${newCarouselItems.length}');
      debugPrint('  总 carouselIds: $newCarouselIds');

      return true;
    } catch (e) {
      debugPrint('[PostEditorNotifier] addCarouselList error: $e');
      // 上传失败时，移除之前添加的上传中项
      _removeUploadingItems(startIndex);
      state = state.copyWith(error: '添加轮播图失败: $e');
      return false;
    }
  }

  /// 移除从 startIndex 开始的上传中项
  ///
  /// 用于上传失败时清理之前添加的占位项
  void _removeUploadingItems(int startIndex) {
    if (startIndex >= state.carouselItems.length) return;

    final remainingItems = state.carouselItems.sublist(0, startIndex);

    // 更新封面索引
    int? newCoverIndex = state.coverIndex;
    if (remainingItems.isEmpty) {
      newCoverIndex = null;
    } else if (state.coverIndex != null && state.coverIndex! >= startIndex) {
      // 封面在被移除的范围内，重置为第一个
      newCoverIndex = remainingItems.isNotEmpty ? 0 : null;
    }

    state = state.copyWith(
      carouselItems: remainingItems,
      coverIndex: newCoverIndex,
      clearCoverIndex: remainingItems.isEmpty,
      isUploadingCarousel: false,
    );
  }

  /// 添加附件（所有格式）
  ///
  /// 添加到附件区域，usage = attach
  Future<bool> addAttachment(PostAttachment item) async {
    return addAttachmentList([item]);
  }

  /// 批量添加附件（所有格式）
  ///
  /// 添加到附件区域，usage = attach
  /// 会调用 createAttachment 接口创建附件信息
  Future<bool> addAttachmentList(List<PostAttachment> items) async {
    if (items.isEmpty) return true;

    state = state.copyWith(isUploadingAttachment: true, clearError: true);

    try {
      final currentUsername = ref.read(authProvider).username ?? '';
      if (currentUsername.isEmpty) {
        state = state.copyWith(isUploadingAttachment: false, error: '无法获取用户信息');
        return false;
      }

      // 处理本地文件上传
      final processedItems = await _uploadLocalFiles(items);
      if (processedItems == null) return false;

      // 构建附件信息（全部使用 attach）
      final attachmentInfos = <AttachmentInfo>[];
      for (final item in processedItems) {
        if (item.source == AttachmentSourceType.local) {
          attachmentInfos.add(
            AttachmentInfo.local(
              usage: AttachmentUsage.attach,
              fileUuidName: item.fileUuidName!,
              fileName: item.fileName,
              fileType: item.fileType,
            ),
          );
        } else {
          final nasPath = _buildNasAttachmentPath(
            storageUuid: item.storageUuid ?? '',
            username: currentUsername,
            filePath: item.path,
          );
          attachmentInfos.add(
            AttachmentInfo.nas(
              usage: AttachmentUsage.attach,
              fileUuidName: item.fileUuidName ?? '',
              fileName: item.fileName,
              fileType: item.fileType,
              path: nasPath,
            ),
          );
        }
      }

      debugPrint('[PostEditorNotifier] 调用 createAttachment (attach)...');
      debugPrint('  tempPostId: ${state.tempPostId}');
      debugPrint('  attachments: ${attachmentInfos.length} 个');

      final response = await _repository.createAttachment(
        username: currentUsername,
        attachments: attachmentInfos,
        tempPostId: state.tempPostId,
      );

      if (!response.success) {
        debugPrint(
          '[PostEditorNotifier] createAttachment 失败: ${response.message}',
        );
        state = state.copyWith(
          isUploadingAttachment: false,
          error: '添加附件失败: ${response.message}',
        );
        return false;
      }

      debugPrint('[PostEditorNotifier] createAttachment (attach) 成功');
      debugPrint('  tempPostId: ${response.tempPostId}');
      debugPrint('  新增 attachIds: ${response.attachIds}');

      // 更新 attachmentItems
      final newAttachmentItems = [...state.attachmentItems, ...processedItems];
      final newAttachmentIds = [...state.attachmentIds, ...response.attachIds];

      state = state.copyWith(
        attachmentItems: newAttachmentItems,
        attachmentIds: newAttachmentIds,
        tempPostId: response.tempPostId,
        hasUnsavedChanges: true,
        isUploadingAttachment: false,
      );

      debugPrint('  总 attachmentItems: ${newAttachmentItems.length}');
      debugPrint('  总 attachmentIds: $newAttachmentIds');

      return true;
    } catch (e) {
      debugPrint('[PostEditorNotifier] addAttachmentList error: $e');
      state = state.copyWith(isUploadingAttachment: false, error: '添加附件失败: $e');
      return false;
    }
  }

  /// 上传本地文件到临时目录
  ///
  /// 对于 source == local 的附件，调用 uploadTempAttachment 接口上传文件
  /// 返回更新后的附件列表（包含 fileUuidName），失败返回 null
  Future<List<PostAttachment>?> _uploadLocalFiles(
    List<PostAttachment> items,
  ) async {
    final updatedItems = <PostAttachment>[];

    for (final item in items) {
      // 只处理本地文件
      if (item.source != AttachmentSourceType.local) {
        updatedItems.add(item);
        continue;
      }

      // 本地文件必须有 localFilePath
      if (item.localFilePath == null || item.localFilePath!.isEmpty) {
        debugPrint(
          '[PostEditorNotifier] 本地文件缺少 localFilePath: ${item.fileName}',
        );
        state = state.copyWith(
          isUploadingAttachment: false,
          error: '本地文件路径无效: ${item.fileName}',
        );
        return null;
      }

      try {
        debugPrint('[PostEditorNotifier] 上传本地文件: ${item.fileName}');
        debugPrint('  localFilePath: ${item.localFilePath}');

        // 读取文件内容
        final file = File(item.localFilePath!);
        if (!await file.exists()) {
          debugPrint('[PostEditorNotifier] 文件不存在: ${item.localFilePath}');
          state = state.copyWith(
            isUploadingAttachment: false,
            error: '文件不存在: ${item.fileName}',
          );
          return null;
        }

        final fileBytes = await file.readAsBytes();
        debugPrint('  文件大小: ${fileBytes.length} bytes');

        // 检查文件大小限制（10 MiB）
        const maxSize = 10 * 1024 * 1024;
        if (fileBytes.length > maxSize) {
          debugPrint(
            '[PostEditorNotifier] 文件过大: ${fileBytes.length} > $maxSize',
          );
          state = state.copyWith(
            isUploadingAttachment: false,
            error: '文件过大（最大 10MB）: ${item.fileName}',
          );
          return null;
        }

        // 调用上传接口
        final uploadResult = await _repository.uploadTempAttachment(
          fileBytes: fileBytes,
          fileName: item.fileName,
        );

        if (!uploadResult.success || uploadResult.fileUuidName == null) {
          debugPrint('[PostEditorNotifier] 上传失败: ${uploadResult.message}');
          state = state.copyWith(
            isUploadingAttachment: false,
            error: '上传失败: ${uploadResult.message}',
          );
          return null;
        }

        debugPrint('  上传成功, fileUuidName: ${uploadResult.fileUuidName}');

        // 更新附件信息，添加 fileUuidName
        updatedItems.add(
          item.copyWith(fileUuidName: uploadResult.fileUuidName),
        );
      } catch (e) {
        debugPrint('[PostEditorNotifier] 上传本地文件异常: $e');
        state = state.copyWith(isUploadingAttachment: false, error: '上传失败: $e');
        return null;
      }
    }

    return updatedItems;
  }

  /// 下载图片并解析宽高
  ///
  /// 对于 NAS 图片类型的附件，下载原图并解析宽高
  /// 本地图片已经有 thumbnailData，跳过下载
  /// 返回更新后的附件列表（包含 width、height、thumbnailData）
  Future<List<PostAttachment>> _downloadAndParseImages(
    List<PostAttachment> items,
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

      // 本地图片已经有 thumbnailData，跳过下载
      if (item.source == AttachmentSourceType.local &&
          item.thumbnailData != null) {
        debugPrint('[PostEditorNotifier] 本地图片已有缩略图，跳过下载: ${item.fileName}');
        updatedItems.add(item);
        continue;
      }

      // 只下载 NAS 图片
      if (item.source != AttachmentSourceType.nas) {
        updatedItems.add(item);
        continue;
      }

      // NAS 图片需要 storageUuid
      if (item.storageUuid == null || item.storageUuid!.isEmpty) {
        debugPrint(
          '[PostEditorNotifier] NAS 图片缺少 storageUuid: ${item.fileName}',
        );
        updatedItems.add(item);
        continue;
      }

      try {
        debugPrint('[PostEditorNotifier] 下载 NAS 图片: ${item.fullPath}');

        // 下载原图（thumbnail=false）用于获取真实宽高和预览
        final imageData = await api.downloadNormalFile(
          storageUuid: item.storageUuid!,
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

          // 更新附件信息（使用已转换的 Uint8List）
          updatedItems.add(
            item.copyWith(width: width, height: height, thumbnailData: bytes),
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

  /// 构建 NAS 附件的 path（不包含文件名）
  ///
  /// 格式: /storageUuid/username/目录路径
  /// 例如: /01378f27-3932-4567-9070-4b2c55bfea21/suzy/picture
  String _buildNasAttachmentPath({
    required String storageUuid,
    required String username,
    required String filePath,
  }) {
    // 规范化文件路径（移除开头的斜杠）
    var normalizedPath = filePath;
    if (normalizedPath.startsWith('/')) {
      normalizedPath = normalizedPath.substring(1);
    }

    // 移除末尾的斜杠
    if (normalizedPath.endsWith('/')) {
      normalizedPath = normalizedPath.substring(0, normalizedPath.length - 1);
    }

    // 如果路径为空，直接返回 /storageUuid/username
    if (normalizedPath.isEmpty) {
      return '/$storageUuid/$username';
    }

    return '/$storageUuid/$username/$normalizedPath';
  }

  /// 移除轮播图
  ///
  /// 从轮播图列表中移除指定索引的项
  void removeCarousel(int index) {
    if (index < 0 || index >= state.carouselItems.length) return;

    final newCarouselItems = List<PostAttachment>.from(state.carouselItems);
    newCarouselItems.removeAt(index);

    // 同步移除 carouselIds
    final newCarouselIds = List<int>.from(state.carouselIds);
    if (index < newCarouselIds.length) {
      newCarouselIds.removeAt(index);
    }

    // 更新封面索引
    int? newCoverIndex = state.coverIndex;
    if (newCarouselItems.isEmpty) {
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
      carouselItems: newCarouselItems,
      carouselIds: newCarouselIds,
      coverIndex: newCoverIndex,
      clearCoverIndex: newCarouselItems.isEmpty,
      hasUnsavedChanges: true,
    );

    debugPrint('[PostEditorNotifier] removeCarousel: index=$index');
    debugPrint('  剩余 carouselItems: ${newCarouselItems.length}');
    debugPrint('  剩余 carouselIds: $newCarouselIds');
  }

  /// 移除附件
  ///
  /// 从附件列表中移除指定索引的项
  void removeAttachment(int index) {
    if (index < 0 || index >= state.attachmentItems.length) return;

    final newAttachmentItems = List<PostAttachment>.from(state.attachmentItems);
    newAttachmentItems.removeAt(index);

    // 同步移除 attachmentIds
    final newAttachmentIds = List<int>.from(state.attachmentIds);
    if (index < newAttachmentIds.length) {
      newAttachmentIds.removeAt(index);
    }

    state = state.copyWith(
      attachmentItems: newAttachmentItems,
      attachmentIds: newAttachmentIds,
      hasUnsavedChanges: true,
    );

    debugPrint('[PostEditorNotifier] removeAttachment: index=$index');
    debugPrint('  剩余 attachmentItems: ${newAttachmentItems.length}');
    debugPrint('  剩余 attachmentIds: $newAttachmentIds');
  }

  /// 设置封面
  ///
  /// 设置轮播图列表中指定索引的项为封面
  void setCover(int index) {
    if (index < 0 || index >= state.carouselItems.length) return;
    state = state.copyWith(coverIndex: index, hasUnsavedChanges: true);
  }

  /// 设置封面并移动到第一位
  ///
  /// 将指定索引的轮播图设为封面，并将其移动到列表第一位
  /// 用于全屏查看器中的"设为封面"功能
  void setCoverAndMoveToFirst(int index) {
    if (index < 0 || index >= state.carouselItems.length) return;
    if (index == 0) {
      // 已经是第一个，只需设置为封面
      state = state.copyWith(coverIndex: 0, hasUnsavedChanges: true);
      return;
    }

    final newCarouselItems = List<PostAttachment>.from(state.carouselItems);
    final item = newCarouselItems.removeAt(index);
    newCarouselItems.insert(0, item);

    // 同步移动 carouselIds
    final newCarouselIds = List<int>.from(state.carouselIds);
    if (index < newCarouselIds.length) {
      final id = newCarouselIds.removeAt(index);
      newCarouselIds.insert(0, id);
    }

    state = state.copyWith(
      carouselItems: newCarouselItems,
      carouselIds: newCarouselIds,
      coverIndex: 0,
      hasUnsavedChanges: true,
    );

    debugPrint(
      '[PostEditorNotifier] setCoverAndMoveToFirst: index=$index -> 0',
    );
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
      final savedId = await _draftRepository.saveDraft(
        draftId: _currentDraftId,
        title: state.title,
        content: state.content,
        visibility: state.visibility,
        visibleFriendIds: state.visibleFriendIds,
        location: state.location,
        points: state.points,
        coverIndex: state.coverIndex,
        tempPostId: state.tempPostId,
        attachmentIds: state.attachmentIds,
        carouselIds: state.carouselIds,
        carouselItems: state.carouselItems,
        attachmentItems: state.attachmentItems,
      );

      _currentDraftId = savedId;
      state = state.copyWith(isSavingDraft: false, hasUnsavedChanges: false);
      debugPrint('[PostEditorNotifier] 草稿保存成功: id=$savedId');
      return true;
    } catch (e) {
      debugPrint('[PostEditorNotifier] saveDraft error: $e');
      state = state.copyWith(isSavingDraft: false, error: '保存草稿失败: $e');
      return false;
    }
  }

  /// 加载草稿
  ///
  /// 优先加载最新草稿，如有旧版 SharedPreferences 数据会先迁移
  Future<bool> loadDraft() async {
    try {
      debugPrint('[PostEditorNotifier] loadDraft 开始...');

      // 首次启动时尝试迁移旧草稿
      await _draftRepository.migrateFromSharedPreferences();

      // 加载最新草稿
      final draft = await _draftRepository.loadLatestDraft();
      debugPrint(
        '[PostEditorNotifier] loadLatestDraft 返回: ${draft != null ? "有草稿 id=${draft.id}" : "null"}',
      );

      if (draft == null) return false;

      _currentDraftId = draft.id;
      state = state.copyWith(
        title: draft.title,
        content: draft.content,
        carouselItems: draft.carouselItems,
        attachmentItems: draft.attachmentItems,
        coverIndex: draft.coverIndex,
        visibility: draft.visibility,
        visibleFriendIds: draft.visibleFriendIds,
        location: draft.location,
        points: draft.points,
        tempPostId: draft.tempPostId,
        attachmentIds: draft.attachmentIds,
        carouselIds: draft.carouselIds,
        hasUnsavedChanges: false,
      );

      debugPrint('[PostEditorNotifier] 草稿加载成功: id=${draft.id}');
      return true;
    } catch (e) {
      debugPrint('[PostEditorNotifier] loadDraft error: $e');
      return false;
    }
  }

  /// 清除草稿
  Future<void> clearDraft() async {
    try {
      if (_currentDraftId != null) {
        await _draftRepository.deleteDraft(_currentDraftId!);
        debugPrint('[PostEditorNotifier] 草稿已清除');
      }
    } catch (e) {
      debugPrint('[PostEditorNotifier] clearDraft error: $e');
    }
    _currentDraftId = null;
  }

  /// 丢弃草稿（清除存储并重置状态）
  Future<void> discardDraft() async {
    await clearDraft();
    reset();
  }

  /// 重置编辑器状态
  ///
  /// 完全重置所有状态，用于进入新编辑器或丢弃草稿后
  void reset() {
    _currentDraftId = null;
    state = const PostEditorState();
    debugPrint('[PostEditorNotifier] 状态已重置');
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
      final storageUuid = _resolveStorageUuid();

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

      // 2. 发表帖子（使用已有的 attachmentIds、carouselIds 和 tempPostId）
      // 封面图路径处理：
      // - NAS 文件：使用 fullPath（如 /picture/uuid-filename.jpg）
      // - 本地文件：使用 /FAKE_POST_IMAGE_PATH/{fileUuidName} 格式
      //   后端会根据 temp_post_id 找到临时目录并替换为真实路径
      final coverMedia = state.coverMedia;
      String? coverImage;
      if (coverMedia != null) {
        if (coverMedia.source == AttachmentSourceType.local) {
          // 本地上传的文件，使用固定前缀 + fileUuidName
          coverImage = '/FAKE_POST_IMAGE_PATH/${coverMedia.fileUuidName}';
        } else {
          // NAS 文件，使用完整路径
          coverImage = coverMedia.fullPath;
        }
      }
      final coverWidth = coverMedia?.width;
      final coverHeight = coverMedia?.height;
      final tempPostId = state.tempPostId;
      final attachmentIds = state.attachmentIds;
      final carouselIds = state.carouselIds;

      debugPrint('[PostEditorNotifier] 准备发表帖子...');
      debugPrint('  attachmentIds: $attachmentIds');
      debugPrint('  carouselIds: $carouselIds');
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
        carouselIds: carouselIds.isNotEmpty ? carouselIds : null,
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

  /// 清除错误
  void clearError() {
    state = state.copyWith(clearError: true);
  }
}
