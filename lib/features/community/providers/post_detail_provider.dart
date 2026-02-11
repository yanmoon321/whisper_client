import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/auth_provider.dart';
import '../../../core/services/image/attachments_lru_cache.dart';
import '../../../core/services/nas/nas_bridge.dart';
import '../data/repositories/community_repository.dart';
import '../models/comment.dart';
import '../models/sub_comment.dart';
import '../models/post_card_data.dart';
import '../models/public_post.dart';
import '../models/post_attachment.dart';
import 'community_provider.dart';
import 'post_detail_state.dart';

/// 每页评论数量
const int _commentPageSize = 10;

/// 帖子详情 Provider
///
/// 管理帖子详情页的状态和操作
/// 满足需求 12.1, 14.1, 15.1, 16.1
final postDetailProvider =
    NotifierProvider<PostDetailNotifier, PostDetailState>(() {
      return PostDetailNotifier();
    });

/// 帖子详情状态管理器
class PostDetailNotifier extends Notifier<PostDetailState> {
  late CommunityRepository _repository;
  String? _currentPostId;

  /// 附件缓存（LRU 策略）
  /// 满足需求 11.1, 11.2, 11.3, 11.4
  final AttachmentsLruCache _attachmentsCache = AttachmentsLruCache(
    maxEntries: 50,
  );

  @override
  PostDetailState build() {
    _repository = ref.watch(communityRepositoryProvider);
    return const PostDetailState();
  }

  /// 判断封面路径是否与轮播图附件匹配
  ///
  /// 优先使用完整路径匹配，其次尝试 fileUuidName 与 fileName 的兜底匹配
  bool _isCoverMatch(String coverImage, PostAttachment attachment) {
    if (coverImage == attachment.fullPath) {
      return true;
    }
    final uuidName = attachment.fileUuidName;
    if (uuidName != null && uuidName.isNotEmpty) {
      if (coverImage.contains(uuidName)) {
        return true;
      }
    }
    if (attachment.fileName.isNotEmpty) {
      if (coverImage.endsWith('/${attachment.fileName}')) {
        return true;
      }
      if (coverImage == attachment.fileName) {
        return true;
      }
    }
    return false;
  }

  /// 根据封面图路径将对应的轮播项移动到第一张
  ///
  /// 只重排轮播图（carousel）附件，其他附件顺序保持不变
  List<PostAttachment> _reorderAttachmentsByCover(
    List<PostAttachment> attachments,
    PostCardData post,
  ) {
    final coverImage = post.postCoverImagePath;
    if (coverImage == null || coverImage.isEmpty) {
      return attachments;
    }
    final carousels = attachments
        .where((a) => a.usage == AttachmentUsageType.carousel)
        .toList();
    if (carousels.isEmpty) {
      return attachments;
    }
    final index = carousels.indexWhere((a) => _isCoverMatch(coverImage, a));
    if (index <= 0) {
      return attachments;
    }
    final cover = carousels.removeAt(index);
    carousels.insert(0, cover);
    final others = attachments
        .where((a) => a.usage != AttachmentUsageType.carousel)
        .toList();
    return [...carousels, ...others];
  }

  /// 设置帖子并加载附件和评论
  ///
  /// 支持 Post 和 PublicPost 两种类型
  /// 直接使用传入的帖子对象，只额外加载附件和评论
  /// 避免重复请求帖子列表接口
  Future<void> setPost(PostCardData post) async {
    final samePost =
        _currentPostId == post.postId && state.post?.postId == post.postId;
    _currentPostId = post.postId;
    if (samePost) {
      if (state.currentMediaIndex != 0) {
        state = state.copyWith(currentMediaIndex: 0);
      }
      return;
    }

    // 使用 LRU 缓存获取附件（会更新访问顺序）
    final cachedAttachments = _attachmentsCache.get(post.postId);
    final hasCachedAttachments =
        cachedAttachments != null && cachedAttachments.isNotEmpty;

    // 直接使用传入的帖子对象
    state = state.copyWith(
      post: post,
      attachments: cachedAttachments ?? const [],
      comments: const [],
      likedCommentIds: const <String>{},
      currentMediaIndex: 0,
      isLoading: !hasCachedAttachments,
      likeCount: post.postLikes,
      downloadCount: post.postViews,
      clearError: true,
    );

    // 如果缓存命中，只加载评论；否则加载附件和评论
    if (hasCachedAttachments) {
      await _loadComments(post);
    } else {
      await _loadAttachmentsAndComments(post);
    }
  }

  /// 设置当前帖子ID并加载数据（兼容旧逻辑）
  @Deprecated('请使用 setPost(Post post) 方法，避免重复请求帖子列表')
  Future<void> setPostId(String postId) async {
    if (_currentPostId == postId && state.hasPost) {
      return; // 已经加载过该帖子
    }
    _currentPostId = postId;
    // 重置状态
    state = const PostDetailState();
    await loadPost();
  }

  /// 获取当前帖子ID
  String? get currentPostId => _currentPostId;

  /// 加载附件和评论（内部方法）
  /// 根据帖子类型调用不同的 API
  Future<void> _loadAttachmentsAndComments(PostCardData post) async {
    if (_currentPostId == null) return;

    try {
      List<PostAttachment> attachments;

      if (post.isPublicPost) {
        // 公共帖子：使用 imageNames 构建轮播图 + 调用 API 获取附件列表
        final publicPost = post as PublicPost;
        debugPrint(
          '[PostDetailNotifier] 公共帖子图片: imageNames=${publicPost.imageNames}, localPath=${publicPost.localPath}',
        );

        // 移除 localPath 开头的 / （如果有），与 coverImagePath 保持一致
        final cleanPath = publicPost.localPath.startsWith('/')
            ? publicPost.localPath.substring(1)
            : publicPost.localPath;

        // 将 imageNames 转换为轮播图附件列表
        final carouselAttachments = publicPost.imageNames.map((imageName) {
          return PostAttachment(
            fileName: imageName,
            fileType: 'image/jpeg', // 公共帖子轮播图默认都是图片
            path: cleanPath,
            storageUuid: null,
            fileUuidName: imageName,
            usage: AttachmentUsageType.carousel,
            isAbsolutePath: true,
          );
        }).toList();

        // 获取附件列表（attach 类型，用于详情页展示）
        List<PostAttachment> fileAttachments = [];
        try {
          final attResponse = await _repository.getPublicPostAttachments(
            postId: _currentPostId!,
          );
          if (attResponse.success) {
            fileAttachments = attResponse.attachments.map((att) {
              return PostAttachment(
                fileName: att.filename,
                fileType: att.filetype,
                path: '',
                storageUuid: null,
                fileUuidName: att.filename,
                usage: AttachmentUsageType.attach,
                isAbsolutePath: true,
              );
            }).toList();
          }
        } catch (e) {
          debugPrint('[PostDetailNotifier] 获取公共帖子附件失败: $e');
        }

        attachments = [...carouselAttachments, ...fileAttachments];

        debugPrint(
          '[PostDetailNotifier] 构建的附件列表: ${attachments.length} 个 '
          '(轮播图: ${carouselAttachments.length}, 附件: ${fileAttachments.length}), '
          'paths=${attachments.map((a) => a.fullPath).toList()}',
        );
      } else {
        // 本地帖子：使用原有 API
        attachments = await _repository.getPostAttachments(
          postId: _currentPostId!,
        );
        attachments = _reorderAttachmentsByCover(attachments, post);
      }

      // 使用 LRU 缓存存储附件（自动处理淘汰）
      _attachmentsCache.put(_currentPostId!, attachments);
      state = state.copyWith(attachments: attachments, isLoading: false);

      // 加载评论
      await _loadComments(post);
    } catch (e) {
      debugPrint('[PostDetailNotifier] _loadAttachmentsAndComments error: $e');
      state = state.copyWith(isLoading: false, error: '加载附件失败: $e');
    }
  }

  /// 加载评论（内部方法）
  /// 根据帖子类型调用不同的 API
  Future<void> _loadComments(PostCardData post) async {
    if (_currentPostId == null || state.isLoadingComments) return;

    state = state.copyWith(isLoadingComments: true, clearError: true);

    try {
      if (post.isPublicPost) {
        // 公共帖子：使用公共帖子评论 API（一次性返回所有评论）
        final response = await _repository.getPublicPostComments(
          postId: _currentPostId!,
        );

        if (response.success) {
          // 将公共帖子评论转换为 Comment 格式
          // 先获取一级评论
          final topLevelComments = response.topLevelComments;
          final comments = topLevelComments.map((pc) {
            // 获取该评论的二级评论
            final replies = response.getReplies(pc.id);
            return Comment(
              id: pc.id,
              content: pc.content,
              commentUsername: pc.commentUser,
              createdAt: pc.createdAt,
              likes: pc.likes,
              subCommentTotal: replies.length,
              // 预加载二级评论
              subComments: replies
                  .map(
                    (reply) => SubComment(
                      id: reply.id,
                      content: reply.content,
                      commentUsername: reply.commentUser,
                      createdAt: reply.createdAt,
                      likes: reply.likes,
                    ),
                  )
                  .toList(),
              isExpanded: false,
            );
          }).toList();

          state = state.copyWith(
            comments: comments,
            isLoadingComments: false,
            hasMoreComments: false, // 公共帖子一次性返回所有评论
            commentPage: 1,
            commentTotal: response.total,
            commentCount: response.total,
          );
        } else {
          state = state.copyWith(
            isLoadingComments: false,
            error: response.message,
          );
        }
      } else {
        // 本地帖子：直接调用分页 API（不委托给 loadComments，避免 isLoadingComments 守卫冲突）
        final response = await _repository.getPostComments(
          postId: _currentPostId!,
          count: _commentPageSize,
          from: 1,
        );

        if (response.success) {
          state = state.copyWith(
            comments: response.comments,
            isLoadingComments: false,
            hasMoreComments: response.comments.length >= _commentPageSize,
            commentPage: 1,
            commentTotal: response.total,
            commentCount: response.total,
          );
        } else {
          state = state.copyWith(
            isLoadingComments: false,
            error: response.message,
          );
        }
      }
    } catch (e) {
      debugPrint('[PostDetailNotifier] _loadComments error: $e');
      state = state.copyWith(isLoadingComments: false, error: '加载评论失败: $e');
    }
  }

  /// 加载帖子详情（仅在没有 Post 对象时使用）
  /// 满足需求 12.1, 14.1
  Future<void> loadPost() async {
    if (_currentPostId == null || state.isLoading) return;

    state = state.copyWith(isLoading: true, clearError: true);

    try {
      // 获取帖子列表（通过ID筛选）
      // 注意：实际API可能需要单独的获取帖子详情接口
      final response = await _repository.getPosts(count: 1, from: 1);

      if (response.success && response.posts.isNotEmpty) {
        // 查找匹配的帖子
        final post = response.posts.firstWhere(
          (p) => p.id == _currentPostId,
          orElse: () => response.posts.first,
        );

        // 获取帖子附件
        final attachments = await _repository.getPostAttachments(
          postId: _currentPostId!,
        );
        final reordered = _reorderAttachmentsByCover(attachments, post);

        state = state.copyWith(
          post: post,
          attachments: reordered,
          isLoading: false,
          likeCount: post.likes,
          downloadCount: post.views, // 使用 views 作为下载数的近似值
        );

        // 加载评论
        await loadComments();
      } else {
        state = state.copyWith(
          isLoading: false,
          error: response.message.isNotEmpty ? response.message : '帖子不存在',
        );
      }
    } catch (e) {
      debugPrint('[PostDetailNotifier] loadPost error: $e');
      state = state.copyWith(isLoading: false, error: '加载帖子失败: $e');
    }
  }

  /// 加载评论列表
  /// 满足需求 15.1
  Future<void> loadComments() async {
    if (_currentPostId == null || state.isLoadingComments) return;

    state = state.copyWith(isLoadingComments: true, clearError: true);

    try {
      final response = await _repository.getPostComments(
        postId: _currentPostId!,
        count: _commentPageSize,
        from: 1,
      );

      if (response.success) {
        state = state.copyWith(
          comments: response.comments,
          isLoadingComments: false,
          hasMoreComments: response.comments.length >= _commentPageSize,
          commentPage: 1,
          commentTotal: response.total,
          commentCount: response.total,
        );
      } else {
        state = state.copyWith(
          isLoadingComments: false,
          error: response.message,
        );
      }
    } catch (e) {
      debugPrint('[PostDetailNotifier] loadComments error: $e');
      state = state.copyWith(isLoadingComments: false, error: '加载评论失败: $e');
    }
  }

  /// 加载更多评论
  /// 满足需求 15.1
  Future<void> loadMoreComments() async {
    if (_currentPostId == null ||
        state.isLoadingComments ||
        state.isLoadingMoreComments ||
        !state.hasMoreComments) {
      return;
    }

    state = state.copyWith(isLoadingMoreComments: true, clearError: true);

    try {
      final nextPage = state.commentPage + 1;
      final response = await _repository.getPostComments(
        postId: _currentPostId!,
        count: _commentPageSize,
        from: nextPage,
      );

      if (response.success) {
        final newComments = [...state.comments, ...response.comments];
        state = state.copyWith(
          comments: newComments,
          isLoadingMoreComments: false,
          hasMoreComments: response.comments.length >= _commentPageSize,
          commentPage: nextPage,
        );
      } else {
        state = state.copyWith(
          isLoadingMoreComments: false,
          error: response.message,
        );
      }
    } catch (e) {
      debugPrint('[PostDetailNotifier] loadMoreComments error: $e');
      state = state.copyWith(
        isLoadingMoreComments: false,
        error: '加载更多评论失败: $e',
      );
    }
  }

  /// 切换帖子点赞状态
  /// 满足需求 16.1
  void toggleLike() {
    final newIsLiked = !state.isLiked;
    final newLikeCount = newIsLiked
        ? state.likeCount + 1
        : (state.likeCount > 0 ? state.likeCount - 1 : 0);

    state = state.copyWith(isLiked: newIsLiked, likeCount: newLikeCount);

    // TODO: 调用API同步点赞状态
  }

  /// 添加评论
  /// 满足需求 15.1
  Future<bool> addComment(String content) async {
    if (_currentPostId == null) return false;

    if (content.trim().isEmpty) {
      state = state.copyWith(error: '评论内容不能为空');
      return false;
    }

    state = state.copyWith(isSendingComment: true, clearError: true);

    try {
      // 从 AuthProvider 获取当前用户名
      final authState = ref.read(authProvider);
      final username = authState.username;
      if (username == null || username.isEmpty) {
        state = state.copyWith(isSendingComment: false, error: '用户未登录');
        return false;
      }

      // 从 NasBridge 获取 App PeerID
      final peerId = NasBridge.appPeerId;
      if (peerId == null || peerId.isEmpty) {
        state = state.copyWith(isSendingComment: false, error: '无法获取 PeerID');
        return false;
      }

      final commentId = await _repository.createComment(
        postId: _currentPostId!,
        peerId: peerId,
        username: username,
        content: content.trim(),
      );

      if (commentId != null) {
        // 创建新评论对象并添加到列表开头
        final newComment = Comment(
          id: commentId,
          content: content.trim(),
          commentUsername: username,
          createdAt: DateTime.now(),
          likes: 0,
        );

        state = state.copyWith(
          comments: [newComment, ...state.comments],
          isSendingComment: false,
          commentCount: state.commentCount + 1,
          commentTotal: state.commentTotal + 1,
        );
        return true;
      } else {
        state = state.copyWith(isSendingComment: false, error: '发送评论失败');
        return false;
      }
    } catch (e) {
      debugPrint('[PostDetailNotifier] addComment error: $e');
      state = state.copyWith(isSendingComment: false, error: '发送评论失败: $e');
      return false;
    }
  }

  /// 回复一级评论（发表二级评论）
  ///
  /// [commentId] 要回复的一级评论ID
  /// [replyToUsername] 被回复的用户名（用于生成 @用户名 前缀）
  /// [content] 回复内容（不含 @用户名 前缀，会自动添加）
  Future<bool> replyToComment({
    required String commentId,
    required String replyToUsername,
    required String content,
  }) async {
    if (_currentPostId == null) return false;

    if (content.trim().isEmpty) {
      state = state.copyWith(error: '回复内容不能为空');
      return false;
    }

    state = state.copyWith(isSendingComment: true, clearError: true);

    try {
      final authState = ref.read(authProvider);
      final username = authState.username;
      if (username == null || username.isEmpty) {
        state = state.copyWith(isSendingComment: false, error: '用户未登录');
        return false;
      }

      final peerId = NasBridge.appPeerId;
      if (peerId == null || peerId.isEmpty) {
        state = state.copyWith(isSendingComment: false, error: '无法获取 PeerID');
        return false;
      }

      // 内容格式：@用户名 实际内容
      final fullContent = '@$replyToUsername ${content.trim()}';

      final newCommentId = await _repository.createComment(
        postId: _currentPostId!,
        peerId: peerId,
        username: username,
        content: fullContent,
        commentId: commentId, // 传入要回复的评论ID
      );

      if (newCommentId != null) {
        // 更新对应一级评论的二级评论数量
        final comments = List<Comment>.from(state.comments);
        for (int i = 0; i < comments.length; i++) {
          if (comments[i].id == commentId) {
            comments[i] = comments[i].copyWith(
              subCommentTotal: comments[i].subCommentTotal + 1,
            );
            break;
          }
        }

        state = state.copyWith(comments: comments, isSendingComment: false);
        return true;
      } else {
        state = state.copyWith(isSendingComment: false, error: '发送回复失败');
        return false;
      }
    } catch (e) {
      debugPrint('[PostDetailNotifier] replyToComment error: $e');
      state = state.copyWith(isSendingComment: false, error: '发送回复失败: $e');
      return false;
    }
  }

  /// 加载某条评论的二级评论
  ///
  /// [commentId] 一级评论ID
  Future<void> loadSubComments(String commentId) async {
    if (_currentPostId == null) return;

    debugPrint(
      '[PostDetailNotifier] loadSubComments: postId=$_currentPostId, commentId=$commentId',
    );

    // 找到对应的评论并设置加载状态
    final comments = List<Comment>.from(state.comments);
    final index = comments.indexWhere((c) => c.id == commentId);
    if (index == -1) {
      debugPrint('[PostDetailNotifier] loadSubComments: 未找到评论');
      return;
    }

    comments[index] = comments[index].copyWith(isLoadingSubComments: true);
    state = state.copyWith(comments: comments);

    try {
      final response = await _repository.getSubComments(
        postId: _currentPostId!,
        commentId: commentId,
        count: 20, // 一次加载更多二级评论
        from: 1,
      );

      debugPrint(
        '[PostDetailNotifier] loadSubComments 响应: success=${response.comments.length}, total=${response.total}',
      );

      final updatedComments = List<Comment>.from(state.comments);
      final idx = updatedComments.indexWhere((c) => c.id == commentId);
      if (idx != -1) {
        updatedComments[idx] = updatedComments[idx].copyWith(
          subComments: response.comments,
          subCommentTotal: response.total,
          isExpanded: true,
          isLoadingSubComments: false,
        );
        state = state.copyWith(comments: updatedComments);
        debugPrint(
          '[PostDetailNotifier] loadSubComments: 更新成功，subComments.length=${response.comments.length}',
        );
      }
    } catch (e) {
      debugPrint('[PostDetailNotifier] loadSubComments error: $e');
      final updatedComments = List<Comment>.from(state.comments);
      final idx = updatedComments.indexWhere((c) => c.id == commentId);
      if (idx != -1) {
        updatedComments[idx] = updatedComments[idx].copyWith(
          isLoadingSubComments: false,
        );
        state = state.copyWith(comments: updatedComments);
      }
    }
  }

  /// 切换二级评论的展开/折叠状态
  void toggleSubComments(String commentId) {
    debugPrint('[PostDetailNotifier] toggleSubComments: commentId=$commentId');

    final comments = List<Comment>.from(state.comments);
    final index = comments.indexWhere((c) => c.id == commentId);
    debugPrint('[PostDetailNotifier] 找到评论索引: $index');

    if (index == -1) {
      debugPrint('[PostDetailNotifier] 未找到评论，当前评论列表:');
      for (final c in state.comments) {
        debugPrint('  - id=${c.id}, username=${c.commentUsername}');
      }
      return;
    }

    final comment = comments[index];
    debugPrint(
      '[PostDetailNotifier] 当前评论状态: isExpanded=${comment.isExpanded}, subCommentTotal=${comment.subCommentTotal}, subComments.length=${comment.subComments.length}',
    );

    if (comment.isExpanded) {
      // 折叠
      debugPrint('[PostDetailNotifier] 执行折叠');
      comments[index] = comment.copyWith(isExpanded: false);
      state = state.copyWith(comments: comments);
    } else {
      // 展开，如果还没加载过则先加载
      if (comment.subComments.isEmpty && comment.subCommentTotal > 0) {
        debugPrint('[PostDetailNotifier] 需要加载二级评论');
        loadSubComments(commentId);
      } else {
        debugPrint('[PostDetailNotifier] 直接展开（已有缓存）');
        comments[index] = comment.copyWith(isExpanded: true);
        state = state.copyWith(comments: comments);
      }
    }
  }

  /// 点赞评论
  /// 满足需求 15.1
  void likeComment(String commentId) {
    final likedIds = Set<String>.from(state.likedCommentIds);
    final comments = List<Comment>.from(state.comments);

    // 查找评论并更新点赞数
    for (int i = 0; i < comments.length; i++) {
      final comment = comments[i];
      if (comment.id == commentId) {
        final isLiked = likedIds.contains(commentId);
        if (isLiked) {
          likedIds.remove(commentId);
          comments[i] = comment.copyWith(
            likes: comment.likes > 0 ? comment.likes - 1 : 0,
          );
        } else {
          likedIds.add(commentId);
          comments[i] = comment.copyWith(likes: comment.likes + 1);
        }
        break;
      }
    }

    state = state.copyWith(comments: comments, likedCommentIds: likedIds);

    // TODO: 调用API同步点赞状态
  }

  /// 检查评论是否已点赞
  bool isCommentLiked(String commentId) {
    return state.likedCommentIds.contains(commentId);
  }

  /// 下载媒体
  /// 满足需求 16.1
  Future<void> downloadMedia() async {
    if (state.isDownloading || state.attachments.isEmpty) return;

    state = state.copyWith(
      isDownloading: true,
      downloadProgress: 0.0,
      clearError: true,
    );

    try {
      // TODO: 实现实际的下载逻辑
      // 这里模拟下载进度
      for (int i = 0; i <= 100; i += 10) {
        await Future.delayed(const Duration(milliseconds: 100));
        state = state.copyWith(downloadProgress: i / 100);
      }

      state = state.copyWith(
        isDownloading: false,
        clearDownloadProgress: true,
        downloadCount: state.downloadCount + 1,
      );
    } catch (e) {
      debugPrint('[PostDetailNotifier] downloadMedia error: $e');
      state = state.copyWith(
        isDownloading: false,
        clearDownloadProgress: true,
        error: '下载失败: $e',
      );
    }
  }

  /// 设置当前媒体索引
  void setCurrentMediaIndex(int index) {
    if (index >= 0 && index < state.attachments.length) {
      debugPrint(
        '[PostDetailNotifier] setCurrentMediaIndex: old=${state.currentMediaIndex} new=$index attachments=${state.attachments.length}',
      );
      state = state.copyWith(currentMediaIndex: index);
    }
  }

  void resetCurrentMediaIndex() {
    if (state.currentMediaIndex != 0) {
      state = state.copyWith(currentMediaIndex: 0);
    }
  }

  /// 刷新帖子详情
  Future<void> refresh() async {
    final post = state.post;
    if (post == null) return;

    // 清除缓存，强制重新加载
    if (_currentPostId != null) {
      _attachmentsCache.remove(_currentPostId!);
    }

    state = state.copyWith(
      commentPage: 1,
      hasMoreComments: true,
      isLoading: true,
      attachments: const [],
    );

    // 重新加载附件和评论
    await _loadAttachmentsAndComments(post);
  }

  /// 清除错误
  void clearError() {
    state = state.copyWith(clearError: true);
  }

  /// 获取附件缓存统计数据（用于调试）
  /// 满足需求 11.4
  AttachmentsCacheStatistics get attachmentsCacheStatistics =>
      _attachmentsCache.statistics;

  /// 重置状态
  void reset() {
    _currentPostId = null;
    _attachmentsCache.clear();
    state = const PostDetailState();
  }
}
