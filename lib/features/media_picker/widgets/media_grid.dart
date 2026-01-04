import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:photo_manager/photo_manager.dart';
import '../../../core/theme/app_colors.dart';
import '../models/models.dart';
import 'date_group_header.dart';

/// 缩略图缓存管理器
class ThumbnailCache {
  static final ThumbnailCache _instance = ThumbnailCache._();
  static ThumbnailCache get instance => _instance;

  ThumbnailCache._();

  final Map<String, Uint8List> _cache = {};
  final List<String> _accessOrder = [];
  static const int _maxCacheSize = 200;

  Uint8List? get(String id) {
    final data = _cache[id];
    if (data != null) {
      _accessOrder.remove(id);
      _accessOrder.add(id);
    }
    return data;
  }

  void set(String id, Uint8List data) {
    if (_cache.containsKey(id)) {
      _accessOrder.remove(id);
    }

    while (_cache.length >= _maxCacheSize && _accessOrder.isNotEmpty) {
      final oldestKey = _accessOrder.removeAt(0);
      _cache.remove(oldestKey);
    }

    _cache[id] = data;
    _accessOrder.add(id);
  }

  void clear() {
    _cache.clear();
    _accessOrder.clear();
  }
}

/// 缩略图加载队列
class _ThumbnailLoadQueue {
  static final _ThumbnailLoadQueue _instance = _ThumbnailLoadQueue._();
  static _ThumbnailLoadQueue get instance => _instance;

  _ThumbnailLoadQueue._();

  final List<_LoadTask> _queue = [];
  int _activeCount = 0;
  static const int _maxConcurrent = 4;

  void enqueue(
    String id,
    Future<Uint8List?> Function() loader,
    void Function(Uint8List?) onComplete,
  ) {
    _queue.add(_LoadTask(id: id, loader: loader, onComplete: onComplete));
    _processQueue();
  }

  void _processQueue() {
    while (_activeCount < _maxConcurrent && _queue.isNotEmpty) {
      final task = _queue.removeAt(0);
      _activeCount++;

      task
          .loader()
          .then((data) => task.onComplete(data))
          .catchError((e) => task.onComplete(null))
          .whenComplete(() {
            _activeCount--;
            _processQueue();
          });
    }
  }

  void clear() => _queue.clear();
}

class _LoadTask {
  final String id;
  final Future<Uint8List?> Function() loader;
  final void Function(Uint8List?) onComplete;

  _LoadTask({required this.id, required this.loader, required this.onComplete});
}

/// 媒体网格组件
class MediaGrid extends StatefulWidget {
  final List<DateGroup> dateGroups;
  final Set<String> selectedIds;
  final ValueChanged<String> onItemTap;
  final ValueChanged<DateTime> onGroupSelectAll;
  final bool isVideo;
  final VoidCallback? onLoadMore;
  final bool hasMore;

  const MediaGrid({
    super.key,
    required this.dateGroups,
    required this.selectedIds,
    required this.onItemTap,
    required this.onGroupSelectAll,
    this.isVideo = false,
    this.onLoadMore,
    this.hasMore = false,
  });

  static void clearCache() {
    ThumbnailCache.instance.clear();
    _ThumbnailLoadQueue.instance.clear();
  }

  @override
  State<MediaGrid> createState() => _MediaGridState();
}

class _MediaGridState extends State<MediaGrid> {
  final ScrollController _scrollController = ScrollController();
  bool _isLoadingMore = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!widget.hasMore || widget.onLoadMore == null || _isLoadingMore) return;

    // 提前 1500px 开始预加载，让用户感觉不到加载
    final threshold = _scrollController.position.maxScrollExtent - 1500;
    if (_scrollController.position.pixels >= threshold) {
      _isLoadingMore = true;
      widget.onLoadMore!();
      // 加载完成后才允许下次加载（由 provider 控制）
      Future.delayed(const Duration(milliseconds: 300), () {
        _isLoadingMore = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = 150.h + MediaQuery.of(context).viewPadding.bottom;
    final screenWidth = MediaQuery.of(context).size.width;
    const columns = 4;
    final spacing = 4.w;
    final horizontalPadding = 32.w;
    final itemWidthDp =
        (screenWidth - horizontalPadding - spacing * (columns - 1)) / columns;
    final thumbSizePx = (itemWidthDp * MediaQuery.of(context).devicePixelRatio)
        .round();

    return CustomScrollView(
      controller: _scrollController,
      slivers: [
        for (final group in widget.dateGroups) ...[
          SliverToBoxAdapter(
            child: DateGroupHeader(
              date: group.date,
              isAllSelected: _isGroupAllSelected(group),
              onSelectAll: () => widget.onGroupSelectAll(group.date),
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: 16.w),
            sliver: SliverGrid(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                mainAxisSpacing: 4.w,
                crossAxisSpacing: 4.w,
                childAspectRatio: 1,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final asset = group.assets[index];
                  final isSelected = widget.selectedIds.contains(asset.id);
                  return _MediaGridItem(
                    key: ValueKey(asset.id),
                    asset: asset,
                    isSelected: isSelected,
                    isVideo: widget.isVideo,
                    onTap: () => widget.onItemTap(asset.id),
                    thumbSizePx: thumbSizePx,
                  );
                },
                childCount: group.assets.length,
                // 保持子项状态，避免重建
                addAutomaticKeepAlives: true,
              ),
            ),
          ),
        ],
        if (widget.hasMore)
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 16.h),
              child: const Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
          ),
        SliverToBoxAdapter(child: SizedBox(height: bottomPadding)),
      ],
    );
  }

  bool _isGroupAllSelected(DateGroup group) {
    if (group.assets.isEmpty) return false;
    return group.assets.every((asset) => widget.selectedIds.contains(asset.id));
  }
}

/// 单个媒体项组件
class _MediaGridItem extends StatelessWidget {
  final MediaAsset asset;
  final bool isSelected;
  final bool isVideo;
  final VoidCallback onTap;
  final int thumbSizePx;

  const _MediaGridItem({
    super.key,
    required this.asset,
    required this.isSelected,
    required this.isVideo,
    required this.onTap,
    required this.thumbSizePx,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final primaryBlue = appColors?.primaryBlue ?? const Color(0xFF317EF9);
    final cardBg = appColors?.cardBackground ?? Colors.white;
    final borderColor = appColors?.hintText ?? const Color(0xFFD9D9D9);

    return GestureDetector(
      onTap: onTap,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // 缩略图（带淡入效果）
          _ThumbnailImage(
            entity: asset.entity,
            appColors: appColors,
            thumbSizePx: thumbSizePx,
          ),
          // 选择指示器（更大的圆形按钮）
          Positioned(
            top: 6.r,
            right: 6.r,
            child: Container(
              width: 28.r,
              height: 28.r,
              decoration: BoxDecoration(
                color: isSelected ? primaryBlue : cardBg.withValues(alpha: 0.7),
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? primaryBlue : borderColor,
                  width: 1,
                ),
              ),
              child: isSelected
                  ? Icon(Icons.check, size: 18.r, color: cardBg)
                  : null,
            ),
          ),
          // 视频时长标签
          if (isVideo && asset.duration != null)
            Positioned(
              bottom: 4.r,
              right: 4.r,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(4.r),
                ),
                child: Text(
                  _formatDuration(asset.duration!),
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20.sp,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }
}

/// 缩略图组件（Stack + AnimatedOpacity 淡入效果）
class _ThumbnailImage extends StatefulWidget {
  final AssetEntity entity;
  final AppColors? appColors;
  final int thumbSizePx;

  const _ThumbnailImage({
    required this.entity,
    this.appColors,
    required this.thumbSizePx,
  });

  @override
  State<_ThumbnailImage> createState() => _ThumbnailImageState();
}

class _ThumbnailImageState extends State<_ThumbnailImage> {
  Uint8List? _thumbnailData;
  bool _showImage = false; // 控制淡入动画
  bool _hasError = false;
  bool _isDisposed = false;

  @override
  void initState() {
    super.initState();
    _loadThumbnail();
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }

  Future<void> _loadThumbnail() async {
    // 先检查缓存
    final cacheKey = '${widget.entity.id}_${widget.thumbSizePx}';
    final cached = ThumbnailCache.instance.get(cacheKey);
    if (cached != null) {
      if (!_isDisposed && mounted) {
        // 缓存命中，直接显示不需要动画
        setState(() {
          _thumbnailData = cached;
          _showImage = true;
        });
      }
      return;
    }

    // 加入队列加载
    _ThumbnailLoadQueue.instance.enqueue(cacheKey, () => _loadFromEntity(), (
      data,
    ) {
      if (!_isDisposed && mounted) {
        // 先设置数据（opacity 0）
        setState(() {
          _thumbnailData = data;
          _hasError = data == null;
        });
        // 下一帧触发淡入动画
        if (data != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!_isDisposed && mounted) {
              setState(() => _showImage = true);
            }
          });
        }
      }
    });
  }

  Future<Uint8List?> _loadFromEntity() async {
    try {
      // 请求正方形缩略图，photo_manager 会自动居中裁剪
      final data = await widget.entity.thumbnailDataWithSize(
        ThumbnailSize.square(widget.thumbSizePx),
        format: ThumbnailFormat.jpeg,
        quality: 80,
      );
      if (data != null) {
        final cacheKey = '${widget.entity.id}_${widget.thumbSizePx}';
        ThumbnailCache.instance.set(cacheKey, data);
      }
      return data;
    } catch (e) {
      debugPrint('Thumbnail load error: $e');
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = widget.appColors?.inputBackground ?? Colors.grey[200];

    // 使用 Stack 布局：底层灰色背景 + 顶层图片淡入
    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          // 底层：灰色背景（始终存在，防止白屏间隙）
          Container(color: bgColor),

          // 顶层：图片（带淡入动画）
          if (_hasError)
            Center(
              child: Icon(
                Icons.broken_image_outlined,
                color: widget.appColors?.hintText ?? Colors.grey,
                size: 32.r,
              ),
            )
          else if (_thumbnailData != null)
            AnimatedOpacity(
              opacity: _showImage ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 150),
              child: Image.memory(
                _thumbnailData!,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                filterQuality: FilterQuality.high,
              ),
            ),
        ],
      ),
    );
  }
}
