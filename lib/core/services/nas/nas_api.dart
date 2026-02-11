import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'nas_bridge.dart';

/// 文件传输错误阶段
enum TransferErrorPhase {
  request, // 发起请求阶段（fileSendNas 接口调用失败）
  progress, // 进度接收阶段（进度流监听出错）
  transfer, // 传输执行阶段（NAS 返回 failed/cancelled 状态）
}

/// Api（Dio 生态的统一业务入口）
///
/// 作用：
/// - 对外提供统一的 `get/post` 方法，简化业务层调用
/// - 通过 `Options.extra['host']` 将目标 NAS 的 `ip:port` 传入适配器
/// - 继续保留特定接口（如 `getDiskDev`）的便捷方法
///
/// 设计要点：
/// - 不直接处理传输细节（libp2p/JS/WebView），统一交由 HttpClientAdapter 实现
/// - 保持与 axios 的默认行为一致：GET 不强制设置 `Content-Type`，默认带 `Accept`
/// - 可在全局拦截器中集中完成鉴权（Authorization/Cookie）与错误重试策略
class Api {
  final Dio dio;
  final String Function()? hostProvider; // 获取默认 Host 的回调

  Api(this.dio, {this.hostProvider});

  String? _sanitizeHost(String? url) {
    if (url == null) return null;
    var host = url.trim();
    if (host.isEmpty) return null;
    // 移除 scheme
    if (host.startsWith('http://')) {
      host = host.substring(7);
    } else if (host.startsWith('https://')) {
      host = host.substring(8);
    }
    // 移除尾部斜杠
    if (host.endsWith('/')) {
      host = host.substring(0, host.length - 1);
    }
    if (host.trim().isEmpty) return null;
    return host;
  }

  /// 通用 GET 请求
  Future<Response<T>> get<T>(
    String path, {
    String? host,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
    ResponseType? responseType,
  }) {
    final rawHost = host ?? hostProvider?.call();
    final targetHost = _sanitizeHost(rawHost);

    final opts = Options(
      responseType: responseType,
      headers: {
        ...?headers,
        if (targetHost != null) 'Host': targetHost,
        // Default protocol if not specified
        if (headers == null || !headers.containsKey('stream-protocol'))
          'stream-protocol': '/wxb_http',
      },
    );
    return dio.get<T>(path, queryParameters: queryParameters, options: opts);
  }

  Future<Response> post(
    String path, {
    String? host,
    Object? data,
    Map<String, String>? headers,
    bool skipConnectionCheck = false,
  }) {
    final rawHost = host ?? hostProvider?.call();
    final targetHost = _sanitizeHost(rawHost);

    final opts = Options(
      headers: {
        ...?headers,
        if (targetHost != null) 'Host': targetHost,
        // Default protocol if not specified
        if (headers == null || !headers.containsKey('stream-protocol'))
          'stream-protocol': '/wxb_http',
      },
      extra: {if (skipConnectionCheck) 'skipConnectionCheck': true},
    );
    return dio.post(path, data: data, options: opts);
  }

  /// 获取 NAS 磁盘设备列表（便捷方法）
  ///
  /// POST `/getDiskDev` with form |unformat>`
  /// 返回示例：
  /// {
  ///   "success": true,
  ///   "message": "成功获取SD设备信息",
  ///   "data": [ { "size": "1M", "name": "sda1", ... } ],
  /// all	返回全部磁盘设备
  /// unformat	返回未格式化的设备
  Future<Response> getDiskDev({String devtype = 'all', String? host}) {
    return post('/getDiskDev', host: host, data: {'devType': devtype});
  }

  /// 获取存储卷列表（新接口）
  ///
  /// POST `/getStorageInfo`
  Future<Response> getStorageInfo({String? host}) {
    return post('/getStorageInfo', host: host);
  }

  /// 登录接口
  ///
  /// POST /login
  Future<Response> login({
    required String username,
    required String password,
    required String userpeerid,
    String? host,
  }) {
    debugPrint("userpeerid = $userpeerid");
    return post(
      '/login/userlogin',
      host: host,
      data: {
        'username': username,
        'password': password,
        'userpeerid': userpeerid,
      },
    );
  }

  //检查是否有超级管理员用户
  ///
  /// POST `/login/checkSuper`
  /// [skipConnectionCheck] 是否跳过连接状态检查（用于连接验证场景）
  Future<Response> checkSuper({
    String? host,
    bool skipConnectionCheck = false,
  }) {
    return post(
      '/login/checkSuper',
      host: host,
      skipConnectionCheck: skipConnectionCheck,
    );
  }

  /// 管理员注册接口
  ///
  /// POST /login/adminRegister
  Future<Response> adminRegister({
    required String username,
    required String password,
    required String userpeerid,
    String? host,
  }) {
    return post(
      '/login/adminRegister',
      host: host,
      data: {
        'username': username,
        'password': password,
        'userpeerid': userpeerid,
      },
    );
  }

  /// 创建普通用户接口
  ///用户登录时,如果用户表中peerid为空或者和传的不一样, 就更新为新的
  /// POST /login/normalUserCreate
  Future<Response> normalUserCreate({
    required String username,
    required String password,
    required String token,
    String? host,
  }) {
    return post(
      '/login/normalUserCreate',
      host: host,
      data: {'username': username, 'password': password},
      headers: {'Authorization': 'Bearer $token'},
    );
  }

  Future<Response> updateUserProfile({
    required String username,
    required String avatarPath,
    required String nickname,
    required String intro,
    String? host,
  }) {
    return post(
      '/users/updateUserProfile',
      host: host,
      data: {
        'username': username,
        'avatar_path': avatarPath,
        'nickname': nickname,
        'intro': intro,
      },
      headers: {'Content-Type': 'application/json'},
    );
  }

  Future<Response> getUserProfile({required String username, String? host}) {
    return post(
      '/users/getUserProfile',
      host: host,
      data: {'username': username},
      headers: {'Content-Type': 'application/json'},
    );
  }

  /// 创建文件夹（新接口）
  ///
  /// POST `/dirCreate`
  /// 参数：
  /// dirCreate 的强类型参数
  /// - dirname: 文件夹名称
  /// - storagename: 存储空间名称
  /// - uuid: 存储空间唯一标识
  /// - parentid: 当前路径 ID（整数）
  /// - username: 用户名
  Future<Response> dirCreate({
    required ({
      String dirname,
      String storagename,
      String uuid,
      int parentid,
      String username,
    })
    data,
    String? host,
  }) {
    return post(
      '/dirCreate',
      host: host,
      data: {
        'dirname': data.dirname,
        'storagename': data.storagename,
        'uuid': data.uuid,
        'parentid': data.parentid,
        'username': data.username,
      },
    );
  }

  /// 将文件或文件夹删除
  ///
  /// POST `/delNodes`
  /// 参数：
  /// - nodeids: 整数数组，文件或文件夹的节点 ID 列表
  Future<Response> delNodes({required List<int> nodeids, String? host}) {
    debugPrint('Api.delNode called with nodeids: $nodeids, host: $host');
    return post('/delNodes', host: host, data: {'nodeids': nodeids});
  }

  /// 将文件或文件夹移至回收站（支持单选和多选）
  ///
  /// POST `/setNodesToBin`
  /// 参数：
  /// - node_ids: 整数数组，需要移至回收站的节点ID列表
  /// 返回：
  /// - success: bool 是否请求成功
  /// - message: string 提示消息
  /// - deleted: integer 删除的数量
  Future<Response> setNodesToBin({required List<int> nodeIds, String? host}) {
    return post(
      '/setNodesToBin',
      host: host,
      data: {'node_ids': nodeIds},
      headers: {'Content-Type': 'application/json'},
    );
  }

  /// 从回收站恢复文件或文件夹（单个）
  ///
  /// POST `/restoreNodeFromBin`
  /// 参数：
  /// - node_id: integer 要恢复的节点ID
  /// 注意：用于恢复单个节点，node_id 应上原来的节点id。恢复时，系统只恢复该节点本身
  /// 返回：
  /// - success: bool 是否请求成功
  /// - message: string 提示消息
  /// - recovered: integer 恢复的数量
  Future<Response> restoreNodeFromBin({required int nodeId, String? host}) {
    debugPrint('Api.restoreNodeFromBin 传入的node_id: $nodeId, host: $host');
    return post(
      '/restoreNodeFromBin',
      host: host,
      data: {'node_id': nodeId},
      headers: {'Content-Type': 'application/json'},
    );
  }

  /// 从回收站批量恢复多个文件或文件夹
  ///
  /// 由于后端接口只支持单个恢复，此方法通过并发请求实现批量恢复
  /// 参数：
  /// - nodeIds: 整数数组，要恢复的节点ID列表
  /// 返回：
  /// - 包含所有恢复结果的列表
  Future<List<Response>> restoreNodesFromBin({
    required List<int> nodeIds,
    String? host,
  }) async {
    debugPrint(
      'Api.restoreNodesFromBin called with nodeIds: $nodeIds, host: $host',
    );
    final futures = nodeIds.map(
      (nodeId) => restoreNodeFromBin(nodeId: nodeId, host: host),
    );
    return Future.wait(futures);
  }

  Future<Response> getDirs({required String username, String? host}) {
    return post('/getDirs', host: host, data: {'username': username});
  }

  /// 获取回收站文件列表
  ///
  /// POST `/listRecycleBin`
  /// 参数：
  /// - username: 需要查询的用户名
  /// 返回：
  /// - success: bool 是否请求成功
  /// - message: string 提示消息
  /// - nodes: array 已删除文件的列表，按 updated_at 字段降序排列
  Future<Response> listRecycleBin({required String username, String? host}) {
    return post(
      '/listRecycleBin',
      host: host,
      data: {'username': username},
      headers: {'Content-Type': 'application/json'},
    );
  }

  /// 上传预检查
  /// POST /upload/precheck
  Future<Response> uploadPrecheck({
    required String filename,
    required String savepath,
    required String uuid,
    required int filesize,
    required String username,
    String filetype = "application/octet-stream",
    String? host,
  }) {
    return post(
      '/upload/precheck',
      host: host,
      data: {
        "filename": filename,
        "savepath": savepath,
        "filetype": filetype,
        "uuid": uuid,
        "filesize": filesize,
        "username": username,
      },
    );
  }

  /// 初始化上传会话
  /// POST /upload/init
  Future<Response> uploadInit({
    required String filename,
    required String savepath,
    required int filesize,
    required int totalChunks,
    required int chunkSize,
    required String fileHash,
    required String uuid,
    required String username,
    required int parentid,
    required String storageName,
    required String mimetype,
    String? host,
  }) {
    return post(
      '/upload/init',
      host: host,
      data: {
        "filename": filename,
        "savepath": savepath,
        "filetype": "application/octet-stream", // 固定值
        "mimetype": mimetype,
        "filesize": filesize,
        "totalchunks": totalChunks,
        "chunksize": chunkSize,
        "filehash": fileHash,
        "uuid": uuid,
        "username": username,
        "parentid": parentid,
        "storagename": storageName,
      },
    );
  }

  /// 上传分片
  /// POST /upload/chunk
  /// chunkBytes: 原始二进制数据(Uint8List),不是base64字符串
  Future<Response> uploadChunk({
    required String fileId,
    required int chunkIndex,
    required int totalChunks,
    required List<int> chunkBytes, // 改为接收原始字节数组
    String? host,
  }) async {
    // 使用MultipartFile发送二进制数据
    final formData = FormData.fromMap({
      'fileid': fileId, // NAS后端要求全小写
      'chunkindex': chunkIndex,
      'totalchunks': totalChunks,
      'chunk': MultipartFile.fromBytes(
        chunkBytes,
        filename: 'chunk', // 文件名(可选)
      ),
    });

    return post('/upload/chunk', host: host, data: formData);
  }

  /// 完成上传
  /// POST /upload/complete
  Future<Response> uploadComplete({required String fileId, String? host}) {
    return post('/upload/complete', host: host, data: {'fileId': fileId});
  }

  /// 获取好友列表
  ///
  /// POST `/friends/getLists`
  /// 参数：
  /// - userId: 用户的ID
  /// 返回：
  /// - success: bool 是否请求成功
  /// - message: string 提示消息
  /// - friends: array 好友列表
  ///   - peer_id: string 用户的PeerID
  ///   - nickname: string 用户的昵称
  Future<Response> getFriendsList({required int userId, String? host}) {
    return post(
      '/friends/getLists',
      host: host,
      data: {'user_id': userId},
      headers: {'Content-Type': 'application/json'},
    );
  }

  /// 添加好友
  ///
  /// POST `/friends/addFriend`
  /// 参数：
  /// - userId: 用户的ID
  /// - peerId: 添加用户的PeerID
  /// - nickname: 添加用户的昵称
  /// 返回：
  /// - success: bool 是否请求成功
  /// - message: string 提示消息
  Future<Response> addFriend({
    required int userId,
    required String peerId,
    required String nickname,
    String? host,
  }) {
    return post(
      '/friends/addFriend',
      host: host,
      data: {'user_id': userId, 'peer_id': peerId, 'nickname': nickname},
      headers: {'Content-Type': 'application/json'},
    );
  }

  /// 删除好友
  ///
  /// POST `/friends/removeFriends`
  /// 参数：
  /// - userId: 用户的ID
  /// - peerId: 要删除好友的PeerID
  /// 返回：
  /// - success: bool 是否请求成功
  /// - message: string 提示消息
  Future<Response> removeFriend({
    required int userId,
    required String peerId,
    String? host,
  }) {
    return post(
      '/friends/removeFriends',
      host: host,
      data: {'user_id': userId, 'peer_id': peerId},
      headers: {'Content-Type': 'application/json'},
    );
  }

  /// 聊天界面选择自己的nas文件 发送文件到好友的NAS
  ///
  /// POST `/sharefile/fileSendNas`
  /// 参数：
  /// - senduser: 发送方用户名
  /// - sendpeerid: 发送方App的对等节点ID
  /// - receiveuser: 接收方用户名
  /// - receiveuserpeerid: 接收方用户的对等节点ID
  /// - receivenaspeerid: 接收方用户的NAS设备PeerID
  /// - filepath: 要发送的文件路径（NAS上的路径）
  /// 返回：
  /// - success: bool 是否请求成功
  /// - message: string 提示消息
  /// - sessionid: string 任务会话ID（成功时有值）
  Future<Response> fileSendNas({
    required String senduser,
    required String sendpeerid,
    required String receiveuser,
    required String receiveuserpeerid,
    required String receivenaspeerid,
    required String filepath,
    String? host,
  }) {
    return post(
      '/sharefile/fileSendNas',
      host: host,
      data: {
        'senduser': senduser,
        'sendpeerid': sendpeerid,
        'receiveuser': receiveuser,
        'receiveuserpeerid': receiveuserpeerid,
        'receivenaspeerid': receivenaspeerid,
        'filepath': filepath,
      },
      headers: {'Content-Type': 'application/json'},
    );
  }

  /// 发送文件到好友 NAS（带进度回调的封装接口）
  ///
  /// 封装了 fileSendNas 请求 + 进度监听，调用方只需传回调即可
  ///
  /// 使用示例:
  /// ```dart
  /// await api.sendFileToFriendNas(
  ///   senduser: 'myuser',
  ///   sendpeerid: NasBridge.appPeerId!,
  ///   receiveuser: 'friend',
  ///   receiveuserpeerid: 'QmFriendApp...',
  ///   receivenaspeerid: 'QmFriendNas...',
  ///   filepath: '/storage/photo.jpg',
  ///   onProgress: (msg) {
  ///     // msg 包含: sessionId, userPeerId, progress, speed, status
  ///     print('进度: ${msg.progress.toInt()}%, 速度: ${msg.speed}KB/s');
  ///   },
  ///   onSuccess: () => print('发送成功'),
  ///   onError: (phase, error) {
  ///     // phase 告诉你是哪个阶段出错
  ///     switch (phase) {
  ///       case TransferErrorPhase.request:
  ///         print('请求失败: $error');  // sessionId 获取失败
  ///       case TransferErrorPhase.progress:
  ///         print('进度监听错误: $error');
  ///       case TransferErrorPhase.transfer:
  ///         print('传输失败: $error');  // NAS 返回 failed/cancelled
  ///     }
  ///   },
  /// );
  /// ```
  Future<String?> sendFileToFriendNas({
    required String senduser,
    required String sendpeerid,
    required String receiveuser,
    required String receiveuserpeerid,
    required String receivenaspeerid,
    required String filepath,
    void Function(TransferProgressMsg msg)? onProgress,
    void Function()? onSuccess,
    void Function(TransferErrorPhase phase, String error)? onError,
    String? host,
  }) async {
    StreamSubscription<TransferProgressMsg>? subscription;

    try {
      // 1. 调用 fileSendNas 接口获取 sessionId
      debugPrint('[Api] 发起文件传输请求: $filepath');
      final response = await fileSendNas(
        senduser: senduser,
        sendpeerid: sendpeerid,
        receiveuser: receiveuser,
        receiveuserpeerid: receiveuserpeerid,
        receivenaspeerid: receivenaspeerid,
        filepath: filepath,
        host: host,
      );

      // 解析响应
      Map<String, dynamic> data;
      if (response.data is Map) {
        data = response.data as Map<String, dynamic>;
      } else {
        data = {};
      }

      final success = data['success'] == true;
      final sessionId = data['sessionid'] as String?;
      final message = data['message'] as String? ?? '未知错误';

      if (!success || sessionId == null || sessionId.isEmpty) {
        debugPrint('[Api] 文件传输请求失败: $message');
        onError?.call(TransferErrorPhase.request, message);
        return null;
      }

      debugPrint('[Api] 文件传输已启动, sessionId: $sessionId');

      // 2. 订阅进度流，按 sessionId 过滤
      final completer = Completer<void>();

      subscription = NasBridge.transferProgressStream
          .where((msg) => msg.sessionId == sessionId)
          .listen(
            (msg) {
              debugPrint(
                '[Api] 传输进度: ${msg.progress.toInt()}%, 状态: ${msg.statusRaw}',
              );

              // 回调完整的进度消息对象（包含 sessionId, userPeerId, progress, speed, status）
              onProgress?.call(msg);

              // 检查是否完成
              if (msg.isCompleted) {
                debugPrint('[Api] 传输完成!');
                onSuccess?.call();
                completer.complete();
              } else if (msg.isFailed) {
                debugPrint('[Api] 传输失败: ${msg.statusRaw}');
                onError?.call(
                  TransferErrorPhase.transfer,
                  '传输失败: ${msg.statusRaw}',
                );
                completer.complete();
              }
            },
            onError: (error) {
              debugPrint('[Api] 进度流错误: $error');
              onError?.call(TransferErrorPhase.progress, '进度监听错误: $error');
              completer.complete();
            },
          );

      // 3. 等待传输完成（无超时限制）
      await completer.future;

      return sessionId;
    } catch (e) {
      debugPrint('[Api] sendFileToFriendNas 异常: $e');
      onError?.call(TransferErrorPhase.request, '请求异常: $e');
      return null;
    } finally {
      // 清理订阅
      await subscription?.cancel();
    }
  }

  /// 辅助方法：尝试从 Response 中解析 JSON
  T? jsonOrNull<T>(Response response) {
    try {
      if (response.data is T) return response.data as T;
      if (response.data is String) {
        return jsonDecode(response.data as String) as T;
      }
    } catch (e) {
      // ignore
    }
    return null;
  }

  // ==================== 社区模块接口 ====================

  /// 上传临时附件（从移动端设备上传）
  ///
  /// POST `/posts/uploadTempAttachment`
  /// Content-Type: multipart/form-data
  /// 参数：
  /// - temp_file: 上传的文件（限制大小 10 MiB）
  ///
  /// 返回：
  /// - success: bool 请求是否成功
  /// - message: string 提示消息
  /// - file_uuid_name: string 临时附件名称（UUID格式，如 "4a267e1e-ef3f-41aa-a61c-1952418257e9.txt"）
  Future<Response> uploadTempAttachment({
    required List<int> fileBytes,
    required String fileName,
    String? host,
  }) async {
    final formData = FormData.fromMap({
      'temp_file': MultipartFile.fromBytes(fileBytes, filename: fileName),
    });

    return post('/posts/uploadTempAttachment', host: host, data: formData);
  }

  /// 获取帖子列表
  ///
  /// POST `/posts/getPosts?count={count}&from={from}`
  /// 参数：
  /// - count: 每页数量
  /// - from: 页码，从1开始
  /// - post_username: 必选，查询特定用户的帖子
  Future<Response> getPosts({
    int count = 10,
    int from = 1,
    String? postUsername,
    String? host,
  }) {
    return post(
      '/posts/getPosts?count=$count&from=$from',
      host: host,
      data: postUsername != null ? {'post_username': postUsername} : null,
    );
  }

  /// 获取帖子附件
  ///
  /// POST `/posts/getPostAttachment`
  /// 参数：
  /// - post_id: 帖子ID
  Future<Response> getPostAttachments({required String postId, String? host}) {
    return post(
      '/posts/getPostAttachment',
      host: host,
      data: {'post_id': postId},
    );
  }

  /// 获取标签列表
  ///
  /// POST `/posts/listTag`
  Future<Response> listTags({String? host}) {
    return post('/posts/listTag', host: host);
  }

  /// 创建标签
  ///
  /// POST `/posts/createTag`
  /// 参数：
  /// - tag_name: 标签名称
  Future<Response> createTag({required String tagName, String? host}) {
    return post('/posts/createTag', host: host, data: {'tag_name': tagName});
  }

  /// 创建附件信息
  ///
  /// POST `/posts/createAttachment`
  /// 参数：
  /// - username: 用户名称（必须）
  /// - attachments: 附件信息列表
  ///   - source: "local" 或 "nas"
  ///   - file_uuid_name: 文件 UUID 名称
  ///   - file_name: 文件名
  ///   - file_type: MIME 类型
  ///   - path: 仅 nas 来源需要，格式为 /存储空间uuid/用户名/文件路径
  /// - temp_post_id: 第一次上传附件之后会返回一个这个temp_post_id，从第二次开始及以后调用时需要传入这个temp_post_id，且这个值不会变，后端会用这个来标识这些附件是属于同一个帖子的
  ///
  /// 返回：
  /// - success: bool 请求是否成功
  /// - message: string 提示消息
  /// - ids: integer[] 附件的 ID
  /// - temp_post_id: string 生成的临时 post_id
  Future<Response> createAttachment({
    required String username,
    required List<Map<String, dynamic>> attachments,
    String? tempPostId,
    String? host,
  }) {
    final requestData = <String, dynamic>{
      'username': username,
      'attachments': attachments,
    };
    if (tempPostId != null && tempPostId.isNotEmpty) {
      requestData['temp_post_id'] = tempPostId;
    }
    debugPrint('[Api.createAttachment] 实际发送的 JSON: $requestData');
    return post('/posts/createAttachment', host: host, data: requestData);
  }

  /// 发表帖子
  ///
  /// POST `/posts/createPost`
  /// 参数：
  /// - privilege: 可见性 "public" 或 "private"（必须）
  /// - username: 用户名称（必须）
  /// - title: 标题（必须）
  /// - storageUuid: 存储空间 UUID（必须）
  /// - content: 内容（可选）
  /// - is_publish: true=发布, false=草稿（可选，默认 true）
  /// - cover_image: 封面图片路径（可选）
  /// - cover_width: 封面图宽度（可选，用于瀑布流布局）
  /// - cover_height: 封面图高度（可选，用于瀑布流布局）
  /// - attachment_cost: 下载附件所需点数（可选）
  /// - post_position: 发布位置（可选）
  /// - tag_ids: 标签ID列表（可选）
  /// - attachment_ids: 附件ID列表（可选，来自 createAttachment 返回的 attach_ids）
  /// - carousel_ids: 轮播图ID列表（可选，来自 createAttachment 返回的 carousel_ids）
  /// - temp_post_id: 临时帖子ID（可选，来自 createAttachment 返回的 temp_post_id）
  ///
  /// 返回：
  /// - success: bool 请求是否成功
  /// - message: string 提示消息
  /// - insert_id: string 新建帖子的 UUID
  Future<Response> createPost({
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
  }) {
    final requestData = <String, dynamic>{
      'privilege': privilege,
      'nickname': nickname,
      'title': title,
      'storage_uuid': storageUuid,
      'is_publish': isPublish,
    };
    if (content != null) requestData['content'] = content;
    if (coverImage != null) requestData['cover_image'] = coverImage;
    if (coverWidth != null) requestData['cover_width'] = coverWidth;
    if (coverHeight != null) requestData['cover_height'] = coverHeight;
    if (attachmentCost != null) requestData['attachment_cost'] = attachmentCost;
    if (postPosition != null) requestData['post_position'] = postPosition;
    if (tagIds != null && tagIds.isNotEmpty) requestData['tag_ids'] = tagIds;
    if (attachmentIds != null && attachmentIds.isNotEmpty) {
      requestData['attachment_ids'] = attachmentIds;
    }
    if (carouselIds != null && carouselIds.isNotEmpty) {
      requestData['carousel_ids'] = carouselIds;
    }
    if (tempPostId != null) requestData['temp_post_id'] = tempPostId;

    return post('/posts/createPost', host: host, data: requestData);
  }

  //============帖子评论相关接口============

  /// 获取帖子评论列表
  ///
  /// POST `/comments/getPostComments?count={count}&from={from}`
  /// 参数：
  /// - post_id: 帖子ID
  /// - count: 每页数量
  /// - from: 页码，从1开始
  Future<Response> getPostComments({
    required String postId,
    int count = 10,
    int from = 1,
    String? host,
  }) {
    return post(
      '/comments/getPostComments?count=$count&from=$from',
      host: host,
      data: {'post_id': postId},
    );
  }

  /// 发表评论
  ///
  /// POST `/comments/createPostComment`
  /// 参数：
  /// - post_id: 帖子ID
  /// - comment_id: 需要回复的评论ID（可选，为空则是回复帖子，不传此字段）
  /// - peer_id: 评论者的 PeerID
  /// - username: 评论用户名
  /// - content: 评论内容（回复某人时，内容格式为 "@用户名 内容"）
  ///
  /// 返回：
  /// - success: bool 请求是否成功
  /// - message: string 提示消息
  /// - new_id: string 发表评论的ID
  Future<Response> createComment({
    required String postId,
    required String peerId,
    required String username,
    required String content,
    String? commentId,
    String? host,
  }) {
    final data = <String, dynamic>{
      'post_id': postId,
      'peer_id': peerId,
      'username': username,
      'content': content,
    };
    // 只有当 commentId 有值时才添加到请求体，否则不传此字段（回复帖子）
    if (commentId != null && commentId.isNotEmpty) {
      data['comment_id'] = commentId;
    }
    return post('/comments/createPostComment', host: host, data: data);
  }

  /// 修改评论
  ///
  /// POST `/comments/editPostComment`
  /// 参数：
  /// - comment_id: 评论ID
  /// - content: 新内容
  Future<Response> editComment({
    required String commentId,
    required String content,
    String? host,
  }) {
    return post(
      '/comments/editPostComment',
      host: host,
      data: {'comment_id': commentId, 'content': content},
    );
  }

  /// 获取二级评论（某条评论的回复）
  ///
  /// POST `/comments/getSubComments?count={count}&from={from}`
  /// 参数：
  /// - post_id: 帖子ID
  /// - comment_id: 一级评论ID
  /// - count: 每页数量
  /// - from: 页码，从1开始
  ///
  /// 返回：
  /// - success: bool 请求是否成功
  /// - message: string 提示消息
  /// - comments: array 二级评论列表
  ///   - subcomment_id: string 二级评论ID
  ///   - content: string 评论内容
  ///   - comment_username: string 评论用户名
  ///   - created_at: string 创建时间
  ///   - updated_at: string 更新时间
  ///   - likes: integer 点赞数
  /// - total: integer 总条数
  Future<Response> getSubComments({
    required String postId,
    required String commentId,
    int count = 10,
    int from = 1,
    String? host,
  }) {
    return post(
      '/comments/getSubComments?count=$count&from=$from',
      host: host,
      data: {'post_id': postId, 'comment_id': commentId},
    );
  }

  /// 删除帖子
  ///
  /// POST `/posts/removePosts`
  /// 参数：
  /// - ids: 要删除的帖子 ID 列表
  /// 返回：
  /// - success: bool 请求是否成功
  /// - message: string 提示消息
  /// - row_affected: integer 删除的行数
  Future<Response> removePosts({required List<String> ids, String? host}) {
    return post(
      '/posts/removePosts',
      host: host,
      data: {'ids': ids},
      headers: {'Content-Type': 'application/json'},
    );
  }

  // ==================== 文件下载接口 ====================

  /// 下载普通文件/图片（通过 Dio，支持 Relay 模式）
  ///
  /// GET `/download/normalFile`
  /// 通过 Dio 下载文件，会走 libp2p 代理，支持 Relay 模式
  ///
  /// 参数：
  /// - storageUuid: 存储空间 UUID
  /// - postUsername: 用户名
  /// - path: 相对路径（如 `777/file_uuid_name.jpg` ，注意使用file_uuid_name字段获取文件名）
  /// - thumbnail: 是否返回缩略图，默认 true（false 返回原图）
  ///
  /// 最终 filepath 格式: /storageUuid/postUsername/path/file_uuid_name
  ///
  /// 返回：图片的字节数据 (List<int>)，失败返回 null
  Future<List<int>?> downloadNormalFile({
    String? storageUuid,
    String? postUsername,
    required String path,
    bool thumbnail = true,
    String? host,
  }) async {
    try {
      String filepath;
      if (storageUuid != null && postUsername != null) {
        var normalizedPath = path.startsWith('/') ? path.substring(1) : path;

        // 新增：防止重复带上 storageUuid/postUsername
        final prefix = '$storageUuid/$postUsername/';
        if (normalizedPath.startsWith(prefix)) {
          normalizedPath = normalizedPath.substring(prefix.length);
        }

        filepath = '/$storageUuid/$postUsername/$normalizedPath';
      } else {
        filepath = path;
      }

      debugPrint('[Api] downloadNormalFile: $filepath');

      final response = await get<List<int>>(
        '/download/normalFile',
        host: host,
        queryParameters: {
          'filepath': filepath,
          'inline': false,
          'thumbnail': thumbnail,
        },
        responseType: ResponseType.bytes,
      );

      if (response.statusCode == 200 && response.data != null) {
        return response.data;
      }
      return null;
    } catch (e) {
      debugPrint('[Api] downloadNormalFile 失败: $e');
      return null;
    }
  }

  /// 通过缓存 key 下载文件（简化版）
  ///
  /// 缓存 key 格式: `storageUuid/username/path/to/file`
  /// 公共帖子格式: `osdata/received_posts/postId/imagename`（不带前导 /）
  ///
  /// 这是 [downloadNormalFile] 的便捷方法，适用于从缓存 key 直接下载的场景
  ///
  /// 示例：
  /// ```dart
  /// final data = await api.downloadByKey(
  ///   'uuid-123/suzy/777/photo.png',
  ///   thumbnail: false,
  /// );
  /// ```
  Future<List<int>?> downloadByKey(
    String cacheKey, {
    bool thumbnail = true,
    String? host,
  }) {
    // 公共帖子路径以 osdata/ 开头，不需要加前导 /
    // 本地帖子路径需要加前导 /
    final path = cacheKey.startsWith('osdata/') ? cacheKey : '/$cacheKey';
    return downloadNormalFile(path: path, thumbnail: thumbnail, host: host);
  }

  // ==================== 相册模块接口(弃用) ====================

  /// 列出所有图片和视频文件
  ///
  /// POST `/app/photos/listPicFiles`
  ///
  /// 查询 NAS 上所有的图片和视频文件
  /// 支持的格式：
  /// - 图片: image/png, image/jpeg, image/gif, image/webp
  /// - 视频: video/mp4, video/matroska, video/mpeg, video/VP8, video/vp9
  ///
  /// 返回：
  /// - success: bool 请求是否成功
  /// - message: string 提示消息
  /// - files: array 文件列表
  ///   - filename: string 文件名
  ///   - file_path: string 完整路径（格式: /uuid/username/path/filename）
  ///   - file_size: string 文件大小（字节）
  ///   - created_at: string 创建时间（ISO 8601 格式）
  Future<Response> listPicFiles({String? host}) {
    return post('/app/photos/listPicFiles', host: host);
  }

  // ==================== 备份模块接口 ====================

  // B2 默认配置（暂时写死）
  static const String _defaultB2Details =
      '{"B2_ACCOUNT_ID":"ba4c90f90001","B2_ACCOUNT_KEY":"004a36788501a929ae9511fb68345242e020a24384"}';
  static const String _defaultRest =
      '{"RESTIC_REST_USERNAME":"wxbnas","RESTIC_REST_PASSWORD":"XXXXX","REST_PASSWORD":"wxbnas"}';

  // ---------- 仓库管理 ----------

  /// 创建远程备份仓库
  ///
  /// POST `/backup/createRepo`
  ///
  /// 创建新的备份仓库（支持 B2、SFTP、REST 类型）
  ///
  /// 参数：
  /// - repository: 仓库名（如 "b2:wxbnas:folder" 或 "rest:http://localhost:8000/"）
  /// - category: 仓库类型，支持 "b2"、"sftp"、"rest"，默认 "b2"
  /// - details: JSON 格式的详细配置字符串（可选，B2 类型默认使用内置配置）
  ///
  /// 返回：
  /// - success: bool 请求是否成功
  /// - message: string 提示消息
  Future<Response> createBackupRepo({
    required String repository,
    String category = 'b2',
    String? details,
    String? host,
  }) {
    return post(
      '/backup/createRepo',
      host: host,
      data: {
        'repository': repository,
        'category': category,
        'details': details ?? _defaultB2Details,
      },
    );
  }

  /// 查看远程仓库列表
  ///
  /// POST `/backup/listRepos`
  ///
  /// 获取当前用户的所有远程备份仓库
  /// 调用后可获取 repo_id 用于 addBackupFolder
  ///
  /// 返回：
  /// - success: bool 请求是否成功
  /// - message: string 提示消息
  /// - repos: array 仓库列表
  ///   - repo_id: integer 仓库 ID
  ///   - repository: string 仓库名称
  ///   - category: string 仓库类型（b2/sftp/rest）
  Future<Response> listBackupRepos({String? host}) {
    return post('/backup/listRepos', host: host);
  }

  // ---------- 文件夹管理 ----------

  /// 添加要备份的文件夹
  ///
  /// POST `/backup/addBackupFolder`
  ///
  /// 添加一个需要备份的目录到指定仓库
  /// 需要先调用 listBackupRepos 获取 repo_id
  ///
  /// 参数：
  /// - repoId: 远端仓库 ID（来自 listBackupRepos）
  /// - username: 用户名
  /// - storageUuid: 存储空间 UUID
  /// - path: 要备份的路径（如 "/Picture/"）
  ///
  /// 返回：
  /// - success: bool 请求是否成功
  /// - message: string 提示消息
  Future<Response> addBackupFolder({
    required int repoId,
    required String username,
    required String storageUuid,
    required String path,
    String? host,
  }) {
    return post(
      '/backup/addBackupFolder',
      host: host,
      data: {
        'repo_id': repoId,
        'username': username,
        'storage_uuid': storageUuid,
        'path': path,
      },
    );
  }

  /// 查看备份文件夹列表
  ///
  /// POST `/backup/viewFolders`
  ///
  /// 查看当前用户的所有备份文件夹
  /// 调用后可获取 folder_id 用于 startBackup、viewSnapshots 等
  ///
  /// 参数：
  /// - username: 用户名
  ///
  /// 返回：
  /// - success: bool 请求是否成功
  /// - message: string 提示消息
  /// - folders: array 文件夹列表
  ///   - folder_id: integer 文件夹 ID
  ///   - path: string 路径
  ///   - create_time: string 创建时间
  Future<Response> viewBackupFolders({required String username, String? host}) {
    return post(
      '/backup/viewFolders',
      host: host,
      data: {'username': username},
    );
  }

  // ---------- 备份任务 ----------

  /// 开始备份任务
  ///
  /// POST `/backup/startBackup`
  ///
  /// 对指定文件夹执行备份
  /// 需要先调用 viewBackupFolders 获取 folder_id
  ///
  /// 参数：
  /// - folderId: 备份文件夹 ID（来自 viewBackupFolders）
  ///
  /// 返回：
  /// - success: bool 请求是否成功
  /// - message: string 提示消息
  /// - task_id: integer 任务 ID（成功时返回）
  Future<Response> startBackup({required int folderId, String? host}) {
    return post(
      '/backup/startBackup',
      host: host,
      data: {'folder_id': folderId},
    );
  }

  /// 查看备份任务
  ///
  /// POST `/backup/viewBackupTasks`
  ///
  /// 查询指定文件夹的备份任务列表
  ///
  /// 参数：
  /// - folderId: 备份文件夹 ID
  /// - status: 任务状态过滤（可选）
  ///   - waiting: 等待开始
  ///   - working: 上传中
  ///   - failed: 上传失败
  ///   - completed: 上传完成
  ///   - notUpdate: 未更新上传
  /// - createTimeStart: 创建时间范围起始（可选，格式: "2026-01-26 08:00:00"）
  /// - createTimeEnd: 创建时间范围结束（可选）
  ///
  /// 返回：
  /// - success: bool 请求是否成功
  /// - message: string 提示消息
  /// - tasks: array 任务列表
  ///   - status: string 状态
  ///   - create_time: string 创建时间
  ///   - start_time: string 开始时间
  ///   - end_time: string 结束时间
  Future<Response> viewBackupTasks({
    required int folderId,
    String? status,
    String? createTimeStart,
    String? createTimeEnd,
    String? host,
  }) {
    final data = <String, dynamic>{'folder_id': folderId};
    if (status != null) data['status'] = status;
    if (createTimeStart != null) data['create_time_start'] = createTimeStart;
    if (createTimeEnd != null) data['create_time_end'] = createTimeEnd;

    return post('/backup/viewBackupTasks', host: host, data: data);
  }

  // ---------- 快照管理 ----------

  /// 查看备份快照
  ///
  /// POST `/backup/viewSnapshots`
  ///
  /// 查看指定备份文件夹的所有快照
  /// 调用后可获取 short_id 用于 removeSnapshot、restoreSnapshot
  ///
  /// 参数：
  /// - folderId: 备份文件夹 ID（来自 viewBackupFolders）
  ///
  /// 返回：
  /// - success: bool 请求是否成功
  /// - message: string 提示消息
  /// - snapshots: array 快照列表
  ///   - time: string 快照时间
  ///   - path: string 快照路径
  ///   - short_id: string 短 ID
  ///   - bytes_size: integer 快照大小（字节）
  Future<Response> viewSnapshots({required int folderId, String? host}) {
    return post(
      '/backup/viewSnapshots',
      host: host,
      data: {'folder_id': folderId},
    );
  }

  /// 删除快照
  ///
  /// POST `/backup/removeSnapshot`
  ///
  /// 删除指定的备份快照
  ///
  /// 参数：
  /// - folderId: 备份文件夹 ID
  /// - shortId: 快照短 ID（来自 viewSnapshots）
  ///
  /// 返回：
  /// - success: bool 请求是否成功
  /// - message: string 提示消息
  Future<Response> removeSnapshot({
    required int folderId,
    required String shortId,
    String? host,
  }) {
    return post(
      '/backup/removeSnapshot',
      host: host,
      data: {'folder_id': folderId, 'short_id': shortId},
    );
  }

  /// 根据策略保留快照
  ///
  /// POST `/backup/keepSnapshots`
  ///
  /// 根据保留策略删除多余的快照
  ///
  /// 参数：
  /// - folderId: 备份文件夹 ID
  /// - keepType: 保留类型（last/hourly/daily/weekly/monthly/yearly）
  /// - count: 保留数量
  ///
  /// 返回：
  /// - success: bool 请求是否成功
  /// - message: string 提示消息
  /// - keep: array 保留的快照列表
  ///   - short_id: string 短 ID
  ///   - time: string 时间
  /// - remove: array 移除的快照列表
  ///   - short_id: string 短 ID
  ///   - time: string 时间
  Future<Response> keepSnapshots({
    required int folderId,
    required String keepType,
    required int count,
    String? host,
  }) {
    return post(
      '/backup/keepSnapshots',
      host: host,
      data: {'folder_id': folderId, 'keep_type': keepType, 'count': count},
    );
  }

  // ---------- 恢复任务 ----------

  /// 从快照恢复文件
  ///
  /// POST `/backup/restoreSnapshot`
  ///
  /// 从指定快照恢复文件到原目录
  /// 需要先调用 viewSnapshots 获取 snapshot_short_id
  ///
  /// 参数：
  /// - folderId: 备份文件夹 ID
  /// - snapshotShortId: 快照短 ID（来自 viewSnapshots）
  ///
  /// 返回：
  /// - success: bool 请求是否成功
  /// - message: string 提示消息
  /// - task_id: integer 任务 ID（成功时返回）
  Future<Response> restoreSnapshot({
    required int folderId,
    required String snapshotShortId,
    String? host,
  }) {
    return post(
      '/backup/restoreSnapshot',
      host: host,
      data: {'folder_id': folderId, 'snapshot_short_id': snapshotShortId},
    );
  }

  /// 查看恢复任务
  ///
  /// POST `/backup/viewRestoreTasks`
  ///
  /// 查询指定文件夹的恢复任务列表
  ///
  /// 参数：
  /// - folderId: 备份文件夹 ID
  /// - status: 任务状态过滤（可选）
  ///   - waiting: 等待开始
  ///   - working: 恢复中
  ///   - failed: 恢复失败
  ///   - completed: 恢复完成
  /// - createTimeStart: 创建时间范围起始（可选，格式: "2026-01-26 08:00:00"）
  /// - createTimeEnd: 创建时间范围结束（可选）
  ///
  /// 返回：
  /// - success: bool 请求是否成功
  /// - message: string 提示消息
  /// - tasks: array 任务列表
  ///   - status: string 状态
  ///   - create_time: string 创建时间
  ///   - start_time: string 开始时间
  ///   - end_time: string 结束时间
  Future<Response> viewRestoreTasks({
    required int folderId,
    String? status,
    String? createTimeStart,
    String? createTimeEnd,
    String? host,
  }) {
    final data = <String, dynamic>{'folder_id': folderId};
    if (status != null) data['status'] = status;
    if (createTimeStart != null) data['create_time_start'] = createTimeStart;
    if (createTimeEnd != null) data['create_time_end'] = createTimeEnd;

    return post('/backup/viewRestoreTasks', host: host, data: data);
  }

  /// 删除备份目录
  ///
  /// POST `/backup/removeBackupFolder`
  ///
  /// 参数：
  /// - folder_id: int 目录ID
  ///
  /// 返回：
  /// - success: bool 是否成功
  /// - message: string 提示消息
  Future<Response> removeBackupFolder({required int folderId, String? host}) {
    return post(
      '/backup/removeBackupFolder',
      host: host,
      data: {'folder_id': folderId},
    );
  }

  // ==================== P2P 节点发现接口 ====================

  /// 节点发现（测试用）
  ///
  /// POST `/peers/nodeDiscovery`
  ///
  /// 触发 NAS 节点发现流程
  ///
  /// 返回：
  /// - success: bool 请求是否成功
  /// - message: string 提示消息
  Future<Response> nodeDiscovery({String? host}) {
    return post('/peers/nodeDiscovery', host: host);
  }

  /// 广播帖子到网络
  ///
  /// POST `/peers/postBroadcast`
  /// 参数：
  /// - post_id: 帖子ID
  /// - scale: 广播范围（可选）
  ///
  /// 返回：
  /// - success: bool 请求是否成功
  /// - message: string 提示消息
  Future<Response> postBroadcast({
    required String postId,
    int? scale,
    String? host,
  }) {
    final data = <String, dynamic>{'postid': postId};
    if (scale != null) {
      data['scale'] = scale;
    }
    return post('/peers/postBroadcast', host: host, data: data);
  }

  // ==================== 社区公共帖子接口 ====================

  /// 获取社区首页公共帖子列表
  ///
  /// POST `/community/firstPagePostsMete`
  ///
  /// 获取通过 P2P 网络广播的公共帖子（来自其他 NAS 节点）
  ///
  /// 参数：
  /// - offset: 页码，从 1 开始
  ///
  /// 返回：
  /// - success: bool 请求是否成功
  /// - message: string 提示消息
  /// - posts: array 帖子列表
  ///   - postId: string 帖子ID
  ///   - author: string 作者用户名
  ///   - title: string 标题
  ///   - textcontent: string 正文内容
  ///   - likes: int 点赞数
  ///   - views: int 浏览量
  ///   - sender: string 发送者 PeerID（暂不使用）
  ///   - localPath: string 本地存储路径（需拼接前缀 /home/wxbnas/runtime）
  ///   - imagenames: array 图片文件名列表（第一个为封面）
  ///   - coverW: int 封面宽度
  ///   - coverH: int 封面高度
  ///   - received_at: string 接收时间（ISO 8601 格式）
  /// - total: int 总数
  Future<Response> getPublicPosts({int offset = 1, String? host}) {
    return post(
      '/community/firstPagePostsMete',
      host: host,
      data: {'offset': offset},
    );
  }

  /// 搜索社区帖子
  ///
  /// POST `/community/SearchPost`
  ///
  /// 参数：
  /// - keywords: 搜索关键词（空格分隔多个关键词）
  /// - pages: 分页页码
  ///
  /// 返回：
  /// - success: bool
  /// - message: string
  /// - posts: array 帖子列表（同 PublicPost 结构）
  Future<Response> searchPosts({
    required String keywords,
    int pages = 1,
    String? host,
  }) {
    return post(
      '/community/SearchPost',
      host: host,
      data: {'keywords': keywords, 'pages': pages},
    );
  }

  /// 获取公共帖子附件列表
  ///
  /// POST `/community/firstPagePostsAtts`
  ///
  /// 获取公共帖子的附件信息（仅展示，暂不支持下载）
  ///
  /// 参数：
  /// - postid: 帖子ID
  ///
  /// 返回：
  /// - success: bool 请求是否成功
  /// - message: string 提示消息
  /// - atts: array 附件列表
  ///   - filename: string 文件名
  ///   - filetype: string MIME 类型
  ///   - order: int 排序顺序
  /// - total: int 总数
  Future<Response> getPublicPostAttachments({
    required String postId,
    String? host,
  }) {
    return post(
      '/community/firstPagePostsAtts',
      host: host,
      data: {'postid': postId},
    );
  }

  /// 获取公共帖子评论列表
  ///
  /// POST `/community/firstPagePostsComments`
  ///
  /// 获取公共帖子的所有评论（一次性返回）
  ///
  /// 参数：
  /// - postid: 帖子ID
  ///
  /// 返回：
  /// - success: bool 请求是否成功
  /// - message: string 提示消息
  /// - comments: array 评论列表
  ///   - id: string 评论ID
  ///   - postid: string 帖子ID
  ///   - replyid: string 回复的评论ID（空字符串表示一级评论，有值表示二级评论）
  ///   - commentuser: string 评论用户名
  ///   - commentpeer: string 评论者 PeerID（暂不使用，保留字段）
  ///   - create_at: string 创建时间（ISO 8601 格式）
  ///   - likes: int 点赞数
  ///   - content: string 评论内容（二级评论格式为 "@用户名 内容"）
  /// - total: int 总数
  Future<Response> getPublicPostComments({
    required String postId,
    String? host,
  }) {
    return post(
      '/community/firstPagePostsComments',
      host: host,
      data: {'postid': postId},
    );
  }
}
