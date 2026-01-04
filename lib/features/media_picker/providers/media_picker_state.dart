/// 媒体选择器状态模型
///
/// 使用 Freezed 定义不可变状态类
/// 满足需求 1.5, 3.2
library;

import 'package:freezed_annotation/freezed_annotation.dart';
import '../models/models.dart';

part 'media_picker_state.freezed.dart';

/// 媒体选择器状态
///
/// 包含媒体选择所需的所有状态：
/// - albums: 相册列表
/// - currentAlbum: 当前选中的相册
/// - dateGroups: 按日期分组的媒体资源
/// - selectedIds: 已选中的资源 ID 集合
/// - isLoading: 是否正在加载
/// - error: 错误信息
///
/// 满足需求 1.5, 3.2
@freezed
abstract class MediaPickerState with _$MediaPickerState {
  const factory MediaPickerState({
    /// 相册列表
    @Default([]) List<Album> albums,

    /// 当前选中的相册（null 表示 "全部"）
    Album? currentAlbum,

    /// 按日期分组的媒体资源
    @Default([]) List<DateGroup> dateGroups,

    /// 已选中的资源 ID 集合
    @Default({}) Set<String> selectedIds,

    /// 是否正在加载
    @Default(false) bool isLoading,

    /// 错误信息
    String? error,
  }) = _MediaPickerState;
}
