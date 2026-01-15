import 'dart:io';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:photo_manager/photo_manager.dart';

/// 权限状态枚举
enum AppPermissionStatus {
  /// 已授权
  granted,

  /// 被拒绝（可再次请求）
  denied,

  /// 永久拒绝（需打开设置）
  permanentlyDenied,

  /// 部分授权 (Android 14 部分照片访问)
  limited,
}

/// 权限请求结果
class PermissionResult {
  /// 权限状态
  final AppPermissionStatus status;

  /// 是否已授权（包括完全授权和部分授权）
  bool get isGranted =>
      status == AppPermissionStatus.granted ||
      status == AppPermissionStatus.limited;

  /// 是否需要引导用户打开设置页
  bool get needOpenSettings => status == AppPermissionStatus.permanentlyDenied;

  /// 是否是部分授权
  bool get isLimited => status == AppPermissionStatus.limited;

  const PermissionResult(this.status);

  /// 快捷构造：已授权
  const PermissionResult.granted() : status = AppPermissionStatus.granted;

  /// 快捷构造：被拒绝
  const PermissionResult.denied() : status = AppPermissionStatus.denied;

  /// 快捷构造：永久拒绝
  const PermissionResult.permanentlyDenied()
    : status = AppPermissionStatus.permanentlyDenied;

  /// 快捷构造：部分授权
  const PermissionResult.limited() : status = AppPermissionStatus.limited;
}

/// 权限工具类
///
/// 提供统一的权限请求功能，供全局使用
/// 支持两种权限类型：
/// - 媒体权限：访问相册中的图片/视频（photo_manager）
/// - 存储权限：访问所有文件（manageExternalStorage）
class PermissionUtils {
  // ============================================================================
  // 媒体权限（相册访问）
  // ============================================================================

  /// 请求媒体库访问权限（用于相册选择）
  ///
  /// 使用 photo_manager 的权限请求，自动适配不同 Android 版本：
  /// - Android 12 及以下：READ_EXTERNAL_STORAGE
  /// - Android 13+：READ_MEDIA_IMAGES, READ_MEDIA_VIDEO
  /// - Android 14+：支持 READ_MEDIA_VISUAL_USER_SELECTED（部分照片访问）
  ///
  /// 返回 [PermissionResult] 包含详细的权限状态
  static Future<PermissionResult> requestMediaPermission() async {
    // 非 Android 平台直接返回成功
    if (!Platform.isAndroid) {
      return const PermissionResult.granted();
    }

    try {
      // 使用 photo_manager 请求权限，指定请求图片和视频权限
      // 这样可以正确处理 Android 13+ 的细粒度权限
      final PermissionState permission =
          await PhotoManager.requestPermissionExtend(
            requestOption: const PermissionRequestOption(
              androidPermission: AndroidPermission(
                type: RequestType.common, // 请求图片和视频
                mediaLocation: false,
              ),
            ),
          );

      debugPrint('[PermissionUtils] photo_manager 权限状态: $permission');

      if (permission.isAuth) {
        // 完全授权
        debugPrint('[PermissionUtils] 媒体权限已完全授权');
        return const PermissionResult.granted();
      } else if (permission.hasAccess) {
        // 部分授权（Android 14 部分照片访问）
        debugPrint('[PermissionUtils] 媒体权限部分授权');
        return const PermissionResult.limited();
      } else {
        // 权限被拒绝
        // photo_manager 无法区分"拒绝"和"永久拒绝"
        // 但如果用户之前拒绝过，再次请求时系统不会弹窗
        // 所以我们统一返回 permanentlyDenied，让用户通过设置页授权
        debugPrint('[PermissionUtils] 媒体权限被拒绝，引导用户打开设置');
        return const PermissionResult.permanentlyDenied();
      }
    } catch (e) {
      debugPrint('[PermissionUtils] 请求媒体权限异常: $e');
      return const PermissionResult.denied();
    }
  }

  /// 检查媒体库访问权限状态（不触发权限请求弹窗）
  ///
  /// 用于从设置页返回后检查权限是否已授予
  /// 返回 [PermissionResult] 包含详细的权限状态
  static Future<PermissionResult> checkMediaPermission() async {
    if (!Platform.isAndroid) {
      return const PermissionResult.granted();
    }

    try {
      // 使用 getPermissionState 只检查状态，不触发权限请求
      final PermissionState permission = await PhotoManager.getPermissionState(
        requestOption: const PermissionRequestOption(
          androidPermission: AndroidPermission(
            type: RequestType.common,
            mediaLocation: false,
          ),
        ),
      );

      debugPrint('[PermissionUtils] 检查媒体权限状态: $permission');

      if (permission.isAuth) {
        return const PermissionResult.granted();
      } else if (permission.hasAccess) {
        return const PermissionResult.limited();
      } else {
        return const PermissionResult.permanentlyDenied();
      }
    } catch (e) {
      debugPrint('[PermissionUtils] 检查媒体权限异常: $e');
      return const PermissionResult.denied();
    }
  }

  /// 检查是否已有媒体库访问权限（简化版）
  static Future<bool> hasMediaPermission() async {
    final result = await checkMediaPermission();
    return result.isGranted;
  }

  // ============================================================================
  // 存储权限（所有文件访问）
  // ============================================================================

  /// 请求文件系统访问权限（用于访问所有文件）
  ///
  /// Android 11+ (API 30+) 需要 manageExternalStorage 权限才能访问所有文件
  /// 媒体权限（photos/videos/audio）只能访问媒体文件，无法访问文档等其他文件
  ///
  /// 返回 [PermissionResult] 包含详细的权限状态
  static Future<PermissionResult> requestStoragePermission() async {
    // 非 Android 平台直接返回成功
    if (!Platform.isAndroid) {
      return const PermissionResult.granted();
    }

    // 先检查是否已有 manageExternalStorage 权限
    final manageStatus = await Permission.manageExternalStorage.status;
    if (manageStatus.isGranted) {
      debugPrint('[PermissionUtils] manageExternalStorage 权限已授予');
      return const PermissionResult.granted();
    }

    // 请求 manageExternalStorage 权限（会跳转到系统设置页）
    final requestResult = await Permission.manageExternalStorage.request();
    if (requestResult.isGranted) {
      debugPrint('[PermissionUtils] manageExternalStorage 权限请求成功');
      return const PermissionResult.granted();
    }

    // 权限被拒绝，需要引导用户手动打开设置
    debugPrint('[PermissionUtils] manageExternalStorage 权限被拒绝');
    // manageExternalStorage 权限必须在设置页手动开启，所以总是返回 permanentlyDenied
    return const PermissionResult.permanentlyDenied();
  }

  /// 检查文件系统访问权限状态（不触发权限请求）
  ///
  /// 用于从设置页返回后检查权限是否已授予
  /// 返回 [PermissionResult] 包含详细的权限状态
  static Future<PermissionResult> checkStoragePermission() async {
    if (!Platform.isAndroid) {
      return const PermissionResult.granted();
    }

    final status = await Permission.manageExternalStorage.status;
    debugPrint('[PermissionUtils] 检查存储权限状态: $status');

    if (status.isGranted) {
      return const PermissionResult.granted();
    } else if (status.isDenied) {
      return const PermissionResult.denied();
    } else {
      // permanentlyDenied 或其他状态
      return const PermissionResult.permanentlyDenied();
    }
  }

  /// 检查是否已有文件系统访问权限（简化版）
  static Future<bool> hasStoragePermission() async {
    final result = await checkStoragePermission();
    return result.isGranted;
  }

  // ============================================================================
  // 通用方法
  // ============================================================================

  /// 打开应用设置页面
  static Future<bool> openSettings() async {
    return await openAppSettings();
  }
}
