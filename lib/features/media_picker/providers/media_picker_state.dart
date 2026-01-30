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
/// - selectedAssets: 已选中的资源 Map（ID -> MediaAsset）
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

    /// 已选中的资源 Map（ID -> MediaAsset）
    /// 支持跨相册选择，切换相册时不会丢失已选中的资源
    @Default({}) Map<String, MediaAsset> selectedAssets,

    /// 是否正在加载
    @Default(false) bool isLoading,

    /// 错误信息
    String? error,
  }) = _MediaPickerState;

  const MediaPickerState._();

  /// 已选中的资源 ID 集合（兼容旧代码）
  Set<String> get selectedIds => selectedAssets.keys.toSet();

  /// 获取指定相册中已选中的资源数量
  ///
  /// [albumId] 相册 ID，null 表示 "全部" 相册
  /// 注意："全部" 相册返回所有选中数量
  /// 由于 photo_manager 的限制，这里使用相册 ID 路径匹配
  int getSelectedCountInAlbum(String? albumId) {
    if (albumId == null) {
      // "全部" 相册返回所有选中数量
      return selectedAssets.length;
    }
    // 统计属于该相册的选中资源数量
    // albumId 通常是完整路径如 "/storage/emulated/0/DCIM/Camera"
    // relativePath 是相对路径如 "DCIM/Camera"
    // 我们检查 albumId 是否以 relativePath 结尾
    return selectedAssets.values.where((asset) {
      final relativePath = asset.entity.relativePath;
      if (relativePath == null) return false;
      // 检查 albumId 是否包含 relativePath 或 relativePath 是否包含 albumId 的最后部分
      return albumId.contains(relativePath) ||
          relativePath.contains(albumId.split('/').last);
    }).length;
  }
}
