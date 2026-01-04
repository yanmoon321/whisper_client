/// 媒体资源模型
///
/// 使用 Freezed 定义不可变数据类
/// 满足需求 1.3, 5.3
library;

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:photo_manager/photo_manager.dart';

part 'media_asset.freezed.dart';

/// 媒体类型枚举
enum MediaType {
  /// 图片
  image,

  /// 视频
  video,
}

/// 媒体资源模型
///
/// 表示单个图片或视频文件
/// - id: 资源唯一标识
/// - type: 媒体类型（图片/视频）
/// - createDate: 创建日期
/// - width: 宽度（像素）
/// - height: 高度（像素）
/// - duration: 时长（仅视频）
/// - entity: photo_manager 原始对象
///
/// 满足需求 1.3, 5.3
@freezed
abstract class MediaAsset with _$MediaAsset {
  const factory MediaAsset({
    /// 资源唯一标识
    required String id,

    /// 媒体类型
    required MediaType type,

    /// 创建日期
    required DateTime createDate,

    /// 宽度（像素）
    required int width,

    /// 高度（像素）
    required int height,

    /// 时长（仅视频有效）
    Duration? duration,

    /// photo_manager 原始对象
    required AssetEntity entity,
  }) = _MediaAsset;
}
