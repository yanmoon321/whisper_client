/// 日期分组模型
///
/// 使用 Freezed 定义不可变数据类
/// 满足需求 2.1, 6.1
library;

import 'package:freezed_annotation/freezed_annotation.dart';
import 'media_asset.dart';

part 'date_group.freezed.dart';

/// 日期分组模型
///
/// 按拍摄日期对媒体资源进行分组
/// - date: 分组日期
/// - assets: 该日期下的媒体资源列表
///
/// 满足需求 2.1, 6.1
@freezed
abstract class DateGroup with _$DateGroup {
  const factory DateGroup({
    /// 分组日期
    required DateTime date,

    /// 该日期下的媒体资源列表
    required List<MediaAsset> assets,
  }) = _DateGroup;
}
