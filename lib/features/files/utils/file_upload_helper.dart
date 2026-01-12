import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/toast/app_toast.dart';
import '../../../core/utils/mime_utils.dart';
import '../services/transfer_manager.dart';
import '../../media_picker/models/media_asset.dart';
import '../../local_file_picker/models/models.dart';

class FileUploadHelper {
  static void _showToastLater(void Function() action) {
    Future<void>.delayed(const Duration(milliseconds: 600), action);
  }

  //系统文件选择器
  // static Future<void> pickAndUpload({
  //   required BuildContext context,
  //   required WidgetRef ref,
  //   required String currentPath,
  //   required String storageUuid,
  //   required String storageName,
  //   required String username,
  //   int parentId = 0,
  // }) async {
  //   if (storageUuid.isEmpty) {
  //     debugPrint('[FileUploadHelper] Storage UUID empty');
  //     AppToast.warning('无法识别当前存储空间', context: context);
  //     return;
  //   }

  //   try {
  //     debugPrint('[FileUploadHelper] Opening FilePicker...');
  //     FilePickerResult? result = await FilePicker.platform.pickFiles();
  //     debugPrint('[FileUploadHelper] FilePicker result: $result');

  //     if (result != null && result.files.single.path != null) {
  //       final platformFile = result.files.single;
  //       final filePath = platformFile.path!;
  //       // 通过 xFile 获取 MIME 类型
  //       final mimeType = platformFile.xFile.mimeType;

  //       // 构建 savepath: 去除开头的 /
  //       String savePath = currentPath;
  //       if (savePath.startsWith('/')) {
  //         savePath = savePath.substring(1);
  //       }

  //       debugPrint(
  //         'Starting upload: $filePath to $savePath (uuid: $storageUuid, parentId: $parentId, mimeType: $mimeType)',
  //       );

  //       // 使用 TransferManager 启动上传任务
  //       ref
  //           .read(transferManagerProvider.notifier)
  //           .startUpload(
  //             filePath: filePath,
  //             targetPath: savePath,
  //             storageUuid: storageUuid,
  //             storageName: storageName,
  //             username: username,
  //             parentId: parentId,
  //             mimeType: mimeType,
  //           );

  //       if (context.mounted) {
  //         AppToast.success('已添加至上传任务队列', context: context);
  //       }
  //     }
  //   } catch (e) {
  //     debugPrint('[FileUploadHelper] Upload error: $e');
  //     if (context.mounted) {
  //       AppToast.error('上传失败: $e', context: context);
  //     }
  //   }
  // }

  /// 上传媒体资源（图片/视频）
  ///
  /// 将选中的 MediaAsset 转换为文件路径并启动上传
  /// 满足需求 8.4, 8.5
  ///
  /// [context] BuildContext
  /// [ref] WidgetRef
  /// [assets] 选中的媒体资源列表
  /// [currentPath] 当前所在路径（用于保存目标路径）
  /// [storageUuid] 存储卷UUID
  /// [storageName] 存储卷名称
  /// [username] 用户名
  /// [parentId] 父文件夹ID，根目录为0
  static Future<void> uploadMediaAssets({
    required WidgetRef ref,
    required List<MediaAsset> assets,
    required String currentPath,
    required String storageUuid,
    required String storageName,
    required String username,
    int parentId = 0,
  }) async {
    if (storageUuid.isEmpty) {
      debugPrint('[FileUploadHelper] Storage UUID empty');
      AppToast.warning('无法识别当前存储空间');
      return;
    }

    if (assets.isEmpty) {
      debugPrint('[FileUploadHelper] No assets to upload');
      return;
    }

    // 在页面关闭前先获取 TransferManager 的引用
    // 避免页面 pop 后 ref 失效导致的 "Bad state" 错误
    final transferManager = ref.read(transferManagerProvider.notifier);

    // 延迟执行，让页面有时间完成过渡动画
    await Future<void>.delayed(const Duration(milliseconds: 700));

    // 构建 savepath: 去除开头的 /
    String savePath = currentPath;
    if (savePath.startsWith('/')) {
      savePath = savePath.substring(1);
    }

    debugPrint(
      '[FileUploadHelper] Uploading ${assets.length} media assets to $savePath',
    );

    int successCount = 0;
    int failCount = 0;

    for (final asset in assets) {
      try {
        // 从 AssetEntity 获取文件路径
        final file = await asset.entity.file;
        if (file == null) {
          debugPrint(
            '[FileUploadHelper] Failed to get file for asset: ${asset.id}',
          );
          failCount++;
          continue;
        }

        final filePath = file.path;
        // 获取 MIME 类型
        final mimeType = await asset.entity.mimeTypeAsync;
        debugPrint(
          '[FileUploadHelper] Starting upload: $filePath to $savePath (uuid: $storageUuid, parentId: $parentId, mimeType: $mimeType)',
        );

        // 使用预先获取的 TransferManager 引用启动上传任务
        transferManager.startUpload(
          filePath: filePath,
          targetPath: savePath,
          storageUuid: storageUuid,
          storageName: storageName,
          username: username,
          parentId: parentId,
          mimeType: mimeType,
        );

        successCount++;
      } catch (e) {
        debugPrint('[FileUploadHelper] Upload error for asset ${asset.id}: $e');
        failCount++;
      }
    }

    if (failCount == 0) {
      _showToastLater(() => AppToast.success('已添加 $successCount 个文件至上传队列'));
    } else if (successCount == 0) {
      _showToastLater(() => AppToast.error('上传失败，无法获取文件'));
    } else {
      _showToastLater(
        () => AppToast.warning('已添加 $successCount 个文件至上传队列，$failCount 个失败'),
      );
    }
  }

  /// 上传本地文件
  ///
  /// 将选中的 LocalFile 启动上传
  ///
  /// [context] BuildContext
  /// [ref] WidgetRef
  /// [files] 选中的本地文件列表
  /// [currentPath] 当前所在路径（用于保存目标路径）
  /// [storageUuid] 存储卷UUID
  /// [storageName] 存储卷名称
  /// [username] 用户名
  /// [parentId] 父文件夹ID，根目录为0
  static Future<void> uploadLocalFiles({
    required WidgetRef ref,
    required List<LocalFile> files,
    required String currentPath,
    required String storageUuid,
    required String storageName,
    required String username,
    int parentId = 0,
  }) async {
    if (storageUuid.isEmpty) {
      debugPrint('[FileUploadHelper] Storage UUID empty');
      AppToast.warning('无法识别当前存储空间');
      return;
    }

    if (files.isEmpty) {
      debugPrint('[FileUploadHelper] No files to upload');
      return;
    }

    // 在页面关闭前先获取 TransferManager 的引用
    // 避免页面 pop 后 ref 失效导致的 "Bad state" 错误
    final transferManager = ref.read(transferManagerProvider.notifier);

    // 延迟执行，让页面有时间完成过渡动画
    await Future<void>.delayed(const Duration(milliseconds: 700));

    // 构建 savepath: 去除开头的 /
    String savePath = currentPath;
    if (savePath.startsWith('/')) {
      savePath = savePath.substring(1);
    }

    debugPrint(
      '[FileUploadHelper] Uploading ${files.length} local files to $savePath',
    );

    int successCount = 0;

    for (final file in files) {
      // 根据文件名获取 MIME 类型
      final mimeType = MimeUtils.getMimeType(file.name);
      debugPrint(
        '[FileUploadHelper] Starting upload: ${file.path} to $savePath (uuid: $storageUuid, parentId: $parentId, mimeType: $mimeType)',
      );

      // 使用预先获取的 TransferManager 引用启动上传任务
      transferManager.startUpload(
        filePath: file.path,
        targetPath: savePath,
        storageUuid: storageUuid,
        storageName: storageName,
        username: username,
        parentId: parentId,
        mimeType: mimeType,
      );

      successCount++;
    }

    _showToastLater(() => AppToast.success('已添加 $successCount 个文件至上传队列'));
  }
}
