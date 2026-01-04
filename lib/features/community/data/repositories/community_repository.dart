import 'package:flutter/material.dart';

import '../../../../core/services/nas/nas_api.dart';
import '../../models/post.dart';
import '../../models/post_attachment.dart';
import '../../models/tag.dart';
import '../../models/comment.dart';

/// 帖子列表响应
class PostListResponse {
  final bool success;
  final String message;
  final List<Post> posts;
  final int total;

  const PostListResponse({
    required this.success,
    required this.message,
    required this.posts,
    required this.total,
  });

  factory PostListResponse.fromJson(Map<String, dynamic> json) {
    return PostListResponse(
      success: json['success'] == true,
      message: json['message']?.toString() ?? '',
      posts:
          (json['posts'] as List<dynamic>?)
              ?.map((e) => Post.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      total: json['total'] is int
          ? json['total']
          : int.tryParse(json['total']?.toString() ?? '0') ?? 0,
    );
  }
}

/// 评论列表响应
class CommentListResponse {
  final bool success;
  final String message;
  final List<Comment> comments;
  final int total;

  const CommentListResponse({
    required this.success,
    required this.message,
    required this.comments,
    required this.total,
  });

  factory CommentListResponse.fromJson(Map<String, dynamic> json) {
    return CommentListResponse(
      success: json['success'] == true,
      message: json['message']?.toString() ?? '',
      comments:
          (json['comments'] as List<dynamic>?)
              ?.map((e) => Comment.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      total: json['total'] is int
          ? json['total']
          : int.tryParse(json['total']?.toString() ?? '0') ?? 0,
    );
  }
}

/// 创建附件响应
class CreateAttachmentResponse {
  final bool success;
  final String message;
  final List<int> ids;
  final String tempPostId;

  const CreateAttachmentResponse({
    required this.success,
    required this.message,
    required this.ids,
    required this.tempPostId,
  });

  factory CreateAttachmentResponse.fromJson(Map<String, dynamic> json) {
    return CreateAttachmentResponse(
      success: json['success'] == true,
      message: json['message']?.toString() ?? '',
      ids:
          (json['ids'] as List<dynamic>?)
              ?.map((e) => e is int ? e : int.tryParse(e.toString()) ?? 0)
              .toList() ??
          [],
      tempPostId: json['temp_post_id']?.toString() ?? '',
    );
  }
}

/// 附件信息（用于创建附件请求）
class AttachmentInfo {
  final String path;
  final String fileName;
  final String fileType;

  const AttachmentInfo({
    required this.path,
    required this.fileName,
    required this.fileType,
  });

  Map<String, dynamic> toJson() {
    return {'path': path, 'file_name': fileName, 'file_type': fileType};
  }
}

/// 社区数据仓库
class CommunityRepository {
  final Api _api;

  CommunityRepository(this._api);

  /// 获取帖子列表
  ///
  /// [count] 每页数量，默认10
  /// [from] 页码，从1开始
  /// [postUsername] 可选，查询特定用户的帖子
  Future<PostListResponse> getPosts({
    int count = 10,
    int from = 1,
    String? postUsername,
    String? host,
  }) async {
    try {
      final response = await _api.getPosts(
        count: count,
        from: from,
        postUsername: postUsername,
        host: host,
      );

      final data = response.data;
      if (data is Map<String, dynamic>) {
        return PostListResponse.fromJson(data);
      }
      return const PostListResponse(
        success: false,
        message: '响应格式错误',
        posts: [],
        total: 0,
      );
    } catch (e) {
      return PostListResponse(
        success: false,
        message: '获取帖子列表失败: $e',
        posts: const [],
        total: 0,
      );
    }
  }

  /// 获取帖子附件
  ///
  /// [postId] 帖子ID
  Future<List<PostAttachment>> getPostAttachments({
    required String postId,
    String? host,
  }) async {
    try {
      final response = await _api.getPostAttachments(
        postId: postId,
        host: host,
      );

      final data = response.data;
      if (data is Map<String, dynamic> && data['success'] == true) {
        final attachments = data['post_attachments'] as List<dynamic>?;
        return attachments
                ?.map((e) => PostAttachment.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [];
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  /// 获取标签列表
  Future<List<Tag>> listTags({String? host}) async {
    try {
      final response = await _api.listTags(host: host);

      final data = response.data;
      if (data is Map<String, dynamic> && data['success'] == true) {
        final tags = data['tags'] as List<dynamic>?;
        return tags
                ?.map((e) => Tag.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [];
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  /// 创建标签
  ///
  /// [tagName] 标签名称
  /// 返回新创建的标签ID，失败返回null
  Future<int?> createTag({required String tagName, String? host}) async {
    try {
      final response = await _api.createTag(tagName: tagName, host: host);

      final data = response.data;
      if (data is Map<String, dynamic> && data['success'] == true) {
        return data['tag_id'] is int
            ? data['tag_id']
            : int.tryParse(data['tag_id']?.toString() ?? '');
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  /// 创建附件信息
  ///
  /// [storageUuid] 存储空间 UUID（必须）
  /// [username] 用户名称（必须）
  /// [attachments] 附件信息列表
  /// [tempPostId] 可选，第二次及以后调用时传入之前返回的temp_post_id
  Future<CreateAttachmentResponse> createAttachment({
    required String storageUuid,
    required String username,
    required List<AttachmentInfo> attachments,
    String? tempPostId,
    String? host,
  }) async {
    // 输出请求参数
    debugPrint('[CommunityRepository] createAttachment 请求参数:');
    debugPrint('  storage_uuid: $storageUuid');
    debugPrint('  username: $username');
    debugPrint('  attachments: ${attachments.map((e) => e.toJson()).toList()}');
    debugPrint('  temp_post_id: $tempPostId');

    try {
      final response = await _api.createAttachment(
        storageUuid: storageUuid,
        username: username,
        attachments: attachments.map((e) => e.toJson()).toList(),
        tempPostId: tempPostId,
        host: host,
      );

      final data = response.data;

      // 输出响应结果
      debugPrint('[CommunityRepository] createAttachment 响应结果:');
      debugPrint('  response.data: $data');

      if (data is Map<String, dynamic>) {
        final result = CreateAttachmentResponse.fromJson(data);
        debugPrint(
          '  解析结果: success=${result.success}, tempPostId=${result.tempPostId}, ids=${result.ids}',
        );
        return result;
      }
      debugPrint('  响应格式错误');
      return const CreateAttachmentResponse(
        success: false,
        message: '响应格式错误',
        ids: [],
        tempPostId: '',
      );
    } catch (e) {
      debugPrint('[CommunityRepository] createAttachment 异常: $e');
      return CreateAttachmentResponse(
        success: false,
        message: '创建附件失败: $e',
        ids: const [],
        tempPostId: '',
      );
    }
  }

  /// 发表帖子
  ///
  /// [privilege] 可见性: "public" 或 "private"（必须）
  /// [username] 用户名称（必须）
  /// [title] 标题（必须）
  /// [storageUuid] 存储空间 UUID（必须）
  /// [content] 内容（可选）
  /// [isPublish] true=发布, false=草稿
  /// [coverImage] 封面图片路径（可选）
  /// [coverWidth] 封面图宽度（可选，用于瀑布流布局）
  /// [coverHeight] 封面图高度（可选，用于瀑布流布局）
  /// [attachmentCost] 下载附件所需点数（可选）
  /// [postPosition] 发布位置（可选）
  /// [tagIds] 标签ID列表（可选）
  /// [attachmentIds] 附件ID列表（可选，来自 createAttachment 返回的 ids）
  /// [tempPostId] 临时帖子ID（可选，来自 createAttachment 返回的 temp_post_id）
  /// 返回新创建的帖子ID，失败返回null
  Future<String?> createPost({
    required String privilege,
    required String username,
    required String title,
    required String storageUuid,
    String? content,
    bool isPublish = true,
    String? coverImage,
    int? coverWidth,
    int? coverHeight,
    int? attachmentCost,
    String? postPosition,
    List<int>? tagIds,
    List<int>? attachmentIds,
    String? tempPostId,
    String? host,
  }) async {
    // 输出请求参数
    debugPrint('[CommunityRepository] createPost 请求参数:');
    debugPrint('  privilege: $privilege');
    debugPrint('  username: $username');
    debugPrint('  title: $title');
    debugPrint('  storage_uuid: $storageUuid');
    debugPrint('  content: $content');
    debugPrint('  is_publish: $isPublish');
    debugPrint('  cover_image: $coverImage');
    debugPrint('  cover_width: $coverWidth');
    debugPrint('  cover_height: $coverHeight');
    debugPrint('  attachment_cost: $attachmentCost');
    debugPrint('  post_position: $postPosition');
    debugPrint('  tag_ids: $tagIds');
    debugPrint('  attachment_ids: $attachmentIds');
    debugPrint('  temp_post_id: $tempPostId');

    try {
      final response = await _api.createPost(
        privilege: privilege,
        username: username,
        title: title,
        storageUuid: storageUuid,
        content: content,
        isPublish: isPublish,
        coverImage: coverImage,
        coverWidth: coverWidth,
        coverHeight: coverHeight,
        attachmentCost: attachmentCost,
        postPosition: postPosition,
        tagIds: tagIds,
        attachmentIds: attachmentIds,
        tempPostId: tempPostId,
        host: host,
      );

      final data = response.data;

      // 输出响应结果
      debugPrint('[CommunityRepository] createPost 响应结果:');
      debugPrint('  response.data: $data');

      if (data is Map<String, dynamic> && data['success'] == true) {
        debugPrint('  insert_id: ${data['insert_id']}');
        return data['insert_id']?.toString();
      }
      debugPrint('  创建失败: ${data['message'] ?? '未知错误'}');
      return null;
    } catch (e) {
      debugPrint('[CommunityRepository] createPost 异常: $e');
      return null;
    }
  }

  /// 获取帖子评论列表
  ///
  /// [postId] 帖子ID
  /// [count] 每页数量，默认10
  /// [from] 页码，从1开始
  Future<CommentListResponse> getPostComments({
    required String postId,
    int count = 10,
    int from = 1,
    String? host,
  }) async {
    try {
      final response = await _api.getPostComments(
        postId: postId,
        count: count,
        from: from,
        host: host,
      );

      final data = response.data;
      if (data is Map<String, dynamic>) {
        return CommentListResponse.fromJson(data);
      }
      return const CommentListResponse(
        success: false,
        message: '响应格式错误',
        comments: [],
        total: 0,
      );
    } catch (e) {
      return CommentListResponse(
        success: false,
        message: '获取评论列表失败: $e',
        comments: const [],
        total: 0,
      );
    }
  }

  /// 发表评论
  ///
  /// [postId] 帖子ID
  /// [username] 评论用户名
  /// [content] 评论内容
  /// 返回新创建的评论ID，失败返回null
  Future<String?> createComment({
    required String postId,
    required String username,
    required String content,
    String? host,
  }) async {
    try {
      final response = await _api.createComment(
        postId: postId,
        username: username,
        content: content,
        host: host,
      );

      final data = response.data;
      if (data is Map<String, dynamic> && data['success'] == true) {
        return data['new_id']?.toString();
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  /// 修改评论
  ///
  /// [commentId] 评论ID
  /// [content] 新内容
  Future<bool> editComment({
    required String commentId,
    required String content,
    String? host,
  }) async {
    try {
      final response = await _api.editComment(
        commentId: commentId,
        content: content,
        host: host,
      );

      final data = response.data;
      return data is Map<String, dynamic> && data['success'] == true;
    } catch (e) {
      return false;
    }
  }
}
