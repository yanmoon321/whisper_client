/// 媒体服务
///
/// 封装 photo_manager 的媒体访问服务
/// 满足需求 1.3, 4.3, 5.3
library;

import 'package:photo_manager/photo_manager.dart';
import '../../../core/utils/permission_utils.dart';
import '../models/models.dart';

// 导出 PermissionResult 供外部使用
export '../../../core/utils/permission_utils.dart'
    show PermissionResult, AppPermissionStatus;

/// 媒体服务类
///
/// 提供访问设备媒体库的功能：
/// - 请求权限
/// - 获取相册列表
/// - 获取媒体资源
/// - 按日期分组
///
/// 满足需求 1.3, 4.3, 5.3
class MediaService {
  /// 请求媒体库访问权限
  ///
  /// 返回 [PermissionResult] 包含详细的权限状态
  /// 满足需求 1.3, 5.3
  Future<PermissionResult> requestPermissionExtended() async {
    return await PermissionUtils.requestMediaPermission();
  }

  /// 请求媒体库访问权限（简化版，兼容旧代码）
  ///
  /// 返回 true 表示权限已授予，false 表示权限被拒绝
  /// 满足需求 1.3, 5.3
  Future<bool> requestPermission() async {
    final result = await PermissionUtils.requestMediaPermission();
    return result.isGranted;
  }

  /// 获取相册列表（完整版，包含封面和数量）
  ///
  /// [type] 媒体类型（图片/视频）
  /// 返回相册列表，包含封面和资源数量
  /// 满足需求 4.3
  Future<List<Album>> getAlbums(MediaType type) async {
    final RequestType requestType = _mapMediaTypeToRequestType(type);

    // 按创建时间降序排列，最新的在前
    final FilterOptionGroup filterOption = FilterOptionGroup(
      imageOption: const FilterOption(
        sizeConstraint: SizeConstraint(ignoreSize: true),
      ),
      videoOption: const FilterOption(
        sizeConstraint: SizeConstraint(ignoreSize: true),
      ),
      orders: [const OrderOption(type: OrderOptionType.createDate, asc: false)],
    );

    final List<AssetPathEntity> paths = await PhotoManager.getAssetPathList(
      type: requestType,
      hasAll: true,
      filterOption: filterOption,
    );

    final List<Album> albums = [];

    for (final path in paths) {
      final int count = await path.assetCountAsync;
      MediaAsset? coverAsset;

      // 获取封面资源（最新的一张）
      if (count > 0) {
        final List<AssetEntity> coverEntities = await path.getAssetListRange(
          start: 0,
          end: 1,
        );
        if (coverEntities.isNotEmpty) {
          coverAsset = _mapAssetEntityToMediaAsset(coverEntities.first);
        }
      }

      albums.add(
        Album(
          id: path.id,
          name: path.name,
          assetCount: count,
          coverAsset: coverAsset,
          entity: path,
        ),
      );
    }

    return albums;
  }

  /// 获取相册列表（懒加载版，并行获取详情）
  ///
  /// 优化：先返回基本信息，封面和数量并行加载
  Future<List<Album>> getAlbumsLazy(MediaType type) async {
    final RequestType requestType = _mapMediaTypeToRequestType(type);

    final FilterOptionGroup filterOption = FilterOptionGroup(
      imageOption: const FilterOption(
        sizeConstraint: SizeConstraint(ignoreSize: true),
      ),
      videoOption: const FilterOption(
        sizeConstraint: SizeConstraint(ignoreSize: true),
      ),
      orders: [const OrderOption(type: OrderOptionType.createDate, asc: false)],
    );

    final List<AssetPathEntity> paths = await PhotoManager.getAssetPathList(
      type: requestType,
      hasAll: true,
      filterOption: filterOption,
    );

    // 并行获取所有相册的详情
    final futures = paths.map((path) async {
      final int count = await path.assetCountAsync;
      MediaAsset? coverAsset;

      if (count > 0) {
        final coverEntities = await path.getAssetListRange(start: 0, end: 1);
        if (coverEntities.isNotEmpty) {
          coverAsset = _mapAssetEntityToMediaAsset(coverEntities.first);
        }
      }

      return Album(
        id: path.id,
        name: path.name,
        assetCount: count,
        coverAsset: coverAsset,
        entity: path,
      );
    });

    return Future.wait(futures);
  }

  /// 获取指定相册的媒体资源
  ///
  /// [album] 目标相册
  /// [page] 页码（从0开始）
  /// [pageSize] 每页数量
  /// 返回媒体资源列表
  /// 满足需求 1.3, 5.3
  Future<List<MediaAsset>> getAssets(
    Album album, {
    int page = 0,
    int pageSize = 100,
  }) async {
    final int start = page * pageSize;
    final int end = start + pageSize;

    final List<AssetEntity> entities = await album.entity.getAssetListRange(
      start: start,
      end: end,
    );

    return entities.map(_mapAssetEntityToMediaAsset).toList();
  }

  // 缓存 "全部" 相册路径，避免重复查询
  AssetPathEntity? _cachedAllPath;
  MediaType? _cachedType;

  /// 获取所有媒体资源（分页加载）
  ///
  /// [type] 媒体类型（图片/视频）
  /// [page] 页码（从0开始）
  /// [pageSize] 每页数量，默认100
  /// 返回媒体资源列表
  /// 满足需求 1.3, 5.3
  Future<List<MediaAsset>> getAllAssets(
    MediaType type, {
    int page = 0,
    int pageSize = 50,
  }) async {
    // 如果缓存的类型不匹配，清除缓存
    if (_cachedType != type) {
      _cachedAllPath = null;
      _cachedType = type;
    }

    // 使用缓存的路径或重新获取
    if (_cachedAllPath == null) {
      final RequestType requestType = _mapMediaTypeToRequestType(type);

      // 按创建时间降序排列
      final FilterOptionGroup filterOption = FilterOptionGroup(
        imageOption: const FilterOption(
          sizeConstraint: SizeConstraint(ignoreSize: true),
        ),
        videoOption: const FilterOption(
          sizeConstraint: SizeConstraint(ignoreSize: true),
        ),
        orders: [
          const OrderOption(type: OrderOptionType.createDate, asc: false),
        ],
      );

      final List<AssetPathEntity> paths = await PhotoManager.getAssetPathList(
        type: requestType,
        hasAll: true,
        filterOption: filterOption,
      );

      // 找到 "全部" 相册
      for (final path in paths) {
        if (path.isAll) {
          _cachedAllPath = path;
          break;
        }
      }

      if (_cachedAllPath == null && paths.isNotEmpty) {
        _cachedAllPath = paths.first;
      }
    }

    if (_cachedAllPath == null) {
      return [];
    }

    final int start = page * pageSize;
    final int count = await _cachedAllPath!.assetCountAsync;
    final int end = (start + pageSize).clamp(0, count);

    if (start >= count) {
      return [];
    }

    final List<AssetEntity> entities = await _cachedAllPath!.getAssetListRange(
      start: start,
      end: end,
    );

    return entities.map(_mapAssetEntityToMediaAsset).toList();
  }

  // 缓存所有媒体（图片+视频）的相册路径
  AssetPathEntity? _cachedCommonPath;

  /// 获取所有媒体资源（图片+视频混合，分页加载）
  ///
  /// [page] 页码（从0开始）
  /// [pageSize] 每页数量，默认50
  /// 返回媒体资源列表（图片和视频混合）
  Future<List<MediaAsset>> getAllCommonAssets({
    int page = 0,
    int pageSize = 50,
  }) async {
    // 使用缓存的路径或重新获取
    if (_cachedCommonPath == null) {
      // 按创建时间降序排列
      final FilterOptionGroup filterOption = FilterOptionGroup(
        imageOption: const FilterOption(
          sizeConstraint: SizeConstraint(ignoreSize: true),
        ),
        videoOption: const FilterOption(
          sizeConstraint: SizeConstraint(ignoreSize: true),
        ),
        orders: [
          const OrderOption(type: OrderOptionType.createDate, asc: false),
        ],
      );

      final List<AssetPathEntity> paths = await PhotoManager.getAssetPathList(
        type: RequestType.common, // 获取图片和视频
        hasAll: true,
        filterOption: filterOption,
      );

      // 找到 "全部" 相册
      for (final path in paths) {
        if (path.isAll) {
          _cachedCommonPath = path;
          break;
        }
      }

      if (_cachedCommonPath == null && paths.isNotEmpty) {
        _cachedCommonPath = paths.first;
      }
    }

    if (_cachedCommonPath == null) {
      return [];
    }

    final int start = page * pageSize;
    final int count = await _cachedCommonPath!.assetCountAsync;
    final int end = (start + pageSize).clamp(0, count);

    if (start >= count) {
      return [];
    }

    final List<AssetEntity> entities = await _cachedCommonPath!
        .getAssetListRange(start: start, end: end);

    return entities.map(_mapAssetEntityToMediaAsset).toList();
  }

  /// 获取所有相册列表（图片+视频混合）
  Future<List<Album>> getAlbumsCommon() async {
    final FilterOptionGroup filterOption = FilterOptionGroup(
      imageOption: const FilterOption(
        sizeConstraint: SizeConstraint(ignoreSize: true),
      ),
      videoOption: const FilterOption(
        sizeConstraint: SizeConstraint(ignoreSize: true),
      ),
      orders: [const OrderOption(type: OrderOptionType.createDate, asc: false)],
    );

    final List<AssetPathEntity> paths = await PhotoManager.getAssetPathList(
      type: RequestType.common,
      hasAll: true,
      filterOption: filterOption,
    );

    // 并行获取所有相册的详情
    final futures = paths.map((path) async {
      final int count = await path.assetCountAsync;
      MediaAsset? coverAsset;

      if (count > 0) {
        final coverEntities = await path.getAssetListRange(start: 0, end: 1);
        if (coverEntities.isNotEmpty) {
          coverAsset = _mapAssetEntityToMediaAsset(coverEntities.first);
        }
      }

      return Album(
        id: path.id,
        name: path.name,
        assetCount: count,
        coverAsset: coverAsset,
        entity: path,
      );
    });

    return Future.wait(futures);
  }

  /// 清除缓存（切换相册时调用）
  void clearCache() {
    _cachedAllPath = null;
    _cachedType = null;
    _cachedCommonPath = null;
  }

  /// 获取媒体资源总数
  Future<int> getAssetCount(MediaType type) async {
    if (_cachedAllPath != null && _cachedType == type) {
      return await _cachedAllPath!.assetCountAsync;
    }

    final RequestType requestType = _mapMediaTypeToRequestType(type);

    final FilterOptionGroup filterOption = FilterOptionGroup(
      imageOption: const FilterOption(
        sizeConstraint: SizeConstraint(ignoreSize: true),
      ),
      videoOption: const FilterOption(
        sizeConstraint: SizeConstraint(ignoreSize: true),
      ),
      orders: [const OrderOption(type: OrderOptionType.createDate, asc: false)],
    );

    final List<AssetPathEntity> paths = await PhotoManager.getAssetPathList(
      type: requestType,
      hasAll: true,
      filterOption: filterOption,
    );

    AssetPathEntity? allPath;
    for (final path in paths) {
      if (path.isAll) {
        allPath = path;
        break;
      }
    }

    if (allPath == null && paths.isNotEmpty) {
      allPath = paths.first;
    }

    if (allPath == null) {
      return 0;
    }

    return await allPath.assetCountAsync;
  }

  /// 按日期分组媒体资源
  ///
  /// [assets] 媒体资源列表
  /// 返回按日期分组的列表，组按日期降序排列，组内资源按日期降序排列
  /// 满足需求 2.1, 6.1
  List<DateGroup> groupByDate(List<MediaAsset> assets) {
    if (assets.isEmpty) {
      return [];
    }

    // 按日期分组（只取年月日部分）
    final Map<DateTime, List<MediaAsset>> groupMap = {};

    for (final asset in assets) {
      final DateTime dateKey = DateTime(
        asset.createDate.year,
        asset.createDate.month,
        asset.createDate.day,
      );

      groupMap.putIfAbsent(dateKey, () => []);
      groupMap[dateKey]!.add(asset);
    }

    // 对每个组内的资源按创建时间降序排序
    for (final group in groupMap.values) {
      group.sort((a, b) => b.createDate.compareTo(a.createDate));
    }

    // 将 Map 转换为 DateGroup 列表，并按日期降序排序
    final List<DateGroup> dateGroups = groupMap.entries
        .map((entry) => DateGroup(date: entry.key, assets: entry.value))
        .toList();

    // 按日期降序排序（最新的在前）
    dateGroups.sort((a, b) => b.date.compareTo(a.date));

    return dateGroups;
  }

  /// 将 MediaType 映射到 photo_manager 的 RequestType
  RequestType _mapMediaTypeToRequestType(MediaType type) {
    switch (type) {
      case MediaType.image:
        return RequestType.image;
      case MediaType.video:
        return RequestType.video;
    }
  }

  /// 将 AssetEntity 映射到 MediaAsset
  MediaAsset _mapAssetEntityToMediaAsset(AssetEntity entity) {
    return MediaAsset(
      id: entity.id,
      type: entity.type == AssetType.video ? MediaType.video : MediaType.image,
      createDate: entity.createDateTime,
      width: entity.width,
      height: entity.height,
      duration: entity.type == AssetType.video
          ? Duration(seconds: entity.duration)
          : null,
      entity: entity,
    );
  }
}
