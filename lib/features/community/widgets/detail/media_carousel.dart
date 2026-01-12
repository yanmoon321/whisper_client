import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/providers/connection_provider.dart';
import '../../../../core/services/image/image_cache_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/nas_path_utils.dart';
import '../../../../core/widgets/common/nas_cached_image.dart';
import '../../models/post_attachment.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 媒体轮播组件
/// 支持图片/视频/文档滑动展示
/// 实现懒加载策略：只加载当前显示的图片，不一次性加载所有附件
/// 实现相邻图片预取：滑动时预取下一张图片
/// 满足需求 13.1, 13.2, 13.3, 13.4, 13.5, 13.6, 13.7, 17.1, 17.2
class MediaCarousel extends ConsumerStatefulWidget {
  /// 媒体附件列表
  final List<PostAttachment> items;

  /// 当前索引
  final int currentIndex;

  /// 索引变化回调
  final ValueChanged<int>? onIndexChanged;

  /// 点击媒体项回调
  final Function(int index, PostAttachment item)? onItemTap;

  /// 帖子用户名（用于图片下载路径）
  final String postUsername;

  /// 存储空间 UUID（用于图片下载路径，如果附件中没有则使用此值）
  final String? storageUuid;

  const MediaCarousel({
    super.key,
    required this.items,
    required this.postUsername,
    this.currentIndex = 0,
    this.onIndexChanged,
    this.onItemTap,
    this.storageUuid,
  });

  @override
  ConsumerState<MediaCarousel> createState() => _MediaCarouselState();
}

class _MediaCarouselState extends ConsumerState<MediaCarousel> {
  late PageController _pageController;
  late int _currentIndex;

  /// 已加载的图片索引集合（懒加载策略）
  /// 只有在这个集合中的索引才会真正加载图片
  /// Requirements: 17.1
  final Set<int> _loadedIndices = {};

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.currentIndex;
    _pageController = PageController(initialPage: _currentIndex);

    // 初始化时只加载当前图片
    // Requirements: 17.1
    _loadedIndices.add(_currentIndex);

    // 预取相邻图片
    _prefetchAdjacentImages(_currentIndex);
  }

  @override
  void didUpdateWidget(MediaCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.currentIndex != oldWidget.currentIndex) {
      _currentIndex = widget.currentIndex;
      _pageController.jumpToPage(_currentIndex);

      // 确保新索引被加载
      _loadedIndices.add(_currentIndex);
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  /// 预取相邻图片
  ///
  /// 在 PageView 的 onPageChanged 中触发
  /// 滑动到第 N 张时，预取第 N+1 张（和可选的 N-1 张）
  /// Requirements: 17.2
  void _prefetchAdjacentImages(int currentIndex) {
    if (!ImageCacheService.isInitialized) return;

    final cacheService = ImageCacheService.instance;
    final api = ref.read(connectionProvider.notifier).api;
    final keysToPreload = <String>[];

    // 收集需要预取的图片 key
    // 预取下一张（N+1）
    if (currentIndex + 1 < widget.items.length) {
      final nextItem = widget.items[currentIndex + 1];
      if (nextItem.mediaType == MediaType.image) {
        final uuid = nextItem.storageUuid ?? widget.storageUuid ?? '';
        final key = _buildCacheKey(uuid, nextItem.fullPath);
        keysToPreload.add(key);

        // 标记为已加载，这样 PageView 滑动到时可以直接显示
        _loadedIndices.add(currentIndex + 1);
      }
    }

    // 可选：预取上一张（N-1），用户可能往回滑
    if (currentIndex - 1 >= 0) {
      final prevItem = widget.items[currentIndex - 1];
      if (prevItem.mediaType == MediaType.image) {
        final uuid = prevItem.storageUuid ?? widget.storageUuid ?? '';
        final key = _buildCacheKey(uuid, prevItem.fullPath);
        keysToPreload.add(key);

        // 标记为已加载
        _loadedIndices.add(currentIndex - 1);
      }
    }

    // 执行预取
    if (keysToPreload.isNotEmpty) {
      _log('预取相邻图片: $keysToPreload');
      cacheService.prefetch(
        keysToPreload,
        thumbnail: true, // 详情页轮播图使用缩略图
        downloader: (key) => api.downloadByKey(key, thumbnail: true),
      );
    }
  }

  /// 构建缓存 key
  String _buildCacheKey(String storageUuid, String path) {
    return NasPathUtils.buildKey(
      storageUuid: storageUuid,
      username: widget.postUsername,
      path: path,
    );
  }

  /// 日志输出
  void _log(String message) {
    if (kDebugMode) {
      debugPrint('[MediaCarousel] $message');
    }
  }

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    if (widget.items.isEmpty) {
      return _buildEmptyState(appColors);
    }

    return Stack(
      children: [
        // 媒体页面
        PageView.builder(
          controller: _pageController,
          itemCount: widget.items.length,
          onPageChanged: (index) {
            setState(() {
              _currentIndex = index;
              // 标记当前索引为已加载
              _loadedIndices.add(index);
            });
            widget.onIndexChanged?.call(index);

            // 预取相邻图片
            // Requirements: 17.2
            _prefetchAdjacentImages(index);
          },
          itemBuilder: (context, index) {
            final item = widget.items[index];
            return _buildMediaItem(context, item, index, appColors);
          },
        ),
        // 页面指示器
        if (widget.items.length > 1)
          Positioned(
            bottom: 32.h,
            left: 0,
            right: 0,
            child: _buildPageIndicator(appColors),
          ),
      ],
    );
  }

  Widget _buildEmptyState(AppColors? appColors) {
    return Container(
      height: 400.h,
      color: appColors?.cardBackground,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.image_not_supported_outlined,
              size: 96.r,
              color: appColors?.secondaryIconColor,
            ),
            SizedBox(height: 16.h),
            Text(
              '暂无媒体',
              style: TextStyle(fontSize: 28.sp, color: appColors?.hintText),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMediaItem(
    BuildContext context,
    PostAttachment item,
    int index,
    AppColors? appColors,
  ) {
    return GestureDetector(
      onTap: () => widget.onItemTap?.call(index, item),
      child: _buildMediaContent(context, item, index, appColors),
    );
  }

  Widget _buildMediaContent(
    BuildContext context,
    PostAttachment item,
    int index,
    AppColors? appColors,
  ) {
    switch (item.mediaType) {
      case MediaType.image:
        return _buildImageContent(context, item, index, appColors);
      case MediaType.video:
        return _buildVideoContent(item, appColors);
      case MediaType.audio:
        return _buildAudioContent(item, appColors);
      case MediaType.document:
        return _buildDocumentContent(item, appColors);
    }
  }

  Widget _buildImageContent(
    BuildContext context,
    PostAttachment item,
    int index,
    AppColors? appColors,
  ) {
    // 获取 storageUuid：优先使用附件自带的，否则使用传入的
    final uuid = item.storageUuid ?? widget.storageUuid ?? '';

    // 懒加载策略：只有在 _loadedIndices 中的索引才真正加载图片
    // Requirements: 17.1
    if (!_loadedIndices.contains(index)) {
      // 未加载的图片显示占位符
      return Container(
        color: appColors?.cardBackground ?? Colors.grey[100],
        child: Center(
          child: Icon(
            Icons.image_outlined,
            size: 64.r,
            color: appColors?.secondaryIconColor,
          ),
        ),
      );
    }

    // 计算目标解码尺寸，限制内存占用
    // 使用屏幕宽度和显示区域高度计算，限制最大 2048 像素
    final mediaQuery = MediaQuery.of(context);
    final dpr = mediaQuery.devicePixelRatio;
    final targetWidthPx = (mediaQuery.size.width * dpr).round().clamp(1, 2048);

    return NasCachedImage(
      storageUuid: uuid,
      postUsername: widget.postUsername,
      path: item.fullPath,
      fit: BoxFit.contain, // 保持原始比例，不拉伸
      width: double.infinity,
      // 只限制宽度，让高度自适应，避免拉伸
      memCacheWidth: targetWidthPx,
      thumbnail: true, // 详情页轮播图默认显示缩略图，点击全屏查看器可查看原图
      // 使用简单的灰色背景作为占位，避免闪烁
      placeholder: (context) =>
          Container(color: appColors?.cardBackground ?? Colors.grey[100]),
      errorWidget: (context, error) =>
          _buildErrorPlaceholder(appColors, Icons.broken_image_outlined),
    );
  }

  Widget _buildVideoContent(PostAttachment item, AppColors? appColors) {
    return Container(
      color: Colors.black,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // 视频缩略图（如果有的话）
          Icon(
            Icons.video_library_outlined,
            size: 128.r,
            color: Colors.white54,
          ),
          // 播放按钮
          Container(
            padding: EdgeInsets.all(32.r),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.5),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.play_arrow, size: 96.r, color: Colors.white),
          ),
          // 文件名
          Positioned(
            bottom: 32.h,
            left: 32.w,
            right: 32.w,
            child: Text(
              item.fileName,
              style: TextStyle(fontSize: 24.sp, color: Colors.white70),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAudioContent(PostAttachment item, AppColors? appColors) {
    return Container(
      color: appColors?.cardBackground,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.audiotrack_outlined,
            size: 128.r,
            color: appColors?.primaryBlue,
          ),
          SizedBox(height: 32.h),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 48.w),
            child: Text(
              item.fileName,
              style: TextStyle(
                fontSize: 28.sp,
                color: appColors?.defaultTextColor,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          SizedBox(height: 16.h),
          Text(
            '点击播放',
            style: TextStyle(fontSize: 24.sp, color: appColors?.hintText),
          ),
        ],
      ),
    );
  }

  Widget _buildDocumentContent(PostAttachment item, AppColors? appColors) {
    return Container(
      color: appColors?.cardBackground,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            _getDocumentIcon(item.fileName),
            size: 128.r,
            color: appColors?.primaryBlue,
          ),
          SizedBox(height: 32.h),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 48.w),
            child: Text(
              item.fileName,
              style: TextStyle(
                fontSize: 28.sp,
                color: appColors?.defaultTextColor,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          SizedBox(height: 16.h),
          Text(
            '点击查看',
            style: TextStyle(fontSize: 24.sp, color: appColors?.hintText),
          ),
        ],
      ),
    );
  }

  IconData _getDocumentIcon(String fileName) {
    final ext = fileName.toLowerCase().split('.').last;
    switch (ext) {
      case 'pdf':
        return Icons.picture_as_pdf_outlined;
      case 'doc':
      case 'docx':
        return Icons.description_outlined;
      case 'xls':
      case 'xlsx':
        return Icons.table_chart_outlined;
      case 'ppt':
      case 'pptx':
        return Icons.slideshow_outlined;
      case 'txt':
        return Icons.text_snippet_outlined;
      case 'zip':
      case 'rar':
      case '7z':
        return Icons.folder_zip_outlined;
      default:
        return Icons.insert_drive_file_outlined;
    }
  }

  Widget _buildErrorPlaceholder(AppColors? appColors, IconData icon) {
    return Container(
      color: appColors?.cardBackground,
      child: Center(
        child: Icon(icon, size: 96.r, color: appColors?.secondaryIconColor),
      ),
    );
  }

  Widget _buildPageIndicator(AppColors? appColors) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(widget.items.length, (index) {
        final isActive = index == _currentIndex;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: EdgeInsets.symmetric(horizontal: 6.w),
          width: isActive ? 32.w : 12.w,
          height: 12.h,
          decoration: BoxDecoration(
            color: isActive
                ? appColors?.primaryBlue
                : Colors.white.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(6.r),
          ),
        );
      }),
    );
  }
}
