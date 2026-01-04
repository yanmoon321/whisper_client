/// 相册模型
///
/// 使用 Freezed 定义不可变数据类
/// 满足需求 4.3
library;

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:photo_manager/photo_manager.dart';
import 'media_asset.dart';

part 'album.freezed.dart';

/// 相册模型
///
/// 表示设备中的图片/视频分组
/// - id: 相册唯一标识
/// - name: 相册名称
/// - assetCount: 资源数量
/// - coverAsset: 封面资源
/// - entity: photo_manager 原始对象
///
/// 满足需求 4.3
@freezed
abstract class Album with _$Album {
  const factory Album({
    /// 相册唯一标识
    required String id,

    /// 相册名称
    required String name,

    /// 资源数量
    required int assetCount,

    /// 封面资源
    MediaAsset? coverAsset,

    /// photo_manager 原始对象
    required AssetPathEntity entity,
  }) = _Album;
}
