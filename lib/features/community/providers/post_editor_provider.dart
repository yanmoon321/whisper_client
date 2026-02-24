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
    if (state.title == title) return;
    state = state.copyWith(title: title, hasUnsavedChanges: true);
  }

  /// 设置内容
  /// 满足需求 7.1
  void setContent(String content) {
    if (state.content == content) return;
    state = state.copyWith(content: content, hasUnsavedChanges: true);
  }

  /// 插入标签到正文末尾
  ///
  /// [tagName] 标签名称（不含 #）
  /// 会在正文末尾添加 "#标签名 " 格式
  void insertTagToContent(String tagName) {
    final trimmed = tagName.trim();
    if (trimmed.isEmpty) return;

    // 检查正文中是否已存在该标签
    if (state.contentTags.contains(trimmed)) {
      debugPrint('[PostEditorNotifier] 标签已存在于正文中: $trimmed');
      return;
    }

    // 在正文末尾添加标签
    final currentContent = state.content;
    final newContent = currentContent.isEmpty
        ? '#$trimmed '
        : '$currentContent #$trimmed ';
    final newCursorPosition = newContent.length;

    state = state.copyWith(
      content: newContent,
      cursorPosition: newCursorPosition,
      hasUnsavedChanges: true,
    );
    debugPrint('[PostEditorNotifier] 插入标签到正文: #$trimmed');
  }

  /// 从正文中移除标签
  ///
  /// [tagName] 标签名称（不含 #）
  /// 会移除正文中 "#标签名" 及其后面的空格（如果有）
  void removeTagFromContent(String tagName) {
    final trimmed = tagName.trim();
    if (trimmed.isEmpty) return;

    final content = state.content;
    final tagPattern = '#$trimmed';

    // 找到标签位置
    final index = content.indexOf(tagPattern);
    if (index == -1) return;

    // 计算要删除的范围（包括标签后面的空格）
    var endIndex = index + tagPattern.length;
    if (endIndex < content.length && content[endIndex] == ' ') {
      endIndex++; // 包括后面的空格
    }

    // 删除标签
    final newContent =
        content.substring(0, index) + content.substring(endIndex);

    state = state.copyWith(
      content: newContent,
      cursorPosition: newContent.length,
      hasUnsavedChanges: true,
    );
    debugPrint('[PostEditorNotifier] 从正文移除标签: #$trimmed');
  }

  /// 开始新建标签（在正文末尾插入 # 并聚焦）
  ///
  /// 返回新的光标位置，供 UI 聚焦使用
  int startNewTag() {
    final currentContent = state.content;
    final newContent = currentContent.isEmpty ? '#' : '$currentContent #';
    final newCursorPosition = newContent.length;

    state = state.copyWith(
      content: newContent,
      cursorPosition: newCursorPosition,
      hasUnsavedChanges: true,
    );
    debugPrint('[PostEditorNotifier] 开始新建标签，光标位置: $newCursorPosition');
    return newCursorPosition;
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
  /// 流程（优化版）：
  /// 1. 先将待上传项添加到 carouselItems（本地图片直接显示预览，NAS 图片标记 isUploading）
  /// 2. 本地文件上传到临时目录
  /// 3. 调用 createAttachment API
  /// 4. 成功后，下载 NAS 图片预览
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

    final currentUsername = ref.read(authProvider).username ?? '';
    if (currentUsername.isEmpty) {
      state = state.copyWith(error: '无法获取用户信息');
      return false;
    }

    // 1. 先将待上传项添加到列表
    // 本地图片：有 localFilePath，UI 可以直接显示，但标记 isUploading 表示还在上传
    // NAS 图片：标记 isUploading，等待 createAttachment 成功后再下载预览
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
      // 2. 只上传本地文件（NAS 文件暂时保持 isUploading 状态）
      final processedItems = List<PostAttachment?>.filled(items.length, null);
      final itemErrors = List<bool>.filled(items.length, false);
      final localUploadFutures = <Future<void>>[];

      for (int i = 0; i < items.length; i++) {
        final item = items[i];
        final targetIndex = startIndex + i;

        if (item.source == AttachmentSourceType.local) {
          // 本地文件：上传到临时目录
          localUploadFutures.add(
            _uploadSingleLocalFile(
              item: item,
              index: i,
              targetIndex: targetIndex,
              processedItems: processedItems,
              itemErrors: itemErrors,
            ),
          );
        } else {
          // NAS 文件：暂时保持原样，等待 createAttachment 成功后再下载预览
          processedItems[i] = item;
        }
      }

      // 等待本地文件上传完成
      if (localUploadFutures.isNotEmpty) {
        await Future.wait(localUploadFutures);
      }

      // 检查是否有上传失败的项目
      final hasAnyError = itemErrors.any((e) => e);
      if (hasAnyError) {
        // 有失败项目，标记所有项目为失败
        for (int i = startIndex; i < state.carouselItems.length; i++) {
          final currentItem = state.carouselItems[i];
          if (!currentItem.hasUploadError) {
            _updateCarouselItemFailed(i, currentItem, '部分文件上传失败');
          }
        }
        final failedCount = itemErrors.where((e) => e).length;
        debugPrint('[PostEditorNotifier] $failedCount 个文件上传失败');
        state = state.copyWith(
          isUploadingCarousel: false,
          error: '$failedCount 个文件上传失败，请重试',
        );
        return false;
      }

      // 过滤掉 null 项（理论上不应该有）
      final validItems = processedItems.whereType<PostAttachment>().toList();
      if (validItems.length != items.length) {
        debugPrint('[PostEditorNotifier] 部分文件处理失败');
        state = state.copyWith(isUploadingCarousel: false, error: '部分文件处理失败');
        return false;
      }

      // 3. 调用 createAttachment API
      final attachmentInfos = <AttachmentInfo>[];
      for (final item in validItems) {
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
        // 标记所有项目为失败
        for (int i = startIndex; i < startIndex + validItems.length; i++) {
          if (i >= 0 && i < state.carouselItems.length) {
            _updateCarouselItemFailed(
              i,
              state.carouselItems[i],
              response.message,
            );
          }
        }
        state = state.copyWith(
          isUploadingCarousel: false,
          error: '添加轮播图失败: ${response.message}',
        );
        return false;
      }

      debugPrint('[PostEditorNotifier] createAttachment (carousel) 成功');
      debugPrint('  tempPostId: ${response.tempPostId}');
      debugPrint('  新增 carouselIds: ${response.carouselIds}');

      // 4. createAttachment 成功后，更新 carouselIds
      final newCarouselIds = [...state.carouselIds, ...response.carouselIds];

      state = state.copyWith(
        carouselIds: newCarouselIds,
        tempPostId: response.tempPostId,
        hasUnsavedChanges: true,
      );

      // 5. 下载 NAS 图片预览（createAttachment 成功后才下载）
      final nasDownloadFutures = <Future<void>>[];
      for (int i = 0; i < validItems.length; i++) {
        final item = validItems[i];
        final targetIndex = startIndex + i;

        if (item.source == AttachmentSourceType.nas) {
          nasDownloadFutures.add(
            _downloadSingleNasImage(
              item: item,
              index: i,
              targetIndex: targetIndex,
              username: currentUsername,
              processedItems: processedItems,
            ),
          );
        } else {
          // 本地文件已经上传完成，标记为完成
          _updateCarouselItemCompleted(targetIndex, item);
        }
      }

      // 等待 NAS 图片下载完成（不阻塞返回，后台下载）
      if (nasDownloadFutures.isNotEmpty) {
        // 使用 Future.wait 但不等待，让下载在后台进行
        Future.wait(nasDownloadFutures).then((_) {
          debugPrint('[PostEditorNotifier] 所有 NAS 图片预览下载完成');
          state = state.copyWith(isUploadingCarousel: false);
        });
      } else {
        state = state.copyWith(isUploadingCarousel: false);
      }

      debugPrint('  总 carouselItems: ${state.carouselItems.length}');
      debugPrint('  总 carouselIds: $newCarouselIds');

      return true;
    } catch (e) {
      debugPrint('[PostEditorNotifier] addCarouselList error: $e');
      // 上传失败时，标记所有项目为失败
      for (int i = startIndex; i < state.carouselItems.length; i++) {
        _updateCarouselItemFailed(i, state.carouselItems[i], '$e');
      }
      state = state.copyWith(isUploadingCarousel: false, error: '添加轮播图失败: $e');
      return false;
    }
  }

  /// 上传单个本地文件并更新 UI
  ///
  /// 上传完成后立即更新对应项的状态（显示预览图）
  /// 失败时标记 hasUploadError，保留项目供用户重试
  Future<void> _uploadSingleLocalFile({
    required PostAttachment item,
    required int index,
    required int targetIndex,
    required List<PostAttachment?> processedItems,
    required List<bool> itemErrors,
  }) async {
    if (item.localFilePath == null || item.localFilePath!.isEmpty) {
      debugPrint('[PostEditorNotifier] 本地文件缺少 localFilePath: ${item.fileName}');
      itemErrors[index] = true;
      // 标记为上传失败状态
      _updateCarouselItemFailed(targetIndex, item, '文件路径无效');
      return;
    }

    try {
      debugPrint('[PostEditorNotifier] 上传本地文件: ${item.fileName}');

      final file = File(item.localFilePath!);
      if (!await file.exists()) {
        debugPrint('[PostEditorNotifier] 文件不存在: ${item.localFilePath}');
        itemErrors[index] = true;
        _updateCarouselItemFailed(targetIndex, item, '文件不存在');
        return;
      }

      final fileBytes = await file.readAsBytes();
      debugPrint('  文件大小: ${fileBytes.length} bytes');

      const maxSize = 10 * 1024 * 1024;
      if (fileBytes.length > maxSize) {
        debugPrint('[PostEditorNotifier] 文件过大: ${fileBytes.length} > $maxSize');
        itemErrors[index] = true;
        _updateCarouselItemFailed(targetIndex, item, '文件过大（最大 10MB）');
        return;
      }

      final uploadResult = await _repository.uploadTempAttachment(
        fileBytes: fileBytes,
        fileName: item.fileName,
      );

      if (!uploadResult.success || uploadResult.fileUuidName == null) {
        debugPrint('[PostEditorNotifier] 上传失败: ${uploadResult.message}');
        itemErrors[index] = true;
        _updateCarouselItemFailed(targetIndex, item, uploadResult.message);
        return;
      }

      debugPrint('  上传成功, fileUuidName: ${uploadResult.fileUuidName}');

      // 更新处理结果
      final updatedItem = item.copyWith(
        fileUuidName: uploadResult.fileUuidName,
      );
      processedItems[index] = updatedItem;

      // 立即更新 UI：本地图片上传完成，显示预览
      _updateCarouselItemCompleted(targetIndex, updatedItem);
    } catch (e) {
      debugPrint('[PostEditorNotifier] 上传本地文件异常: $e');
      itemErrors[index] = true;
      _updateCarouselItemFailed(targetIndex, item, '上传失败');
    }
  }

  /// 下载单个 NAS 图片预览并更新 UI
  ///
  /// 下载完成后立即更新对应项的状态（显示预览图）
  Future<void> _downloadSingleNasImage({
    required PostAttachment item,
    required int index,
    required int targetIndex,
    required String username,
    required List<PostAttachment?> processedItems,
  }) async {
    // NAS 文件不需要上传，直接使用
    var updatedItem = item;

    // 只处理图片类型，下载预览图
    if (item.mediaType == MediaType.image &&
        item.storageUuid != null &&
        item.storageUuid!.isNotEmpty) {
      try {
        debugPrint('[PostEditorNotifier] 下载 NAS 图片: ${item.fullPath}');

        final api = ref.read(connectionProvider.notifier).api;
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

          updatedItem = item.copyWith(
            width: width,
            height: height,
            thumbnailData: bytes,
          );

          // 立即更新 UI：NAS 图片下载完成，显示预览
          _updateCarouselItemCompleted(targetIndex, updatedItem);
        } else {
          debugPrint('[PostEditorNotifier] 下载图片失败: ${item.fullPath}');
          // 下载失败也标记完成，只是没有预览图
          _updateCarouselItemCompleted(targetIndex, item);
        }
      } catch (e) {
        debugPrint('[PostEditorNotifier] 下载图片异常: $e');
        // 下载失败也标记完成
        _updateCarouselItemCompleted(targetIndex, item);
      }
    } else {
      // 非图片类型（视频等），直接标记完成
      _updateCarouselItemCompleted(targetIndex, item);
    }

    processedItems[index] = updatedItem;
  }

  /// 更新指定索引的轮播图项为已完成状态
  ///
  /// 用于渐进式更新单个项目的状态，将 isUploading 设为 false 以显示预览
  void _updateCarouselItemCompleted(int index, PostAttachment item) {
    if (index < 0 || index >= state.carouselItems.length) return;

    final newCarouselItems = List<PostAttachment>.from(state.carouselItems);
    // 标记上传完成，显示预览
    newCarouselItems[index] = item.copyWith(
      isUploading: false,
      hasUploadError: false,
    );

    state = state.copyWith(carouselItems: newCarouselItems);
    debugPrint('[PostEditorNotifier] 项目 $index 完成，显示预览: ${item.fileName}');
  }

  /// 更新指定索引的轮播图项为失败状态
  ///
  /// 用于上传失败时标记项目，显示重试按钮
  void _updateCarouselItemFailed(
    int index,
    PostAttachment item,
    String? reason,
  ) {
    if (index < 0 || index >= state.carouselItems.length) return;

    final newCarouselItems = List<PostAttachment>.from(state.carouselItems);
    // 标记上传失败，显示重试按钮
    newCarouselItems[index] = item.copyWith(
      isUploading: false,
      hasUploadError: true,
    );

    state = state.copyWith(carouselItems: newCarouselItems);
    debugPrint(
      '[PostEditorNotifier] 项目 $index 失败: ${item.fileName}, 原因: ${reason ?? "未知"}',
    );
  }

  /// 重试上传失败的轮播图
  ///
  /// 用于本地文件上传失败后，用户点击重试按钮时调用
  Future<void> retryCarouselUpload(int index) async {
    if (index < 0 || index >= state.carouselItems.length) return;

    final item = state.carouselItems[index];

    // 只处理有上传错误的项
    if (!item.hasUploadError) {
      return;
    }

    // 标记为上传中
    final newCarouselItems = List<PostAttachment>.from(state.carouselItems);
    newCarouselItems[index] = item.copyWith(
      isUploading: true,
      hasUploadError: false,
    );
    state = state.copyWith(carouselItems: newCarouselItems);

    final currentUsername = ref.read(authProvider).username ?? '';
    if (currentUsername.isEmpty) {
      _updateCarouselItemFailed(index, item, '无法获取用户信息');
      return;
    }

    try {
      // 优化：如果本地文件已有 fileUuidName，跳过上传
      if (item.source == AttachmentSourceType.local &&
          item.fileUuidName != null &&
          item.fileUuidName!.isNotEmpty) {
        debugPrint('[PostEditorNotifier] 本地文件已有 UUID，跳过上传: ${item.fileName}');
        // 直接更新为完成状态
        _updateCarouselItemCompleted(index, item);
        await _tryCreateAttachmentForPendingItems();
        return;
      }

      debugPrint('[PostEditorNotifier] 重试上传本地文件: ${item.fileName}');

      if (item.localFilePath == null || item.localFilePath!.isEmpty) {
        _updateCarouselItemFailed(index, item, '文件路径无效');
        return;
      }

      final file = File(item.localFilePath!);
      if (!await file.exists()) {
        _updateCarouselItemFailed(index, item, '文件不存在');
        return;
      }

      final fileBytes = await file.readAsBytes();
      const maxSize = 10 * 1024 * 1024;
      if (fileBytes.length > maxSize) {
        _updateCarouselItemFailed(index, item, '文件过大（最大 10MB）');
        return;
      }

      final uploadResult = await _repository.uploadTempAttachment(
        fileBytes: fileBytes,
        fileName: item.fileName,
      );

      if (!uploadResult.success || uploadResult.fileUuidName == null) {
        debugPrint('[PostEditorNotifier] 重试上传失败: ${uploadResult.message}');
        _updateCarouselItemFailed(index, item, uploadResult.message);
        return;
      }

      debugPrint('[PostEditorNotifier] 重试上传成功: ${uploadResult.fileUuidName}');

      // 更新为成功状态
      final updatedItem = item.copyWith(
        fileUuidName: uploadResult.fileUuidName,
        isUploading: false,
        hasUploadError: false,
      );

      final updatedItems = List<PostAttachment>.from(state.carouselItems);
      updatedItems[index] = updatedItem;
      state = state.copyWith(carouselItems: updatedItems);

      // 检查是否所有项目都上传成功，如果是则调用 createAttachment
      await _tryCreateAttachmentForPendingItems();
    } catch (e) {
      debugPrint('[PostEditorNotifier] 重试上传异常: $e');
      _updateCarouselItemFailed(index, item, '上传失败');
    }
  }

  /// 尝试为待处理的项目创建附件
  ///
  /// 当所有项目都上传成功后，调用 createAttachment API
  Future<void> _tryCreateAttachmentForPendingItems() async {
    final pendingStart = state.carouselIds.length;
    final hasBlockingItem = state.carouselItems.sublist(pendingStart).any((
      item,
    ) {
      if (item.hasUploadError) return true;
      if (item.source == AttachmentSourceType.local) {
        final uuid = item.fileUuidName;
        if (uuid == null || uuid.isEmpty) return true;
      }
      return false;
    });
    if (hasBlockingItem) {
      debugPrint('[PostEditorNotifier] 还有项目在上传中或失败，暂不创建附件');
      return;
    }

    // 找出还没有 carouselId 的项目（即还没调用过 createAttachment 的）
    // 通过比较 carouselItems 和 carouselIds 的数量来判断
    final pendingCount = state.carouselItems.length - state.carouselIds.length;
    if (pendingCount <= 0) {
      debugPrint('[PostEditorNotifier] 没有待创建附件的项目');
      return;
    }

    final currentUsername = ref.read(authProvider).username ?? '';
    if (currentUsername.isEmpty) {
      state = state.copyWith(error: '无法获取用户信息');
      return;
    }

    final pendingItems = state.carouselItems.sublist(pendingStart);

    // 构建附件信息
    final attachmentInfos = <AttachmentInfo>[];
    for (final item in pendingItems) {
      if (item.source == AttachmentSourceType.local) {
        if (item.fileUuidName == null) {
          debugPrint(
            '[PostEditorNotifier] 本地文件缺少 fileUuidName: ${item.fileName}',
          );
          continue;
        }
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

    if (attachmentInfos.isEmpty) {
      debugPrint('[PostEditorNotifier] 没有有效的附件信息');
      return;
    }

    debugPrint(
      '[PostEditorNotifier] 调用 createAttachment (carousel) for pending items...',
    );
    debugPrint('  tempPostId: ${state.tempPostId}');
    debugPrint('  attachments: ${attachmentInfos.length} 个');

    try {
      state = state.copyWith(isUploadingCarousel: true, clearError: true);
      final response = await _repository.createAttachment(
        username: currentUsername,
        attachments: attachmentInfos,
        tempPostId: state.tempPostId,
      );

      if (!response.success) {
        debugPrint(
          '[PostEditorNotifier] createAttachment 失败: ${response.message}',
        );
        final start = state.carouselIds.length;
        for (int i = start; i < state.carouselItems.length; i++) {
          _updateCarouselItemFailed(
            i,
            state.carouselItems[i],
            response.message,
          );
        }
        state = state.copyWith(
          isUploadingCarousel: false,
          error: '创建附件失败: ${response.message}',
        );
        return;
      }

      debugPrint('[PostEditorNotifier] createAttachment (carousel) 成功');
      debugPrint('  tempPostId: ${response.tempPostId}');
      debugPrint('  新增 carouselIds: ${response.carouselIds}');

      final newCarouselIds = [...state.carouselIds, ...response.carouselIds];

      state = state.copyWith(
        carouselIds: newCarouselIds,
        tempPostId: response.tempPostId,
        hasUnsavedChanges: true,
        isUploadingCarousel: false,
      );

      final start = newCarouselIds.length - response.carouselIds.length;
      for (int i = start; i < newCarouselIds.length; i++) {
        if (i >= 0 && i < state.carouselItems.length) {
          _updateCarouselItemCompleted(i, state.carouselItems[i]);
        }
      }

      debugPrint('  总 carouselIds: $newCarouselIds');
    } catch (e) {
      debugPrint('[PostEditorNotifier] createAttachment 异常: $e');
      final start = state.carouselIds.length;
      for (int i = start; i < state.carouselItems.length; i++) {
        _updateCarouselItemFailed(i, state.carouselItems[i], '$e');
      }
      state = state.copyWith(isUploadingCarousel: false, error: '创建附件失败: $e');
    }
  }

  Future<void> retryCarouselCreateAttachment() async {
    debugPrint('[PostEditorNotifier] retryCarouselCreateAttachment 开始');
    debugPrint('  isUploadingCarousel: ${state.isUploadingCarousel}');
    debugPrint('  carouselIds.length: ${state.carouselIds.length}');
    debugPrint('  carouselItems.length: ${state.carouselItems.length}');

    if (state.isUploadingCarousel) {
      debugPrint('[PostEditorNotifier] 正在上传中，跳过重试');
      return;
    }
    if (state.carouselIds.length >= state.carouselItems.length) {
      debugPrint('[PostEditorNotifier] 所有项目都已创建，跳过重试');
      return;
    }

    final start = state.carouselIds.length;

    // 检查是否有正在上传的项目
    var hasUploading = false;
    for (int i = start; i < state.carouselItems.length; i++) {
      final item = state.carouselItems[i];
      debugPrint(
        '  检查项目 $i: isUploading=${item.isUploading}, hasUploadError=${item.hasUploadError}, source=${item.source}, fileUuidName=${item.fileUuidName}',
      );
      if (item.isUploading) {
        hasUploading = true;
      }
    }
    if (hasUploading) {
      debugPrint('[PostEditorNotifier] 有媒体正在处理中，显示错误');
      state = state.copyWith(error: '媒体处理中，请稍后');
      return;
    }

    debugPrint('[PostEditorNotifier] 准备重试，更新状态为上传中...');

    // 标记所有待处理项目为上传中
    final updated = List<PostAttachment>.from(state.carouselItems);
    for (int i = start; i < updated.length; i++) {
      updated[i] = updated[i].copyWith(
        isUploading: true,
        hasUploadError: false,
      );
    }
    state = state.copyWith(
      carouselItems: updated,
      isUploadingCarousel: true,
      clearError: true,
    );

    final currentUsername = ref.read(authProvider).username ?? '';
    if (currentUsername.isEmpty) {
      _revertRetryState(start, '无法获取用户信息');
      return;
    }

    // 第一步：上传缺少 fileUuidName 的本地文件
    final pendingItems = state.carouselItems.sublist(start);
    final uploadResults = List<PostAttachment>.from(pendingItems);
    var hasUploadError = false;

    for (int i = 0; i < pendingItems.length; i++) {
      final item = pendingItems[i];
      final targetIndex = start + i;

      // 只处理本地文件且缺少 fileUuidName 的情况
      if (item.source == AttachmentSourceType.local &&
          (item.fileUuidName == null || item.fileUuidName!.isEmpty)) {
        debugPrint('[PostEditorNotifier] 上传本地文件: ${item.fileName}');

        if (item.localFilePath == null || item.localFilePath!.isEmpty) {
          debugPrint('[PostEditorNotifier] 本地文件路径无效: ${item.fileName}');
          hasUploadError = true;
          _updateCarouselItemFailed(targetIndex, item, '文件路径无效');
          continue;
        }

        try {
          final file = File(item.localFilePath!);
          if (!await file.exists()) {
            debugPrint('[PostEditorNotifier] 文件不存在: ${item.localFilePath}');
            hasUploadError = true;
            _updateCarouselItemFailed(targetIndex, item, '文件不存在');
            continue;
          }

          final fileBytes = await file.readAsBytes();
          const maxSize = 10 * 1024 * 1024;
          if (fileBytes.length > maxSize) {
            debugPrint('[PostEditorNotifier] 文件过大: ${fileBytes.length}');
            hasUploadError = true;
            _updateCarouselItemFailed(targetIndex, item, '文件过大（最大 10MB）');
            continue;
          }

          final uploadResult = await _repository.uploadTempAttachment(
            fileBytes: fileBytes,
            fileName: item.fileName,
          );

          if (!uploadResult.success || uploadResult.fileUuidName == null) {
            debugPrint('[PostEditorNotifier] 上传失败: ${uploadResult.message}');
            hasUploadError = true;
            _updateCarouselItemFailed(targetIndex, item, uploadResult.message);
            continue;
          }

          debugPrint('[PostEditorNotifier] 上传成功: ${uploadResult.fileUuidName}');

          // 更新 uploadResults 中的 fileUuidName
          uploadResults[i] = item.copyWith(
            fileUuidName: uploadResult.fileUuidName,
            isUploading: true, // 保持上传中状态，等待 createAttachment
            hasUploadError: false,
          );

          // 同步更新 state 中的项目
          final stateUpdated = List<PostAttachment>.from(state.carouselItems);
          stateUpdated[targetIndex] = uploadResults[i];
          state = state.copyWith(carouselItems: stateUpdated);
        } catch (e) {
          debugPrint('[PostEditorNotifier] 上传异常: $e');
          hasUploadError = true;
          _updateCarouselItemFailed(targetIndex, item, '$e');
          continue;
        }
      } else {
        // 本地文件已有 UUID 或 NAS 文件，保持原样
        uploadResults[i] = item.copyWith(
          isUploading: true,
          hasUploadError: false,
        );
      }
    }

    // 如果有上传错误，停止后续处理，恢复所有项目状态
    if (hasUploadError) {
      debugPrint('[PostEditorNotifier] 有文件上传失败，停止 createAttachment');
      // 恢复所有项目状态（除了已经标记为失败的）
      final reverted = List<PostAttachment>.from(state.carouselItems);
      for (int i = start; i < reverted.length; i++) {
        final currentItem = reverted[i];
        // 如果不是已经标记为失败的项目，恢复为失败状态
        if (!currentItem.hasUploadError) {
          reverted[i] = currentItem.copyWith(
            isUploading: false,
            hasUploadError: true,
          );
        }
      }
      state = state.copyWith(
        carouselItems: reverted,
        isUploadingCarousel: false,
        error: '部分文件上传失败，请重试',
      );
      return;
    }

    // 第二步：调用 createAttachment
    final attachmentInfos = <AttachmentInfo>[];
    for (final item in uploadResults) {
      if (item.source == AttachmentSourceType.local) {
        if (item.fileUuidName == null) {
          debugPrint(
            '[PostEditorNotifier] 本地文件缺少 fileUuidName: ${item.fileName}',
          );
          continue;
        }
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

    if (attachmentInfos.isEmpty) {
      _revertRetryState(start, '没有有效的附件信息');
      return;
    }

    debugPrint('[PostEditorNotifier] 调用 createAttachment (重试)...');
    debugPrint('  tempPostId: ${state.tempPostId}');
    debugPrint('  attachments: ${attachmentInfos.length} 个');

    try {
      final response = await _repository.createAttachment(
        username: currentUsername,
        attachments: attachmentInfos,
        tempPostId: state.tempPostId,
      );

      if (!response.success) {
        debugPrint(
          '[PostEditorNotifier] createAttachment 重试失败: ${response.message}',
        );
        _revertRetryState(start, response.message);
        return;
      }

      debugPrint('[PostEditorNotifier] createAttachment 重试成功!');
      debugPrint('  tempPostId: ${response.tempPostId}');
      debugPrint('  新增 carouselIds: ${response.carouselIds}');

      final newCarouselIds = [...state.carouselIds, ...response.carouselIds];

      // 更新状态为成功
      final successUpdated = List<PostAttachment>.from(state.carouselItems);
      for (int i = start; i < successUpdated.length; i++) {
        successUpdated[i] = successUpdated[i].copyWith(
          isUploading: false,
          hasUploadError: false,
        );
      }

      state = state.copyWith(
        carouselItems: successUpdated,
        carouselIds: newCarouselIds,
        tempPostId: response.tempPostId,
        hasUnsavedChanges: true,
        isUploadingCarousel: false,
      );

      debugPrint('  总 carouselIds: $newCarouselIds');
    } catch (e) {
      debugPrint('[PostEditorNotifier] createAttachment 重试异常: $e');
      _revertRetryState(start, '$e');
    }
  }

  /// 重试失败时恢复状态
  void _revertRetryState(int start, String? errorMessage) {
    final reverted = List<PostAttachment>.from(state.carouselItems);
    for (int i = start; i < reverted.length; i++) {
      reverted[i] = reverted[i].copyWith(
        isUploading: false,
        hasUploadError: true,
      );
    }
    state = state.copyWith(
      carouselItems: reverted,
      isUploadingCarousel: false,
      error: '创建附件失败: ${errorMessage ?? "未知错误"}',
    );
  }

  /// 重试下载轮播图预览
  ///
  /// 用于预览下载失败后，用户点击重试按钮时调用
  Future<void> retryCarouselPreview(int index) async {
    if (index < 0 || index >= state.carouselItems.length) return;

    final item = state.carouselItems[index];

    // 只处理 NAS 图片类型
    if (item.source != AttachmentSourceType.nas ||
        item.mediaType != MediaType.image) {
      return;
    }

    // 标记为加载中
    final newCarouselItems = List<PostAttachment>.from(state.carouselItems);
    newCarouselItems[index] = item.copyWith(
      isUploading: true,
      hasUploadError: false,
    );
    state = state.copyWith(carouselItems: newCarouselItems);

    final currentUsername = ref.read(authProvider).username ?? '';
    if (currentUsername.isEmpty || item.storageUuid == null) {
      // 恢复为失败状态
      newCarouselItems[index] = item.copyWith(isUploading: false);
      state = state.copyWith(carouselItems: newCarouselItems);
      return;
    }

    try {
      // 优化：如果已有缩略图数据，跳过下载
      if (item.thumbnailData != null && item.thumbnailData!.isNotEmpty) {
        debugPrint('[PostEditorNotifier] 已有缩略图，跳过下载: ${item.fileName}');
        _updateCarouselItemCompleted(index, item);
        await _tryCreateAttachmentForPendingItems();
        return;
      }

      debugPrint('[PostEditorNotifier] 重试下载 NAS 图片: ${item.fullPath}');

      final api = ref.read(connectionProvider.notifier).api;
      final imageData = await api.downloadNormalFile(
        storageUuid: item.storageUuid!,
        postUsername: currentUsername,
        path: item.fullPath,
        thumbnail: false,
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
          debugPrint('[PostEditorNotifier] 重试成功，图片尺寸: $width x $height');
        } catch (e) {
          debugPrint('[PostEditorNotifier] 解析图片尺寸失败: $e');
        }

        // 更新为成功状态
        final updatedItems = List<PostAttachment>.from(state.carouselItems);
        updatedItems[index] = item.copyWith(
          width: width,
          height: height,
          thumbnailData: bytes,
          isUploading: false,
          hasUploadError: false,
        );
        state = state.copyWith(carouselItems: updatedItems);

        // 关键修复：重试成功后，尝试进行后续的 createAttachment
        await _tryCreateAttachmentForPendingItems();
      } else {
        debugPrint('[PostEditorNotifier] 重试下载失败');
        // 恢复为失败状态
        final updatedItems = List<PostAttachment>.from(state.carouselItems);
        updatedItems[index] = item.copyWith(
          isUploading: false,
          hasUploadError: true,
        );
        state = state.copyWith(carouselItems: updatedItems);
      }
    } catch (e) {
      debugPrint('[PostEditorNotifier] 重试下载异常: $e');
      // 恢复为失败状态
      final updatedItems = List<PostAttachment>.from(state.carouselItems);
      updatedItems[index] = item.copyWith(
        isUploading: false,
        hasUploadError: true,
      );
      state = state.copyWith(carouselItems: updatedItems);
    }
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
  ///
  /// 流程（渐进式更新）：
  /// 1. 先将待上传项添加到 attachmentItems（标记 isUploading）
  /// 2. 并行执行本地文件上传
  /// 3. 每个文件完成后立即更新对应项的状态
  /// 4. 所有上传完成后调用 createAttachment API
  Future<bool> addAttachmentList(List<PostAttachment> items) async {
    if (items.isEmpty) return true;

    final currentUsername = ref.read(authProvider).username ?? '';
    if (currentUsername.isEmpty) {
      state = state.copyWith(error: '无法获取用户信息');
      return false;
    }

    // 1. 先将待上传项添加到列表（标记 isUploading）
    final uploadingItems = items
        .map((item) => item.copyWith(isUploading: true))
        .toList();
    final startIndex = state.attachmentItems.length;

    state = state.copyWith(
      attachmentItems: [...state.attachmentItems, ...uploadingItems],
      isUploadingAttachment: true,
      clearError: true,
    );

    try {
      // 2. 并行处理本地文件上传
      final processedItems = List<PostAttachment?>.filled(items.length, null);
      final itemErrors = List<bool>.filled(items.length, false);

      final futures = <Future<void>>[];

      for (int i = 0; i < items.length; i++) {
        final item = items[i];
        final targetIndex = startIndex + i;

        if (item.source == AttachmentSourceType.local) {
          // 本地文件：上传到临时目录
          futures.add(
            _uploadSingleAttachmentFile(
              item: item,
              index: i,
              targetIndex: targetIndex,
              processedItems: processedItems,
              itemErrors: itemErrors,
            ),
          );
        } else {
          // NAS 文件：直接标记完成
          processedItems[i] = item;
          _updateAttachmentItemCompleted(targetIndex, item);
        }
      }

      // 等待所有任务完成
      await Future.wait(futures);

      // 检查是否有上传失败的项目
      final hasAnyError = itemErrors.any((e) => e);
      if (hasAnyError) {
        final failedCount = itemErrors.where((e) => e).length;
        debugPrint('[PostEditorNotifier] $failedCount 个附件上传失败，保留项目供用户重试');
        state = state.copyWith(
          isUploadingAttachment: false,
          error: '$failedCount 个附件上传失败，请重试或删除',
        );
        return false;
      }

      // 过滤掉 null 项
      final validItems = processedItems.whereType<PostAttachment>().toList();
      if (validItems.length != items.length) {
        debugPrint('[PostEditorNotifier] 部分附件处理失败');
        state = state.copyWith(isUploadingAttachment: false, error: '部分附件处理失败');
        return false;
      }

      // 3. 调用 createAttachment API
      final attachmentInfos = <AttachmentInfo>[];
      for (final item in validItems) {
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
        // 标记所有项目为失败，以便用户重试
        for (final item in validItems) {
          final itemIndex = state.attachmentItems.indexOf(item);
          if (itemIndex != -1) {
            _updateAttachmentItemFailed(itemIndex, item);
          }
        }
        state = state.copyWith(
          isUploadingAttachment: false,
          error: '添加附件失败: ${response.message}',
        );
        return false;
      }

      debugPrint('[PostEditorNotifier] createAttachment (attach) 成功');
      debugPrint('  tempPostId: ${response.tempPostId}');
      debugPrint('  新增 attachIds: ${response.attachIds}');

      final newAttachmentIds = [...state.attachmentIds, ...response.attachIds];

      state = state.copyWith(
        attachmentIds: newAttachmentIds,
        tempPostId: response.tempPostId,
        hasUnsavedChanges: true,
        isUploadingAttachment: false,
      );

      debugPrint('  总 attachmentItems: ${state.attachmentItems.length}');
      debugPrint('  总 attachmentIds: $newAttachmentIds');

      return true;
    } catch (e) {
      debugPrint('[PostEditorNotifier] addAttachmentList error: $e');
      state = state.copyWith(isUploadingAttachment: false, error: '添加附件失败: $e');
      return false;
    }
  }

  /// 上传单个附件文件并更新 UI
  Future<void> _uploadSingleAttachmentFile({
    required PostAttachment item,
    required int index,
    required int targetIndex,
    required List<PostAttachment?> processedItems,
    required List<bool> itemErrors,
  }) async {
    if (item.localFilePath == null || item.localFilePath!.isEmpty) {
      debugPrint('[PostEditorNotifier] 附件缺少 localFilePath: ${item.fileName}');
      itemErrors[index] = true;
      _updateAttachmentItemFailed(targetIndex, item);
      return;
    }

    try {
      debugPrint('[PostEditorNotifier] 上传附件: ${item.fileName}');

      final file = File(item.localFilePath!);
      if (!await file.exists()) {
        debugPrint('[PostEditorNotifier] 附件不存在: ${item.localFilePath}');
        itemErrors[index] = true;
        _updateAttachmentItemFailed(targetIndex, item);
        return;
      }

      final fileBytes = await file.readAsBytes();
      debugPrint('  文件大小: ${fileBytes.length} bytes');

      const maxSize = 10 * 1024 * 1024;
      if (fileBytes.length > maxSize) {
        debugPrint('[PostEditorNotifier] 附件过大: ${fileBytes.length} > $maxSize');
        itemErrors[index] = true;
        _updateAttachmentItemFailed(targetIndex, item);
        return;
      }

      final uploadResult = await _repository.uploadTempAttachment(
        fileBytes: fileBytes,
        fileName: item.fileName,
      );

      if (!uploadResult.success || uploadResult.fileUuidName == null) {
        debugPrint('[PostEditorNotifier] 附件上传失败: ${uploadResult.message}');
        itemErrors[index] = true;
        _updateAttachmentItemFailed(targetIndex, item);
        return;
      }

      debugPrint('  上传成功, fileUuidName: ${uploadResult.fileUuidName}');

      final updatedItem = item.copyWith(
        fileUuidName: uploadResult.fileUuidName,
      );
      processedItems[index] = updatedItem;

      // 立即更新 UI
      _updateAttachmentItemCompleted(targetIndex, updatedItem);
    } catch (e) {
      debugPrint('[PostEditorNotifier] 上传附件异常: $e');
      itemErrors[index] = true;
      _updateAttachmentItemFailed(targetIndex, item);
    }
  }

  /// 更新指定索引的附件项为已完成状态
  void _updateAttachmentItemCompleted(int index, PostAttachment item) {
    if (index < 0 || index >= state.attachmentItems.length) return;

    final newAttachmentItems = List<PostAttachment>.from(state.attachmentItems);
    newAttachmentItems[index] = item.copyWith(
      isUploading: false,
      hasUploadError: false,
    );

    state = state.copyWith(attachmentItems: newAttachmentItems);
    debugPrint('[PostEditorNotifier] 附件 $index 完成: ${item.fileName}');
  }

  /// 更新指定索引的附件项为失败状态
  void _updateAttachmentItemFailed(int index, PostAttachment item) {
    if (index < 0 || index >= state.attachmentItems.length) return;

    final newAttachmentItems = List<PostAttachment>.from(state.attachmentItems);
    newAttachmentItems[index] = item.copyWith(
      isUploading: false,
      hasUploadError: true,
    );

    state = state.copyWith(attachmentItems: newAttachmentItems);
    debugPrint('[PostEditorNotifier] 附件 $index 失败: ${item.fileName}');
  }

  /// 重试上传失败的附件
  Future<void> retryAttachmentUpload(int index) async {
    if (index < 0 || index >= state.attachmentItems.length) return;

    final item = state.attachmentItems[index];

    if (!item.hasUploadError) {
      return;
    }

    // 标记为上传中
    final newAttachmentItems = List<PostAttachment>.from(state.attachmentItems);
    newAttachmentItems[index] = item.copyWith(
      isUploading: true,
      hasUploadError: false,
    );
    state = state.copyWith(attachmentItems: newAttachmentItems);

    try {
      // 优化：NAS 文件或已有 UUID 的本地文件，跳过上传
      if (item.source == AttachmentSourceType.nas ||
          (item.source == AttachmentSourceType.local &&
              item.fileUuidName != null &&
              item.fileUuidName!.isNotEmpty)) {
        debugPrint('[PostEditorNotifier] 附件无需上传，直接跳过: ${item.fileName}');
        _updateAttachmentItemCompleted(index, item);
        await _tryCreateAttachmentForPendingAttachItems();
        return;
      }

      debugPrint('[PostEditorNotifier] 重试上传附件: ${item.fileName}');

      if (item.localFilePath == null || item.localFilePath!.isEmpty) {
        _updateAttachmentItemFailed(index, item);
        return;
      }

      final file = File(item.localFilePath!);
      if (!await file.exists()) {
        _updateAttachmentItemFailed(index, item);
        return;
      }

      final fileBytes = await file.readAsBytes();
      const maxSize = 10 * 1024 * 1024;
      if (fileBytes.length > maxSize) {
        _updateAttachmentItemFailed(index, item);
        return;
      }

      final uploadResult = await _repository.uploadTempAttachment(
        fileBytes: fileBytes,
        fileName: item.fileName,
      );

      if (!uploadResult.success || uploadResult.fileUuidName == null) {
        debugPrint('[PostEditorNotifier] 重试附件上传失败: ${uploadResult.message}');
        _updateAttachmentItemFailed(index, item);
        return;
      }

      debugPrint('[PostEditorNotifier] 重试附件上传成功: ${uploadResult.fileUuidName}');

      final updatedItem = item.copyWith(
        fileUuidName: uploadResult.fileUuidName,
        isUploading: false,
        hasUploadError: false,
      );

      final updatedItems = List<PostAttachment>.from(state.attachmentItems);
      updatedItems[index] = updatedItem;
      state = state.copyWith(attachmentItems: updatedItems);

      // 检查是否所有项目都上传成功
      await _tryCreateAttachmentForPendingAttachItems();
    } catch (e) {
      debugPrint('[PostEditorNotifier] 重试附件上传异常: $e');
      _updateAttachmentItemFailed(index, item);
    }
  }

  /// 尝试为待处理的附件项目创建附件
  Future<void> _tryCreateAttachmentForPendingAttachItems() async {
    final hasUploadingOrFailed = state.attachmentItems.any(
      (item) => item.isUploading || item.hasUploadError,
    );
    if (hasUploadingOrFailed) {
      debugPrint('[PostEditorNotifier] 还有附件在上传中或失败，暂不创建附件');
      return;
    }

    final pendingCount =
        state.attachmentItems.length - state.attachmentIds.length;
    if (pendingCount <= 0) {
      debugPrint('[PostEditorNotifier] 没有待创建附件的项目');
      return;
    }

    final currentUsername = ref.read(authProvider).username ?? '';
    if (currentUsername.isEmpty) {
      state = state.copyWith(error: '无法获取用户信息');
      return;
    }

    final pendingItems = state.attachmentItems.sublist(
      state.attachmentIds.length,
    );

    final attachmentInfos = <AttachmentInfo>[];
    for (final item in pendingItems) {
      if (item.source == AttachmentSourceType.local) {
        if (item.fileUuidName == null) continue;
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

    if (attachmentInfos.isEmpty) return;

    debugPrint(
      '[PostEditorNotifier] 调用 createAttachment (attach) for pending items...',
    );

    try {
      state = state.copyWith(isUploadingAttachment: true, clearError: true);
      final response = await _repository.createAttachment(
        username: currentUsername,
        attachments: attachmentInfos,
        tempPostId: state.tempPostId,
      );

      if (!response.success) {
        debugPrint(
          '[PostEditorNotifier] createAttachment 失败: ${response.message}',
        );
        final start = state.attachmentIds.length;
        for (int i = start; i < state.attachmentItems.length; i++) {
          _updateAttachmentItemFailed(i, state.attachmentItems[i]);
        }
        state = state.copyWith(
          isUploadingAttachment: false,
          error: '创建附件失败: ${response.message}',
        );
        return;
      }

      final newAttachmentIds = [...state.attachmentIds, ...response.attachIds];

      state = state.copyWith(
        attachmentIds: newAttachmentIds,
        tempPostId: response.tempPostId,
        hasUnsavedChanges: true,
        isUploadingAttachment: false,
      );

      debugPrint('  总 attachmentIds: $newAttachmentIds');
    } catch (e) {
      debugPrint('[PostEditorNotifier] createAttachment 异常: $e');
      final start = state.attachmentIds.length;
      for (int i = start; i < state.attachmentItems.length; i++) {
        _updateAttachmentItemFailed(i, state.attachmentItems[i]);
      }
      state = state.copyWith(isUploadingAttachment: false, error: '创建附件失败: $e');
    }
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
    if (state.isUploadingCarousel) return;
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
  /// 设置轮播图列表中指定索引的项为封面 (旧)
  // void setCover(int index) {
  //   if (index < 0 || index >= state.carouselItems.length) return;
  //   state = state.copyWith(coverIndex: index, hasUnsavedChanges: true);
  // }

  /// 设置封面并移动到第一位(新)
  ///
  /// 将指定索引的轮播图设为封面，并将其移动到列表第一位
  /// 用于全屏查看器中的"设为封面"功能
  void setCoverAndMoveToFirst(int index) {
    if (state.isUploadingCarousel) return;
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
    if (state.cursorPosition == position) return;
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
      var carouselItems = state.carouselItems
          .map(
            (e) => e.isUploading
                ? e.copyWith(isUploading: false, hasUploadError: true)
                : e,
          )
          .map((e) {
            if (e.source == AttachmentSourceType.local &&
                (e.fileUuidName == null || e.fileUuidName!.isEmpty)) {
              return e.copyWith(isUploading: false, hasUploadError: true);
            }
            return e;
          })
          .toList();

      var attachmentItems = state.attachmentItems
          .map(
            (e) => e.isUploading
                ? e.copyWith(isUploading: false, hasUploadError: true)
                : e,
          )
          .map((e) {
            if (e.source == AttachmentSourceType.local &&
                (e.fileUuidName == null || e.fileUuidName!.isEmpty)) {
              return e.copyWith(isUploading: false, hasUploadError: true);
            }
            return e;
          })
          .toList();

      var carouselIds = state.carouselIds;
      var coverIndex = state.coverIndex;
      if (coverIndex != null &&
          coverIndex > 0 &&
          coverIndex < carouselItems.length) {
        final newCarouselItems = List<PostAttachment>.from(carouselItems);
        final coverItem = newCarouselItems.removeAt(coverIndex);
        newCarouselItems.insert(0, coverItem);
        carouselItems = newCarouselItems;

        final newCarouselIds = List<int>.from(carouselIds);
        if (coverIndex < newCarouselIds.length) {
          final id = newCarouselIds.removeAt(coverIndex);
          newCarouselIds.insert(0, id);
          carouselIds = newCarouselIds;
        }
        coverIndex = 0;
      }

      if (carouselItems.isEmpty) {
        coverIndex = null;
      }

      final savedId = await _draftRepository.saveDraft(
        draftId: _currentDraftId,
        title: state.title,
        content: state.content,
        visibility: state.visibility,
        visibleFriendIds: state.visibleFriendIds,
        location: state.location,
        points: state.points,
        coverIndex: coverIndex,
        tempPostId: state.tempPostId,
        attachmentIds: state.attachmentIds,
        carouselIds: carouselIds,
        carouselItems: carouselItems,
        attachmentItems: attachmentItems,
      );

      _currentDraftId = savedId;
      state = state.copyWith(
        isSavingDraft: false,
        hasUnsavedChanges: false,
        carouselItems: carouselItems,
        attachmentItems: attachmentItems,
        carouselIds: carouselIds,
        coverIndex: coverIndex,
        clearCoverIndex: coverIndex == null,
      );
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

      // 归一化：如果草稿里记录了 coverIndex，但轮播顺序未置顶，
      // 则在加载时把封面项移动到第 0 位，同时同步 carouselIds（如果存在）。
      var carouselItems = draft.carouselItems;
      var carouselIds = draft.carouselIds;
      var coverIndex = draft.coverIndex;
      var didNormalizeCover = false;
      if (coverIndex != null &&
          coverIndex > 0 &&
          coverIndex < carouselItems.length) {
        final newCarouselItems = List<PostAttachment>.from(carouselItems);
        final coverItem = newCarouselItems.removeAt(coverIndex);
        newCarouselItems.insert(0, coverItem);
        carouselItems = newCarouselItems;

        final newCarouselIds = List<int>.from(carouselIds);
        if (coverIndex < newCarouselIds.length) {
          final id = newCarouselIds.removeAt(coverIndex);
          newCarouselIds.insert(0, id);
          carouselIds = newCarouselIds;
        }
        coverIndex = 0;
        didNormalizeCover = true;
      }

      carouselItems = carouselItems.map((e) {
        if (e.source == AttachmentSourceType.local &&
            (e.fileUuidName == null || e.fileUuidName!.isEmpty)) {
          return e.copyWith(isUploading: false, hasUploadError: true);
        }
        return e.copyWith(isUploading: false);
      }).toList();
      final attachmentItems = draft.attachmentItems.map((e) {
        if (e.source == AttachmentSourceType.local &&
            (e.fileUuidName == null || e.fileUuidName!.isEmpty)) {
          return e.copyWith(isUploading: false, hasUploadError: true);
        }
        return e.copyWith(isUploading: false);
      }).toList();

      _currentDraftId = draft.id;
      state = state.copyWith(
        title: draft.title,
        content: draft.content,
        carouselItems: carouselItems,
        attachmentItems: attachmentItems,
        coverIndex: coverIndex,
        visibility: draft.visibility,
        visibleFriendIds: draft.visibleFriendIds,
        location: draft.location,
        points: draft.points,
        tempPostId: draft.tempPostId,
        attachmentIds: draft.attachmentIds,
        carouselIds: carouselIds,
        hasUnsavedChanges: didNormalizeCover,
      );

      Future.microtask(() async {
        await _resumePendingDraftOperations();
      });

      debugPrint('[PostEditorNotifier] 草稿加载成功: id=${draft.id}');
      return true;
    } catch (e) {
      debugPrint('[PostEditorNotifier] loadDraft error: $e');
      return false;
    }
  }

  Future<void> _resumePendingDraftOperations() async {
    if (state.carouselIds.length < state.carouselItems.length) {
      await _tryCreateAttachmentForPendingItems();
    }
    if (state.attachmentIds.length < state.attachmentItems.length) {
      await _tryCreateAttachmentForPendingAttachItems();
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
  ///
  /// 返回：
  /// - success: 是否完全成功（保存+广播都成功）
  /// - saved: 帖子是否已保存到本地（用于判断是否退出页面）
  /// - message: 提示消息（用于 Toast 显示）
  Future<({bool success, bool saved, String message})> publish() async {
    // 验证：必须有媒体和标题
    if (!state.canPublish) {
      if (state.title.trim().isEmpty) {
        state = state.copyWith(error: '请输入标题');
        return (success: false, saved: false, message: '请输入标题');
      }
      if (state.carouselItems.isEmpty) {
        state = state.copyWith(error: '请添加媒体文件');
        return (success: false, saved: false, message: '请添加媒体文件');
      }
      if (state.carouselItems.any((e) => e.isUploading)) {
        state = state.copyWith(error: '媒体处理中，请稍后');
        return (success: false, saved: false, message: '媒体处理中，请稍后');
      }
      if (state.carouselItems.any((e) => e.hasUploadError)) {
        state = state.copyWith(error: '有媒体添加失败，请重试或删除');
        return (success: false, saved: false, message: '有媒体添加失败，请重试或删除');
      }
      if (state.carouselIds.length != state.carouselItems.length) {
        state = state.copyWith(error: '媒体未准备完成，请稍后或点击失败项重试');
        return (success: false, saved: false, message: '媒体未准备完成，请稍后或点击失败项重试');
      }
      if (state.attachmentItems.any((e) => e.isUploading)) {
        state = state.copyWith(error: '附件处理中，请稍后');
        return (success: false, saved: false, message: '附件处理中，请稍后');
      }
      if (state.attachmentItems.any((e) => e.hasUploadError)) {
        state = state.copyWith(error: '有附件添加失败，请重试或删除');
        return (success: false, saved: false, message: '有附件添加失败，请重试或删除');
      }
      if (state.attachmentItems.isNotEmpty &&
          state.attachmentIds.length != state.attachmentItems.length) {
        state = state.copyWith(error: '附件未准备完成，请稍后或点击失败项重试');
        return (success: false, saved: false, message: '附件未准备完成，请稍后或点击失败项重试');
      }
      state = state.copyWith(error: '暂不可操作');
      return (success: false, saved: false, message: '暂不可操作');
    }

    state = state.copyWith(isPublishing: true, clearError: true);

    try {
      // 0. 获取用户名、昵称和存储空间 UUID
      final authState = ref.read(authProvider);
      final currentUsername = authState.username ?? '';
      final currentNickname = authState.nickname ?? '';
      final storageUuid = _resolveStorageUuid();

      if (storageUuid.isEmpty) {
        state = state.copyWith(isPublishing: false, error: '无法获取存储空间信息');
        return (success: false, saved: false, message: '无法获取存储空间信息');
      }

      if (currentUsername.isEmpty) {
        state = state.copyWith(isPublishing: false, error: '无法获取用户信息');
        return (success: false, saved: false, message: '无法获取用户信息');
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
        nickname: currentNickname,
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
        state = state.copyWith(isPublishing: false, error: '保存帖子失败');
        return (success: false, saved: false, message: '保存帖子失败');
      }
      debugPrint('[PostEditorNotifier] 广播postid 1是: ${postId}');

      // 公开帖子需要广播
      final isPublic = state.visibility == PostVisibility.public;
      if (isPublic) {
        debugPrint('[PostEditorNotifier] 公开帖子，开始广播...');
        final broadcastResult = await _repository.broadcastPost(postId: postId);
        debugPrint('[PostEditorNotifier] 广播postid 2是: ${postId}');

        if (!broadcastResult.success) {
          debugPrint('[PostEditorNotifier] 广播失败: ${broadcastResult.message}');
          // 广播失败，但帖子已保存到本地，清除草稿并重置状态
          await clearDraft();
          state = const PostEditorState();
          return (success: false, saved: true, message: '发布失败，帖子已保存到本地');
        }
        debugPrint('[PostEditorNotifier] 广播成功');
      }

      // 成功，清除草稿并重置编辑器状态
      await clearDraft();
      state = const PostEditorState();

      // 返回不同的成功消息
      return (success: true, saved: true, message: isPublic ? '发布成功' : '保存成功');
    } catch (e) {
      debugPrint('[PostEditorNotifier] publish error: $e');
      state = state.copyWith(isPublishing: false, error: '操作失败: $e');
      return (success: false, saved: false, message: '操作失败: $e');
    }
  }

  /// 处理话题标签
  ///
  /// 解析正文中的 #xxx 格式标签，获取或创建标签ID
  Future<List<int>> _processContentTags() async {
    final tagIds = <int>[];
    final processedNames = <String>{};

    // 从正文中解析标签
    final contentTags = state.contentTags;
    if (contentTags.isEmpty) {
      return tagIds;
    }

    // 获取现有标签列表
    final existingTags = await _repository.listTags();
    final tagMap = {for (var tag in existingTags) tag.tagName: tag.id};

    for (final tagName in contentTags) {
      if (processedNames.contains(tagName)) continue;

      // 检查标签是否已存在
      if (tagMap.containsKey(tagName)) {
        tagIds.add(tagMap[tagName]!);
        processedNames.add(tagName);
      } else {
        // 创建新标签
        final newTagId = await _repository.createTag(tagName: tagName);
        if (newTagId != null) {
          tagIds.add(newTagId);
          processedNames.add(tagName);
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
