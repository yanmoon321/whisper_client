import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../../core/services/nas/nas_api.dart';
import '../../models/post.dart';
import '../../models/public_post.dart';
import '../../models/public_post_attachment.dart';
import '../../models/public_post_comment.dart';
import '../../models/post_attachment.dart';
import '../../models/tag.dart';
import '../../models/comment.dart';
import '../../models/sub_comment.dart';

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

/// 公共帖子列表响应（来自 P2P 网络广播）
class PublicPostListResponse {
  final bool success;
  final String message;
  final List<PublicPost> posts;
  final int total;

  const PublicPostListResponse({
    required this.success,
    required this.message,
    required this.posts,
    required this.total,
  });

  factory PublicPostListResponse.fromJson(Map<String, dynamic> json) {
    return PublicPostListResponse(
      success: json['success'] == true,
      message: json['message']?.toString() ?? '',
      posts:
          (json['posts'] as List<dynamic>?)
              ?.map((e) => PublicPost.fromJson(e as Map<String, dynamic>))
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

/// 二级评论列表响应
class SubCommentListResponse {
  final bool success;
  final String message;
  final List<SubComment> comments;
  final int total;

  const SubCommentListResponse({
    required this.success,
    required this.message,
    required this.comments,
    required this.total,
  });

  factory SubCommentListResponse.fromJson(Map<String, dynamic> json) {
    return SubCommentListResponse(
      success: json['success'] == true,
      message: json['message']?.toString() ?? '',
      comments:
          (json['comments'] as List<dynamic>?)
              ?.map((e) => SubComment.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      total: json['total'] is int
          ? json['total']
          : int.tryParse(json['total']?.toString() ?? '0') ?? 0,
    );
  }
}

class UserInfoResponse {
  final bool success;
  final String message;
  final String? userPeerId;
  final String? nickname;
  final String? avatarPath;
  final String? intro;

  const UserInfoResponse({
    required this.success,
    required this.message,
    required this.userPeerId,
    required this.nickname,
    required this.avatarPath,
    required this.intro,
  });

  factory UserInfoResponse.fromJson(Map<String, dynamic> json) {
    final rawUserInfo = json['user_info'];
    final userInfo = rawUserInfo is Map<String, dynamic> ? rawUserInfo : null;
    return UserInfoResponse(
      success: json['success'] == true,
      message: json['message']?.toString() ?? '',
      userPeerId: userInfo?['user_peer_id']?.toString(),
      nickname: userInfo?['nickname']?.toString(),
      avatarPath: userInfo?['avatar_path']?.toString(),
      intro: userInfo?['intro']?.toString(),
    );
  }
}

/// 创建附件响应
class CreateAttachmentResponse {
  final bool success;
  final String message;

  /// 附件 ID 列表（文件类型）
  final List<int> attachIds;

  /// 轮播图 ID 列表（图片/视频类型）
  final List<int> carouselIds;

  final String tempPostId;

  const CreateAttachmentResponse({
    required this.success,
    required this.message,
    required this.attachIds,
    required this.carouselIds,
    required this.tempPostId,
  });

  factory CreateAttachmentResponse.fromJson(Map<String, dynamic> json) {
    return CreateAttachmentResponse(
      success: json['success'] == true,
      message: json['message']?.toString() ?? '',
      attachIds:
          (json['attach_ids'] as List<dynamic>?)
              ?.map(
                (e) => e is int
                    ? e
                    : int.tryParse(
                            e.toString().replaceAll(RegExp(r'[^0-9]'), ''),
                          ) ??
                          0,
              )
              .toList() ??
          [],
      carouselIds:
          (json['carousel_ids'] as List<dynamic>?)
              ?.map(
                (e) => e is int
                    ? e
                    : int.tryParse(
                            e.toString().replaceAll(RegExp(r'[^0-9]'), ''),
                          ) ??
                          0,
              )
              .toList() ??
          [],
      tempPostId: json['temp_post_id']?.toString() ?? '',
    );
  }
}

/// 附件来源类型
enum AttachmentSource {
  /// 本地文件（手机上传）
  local,

  /// NAS 文件
  nas;

  String toJson() => name;

  static AttachmentSource fromString(String? value) {
    switch (value?.toLowerCase()) {
      case 'local':
        return AttachmentSource.local;
      case 'nas':
        return AttachmentSource.nas;
      default:
        return AttachmentSource.nas;
    }
  }
}

/// 附件用途类型
enum AttachmentUsage {
  /// 轮播图（图片/视频）
  carousel,

  /// 附件（文件）
  attach;

  String toJson() => name;

  static AttachmentUsage fromString(String? value) {
    switch (value?.toLowerCase()) {
      case 'carousel':
        return AttachmentUsage.carousel;
      case 'attach':
        return AttachmentUsage.attach;
      default:
        return AttachmentUsage.attach;
    }
  }
}

/// 附件信息（用于创建附件请求）
class AttachmentInfo {
  /// 附件来源：local（手机上传）或 nas（NAS 文件）
  final AttachmentSource source;

  /// 附件用途：carousel（轮播图）或 attach（附件）
  final AttachmentUsage usage;

  /// 文件 UUID 名称
  /// - local 来源：由 uploadTempAttachment 接口返回
  /// - nas 来源：由后端 getDirs 接口返回
  final String fileUuidName;

  /// 文件名
  final String fileName;

  /// 文件 MIME 类型
  final String fileType;

  /// 文件路径（仅 nas 来源需要）
  final String? path;

  const AttachmentInfo({
    required this.source,
    required this.usage,
    required this.fileUuidName,
    required this.fileName,
    required this.fileType,
    this.path,
  });

  /// 创建本地文件附件信息
  factory AttachmentInfo.local({
    required AttachmentUsage usage,
    required String fileUuidName,
    required String fileName,
    required String fileType,
  }) {
    return AttachmentInfo(
      source: AttachmentSource.local,
      usage: usage,
      fileUuidName: fileUuidName,
      fileName: fileName,
      fileType: fileType,
    );
  }

  /// 创建 NAS 文件附件信息
  factory AttachmentInfo.nas({
    required AttachmentUsage usage,
    required String fileUuidName,
    required String fileName,
    required String fileType,
    required String path,
  }) {
    return AttachmentInfo(
      source: AttachmentSource.nas,
      usage: usage,
      fileUuidName: fileUuidName,
      fileName: fileName,
      fileType: fileType,
      path: path,
    );
  }

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{
      'source': source.toJson(),
      'usage': usage.toJson(),
      'file_uuid_name': fileUuidName,
      'file_name': fileName,
      'file_type': fileType,
    };
    if (source == AttachmentSource.nas && path != null) {
      json['path'] = path;
    }
    return json;
  }

  @override
  String toString() {
    return toJson().toString();
  }
}

/// 社区数据仓库
class CommunityRepository {
  final Api _api;

  CommunityRepository(this._api);

  Future<UserInfoResponse> getUserProfile({
    required String username,
    String? host,
  }) async {
    try {
      debugPrint(
        '[CommunityRepository] getUserProfile 请求: username=$username, host=$host',
      );
      final response = await _api.getUserProfile(
        username: username,
        host: host,
      );
      final data = response.data;
      if (data is Map<String, dynamic>) {
        debugPrint('[CommunityRepository] getUserProfile 原始响应: $data');
        final result = UserInfoResponse.fromJson(data);
        debugPrint(
          '[CommunityRepository] c 解析结果: '
          'success=${result.success}, '
          'message=${result.message}, '
          'userPeerId=${result.userPeerId}, '
          'nickname=${result.nickname}, '
          'avatarPath=${result.avatarPath}, '
          'intro=${result.intro}',
        );
        return result;
      }
      return const UserInfoResponse(
        success: false,
        message: '响应格式错误',
        userPeerId: null,
        nickname: null,
        avatarPath: null,
        intro: null,
      );
    } catch (e) {
      debugPrint('[CommunityRepository] getUserProfile 异常: $e');
      return UserInfoResponse(
        success: false,
        message: '获取用户信息失败: $e',
        userPeerId: null,
        nickname: null,
        avatarPath: null,
        intro: null,
      );
    }
  }

  Future<({bool success, String message})> updateUserProfile({
    required String username,
    required String avatarPath,
    required String nickname,
    required String intro,
    String? host,
  }) async {
    try {
      final response = await _api.updateUserProfile(
        username: username,
        avatarPath: avatarPath,
        nickname: nickname,
        intro: intro,
        host: host,
      );
      final data = response.data;
      if (data is Map<String, dynamic>) {
        final success = data['success'] == true;
        final message = data['message']?.toString() ?? '';
        return (success: success, message: message);
      }
      return (success: false, message: '响应格式错误');
    } catch (e) {
      debugPrint('[CommunityRepository] updateUserProfile 异常: $e');
      return (success: false, message: '更新用户信息失败: $e');
    }
  }

  /// 上传临时附件（从移动端设备上传）
  ///
  /// [fileBytes] 文件字节数据
  /// [fileName] 文件名
  ///
  /// 返回上传结果，包含 file_uuid_name
  Future<({bool success, String message, String? fileUuidName})>
  uploadTempAttachment({
    required List<int> fileBytes,
    required String fileName,
    String? host,
  }) async {
    debugPrint('[CommunityRepository] uploadTempAttachment 请求参数:');
    debugPrint('  fileName: $fileName');
    debugPrint('  fileBytes.length: ${fileBytes.length}');

    try {
      final response = await _api.uploadTempAttachment(
        fileBytes: fileBytes,
        fileName: fileName,
        host: host,
      );

      var data = response.data;
      debugPrint('[CommunityRepository] uploadTempAttachment 响应: $data');
      debugPrint('  响应类型: ${data.runtimeType}');

      // 如果响应是字符串，尝试解析为 JSON
      if (data is String) {
        try {
          data = jsonDecode(data);
          debugPrint('  解析字符串为 JSON: $data');
        } catch (e) {
          debugPrint('  JSON 解析失败: $e');
          return (success: false, message: '响应格式错误: $data', fileUuidName: null);
        }
      }

      if (data is Map<String, dynamic>) {
        final success = data['success'] == true;
        final message = data['message']?.toString() ?? '';
        final fileUuidName = data['file_uuid_name']?.toString();

        debugPrint('  解析结果: success=$success, fileUuidName=$fileUuidName');

        return (success: success, message: message, fileUuidName: fileUuidName);
      }

      return (success: false, message: '响应格式错误', fileUuidName: null);
    } catch (e) {
      debugPrint('[CommunityRepository] uploadTempAttachment 异常: $e');
      return (success: false, message: '上传失败: $e', fileUuidName: null);
    }
  }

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
    debugPrint(
      '[CommunityRepository] getPosts 请求: count=$count, from=$from, postUsername=$postUsername',
    );
    try {
      final response = await _api.getPosts(
        count: count,
        from: from,
        postUsername: postUsername,
        host: host,
      );
      debugPrint('[CommunityRepository] getPosts 响应: $response');

      final data = response.data;
      debugPrint('[CommunityRepository] getPosts 响应类型: ${data.runtimeType}');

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
      debugPrint('[CommunityRepository] getPosts 异常: $e');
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
  /// 返回合并后的附件列表（轮播图 + 附件）
  Future<List<PostAttachment>> getPostAttachments({
    required String postId,
    String? host,
  }) async {
    debugPrint('[CommunityRepository] getPostAttachments 请求: postId=$postId');
    try {
      final response = await _api.getPostAttachments(
        postId: postId,
        host: host,
      );

      final data = response.data;
      debugPrint('[CommunityRepository] getPostAttachments 响应: $data');

      if (data is Map<String, dynamic> && data['success'] == true) {
        final result = <PostAttachment>[];

        // 解析轮播图列表（图片/视频）
        final carousels = data['post_carousels'] as List<dynamic>?;
        debugPrint('[CommunityRepository] post_carousels: $carousels');
        if (carousels != null) {
          for (final e in carousels) {
            if (e is Map<String, dynamic>) {
              debugPrint('[CommunityRepository] 解析 carousel: $e');
              final attachment = PostAttachment.fromJson({
                ...e,
                'usage': 'carousel', // 标记为轮播图
              });
              debugPrint(
                '[CommunityRepository] 解析结果: path=${attachment.path}, '
                'fileUuidName=${attachment.fileUuidName}, '
                'fileName=${attachment.fileName}, '
                'fullPath=${attachment.fullPath}',
              );
              result.add(attachment);
            }
          }
        }

        // 解析附件列表（文件）
        final attachments = data['post_attachments'] as List<dynamic>?;
        debugPrint('[CommunityRepository] post_attachments: $attachments');
        if (attachments != null) {
          for (final e in attachments) {
            if (e is Map<String, dynamic>) {
              debugPrint('[CommunityRepository] 解析 attachment: $e');
              final attachment = PostAttachment.fromJson({
                ...e,
                'usage': 'attach', // 标记为附件
              });
              debugPrint(
                '[CommunityRepository] 解析结果: path=${attachment.path}, '
                'fileUuidName=${attachment.fileUuidName}, '
                'fileName=${attachment.fileName}, '
                'fullPath=${attachment.fullPath}',
              );
              result.add(attachment);
            }
          }
        }

        debugPrint('[CommunityRepository] 总共解析 ${result.length} 个附件');
        return result;
      }
      debugPrint('[CommunityRepository] getPostAttachments 响应失败或格式错误');
      return [];
    } catch (e) {
      debugPrint('[CommunityRepository] getPostAttachments 异常: $e');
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
  /// [username] 用户名称（必须）
  /// [attachments] 附件信息列表
  /// [tempPostId] 可选，第二次及以后调用时传入之前返回的temp_post_id
  Future<CreateAttachmentResponse> createAttachment({
    required String username,
    required List<AttachmentInfo> attachments,
    String? tempPostId,
    String? host,
  }) async {
    // 输出请求参数
    debugPrint('[CommunityRepository] createAttachment 请求参数:');
    debugPrint('  username: $username');
    debugPrint('  attachments: ${attachments.map((e) => e.toJson()).toList()}');
    debugPrint('  temp_post_id: $tempPostId');

    try {
      final response = await _api.createAttachment(
        username: username,
        attachments: attachments.map((e) => e.toJson()).toList(),
        tempPostId: tempPostId,
        host: host,
      );

      final data = response.data;

      // 输出响应结果（详细）
      debugPrint('[CommunityRepository] createAttachment 响应结果:');
      debugPrint('  response.statusCode: ${response.statusCode}');
      debugPrint('  response.statusMessage: ${response.statusMessage}');
      debugPrint('  response.headers: ${response.headers}');
      debugPrint('  response.data 类型: ${data.runtimeType}');
      debugPrint('  response.data: $data');

      if (data is Map<String, dynamic>) {
        final result = CreateAttachmentResponse.fromJson(data);
        debugPrint(
          '  解析结果: success=${result.success}, tempPostId=${result.tempPostId}, attachIds=${result.attachIds}, carouselIds=${result.carouselIds}',
        );
        return result;
      }
      debugPrint('  响应格式错误');
      return const CreateAttachmentResponse(
        success: false,
        message: '响应格式错误',
        attachIds: [],
        carouselIds: [],
        tempPostId: '',
      );
    } catch (e) {
      debugPrint('[CommunityRepository] createAttachment 异常: $e');
      return CreateAttachmentResponse(
        success: false,
        message: '创建附件失败: $e',
        attachIds: const [],
        carouselIds: const [],
        tempPostId: '',
      );
    }
  }

  /// 发表帖子
  ///
  /// [privilege] 可见性: "public" 或 "private"（必须）
  /// [nickname] 用户昵称（必须）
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
  /// [attachmentIds] 附件ID列表（可选，来自 createAttachment 返回的 attach_ids）
  /// [carouselIds] 轮播图ID列表（可选，来自 createAttachment 返回的 carousel_ids）
  /// [tempPostId] 临时帖子ID（可选，来自 createAttachment 返回的 temp_post_id）
  /// 返回新创建的帖子ID，失败返回null
  Future<String?> createPost({
    required String privilege,
    required String nickname,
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
    List<int>? carouselIds,
    String? tempPostId,
    String? host,
  }) async {
    // 输出请求参数
    debugPrint('[CommunityRepository] createPost 请求参数:');
    debugPrint('  privilege: $privilege');
    debugPrint('  nickname: $nickname');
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
    debugPrint('  carousel_ids: $carouselIds');
    debugPrint('  temp_post_id: $tempPostId');

    try {
      final response = await _api.createPost(
        privilege: privilege,
        nickname: nickname,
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
        carouselIds: carouselIds,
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
    debugPrint(
      '[CommunityRepository] getPostComments 请求: postId=$postId, count=$count, from=$from',
    );
    try {
      final response = await _api.getPostComments(
        postId: postId,
        count: count,
        from: from,
        host: host,
      );

      final data = response.data;
      debugPrint('[CommunityRepository] getPostComments 响应: $data');

      if (data is Map<String, dynamic>) {
        final result = CommentListResponse.fromJson(data);
        // 打印每条评论的详细信息
        for (final comment in result.comments) {
          debugPrint(
            '[CommunityRepository] 评论: id=${comment.id}, username=${comment.commentUsername}, subCommentTotal=${comment.subCommentTotal}',
          );
        }
        return result;
      }
      return const CommentListResponse(
        success: false,
        message: '响应格式错误',
        comments: [],
        total: 0,
      );
    } catch (e) {
      debugPrint('[CommunityRepository] getPostComments 异常: $e');
      return CommentListResponse(
        success: false,
        message: '获取评论列表失败: $e',
        comments: const [],
        total: 0,
      );
    }
  }

  /// 获取二级评论列表（某条评论的回复）
  ///
  /// [postId] 帖子ID
  /// [commentId] 一级评论ID
  /// [count] 每页数量，默认10
  /// [from] 页码，从1开始
  Future<SubCommentListResponse> getSubComments({
    required String postId,
    required String commentId,
    int count = 10,
    int from = 1,
    String? host,
  }) async {
    try {
      final response = await _api.getSubComments(
        postId: postId,
        commentId: commentId,
        count: count,
        from: from,
        host: host,
      );

      final data = response.data;
      if (data is Map<String, dynamic>) {
        return SubCommentListResponse.fromJson(data);
      }
      return const SubCommentListResponse(
        success: false,
        message: '响应格式错误',
        comments: [],
        total: 0,
      );
    } catch (e) {
      return SubCommentListResponse(
        success: false,
        message: '获取二级评论失败: $e',
        comments: const [],
        total: 0,
      );
    }
  }

  /// 发表评论
  ///
  /// [postId] 帖子ID
  /// [peerId] 评论者的 PeerID
  /// [username] 评论用户名
  /// [content] 评论内容（回复某人时，内容格式为 "@用户名 内容"）
  /// [commentId] 需要回复的评论ID（可选，为空则是回复帖子）
  /// 返回新创建的评论ID，失败返回null
  Future<String?> createComment({
    required String postId,
    required String peerId,
    required String username,
    required String content,
    String? commentId,
    String? host,
  }) async {
    debugPrint('[CommunityRepository] createComment 请求参数:');
    debugPrint('  postId: $postId');
    debugPrint('  peerId: $peerId');
    debugPrint('  username: $username');
    debugPrint('  content: $content');
    debugPrint('  commentId: $commentId');

    try {
      final response = await _api.createComment(
        postId: postId,
        peerId: peerId,
        username: username,
        content: content,
        commentId: commentId,
        host: host,
      );

      final data = response.data;
      debugPrint('[CommunityRepository] createComment 响应:');
      debugPrint('  statusCode: ${response.statusCode}');
      debugPrint('  data 类型: ${data.runtimeType}');
      debugPrint('  data: $data');

      if (data is Map<String, dynamic>) {
        final success = data['success'];
        final newId = data['new_id'];
        final message = data['message'];
        debugPrint('  success: $success (${success.runtimeType})');
        debugPrint('  new_id: $newId');
        debugPrint('  message: $message');

        if (success == true) {
          return newId?.toString();
        }
      }
      return null;
    } catch (e) {
      debugPrint('[CommunityRepository] createComment 异常: $e');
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

  /// 删除帖子
  ///
  /// [postIds] 要删除的帖子 ID 列表
  /// 返回删除结果
  Future<({bool success, String message, int rowAffected})> removePosts({
    required List<String> postIds,
    String? host,
  }) async {
    debugPrint('[CommunityRepository] removePosts 请求参数: ids=$postIds');
    try {
      final response = await _api.removePosts(ids: postIds, host: host);

      final data = response.data;
      debugPrint('[CommunityRepository] removePosts 响应: $data');
      debugPrint('[CommunityRepository] removePosts 响应类型: ${data.runtimeType}');

      if (data is Map<String, dynamic>) {
        final rowAffected = data['row_affected'];
        return (
          success: data['success'] == true,
          message: data['message']?.toString() ?? '',
          rowAffected: rowAffected is int
              ? rowAffected
              : int.tryParse(rowAffected?.toString() ?? '0') ?? 0,
        );
      }
      return (success: false, message: '响应格式错误', rowAffected: 0);
    } catch (e) {
      debugPrint('[CommunityRepository] removePosts 异常: $e');
      return (success: false, message: '删除帖子失败: $e', rowAffected: 0);
    }
  }

  /// 广播帖子到网络
  ///
  /// [postId] 帖子ID
  /// [scale] 广播范围（可选）
  /// 返回是否成功
  Future<({bool success, String message})> broadcastPost({
    required String postId,
    int? scale,
    String? host,
  }) async {
    try {
      debugPrint('[CommunityRepository] broadcastPost 请求: postId=$postId');

      final response = await _api.postBroadcast(
        postId: postId,
        scale: scale,
        host: host,
      );

      final data = response.data;
      debugPrint('[CommunityRepository] broadcastPost 响应: $data');

      // 解析响应数据，支持 Map 和 String 两种格式
      Map<String, dynamic>? jsonData;
      if (data is Map<String, dynamic>) {
        jsonData = data;
      } else if (data is String) {
        // 响应可能是 JSON 字符串，尝试解析
        try {
          final parsed = jsonDecode(data);
          if (parsed is Map<String, dynamic>) {
            jsonData = parsed;
          }
        } catch (_) {
          // 解析失败，忽略
        }
      }

      if (jsonData != null) {
        return (
          success: jsonData['success'] == true,
          message: jsonData['message']?.toString() ?? '',
        );
      }
      return (success: false, message: '响应格式错误');
    } catch (e) {
      debugPrint('[CommunityRepository] broadcastPost 异常: $e');
      return (success: false, message: '广播失败: $e');
    }
  }

  /// 获取社区首页公共帖子列表
  ///
  /// 获取通过 P2P 网络广播的公共帖子（来自其他 NAS 节点）
  ///
  /// [page] 页码，从 1 开始
  /// 返回公共帖子列表响应
  Future<PublicPostListResponse> getPublicPosts({
    int page = 1,
    String? host,
  }) async {
    try {
      debugPrint('[CommunityRepository] getPublicPosts 请求: page=$page');

      final response = await _api.getPublicPosts(offset: page, host: host);
      final data = response.data;

      debugPrint('[CommunityRepository] getPublicPosts 响应: $data');

      // 解析响应数据，支持 Map 和 String 两种格式
      Map<String, dynamic>? jsonData;
      if (data is Map<String, dynamic>) {
        jsonData = data;
      } else if (data is String) {
        try {
          final parsed = jsonDecode(data);
          if (parsed is Map<String, dynamic>) {
            jsonData = parsed;
          }
        } catch (_) {
          // 解析失败
        }
      }

      if (jsonData != null) {
        return PublicPostListResponse.fromJson(jsonData);
      }

      return const PublicPostListResponse(
        success: false,
        message: '响应格式错误',
        posts: [],
        total: 0,
      );
    } catch (e) {
      debugPrint('[CommunityRepository] getPublicPosts 异常: $e');
      return PublicPostListResponse(
        success: false,
        message: '获取公共帖子失败: $e',
        posts: const [],
        total: 0,
      );
    }
  }

  /// 搜索社区帖子
  ///
  /// [keywords] 搜索关键词（空格分隔多个关键词）
  /// [page] 分页页码
  Future<PublicPostListResponse> searchPosts({
    required String keywords,
    int page = 1,
    String? host,
  }) async {
    try {
      debugPrint(
        '[CommunityRepository] searchPosts 请求: keywords=$keywords, page=$page',
      );

      final response = await _api.searchPosts(
        keywords: keywords,
        pages: page,
        host: host,
      );
      final data = response.data;

      debugPrint('[CommunityRepository] searchPosts 响应: $data');

      // 解析响应数据，支持 Map 和 String 两种格式
      Map<String, dynamic>? jsonData;
      if (data is Map<String, dynamic>) {
        jsonData = data;
      } else if (data is String) {
        try {
          final parsed = jsonDecode(data);
          if (parsed is Map<String, dynamic>) {
            jsonData = parsed;
          }
        } catch (_) {}
      }

      if (jsonData != null) {
        return PublicPostListResponse.fromJson(jsonData);
      }

      return const PublicPostListResponse(
        success: false,
        message: '响应格式错误',
        posts: [],
        total: 0,
      );
    } catch (e) {
      debugPrint('[CommunityRepository] searchPosts 异常: $e');
      return PublicPostListResponse(
        success: false,
        message: '搜索帖子失败: $e',
        posts: const [],
        total: 0,
      );
    }
  }

  /// 获取公共帖子附件列表
  ///
  /// [postId] 帖子ID
  /// 返回附件列表（仅展示，暂不支持下载）
  Future<PublicPostAttachmentListResponse> getPublicPostAttachments({
    required String postId,
    String? host,
  }) async {
    try {
      debugPrint(
        '[CommunityRepository] getPublicPostAttachments 请求: postId=$postId',
      );

      final response = await _api.getPublicPostAttachments(
        postId: postId,
        host: host,
      );
      final data = response.data;

      debugPrint('[CommunityRepository] getPublicPostAttachments 响应: $data');

      // 解析响应数据
      Map<String, dynamic>? jsonData;
      if (data is Map<String, dynamic>) {
        jsonData = data;
      } else if (data is String) {
        try {
          final parsed = jsonDecode(data);
          if (parsed is Map<String, dynamic>) {
            jsonData = parsed;
          }
        } catch (_) {
          // 解析失败
        }
      }

      if (jsonData != null) {
        return PublicPostAttachmentListResponse.fromJson(jsonData);
      }

      return const PublicPostAttachmentListResponse(
        success: false,
        message: '响应格式错误',
        attachments: [],
        total: 0,
      );
    } catch (e) {
      debugPrint('[CommunityRepository] getPublicPostAttachments 异常: $e');
      return PublicPostAttachmentListResponse(
        success: false,
        message: '获取附件列表失败: $e',
        attachments: const [],
        total: 0,
      );
    }
  }

  /// 获取公共帖子评论列表
  ///
  /// [postId] 帖子ID
  /// 返回所有评论（一次性返回，包含一级和二级评论）
  Future<PublicPostCommentListResponse> getPublicPostComments({
    required String postId,
    String? host,
  }) async {
    try {
      debugPrint(
        '[CommunityRepository] getPublicPostComments 请求: postId=$postId',
      );

      final response = await _api.getPublicPostComments(
        postId: postId,
        host: host,
      );
      final data = response.data;

      debugPrint('[CommunityRepository] getPublicPostComments 响应: $data');

      // 解析响应数据
      Map<String, dynamic>? jsonData;
      if (data is Map<String, dynamic>) {
        jsonData = data;
      } else if (data is String) {
        try {
          final parsed = jsonDecode(data);
          if (parsed is Map<String, dynamic>) {
            jsonData = parsed;
          }
        } catch (_) {
          // 解析失败
        }
      }

      if (jsonData != null) {
        return PublicPostCommentListResponse.fromJson(jsonData);
      }

      return const PublicPostCommentListResponse(
        success: false,
        message: '响应格式错误',
        comments: [],
        total: 0,
      );
    } catch (e) {
      debugPrint('[CommunityRepository] getPublicPostComments 异常: $e');
      return PublicPostCommentListResponse(
        success: false,
        message: '获取评论列表失败: $e',
        comments: const [],
        total: 0,
      );
    }
  }
}

/// 公共帖子附件列表响应
class PublicPostAttachmentListResponse {
  final bool success;
  final String message;
  final List<PublicPostAttachment> attachments;
  final int total;

  const PublicPostAttachmentListResponse({
    required this.success,
    required this.message,
    required this.attachments,
    required this.total,
  });

  factory PublicPostAttachmentListResponse.fromJson(Map<String, dynamic> json) {
    return PublicPostAttachmentListResponse(
      success: json['success'] == true,
      message: json['message']?.toString() ?? '',
      attachments:
          (json['atts'] as List<dynamic>?)
              ?.map(
                (e) => PublicPostAttachment.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          [],
      total: json['total'] is int
          ? json['total']
          : int.tryParse(json['total']?.toString() ?? '0') ?? 0,
    );
  }
}

/// 公共帖子评论列表响应
class PublicPostCommentListResponse {
  final bool success;
  final String message;
  final List<PublicPostComment> comments;
  final int total;

  const PublicPostCommentListResponse({
    required this.success,
    required this.message,
    required this.comments,
    required this.total,
  });

  factory PublicPostCommentListResponse.fromJson(Map<String, dynamic> json) {
    return PublicPostCommentListResponse(
      success: json['success'] == true,
      message: json['message']?.toString() ?? '',
      comments:
          (json['comments'] as List<dynamic>?)
              ?.map(
                (e) => PublicPostComment.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          [],
      total: json['total'] is int
          ? json['total']
          : int.tryParse(json['total']?.toString() ?? '0') ?? 0,
    );
  }

  /// 获取一级评论列表
  List<PublicPostComment> get topLevelComments =>
      comments.where((c) => c.isTopLevel).toList();

  /// 获取指定评论的二级评论（回复）
  List<PublicPostComment> getReplies(String commentId) =>
      comments.where((c) => c.replyId == commentId).toList();
}
