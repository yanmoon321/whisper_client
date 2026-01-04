import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/toast/app_toast.dart';
import '../services/transfer_manager.dart';
import '../../media_picker/models/media_asset.dart';
import '../../local_file_picker/models/models.dart';

class FileUploadHelper {
  /// 启动文件选择并上传流程
  /// [currentPath] 当前所在路径（用于保存目标路径）
  /// [storageUuid] 存储卷UUID
  /// [storageName] 存储卷名称
  /// [parentId] 父文件夹ID，根目录为0
  static Future<void> pickAndUpload({
    required BuildContext context,
    required WidgetRef ref,
    required String currentPath,
    required String storageUuid,
    required String storageName,
    required String username,
    int parentId = 0,
  }) async {
    if (storageUuid.isEmpty) {
      debugPrint('[FileUploadHelper] Storage UUID empty');
      AppToast.warning('无法识别当前存储空间', context: context);
      return;
    }

    try {
      debugPrint('[FileUploadHelper] Opening FilePicker...');
      FilePickerResult? result = await FilePicker.platform.pickFiles();
      debugPrint('[FileUploadHelper] FilePicker result: $result');

      if (result != null && result.files.single.path != null) {
        final filePath = result.files.single.path!;

        // 构建 savepath: 去除开头的 /
        String savePath = currentPath;
        if (savePath.startsWith('/')) {
          savePath = savePath.substring(1);
        }

        debugPrint(
          'Starting upload: $filePath to $savePath (uuid: $storageUuid, parentId: $parentId)',
        );

        // 使用 TransferManager 启动上传任务
        ref
            .read(transferManagerProvider.notifier)
            .startUpload(
              filePath: filePath,
              targetPath: savePath,
              storageUuid: storageUuid,
              storageName: storageName,
              username: username,
              parentId: parentId,
            );

        if (context.mounted) {
          AppToast.success('已添加至上传任务队列', context: context);
        }
      }
    } catch (e) {
      debugPrint('[FileUploadHelper] Upload error: $e');
      if (context.mounted) {
        AppToast.error('上传失败: $e', context: context);
      }
    }
  }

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
    required BuildContext context,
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
      if (context.mounted) {
        AppToast.warning('无法识别当前存储空间', context: context);
      }
      return;
    }

    if (assets.isEmpty) {
      debugPrint('[FileUploadHelper] No assets to upload');
      return;
    }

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
        debugPrint(
          '[FileUploadHelper] Starting upload: $filePath to $savePath (uuid: $storageUuid, parentId: $parentId)',
        );

        // 使用 TransferManager 启动上传任务
        ref
            .read(transferManagerProvider.notifier)
            .startUpload(
              filePath: filePath,
              targetPath: savePath,
              storageUuid: storageUuid,
              storageName: storageName,
              username: username,
              parentId: parentId,
            );

        successCount++;
      } catch (e) {
        debugPrint('[FileUploadHelper] Upload error for asset ${asset.id}: $e');
        failCount++;
      }
    }

    if (context.mounted) {
      if (failCount == 0) {
        AppToast.success('已添加 $successCount 个文件至上传队列', context: context);
      } else if (successCount == 0) {
        AppToast.error('上传失败，无法获取文件', context: context);
      } else {
        AppToast.warning(
          '已添加 $successCount 个文件至上传队列，$failCount 个失败',
          context: context,
        );
      }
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
    required BuildContext context,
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
      if (context.mounted) {
        AppToast.warning('无法识别当前存储空间', context: context);
      }
      return;
    }

    if (files.isEmpty) {
      debugPrint('[FileUploadHelper] No files to upload');
      return;
    }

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
      debugPrint(
        '[FileUploadHelper] Starting upload: ${file.path} to $savePath (uuid: $storageUuid, parentId: $parentId)',
      );

      // 使用 TransferManager 启动上传任务
      ref
          .read(transferManagerProvider.notifier)
          .startUpload(
            filePath: file.path,
            targetPath: savePath,
            storageUuid: storageUuid,
            storageName: storageName,
            username: username,
            parentId: parentId,
          );

      successCount++;
    }

    if (context.mounted) {
      AppToast.success('已添加 $successCount 个文件至上传队列', context: context);
    }
  }
}
