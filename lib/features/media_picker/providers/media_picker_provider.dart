/// 媒体选择器状态管理器
///
/// 统一管理媒体选择的所有状态
/// 满足需求 1.5, 2.5, 2.6, 3.2, 3.3, 3.4, 3.5, 4.4, 4.5
library;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import 'media_picker_state.dart';
import '../services/media_service.dart';

export 'media_picker_state.dart';

/// MediaService Provider
final mediaServiceProvider = Provider<MediaService>((ref) {
  return MediaService();
});

/// 图片选择器 Provider
///
/// 用于图片选择页面的状态管理
final photoPickerProvider =
    NotifierProvider<MediaPickerNotifier, MediaPickerState>(() {
      return MediaPickerNotifier(MediaType.image);
    });

/// 视频选择器 Provider
///
/// 用于视频选择页面的状态管理
final videoPickerProvider =
    NotifierProvider<MediaPickerNotifier, MediaPickerState>(() {
      return MediaPickerNotifier(MediaType.video);
    });

/// 媒体选择器状态管理器
///
/// 实现以下功能：
/// - loadAlbums: 加载相册列表
/// - selectAlbum: 切换相册
/// - loadAssets: 加载媒体资源
/// - toggleSelection: 切换单个选择
/// - toggleGroupSelection: 日期组全选/取消
/// - toggleSelectAll: 全局全选/取消
/// - getSelectedAssets: 获取选中的资源
///
/// 满足需求 1.5, 2.5, 2.6, 3.2, 3.3, 3.4, 3.5, 4.4, 4.5
class MediaPickerNotifier extends Notifier<MediaPickerState> {
  final MediaType _mediaType;

  MediaPickerNotifier(this._mediaType);

  MediaService get _mediaService => ref.read(mediaServiceProvider);

  @override
  MediaPickerState build() {
    return const MediaPickerState();
  }

  /// 加载相册列表和首页数据（并行加载）
  ///
  /// 优化：首页数据和相册列表并行加载，不互相等待
  /// 满足需求 4.3, 4.4
  Future<void> loadAlbums() async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      // 请求权限（使用统一的权限工具类）
      final permissionResult = await _mediaService.requestPermissionExtended();
      if (!permissionResult.isGranted) {
        final errorMsg = permissionResult.needOpenSettings
            ? '需要相册访问权限，请在设置中开启'
            : '需要相册访问权限';
        state = state.copyWith(isLoading: false, error: errorMsg);
        return;
      }

      await _loadAlbumsInternal();
    } catch (e) {
      debugPrint('[MediaPickerNotifier] loadAlbums error: $e');
      state = state.copyWith(isLoading: false, error: '加载相册失败: $e');
    }
  }

  /// 加载相册列表（不检查权限，由调用方负责权限检查）
  ///
  /// 用于页面级别已经处理过权限的场景
  Future<void> loadAlbumsWithoutPermissionCheck() async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      await _loadAlbumsInternal();
    } catch (e) {
      debugPrint(
        '[MediaPickerNotifier] loadAlbumsWithoutPermissionCheck error: $e',
      );
      state = state.copyWith(isLoading: false, error: '加载相册失败: $e');
    }
  }

  /// 内部加载相册逻辑
  Future<void> _loadAlbumsInternal() async {
    // 并行加载：首页数据和相册列表同时进行
    final assetsFuture = _loadFirstPageAssets();
    final albumsFuture = _mediaService.getAlbumsLazy(_mediaType);

    // 等待首页数据（优先显示）
    await assetsFuture;

    // 相册列表在后台加载完成后更新
    albumsFuture.then((albums) {
      state = state.copyWith(albums: albums);
      debugPrint('[MediaPickerNotifier] loadAlbums: count=${albums.length}');
    });
  }

  /// 加载首页数据
  Future<void> _loadFirstPageAssets() async {
    _currentPage = 0;
    _hasMore = true;
    _allLoadedAssets = [];

    final assets = await _mediaService.getAllAssets(
      _mediaType,
      page: 0,
      pageSize: _pageSize,
    );

    _allLoadedAssets = assets;
    _hasMore = assets.length >= _pageSize;

    final dateGroups = _mediaService.groupByDate(_allLoadedAssets);
    state = state.copyWith(dateGroups: dateGroups, isLoading: false);

    debugPrint(
      '[MediaPickerNotifier] _loadFirstPageAssets: assets=${assets.length}, groups=${dateGroups.length}',
    );
  }

  /// 切换相册
  ///
  /// [album] 要切换到的相册，null 表示 "全部"
  /// 切换相册时保留已选中的资源，不清空选择
  /// 满足需求 4.4, 4.5
  Future<void> selectAlbum(Album? album) async {
    if (state.currentAlbum?.id == album?.id) return;

    // 清除缓存
    _mediaService.clearCache();

    // 切换相册时不清空 selectedAssets，保留跨相册选择
    state = state.copyWith(currentAlbum: album, isLoading: true, error: null);

    debugPrint('[MediaPickerNotifier] selectAlbum: ${album?.name ?? "全部"}');

    await loadAssets();
  }

  // 分页相关
  int _currentPage = 0;
  bool _hasMore = true;
  bool _isLoadingMore = false; // 防止并发加载
  List<MediaAsset> _allLoadedAssets = [];
  static const int _pageSize = 50; // 减小每页数量

  /// 加载媒体资源（首次加载）
  ///
  /// 根据当前选中的相册加载资源，并按日期分组
  /// 满足需求 1.3, 2.1, 5.3, 6.1
  Future<void> loadAssets() async {
    // 重置分页状态
    _currentPage = 0;
    _hasMore = true;
    _allLoadedAssets = [];

    state = state.copyWith(isLoading: true, error: null, dateGroups: []);

    try {
      List<MediaAsset> assets;

      if (state.currentAlbum == null) {
        // 加载所有资源（分页）
        assets = await _mediaService.getAllAssets(
          _mediaType,
          page: _currentPage,
          pageSize: _pageSize,
        );
      } else {
        // 加载指定相册的资源（分页）
        assets = await _mediaService.getAssets(
          state.currentAlbum!,
          page: _currentPage,
          pageSize: _pageSize,
        );
      }

      _allLoadedAssets = assets;
      _hasMore = assets.length >= _pageSize;

      // 按日期分组
      final dateGroups = _mediaService.groupByDate(_allLoadedAssets);

      state = state.copyWith(dateGroups: dateGroups, isLoading: false);

      debugPrint(
        '[MediaPickerNotifier] loadAssets: assets=${assets.length}, groups=${dateGroups.length}, hasMore=$_hasMore',
      );
    } catch (e) {
      debugPrint('[MediaPickerNotifier] loadAssets error: $e');
      state = state.copyWith(isLoading: false, error: '加载媒体失败: $e');
    }
  }

  /// 加载更多媒体资源
  Future<void> loadMoreAssets() async {
    // 并发保护：防止重复加载
    if (!_hasMore || state.isLoading || _isLoadingMore) return;

    _isLoadingMore = true;
    _currentPage++;

    try {
      List<MediaAsset> assets;

      if (state.currentAlbum == null) {
        assets = await _mediaService.getAllAssets(
          _mediaType,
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

      // 增量更新分组，而不是全量重排
      final newDateGroups = _mergeNewAssets(assets);

      state = state.copyWith(dateGroups: newDateGroups);

      debugPrint(
        '[MediaPickerNotifier] loadMoreAssets: page=$_currentPage, newAssets=${assets.length}, total=${_allLoadedAssets.length}',
      );
    } catch (e) {
      debugPrint('[MediaPickerNotifier] loadMoreAssets error: $e');
      _currentPage--; // 回退页码
    } finally {
      _isLoadingMore = false;
    }
  }

  /// 增量合并新资源到现有分组（只追加到末尾，不重排）
  ///
  /// 由于数据已按时间降序加载，新数据一定比现有数据更旧，
  /// 所以只需要追加到末尾，不需要重新排序
  List<DateGroup> _mergeNewAssets(List<MediaAsset> newAssets) {
    if (newAssets.isEmpty) return state.dateGroups;

    // 复制现有分组列表
    final result = List<DateGroup>.from(state.dateGroups);

    // 获取最后一个分组的日期（如果有的话）
    DateGroup? lastGroup = result.isNotEmpty ? result.last : null;

    for (final asset in newAssets) {
      final dateKey = DateTime(
        asset.createDate.year,
        asset.createDate.month,
        asset.createDate.day,
      );

      // 检查是否属于最后一个分组
      if (lastGroup != null && lastGroup.date == dateKey) {
        // 追加到最后一个分组
        final updatedAssets = [...lastGroup.assets, asset];
        result[result.length - 1] = DateGroup(
          date: dateKey,
          assets: updatedAssets,
        );
        lastGroup = result.last;
      } else {
        // 创建新分组并追加到末尾
        final newGroup = DateGroup(date: dateKey, assets: [asset]);
        result.add(newGroup);
        lastGroup = newGroup;
      }
    }

    return result;
  }

  /// 是否还有更多数据
  bool get hasMore => _hasMore;

  /// 切换单个资源的选择状态
  ///
  /// [assetId] 资源 ID
  /// 满足需求 1.5, 5.5
  void toggleSelection(String assetId) {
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

    final newSelectedAssets = Map<String, MediaAsset>.from(
      state.selectedAssets,
    );

    if (newSelectedAssets.containsKey(assetId)) {
      newSelectedAssets.remove(assetId);
    } else if (asset != null) {
      newSelectedAssets[assetId] = asset;
    }

    state = state.copyWith(selectedAssets: newSelectedAssets);

    debugPrint(
      '[MediaPickerNotifier] toggleSelection: $assetId, selected=${newSelectedAssets.length}',
    );
  }

  /// 切换日期组的全选状态
  ///
  /// [date] 日期组的日期
  /// 如果组内所有资源都已选中，则取消全选；否则全选该组
  /// 满足需求 2.5, 2.6, 6.5, 6.6
  void toggleGroupSelection(DateTime date) {
    // 找到对应的日期组
    final group = state.dateGroups.firstWhere(
      (g) =>
          g.date.year == date.year &&
          g.date.month == date.month &&
          g.date.day == date.day,
      orElse: () => DateGroup(date: DateTime(1970), assets: const []),
    );

    if (group.assets.isEmpty) return;

    final groupAssetIds = group.assets.map((a) => a.id).toSet();
    final newSelectedAssets = Map<String, MediaAsset>.from(
      state.selectedAssets,
    );

    // 检查是否所有资源都已选中
    final allSelected = groupAssetIds.every(
      (id) => state.selectedIds.contains(id),
    );

    if (allSelected) {
      // 取消选中该组所有资源
      for (final id in groupAssetIds) {
        newSelectedAssets.remove(id);
      }
    } else {
      // 选中该组所有资源
      for (final asset in group.assets) {
        newSelectedAssets[asset.id] = asset;
      }
    }

    state = state.copyWith(selectedAssets: newSelectedAssets);

    debugPrint(
      '[MediaPickerNotifier] toggleGroupSelection: $date, allSelected=$allSelected, selected=${newSelectedAssets.length}',
    );
  }

  /// 切换全局全选状态
  ///
  /// 如果当前视图中所有资源都已选中，则取消全选；否则全选
  /// 满足需求 3.2, 3.3, 3.4, 3.5, 7.2, 7.3
  void toggleSelectAll() {
    // 获取当前视图中所有资源
    final allAssets = <String, MediaAsset>{};
    for (final group in state.dateGroups) {
      for (final asset in group.assets) {
        allAssets[asset.id] = asset;
      }
    }

    if (allAssets.isEmpty) return;

    // 检查是否所有资源都已选中
    final allSelected = allAssets.keys.every(
      (id) => state.selectedIds.contains(id),
    );

    Map<String, MediaAsset> newSelectedAssets;
    if (allSelected) {
      // 取消全选：移除当前视图中的所有资源，保留其他相册的选择
      newSelectedAssets = Map<String, MediaAsset>.from(state.selectedAssets);
      for (final id in allAssets.keys) {
        newSelectedAssets.remove(id);
      }
    } else {
      // 全选：添加当前视图中的所有资源
      newSelectedAssets = Map<String, MediaAsset>.from(state.selectedAssets);
      newSelectedAssets.addAll(allAssets);
    }

    state = state.copyWith(selectedAssets: newSelectedAssets);

    debugPrint(
      '[MediaPickerNotifier] toggleSelectAll: allSelected=$allSelected, selected=${newSelectedAssets.length}',
    );
  }

  /// 获取选中的资源列表
  ///
  /// 返回所有选中的 MediaAsset 对象（跨相册）
  List<MediaAsset> getSelectedAssets() {
    return state.selectedAssets.values.toList();
  }

  /// 检查资源是否被选中
  bool isSelected(String assetId) {
    return state.selectedIds.contains(assetId);
  }

  /// 检查日期组是否全部选中
  bool isGroupAllSelected(DateTime date) {
    final group = state.dateGroups.firstWhere(
      (g) =>
          g.date.year == date.year &&
          g.date.month == date.month &&
          g.date.day == date.day,
      orElse: () => DateGroup(date: DateTime(1970), assets: const []),
    );

    if (group.assets.isEmpty) return false;

    return group.assets.every((a) => state.selectedIds.contains(a.id));
  }

  /// 检查是否全部选中
  bool get isAllSelected {
    if (state.dateGroups.isEmpty) return false;

    for (final group in state.dateGroups) {
      for (final asset in group.assets) {
        if (!state.selectedIds.contains(asset.id)) {
          return false;
        }
      }
    }
    return true;
  }

  /// 获取当前相册名称
  String get currentAlbumName {
    return state.currentAlbum?.name ?? '全部';
  }

  /// 清空选择
  void clearSelection() {
    state = state.copyWith(selectedAssets: {});
    debugPrint('[MediaPickerNotifier] clearSelection');
  }

  /// 重置所有状态
  ///
  /// 在页面打开时调用，确保每次进入页面都是干净的状态
  void reset() {
    _currentPage = 0;
    _hasMore = true;
    _allLoadedAssets = [];
    _mediaService.clearCache();
    state = const MediaPickerState();
    debugPrint('[MediaPickerNotifier] reset');
  }

  /// 获取指定相册中已选中的资源数量
  ///
  /// [albumId] 相册 ID，null 表示 "全部" 相册
  int getSelectedCountInAlbum(String? albumId) {
    return state.getSelectedCountInAlbum(albumId);
  }
}
