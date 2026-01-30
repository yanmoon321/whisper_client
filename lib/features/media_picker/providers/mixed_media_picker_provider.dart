/// 混合媒体选择器状态管理器
///
/// 同时支持图片和视频选择，用于帖子编辑页面
library;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../services/media_service.dart';

/// 混合媒体选择器 Provider
///
/// 同时支持图片和视频的选择，选中样式显示顺序数字
final mixedMediaPickerProvider =
    NotifierProvider<MixedMediaPickerNotifier, MixedMediaPickerState>(() {
      return MixedMediaPickerNotifier();
    });

/// 混合媒体选择器状态
class MixedMediaPickerState {
  /// 相册列表
  final List<Album> albums;

  /// 当前选中的相册
  final Album? currentAlbum;

  /// 日期分组列表
  final List<DateGroup> dateGroups;

  /// 选中的资源有序列表（ID -> MediaAsset）
  /// 使用 LinkedHashMap 保持插入顺序，支持跨相册选择
  final Map<String, MediaAsset> selectedAssets;

  /// 是否正在加载
  final bool isLoading;

  /// 错误信息
  final String? error;

  /// 最大选择数量
  final int maxCount;

  const MixedMediaPickerState({
    this.albums = const [],
    this.currentAlbum,
    this.dateGroups = const [],
    this.selectedAssets = const {},
    this.isLoading = true,
    this.error,
    this.maxCount = 9,
  });

  /// 选中的资源 ID 列表（有序，兼容旧代码）
  List<String> get selectedIds => selectedAssets.keys.toList();

  MixedMediaPickerState copyWith({
    List<Album>? albums,
    Album? currentAlbum,
    bool clearCurrentAlbum = false,
    List<DateGroup>? dateGroups,
    Map<String, MediaAsset>? selectedAssets,
    bool? isLoading,
    String? error,
    bool clearError = false,
    int? maxCount,
  }) {
    return MixedMediaPickerState(
      albums: albums ?? this.albums,
      currentAlbum: clearCurrentAlbum
          ? null
          : (currentAlbum ?? this.currentAlbum),
      dateGroups: dateGroups ?? this.dateGroups,
      selectedAssets: selectedAssets ?? this.selectedAssets,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
      maxCount: maxCount ?? this.maxCount,
    );
  }

  /// 获取资源的选中序号（从1开始），未选中返回null
  int? getSelectionOrder(String assetId) {
    final ids = selectedIds;
    final index = ids.indexOf(assetId);
    return index >= 0 ? index + 1 : null;
  }

  /// 是否可以继续选择
  bool get canSelectMore => selectedAssets.length < maxCount;

  /// 获取指定相册中已选中的资源数量
  ///
  /// [albumId] 相册 ID，null 表示 "全部" 相册
  int getSelectedCountInAlbum(String? albumId) {
    if (albumId == null) {
      return selectedAssets.length;
    }
    // 统计属于该相册的选中资源数量
    // albumId 通常是完整路径如 "/storage/emulated/0/DCIM/Camera"
    // relativePath 是相对路径如 "DCIM/Camera"
    return selectedAssets.values.where((asset) {
      final relativePath = asset.entity.relativePath;
      if (relativePath == null) return false;
      return albumId.contains(relativePath) ||
          relativePath.contains(albumId.split('/').last);
    }).length;
  }
}

/// 混合媒体选择器 Notifier
class MixedMediaPickerNotifier extends Notifier<MixedMediaPickerState> {
  late MediaService _mediaService;

  // 分页相关
  int _currentPage = 0;
  bool _hasMore = true;
  bool _isLoadingMore = false;
  List<MediaAsset> _allLoadedAssets = [];
  static const int _pageSize = 50;

  @override
  MixedMediaPickerState build() {
    _mediaService = MediaService();
    return const MixedMediaPickerState();
  }

  /// 初始化选择器
  /// 如果已经初始化过且 preserveSelection 为 true，则只更新 maxCount
  /// forceRefresh 为 true 时强制重新请求权限和加载数据
  Future<void> initialize({
    int maxCount = 9,
    Map<String, MediaAsset>? preselectedAssets,
    bool preserveSelection = false,
    bool forceRefresh = false,
  }) async {
    // 如果已经加载过数据且需要保留选择（且不是强制刷新），只更新 maxCount
    if (preserveSelection && state.dateGroups.isNotEmpty && !forceRefresh) {
      updateMaxCount(maxCount);
      return;
    }

    state = MixedMediaPickerState(
      isLoading: true,
      maxCount: maxCount,
      selectedAssets: preselectedAssets ?? {},
    );

    try {
      final hasPermission = await _mediaService.requestPermission();
      if (!hasPermission) {
        state = state.copyWith(isLoading: false, error: '需要相册访问权限');
        return;
      }

      // 并行加载首页数据和相册列表
      final assetsFuture = _loadFirstPageAssets();
      final albumsFuture = _mediaService.getAlbumsCommon();

      await assetsFuture;

      albumsFuture.then((albums) {
        state = state.copyWith(albums: albums);
        debugPrint(
          '[MixedMediaPickerNotifier] Albums loaded: ${albums.length}',
        );
      });
    } catch (e) {
      debugPrint('[MixedMediaPickerNotifier] Initialize error: $e');
      state = state.copyWith(isLoading: false, error: '加载失败: $e');
    }
  }

  Future<void> _loadFirstPageAssets() async {
    _currentPage = 0;
    _hasMore = true;
    _allLoadedAssets = [];

    // 使用 getAllCommonAssets 获取所有媒体（图片+视频）
    final assets = await _mediaService.getAllCommonAssets(
      page: 0,
      pageSize: _pageSize,
    );

    _allLoadedAssets = assets;
    _hasMore = assets.length >= _pageSize;

    final dateGroups = _mediaService.groupByDate(_allLoadedAssets);
    state = state.copyWith(dateGroups: dateGroups, isLoading: false);

    debugPrint(
      '[MixedMediaPickerNotifier] First page loaded: assets=${assets.length}, groups=${dateGroups.length}',
    );
  }

  /// 切换相册
  Future<void> selectAlbum(Album? album) async {
    if (state.currentAlbum?.id == album?.id) return;

    _mediaService.clearCache();

    state = state.copyWith(
      currentAlbum: album,
      clearCurrentAlbum: album == null,
      isLoading: true,
      clearError: true,
    );

    await _loadAssets();
  }

  Future<void> _loadAssets() async {
    _currentPage = 0;
    _hasMore = true;
    _allLoadedAssets = [];

    try {
      List<MediaAsset> assets;

      if (state.currentAlbum == null) {
        assets = await _mediaService.getAllCommonAssets(
          page: _currentPage,
          pageSize: _pageSize,
        );
      } else {
        assets = await _mediaService.getAssets(
          state.currentAlbum!,
          page: _currentPage,
          pageSize: _pageSize,
        );
      }

      _allLoadedAssets = assets;
      _hasMore = assets.length >= _pageSize;

      final dateGroups = _mediaService.groupByDate(_allLoadedAssets);
      state = state.copyWith(dateGroups: dateGroups, isLoading: false);
    } catch (e) {
      debugPrint('[MixedMediaPickerNotifier] Load assets error: $e');
      state = state.copyWith(isLoading: false, error: '加载失败: $e');
    }
  }

  /// 加载更多
  Future<void> loadMoreAssets() async {
    if (!_hasMore || state.isLoading || _isLoadingMore) return;

    _isLoadingMore = true;
    _currentPage++;

    try {
      List<MediaAsset> assets;

      if (state.currentAlbum == null) {
        assets = await _mediaService.getAllCommonAssets(
          page: _currentPage,
          pageSize: _pageSize,
        );
      } else {
        assets = await _mediaService.getAssets(
          state.currentAlbum!,
          page: _currentPage,
          pageSize: _pageSize,
        );
      }

      if (assets.isEmpty) {
        _hasMore = false;
        _isLoadingMore = false;
        return;
      }

      _allLoadedAssets.addAll(assets);
      _hasMore = assets.length >= _pageSize;

      final newDateGroups = _mergeNewAssets(assets);
      state = state.copyWith(dateGroups: newDateGroups);
    } catch (e) {
      debugPrint('[MixedMediaPickerNotifier] Load more error: $e');
      _currentPage--;
    } finally {
      _isLoadingMore = false;
    }
  }

  List<DateGroup> _mergeNewAssets(List<MediaAsset> newAssets) {
    if (newAssets.isEmpty) return state.dateGroups;

    final result = List<DateGroup>.from(state.dateGroups);
    DateGroup? lastGroup = result.isNotEmpty ? result.last : null;

    for (final asset in newAssets) {
      final dateKey = DateTime(
        asset.createDate.year,
        asset.createDate.month,
        asset.createDate.day,
      );

      if (lastGroup != null && lastGroup.date == dateKey) {
        final updatedAssets = [...lastGroup.assets, asset];
        result[result.length - 1] = DateGroup(
          date: dateKey,
          assets: updatedAssets,
        );
        lastGroup = result.last;
      } else {
        final newGroup = DateGroup(date: dateKey, assets: [asset]);
        result.add(newGroup);
        lastGroup = newGroup;
      }
    }

    return result;
  }

  bool get hasMore => _hasMore;

  /// 切换选择状态（有序 Map）
  void toggleSelection(String assetId) {
    // 使用 LinkedHashMap 保持插入顺序
    final newSelectedAssets = Map<String, MediaAsset>.of(state.selectedAssets);

    if (newSelectedAssets.containsKey(assetId)) {
      newSelectedAssets.remove(assetId);
    } else {
      if (newSelectedAssets.length < state.maxCount) {
        // 从当前 dateGroups 中查找资源
        MediaAsset? asset;
        for (final group in state.dateGroups) {
          for (final a in group.assets) {
            if (a.id == assetId) {
              asset = a;
              break;
            }
          }
          if (asset != null) break;
        }
        if (asset != null) {
          newSelectedAssets[assetId] = asset;
        }
      }
    }

    state = state.copyWith(selectedAssets: newSelectedAssets);
  }

  /// 获取选中的资源列表（按选中顺序，跨相册）
  List<MediaAsset> getSelectedAssets() {
    return state.selectedAssets.values.toList();
  }

  /// 清空选择
  void clearSelection() {
    state = state.copyWith(selectedAssets: {});
  }

  /// 获取当前相册名称
  String get currentAlbumName => state.currentAlbum?.name ?? '全部';

  /// 重置状态
  void reset() {
    _currentPage = 0;
    _hasMore = true;
    _allLoadedAssets = [];
    _mediaService.clearCache();
    state = const MixedMediaPickerState();
  }

  /// 更新最大选择数量（当另一个 Tab 选中数量变化时调用）
  void updateMaxCount(int newMaxCount) {
    if (state.maxCount == newMaxCount) return;

    // 如果当前选中数量超过新的限制，需要移除多余的选择
    final currentSelected = state.selectedAssets;
    if (currentSelected.length > newMaxCount) {
      // 保留前 newMaxCount 个选择
      final trimmedAssets = Map<String, MediaAsset>.fromEntries(
        currentSelected.entries.take(newMaxCount),
      );
      state = state.copyWith(
        maxCount: newMaxCount,
        selectedAssets: trimmedAssets,
      );
    } else {
      state = state.copyWith(maxCount: newMaxCount);
    }
  }

  /// 获取指定相册中已选中的资源数量
  int getSelectedCountInAlbum(String? albumId) {
    return state.getSelectedCountInAlbum(albumId);
  }
}
