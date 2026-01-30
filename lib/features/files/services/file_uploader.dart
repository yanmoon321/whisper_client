import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

import '../../../core/services/nas/nas_api.dart';
import '../../../core/providers/connection_provider.dart';
import '../../../core/services/nas/nas_bridge.dart';
import 'package:pool/pool.dart'; // 滑动窗口并发

// 配置常量 - LAN 模式（内网直连，高带宽低延迟）
const int kChunkSizeLan = 30 * 1024 * 1024; // 20MB 分片
const int kMaxConcurrencyLan = 2; // 并发数

// 配置常量 - Holepunch 模式（打洞直连，公网 P2P，带宽同样充足）
const int kChunkSizeHolepunch = 1 * 1024 * 1024; // 20MB 分片（和 LAN 一样）
const int kMaxConcurrencyHolepunch = 3; // 并发数（和 LAN 一样）

// 配置常量 - Relay 模式（中继连接，带宽受限于中继服务器）
const int kChunkSizeRelay = 4 * 1024 * 1024; // 2MB 分片
const int kMaxConcurrencyRelay = 2; // 串行上传

// 回调定义
typedef ProgressCallback = void Function(double progress, String speed);
typedef ConnectionStatusGetter = ConnectionStatus Function();
typedef CheckConnectionCallback = Future<void> Function();

/// 文件上传器
///
/// 负责将本地文件分片上传到 NAS 服务器
/// 支持局域网和中继两种模式，自动调整分片大小和并发数
class FileUploader {
  final String filePath; //app选择上传文件在手机里的路径 用来自检手机里的文件是否还存在
  final String targetPath; //要保存的nas路径位置
  final String storageUuid; //存储空间的uuid
  final String storageName; //存储空间名字
  final String username; //用户名
  final int parentId; //当前文件夹的id
  final String? mimeType; // 文件 MIME 类型
  final ProgressCallback? onProgress;
  final Api api; // API 客户端
  final ConnectionStatusGetter getConnectionStatus; // 获取连接状态的回调
  final CheckConnectionCallback checkConnection; // 检查连接的回调

  static Future<void> _initQueue = Future.value();

  static Future<T> _runInInitQueue<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    _initQueue = _initQueue.then((_) async {
      try {
        final result = await action();
        completer.complete(result);
      } catch (e, st) {
        completer.completeError(e, st);
      }
    });
    return completer.future;
  }

  FileUploader({
    required this.filePath,
    required this.targetPath,
    required this.storageUuid,
    required this.storageName,
    required this.username,
    required this.parentId,
    required this.api,
    required this.getConnectionStatus,
    required this.checkConnection,
    this.mimeType,
    this.onProgress,
  });

  bool _isCancelled = false;

  bool _initDone = false;
  int? _cachedFileSize;
  int? _cachedChunkSize;
  int? _cachedTotalChunks;
  int? _cachedMaxConcurrency;
  String? _cachedFileId;

  void cancel() {
    _isCancelled = true;
  }

  Future<void> start() async {
    await _ensurePrecheckAndInit();
    if (_isCancelled) return;

    final fileId = _cachedFileId;
    final fileSize = _cachedFileSize;
    final chunkSize = _cachedChunkSize;
    final totalChunks = _cachedTotalChunks;
    final maxConcurrency = _cachedMaxConcurrency;

    if (fileId == null ||
        fileSize == null ||
        chunkSize == null ||
        totalChunks == null ||
        maxConcurrency == null) {
      throw Exception('上传会话未正确初始化');
    }

    final file = File(filePath);
    if (!await file.exists()) throw Exception('文件不存在');

    debugPrint('Step 3: 开始分片上传 (FileID: $fileId, 并发: $maxConcurrency)...');
    debugPrint(
      '分片上传参数: FileID: $fileId, TotalChunks: $totalChunks, FileSize: $fileSize, ChunkSize: $chunkSize',
    );

    final wasCancelledBeforeUpload = _isCancelled;

    await _uploadChunksConcurrent(
      file,
      fileId,
      totalChunks,
      fileSize,
      chunkSize,
      maxConcurrency,
    );

    if (wasCancelledBeforeUpload) {
      debugPrint('>>> 上传在开始前被取消，跳过完成步骤');
      return;
    }

    debugPrint('Step 4: 完成上传...');
    try {
      await _completeUpload(fileId);
      debugPrint('上传成功!');
    } catch (e) {
      debugPrint('>>> 完成上传失败: $e');
      if (_isCancelled) {
        debugPrint('>>> 用户已取消，忽略完成上传错误');
        return;
      }
      rethrow;
    }
  }

  Future<void> startPrecheckAndInitOnly() async {
    await _ensurePrecheckAndInit();
    if (_cachedFileId != null) {
      debugPrint('>>> 仅测试预检查与初始化，流程结束。');
    }
  }

  Future<void> _ensurePrecheckAndInit() async {
    if (_initDone && _cachedFileId != null) {
      debugPrint('>>> 已完成预检查与初始化，复用现有会话');
      return;
    }

    final file = File(filePath);
    if (!await file.exists()) throw Exception('文件不存在');

    final fileSize = await file.length();
    final fileName = file.uri.pathSegments.last;

    // 获取实际连接类型（区分 LAN、打洞直连、中继）
    final connectionInfo = await NasBridge.getConnectionInfo();
    final connectionType = connectionInfo?.type ?? 'relay';

    final (chunkSize, maxConcurrency, modeLabel) = _getUploadParams(
      connectionType,
    );

    debugPrint(
      '上传模式: $modeLabel ($connectionType), 分片大小: ${chunkSize ~/ 1024 ~/ 1024}MB, 并发数: $maxConcurrency',
    );

    final totalChunks = (fileSize / chunkSize).ceil();

    debugPrint('Step 0: 预检查...');
    await _precheck(fileName, fileSize);
    if (_isCancelled) return;

    if (onProgress != null) {
      onProgress!(0.01, '准备中');
    }

    debugPrint(
      'Step 1: 计算文件哈希 (Size: ${(fileSize / 1024 / 1024).toStringAsFixed(2)} MB)...',
    );

    final fileHash = await compute(_calculateSha256, filePath);
    if (_isCancelled) return;

    if (onProgress != null) {
      onProgress!(0.05, '校验中');
    }

    debugPrint('Step 2: 初始化会话...');
    final fileId = await _initUploadSession(
      fileName,
      fileSize,
      totalChunks,
      fileHash,
      chunkSize,
    );
    debugPrint('>>> 初始化成功, FileID: $fileId');

    _cachedFileId = fileId;
    _cachedFileSize = fileSize;
    _cachedChunkSize = chunkSize;
    _cachedTotalChunks = totalChunks;
    _cachedMaxConcurrency = maxConcurrency;
    _initDone = true;
  }

  Future<void> _runUploadFlow({required bool fullUpload}) async {
    final file = File(filePath);
    if (!await file.exists()) throw Exception('文件不存在');

    final fileSize = await file.length();
    final fileName = file.uri.pathSegments.last;

    // 获取实际连接类型（区分 LAN、打洞直连、中继）
    final connectionInfo = await NasBridge.getConnectionInfo();
    final connectionType = connectionInfo?.type ?? 'relay';

    final (chunkSize, maxConcurrency, modeLabel) = _getUploadParams(
      connectionType,
    );

    debugPrint(
      '上传模式: $modeLabel ($connectionType), 分片大小: ${chunkSize ~/ 1024 ~/ 1024}MB, 并发数: $maxConcurrency',
    );

    final totalChunks = (fileSize / chunkSize).ceil();

    debugPrint('Step 0: 预检查...');
    await _precheck(fileName, fileSize);
    if (_isCancelled) return;

    if (onProgress != null) {
      onProgress!(0.01, '准备中');
    }

    debugPrint(
      'Step 1: 计算文件哈希 (Size: ${(fileSize / 1024 / 1024).toStringAsFixed(2)} MB)...',
    );

    // 1. 计算文件哈希 (SHA256)
    final fileHash = await compute(_calculateSha256, filePath);
    if (_isCancelled) return;

    if (onProgress != null) {
      onProgress!(0.05, '校验中');
    }

    debugPrint('Step 2: 初始化会话...');
    // 2. 初始化上传
    final fileId = await _initUploadSession(
      fileName,
      fileSize,
      totalChunks,
      fileHash,
      chunkSize,
    );
    debugPrint('>>> 初始化成功, FileID: $fileId');

    if (!fullUpload) {
      debugPrint('>>> 仅测试预检查与初始化，流程结束。');
      return;
    }

    if (_isCancelled) return;

    debugPrint('Step 3: 开始分片上传 (FileID: $fileId, 并发: $maxConcurrency)...');
    // 3. 分片上传
    debugPrint(
      '分片上传参数: FileID: $fileId, TotalChunks: $totalChunks, FileSize: $fileSize, ChunkSize: $chunkSize',
    );

    // 记录取消前的状态，用于判断是否需要完成上传
    final wasCancelledBeforeUpload = _isCancelled;

    await _uploadChunksConcurrent(
      file,
      fileId,
      totalChunks,
      fileSize,
      chunkSize,
      maxConcurrency,
    );

    // 关键修复：即使用户在上传过程中点击了取消，
    // 如果所有分片都已经上传完成，仍然需要调用 complete 来合并文件
    // 否则服务端会有未合并的分片残留
    if (wasCancelledBeforeUpload) {
      // 如果在开始上传前就已经取消，直接返回
      debugPrint('>>> 上传在开始前被取消，跳过完成步骤');
      return;
    }

    // 检查是否所有分片都上传成功（通过进度判断）
    // 如果用户在上传过程中取消，但分片已经全部上传完成，仍然需要合并
    debugPrint('Step 4: 完成上传...');
    // 4. 完成合并
    try {
      await _completeUpload(fileId);
      debugPrint('上传成功!');
    } catch (e) {
      debugPrint('>>> 完成上传失败: $e');
      // 如果是因为取消导致的失败，不抛出异常
      if (_isCancelled) {
        debugPrint('>>> 用户已取消，忽略完成上传错误');
        return;
      }
      rethrow;
    }
  }

  // ----------------------------------------------------------------
  // 步骤 0: 预检查
  // ----------------------------------------------------------------
  Future<void> _precheck(String fileName, int fileSize) async {
    const fileType = "application/octet-stream";
    debugPrint(
      '>>> 预检查参数: filename=$fileName, savepath=$targetPath, uuid=$storageUuid, filesize=$fileSize, username=$username, filetype=$fileType',
    );
    final resp = await api.uploadPrecheck(
      filename: fileName,
      savepath: targetPath,
      uuid: storageUuid,
      filesize: fileSize,
      username: username,
    );

    Map<String, dynamic> data;
    if (resp.data is Map) {
      data = resp.data as Map<String, dynamic>;
    } else {
      data = jsonDecode(resp.data.toString());
    }

    debugPrint('>>> 预检查完整响应: $data');

    // 0 代表检查通过, 1 代表检查不通过
    if (data['sizechk'] == 1) {
      throw Exception('空间不足');
    }
    if (data['namechk'] == 1) {
      throw Exception('文件名已存在');
    }
  }

  // ----------------------------------------------------------------
  // 步骤 1: 计算 SHA256 (Isolate 入口函数)
  // ----------------------------------------------------------------
  static Future<String> _calculateSha256(String path) async {
    final file = File(path);
    final stream = file.openRead();
    final digest = await sha256.bind(stream).first;
    return digest.toString();
  }

  // ----------------------------------------------------------------
  // 步骤 2: 初始化会话（带重试机制，处理 SQLITE_BUSY）
  // ----------------------------------------------------------------
  Future<String> _initUploadSession(
    String fileName,
    int fileSize,
    int totalChunks,
    String fileHash,
    int chunkSize,
  ) {
    return _runInInitQueue<String>(() async {
      final mimeTypeValue = mimeType ?? "application/octet-stream";
      debugPrint(
        '>>> 初始化会话参数: filename=$fileName, savepath=$targetPath, filesize=$fileSize, totalChunks=$totalChunks, chunkSize=$chunkSize, fileHash=$fileHash, uuid=$storageUuid, mimetype=$mimeTypeValue, username=$username, parentid=$parentId, storagename=$storageName',
      );

      const maxRetries = 5;
      const retryDelay = Duration(milliseconds: 500);

      for (var attempt = 1; attempt <= maxRetries; attempt++) {
        try {
          final resp = await api.uploadInit(
            filename: fileName,
            savepath: targetPath,
            filesize: fileSize,
            totalChunks: totalChunks,
            chunkSize: chunkSize,
            fileHash: fileHash,
            uuid: storageUuid,
            mimetype: mimeTypeValue,
            username: username,
            parentid: parentId,
            storageName: storageName,
          );

          final statusCode = resp.statusCode ?? 0;
          if (statusCode != 200) {
            final body = resp.data?.toString() ?? '';
            throw Exception('HTTP $statusCode: $body');
          }

          Map<String, dynamic> data;
          try {
            if (resp.data is Map) {
              data = resp.data as Map<String, dynamic>;
            } else {
              data = jsonDecode(resp.data.toString());
            }
          } catch (decodeError) {
            final raw = resp.data?.toString() ?? '';
            throw Exception('解析 /upload/init 响应失败: $decodeError; 原始内容: $raw');
          }

          debugPrint('>>> 初始化会话完整响应: $data');

          if (data['status'] == 'success') {
            return data['fileId'];
          } else {
            final message = data['message']?.toString() ?? '';
            if (message.contains('database is locked') ||
                message.contains('SQLITE_BUSY')) {
              throw Exception('数据库繁忙');
            }
            throw Exception('初始化失败: $message');
          }
        } catch (e) {
          final errorMsg = e.toString();
          final isRetryable =
              errorMsg.contains('database is locked') ||
              errorMsg.contains('SQLITE_BUSY') ||
              errorMsg.contains('数据库繁忙') ||
              errorMsg.contains('400');

          if (isRetryable && attempt < maxRetries) {
            debugPrint(
              '>>> 初始化会话失败 (尝试 $attempt/$maxRetries): $e，${retryDelay.inMilliseconds}ms 后重试...',
            );
            await Future.delayed(retryDelay * attempt);
            continue;
          }

          debugPrint('>>> 初始化会话最终失败: $e');
          rethrow;
        }
      }

      throw Exception('初始化会话失败：重试次数耗尽');
    });
  }

  // ----------------------------------------------------------------
  // 步骤 3: 滑动窗口并发上传 (使用Pool)
  // ----------------------------------------------------------------
  Future<void> _uploadChunksConcurrent(
    File file,
    String fileId,
    int totalChunks,
    int fileSize,
    int chunkSize,
    int maxConcurrency,
  ) async {
    int completedChunks = 0;
    int failedChunks = 0;
    final startTime = DateTime.now();

    // 创建Pool: 根据连接类型调整并发数
    final pool = Pool(maxConcurrency);
    final futures = <Future>[];

    // 打开共享文件句柄
    final sharedRaf = await file.open(mode: FileMode.read);
    final fileMutex = _SimpleMutex();

    try {
      // 提交所有分片任务到Pool (滑动窗口自动调度)
      for (var index = 0; index < totalChunks; index++) {
        // 注意：这里不再检查 _isCancelled，让已提交的任务继续执行
        final future = pool.withResource(() async {
          if (_isCancelled && completedChunks == 0) {
            debugPrint('>>> [Chunk $index] 上传被取消，跳过');
            return;
          }

          try {
            await _uploadSingleChunk(
              fileId,
              index,
              totalChunks,
              fileSize,
              chunkSize,
              sharedRaf, // 传入共享句柄
              fileMutex, // 传入锁
            );

            completedChunks++;
            if (onProgress != null) {
              final progress = completedChunks / totalChunks;
              final elapsed = DateTime.now().difference(startTime).inSeconds;
              final safeElapsed = elapsed == 0 ? 1 : elapsed;
              final speedVal =
                  (completedChunks * chunkSize / 1024 / 1024 / safeElapsed);
              final speed = '${speedVal.toStringAsFixed(2)} MB/s';
              onProgress!(progress, speed);
            }
          } catch (e) {
            failedChunks++;
            debugPrint('>>> [Chunk $index] 上传失败，已失败分片数: $failedChunks');
            rethrow;
          }
        });

        futures.add(future);
      }

      // 等待所有分片完成
      try {
        await Future.wait(futures);
      } catch (e) {
        debugPrint('>>> 分片上传过程中出现错误: $e');
        if (failedChunks > 0) {
          throw Exception('上传失败: $failedChunks 个分片上传失败');
        }
        rethrow;
      }
    } finally {
      await pool.close();
      await sharedRaf.close(); // 关闭共享句柄
    }

    debugPrint(
      '>>> 分片上传完成: 成功 $completedChunks/$totalChunks, 失败 $failedChunks',
    );
  }

  Future<void> _uploadSingleChunk(
    String fileId,
    int index,
    int totalChunks,
    int totalFileSize,
    int chunkSize,
    RandomAccessFile sharedRaf,
    _SimpleMutex mutex,
  ) async {
    int retryCount = 0;
    // 获取实际连接类型（区分 LAN、打洞直连、中继）
    final connectionInfo = await NasBridge.getConnectionInfo();
    final connectionType = connectionInfo?.type ?? 'relay';
    final maxRetries = _getMaxRetries(connectionType);

    try {
      while (true) {
        try {
          final offset = index * chunkSize;
          final size = min(chunkSize, totalFileSize - offset);

          // 关键优化：加锁读取，复用句柄，减少 Syscall
          Uint8List bytes;
          await mutex.lock();
          try {
            await sharedRaf.setPosition(offset);
            bytes = await sharedRaf.read(size);
          } finally {
            mutex.unlock();
          }

          debugPrint(
            '>>> [Chunk $index] 开始上传 (尝试: ${retryCount + 1}/$maxRetries)... Size: ${bytes.length}',
          );

          debugPrint(
            '>>> [Chunk请求的内容为 $index] fileId: $fileId chunkIndex: $index totalChunks: $totalChunks chunkBytes: ${bytes.length}',
          );
          // 发送请求 - 传递原始字节
          final response = await api.uploadChunk(
            fileId: fileId,
            chunkIndex: index,
            totalChunks: totalChunks,
            chunkBytes: bytes, // 直接传递原始字节
          );
          debugPrint('>>> [Chunk $index] 上传响应: $response');

          // 解析响应
          Map<String, dynamic> result;
          if (response.data is Map) {
            result = response.data as Map<String, dynamic>;
          } else {
            try {
              result = jsonDecode(response.data.toString());
            } catch (e) {
              throw Exception('服务端返回非 JSON 错误: ${response.data}');
            }
          }

          // NAS返回的字段名: Status, Message, ChunkIndex, TotalChunks, Progress, FileID
          final status = result['status'];
          final message = result['message'];

          // 成功判断 - 根据实际NAS返回的状态
          if (status == 'uploading' ||
              status == 'success' ||
              status == 'completed') {
            debugPrint('>>> [Chunk $index] 上传成功!');
            return; // 成功退出函数
          } else {
            throw Exception('业务状态异常: $status - $message');
          }
        } catch (e) {
          // 检查是否超过最大重试次数
          retryCount++;
          if (retryCount >= maxRetries) {
            debugPrint('>>> [Chunk $index] 重试次数耗尽，放弃。Error: $e');
            rethrow; // 抛出异常，终止整个上传任务
          }

          debugPrint('>>> [Chunk $index] 上传失败: $e');
          debugPrint('>>> [Chunk $index] 检测到网络可能中断，正在等待 5 秒让连接恢复...');

          await Future.delayed(const Duration(seconds: 5));

          // 可选：主动检查一下连接是否就绪
          try {
            await checkConnection();
          } catch (e) {
            debugPrint('>>> [Chunk $index] 检查连接失败: $e');
          }

          debugPrint('>>> [Chunk $index] 发起第 ${retryCount + 1} 次重试...');
          // continue 继续下一次循环
        }
      }
    } catch (e) {
      rethrow;
    }
  }

  // ----------------------------------------------------------------
  // 步骤 4: 完成上传
  // ----------------------------------------------------------------
  Future<void> _completeUpload(String fileId) async {
    final resp = await api.uploadComplete(fileId: fileId);

    Map<String, dynamic> data;
    if (resp.data is Map) {
      data = resp.data as Map<String, dynamic>;
    } else {
      data = jsonDecode(resp.data.toString());
    }

    final status = data['Status'] ?? data['status'];
    final message = data['Message'] ?? data['message'];

    if (status != 'completed') {
      throw Exception('合并状态异常: $status - $message');
    }
  }

  // ----------------------------------------------------------------
  // 辅助方法：根据连接类型获取上传参数
  // ----------------------------------------------------------------

  /// 根据连接类型返回 (分片大小, 并发数, 模式标签)
  static (int, int, String) _getUploadParams(String connectionType) {
    switch (connectionType) {
      case 'direct_lan':
        // 内网直连：高带宽低延迟
        return (kChunkSizeLan, kMaxConcurrencyLan, '局域网');
      case 'direct_holepunch':
        // 打洞直连：公网带宽，介于 LAN 和 Relay 之间
        return (kChunkSizeHolepunch, kMaxConcurrencyHolepunch, '打洞直连');
      default:
        // 中继连接：带宽受限
        return (kChunkSizeRelay, kMaxConcurrencyRelay, '中继');
    }
  }

  /// 根据连接类型返回最大重试次数
  static int _getMaxRetries(String connectionType) {
    switch (connectionType) {
      case 'direct_lan':
        return 3; // 局域网稳定，3次足够
      case 'direct_holepunch':
        return 4; // 打洞直连可能有波动
      default:
        return 5; // 中继连接不稳定，多重试
    }
  }
}

/// 一个简单的互斥锁实现
class _SimpleMutex {
  Completer<void>? _completer;

  Future<void> lock() async {
    while (_completer != null) {
      await _completer!.future;
    }
    _completer = Completer<void>();
  }

  void unlock() {
    if (_completer != null && !_completer!.isCompleted) {
      _completer!.complete();
      _completer = null;
    }
  }
}
