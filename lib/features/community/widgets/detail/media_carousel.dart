import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../../core/providers/connection_provider.dart';
import '../../../../core/services/image/image_cache_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/nas_path_utils.dart';
import '../../../../core/widgets/common/nas_cached_image.dart';
import '../../models/post_attachment.dart';

/// 媒体轮播组件
/// 支持图片/视频/文档滑动展示
/// 实现懒加载策略：只加载当前显示的图片，不一次性加载所有附件
/// 实现相邻图片预取：滑动时预取下一张图片
/// 满足需求 13.1, 13.2, 13.3, 13.4, 13.5, 13.6, 13.7, 17.1, 17.2
class MediaCarousel extends HookConsumerWidget {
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

  /// 是否显示内部指示器（设为 false 可在外部自定义指示器位置）
  final bool showIndicator;

  const MediaCarousel({
    super.key,
    required this.items,
    required this.postUsername,
    this.currentIndex = 0,
    this.onIndexChanged,
    this.onItemTap,
    this.storageUuid,
    this.showIndicator = true,
  });

  /// 构建页面指示器（供外部使用）
  static Widget buildIndicator({
    required int itemCount,
    required int currentIndex,
    Color? activeColor,
    Color? inactiveColor,
  }) {
    if (itemCount <= 1) return const SizedBox.shrink();
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(itemCount, (index) {
        final isActive = index == currentIndex;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: EdgeInsets.symmetric(horizontal: 6.w),
          width: 12.w,
          height: 12.w,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isActive
                ? (activeColor ?? Colors.blue)
                : (inactiveColor ?? Colors.grey.withValues(alpha: 0.4)),
          ),
        );
      }),
    );
  }

  String _buildItemsSignature(List<PostAttachment> items) {
    if (items.isEmpty) return 'empty';
    final first = items.first.fullPath;
    final last = items.last.fullPath;
    return '${items.length}:$first:$last';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appColors = AppColors.of(context);
    final itemCount = items.length;
    final externalIndex = currentIndex;
    final maxIndex = itemCount == 0 ? 0 : itemCount - 1;
    final initialIndex = externalIndex.clamp(0, maxIndex);

    final pageController = usePageController(initialPage: initialIndex);
    final isMounted = useIsMounted();
    final currentIndexState = useState<int>(initialIndex);
    final loadedIndicesRef = useRef<Set<int>>({});
    final prefetchKeysRef = useRef<Set<String>>({});
    final itemsSignatureRef = useRef<String>(_buildItemsSignature(items));
    final postUsernameRef = useRef<String>(postUsername);
    final storageUuidRef = useRef<String?>(storageUuid);
    final externalIndexRef = useRef<int>(externalIndex);

    void logMessage(String message) {
      if (kDebugMode) {
        debugPrint('[MediaCarousel] $message');
      }
    }

    void updateLoadedIndices(int index) {
      final loadedIndices = loadedIndicesRef.value;
      loadedIndices.add(index);
      if (index > 0) loadedIndices.add(index - 1);
      if (index < itemCount - 1) loadedIndices.add(index + 1);
    }

    String buildCacheKey(PostAttachment item) {
      // 公共帖子使用绝对路径模式，直接用 fullPath 作为 key
      if (item.isAbsolutePath) {
        return item.fullPath;
      }
      // 本地帖子使用 storageUuid/username/path 格式
      final uuid = item.storageUuid ?? storageUuid ?? '';
      return NasPathUtils.buildKey(
        storageUuid: uuid,
        username: postUsername,
        path: item.fullPath,
      );
    }

    void prefetchAdjacentImages(int index) {
      if (!ImageCacheService.isInitialized) return;

      final cacheService = ImageCacheService.instance;
      final api = ref.read(connectionProvider.notifier).api;
      final keysToPreload = <String>[];

      if (index + 1 < itemCount) {
        final nextItem = items[index + 1];
        if (nextItem.mediaType == MediaType.image) {
          final key = buildCacheKey(nextItem);
          keysToPreload.add(key);
        }
      }

      if (index - 1 >= 0) {
        final prevItem = items[index - 1];
        if (prevItem.mediaType == MediaType.image) {
          final key = buildCacheKey(prevItem);
          keysToPreload.add(key);
        }
      }

      if (keysToPreload.isNotEmpty) {
        logMessage('预取相邻图片: $keysToPreload');
        cacheService.cancelPrefetchBatch(
          prefetchKeysRef.value.toList(growable: false),
          thumbnail: false,
        );
        prefetchKeysRef.value
          ..clear()
          ..addAll(keysToPreload);
        cacheService.prefetch(
          keysToPreload,
          thumbnail: false,
          downloader: (key) => api.downloadByKey(key, thumbnail: false),
        );
      }
    }

    useEffect(() {
      final index = currentIndexState.value;
      updateLoadedIndices(index);
      prefetchAdjacentImages(index);
      return null;
    }, const []);

    useEffect(() {
      final newSignature = _buildItemsSignature(items);
      final signatureChanged =
          newSignature != itemsSignatureRef.value ||
          postUsernameRef.value != postUsername ||
          storageUuidRef.value != storageUuid;

      if (signatureChanged) {
        logMessage(
          'didUpdateWidget: signatureChanged=true oldIndex=${currentIndexState.value} newWidgetCurrent=$externalIndex oldWidgetCurrent=${externalIndexRef.value}',
        );
        itemsSignatureRef.value = newSignature;
        postUsernameRef.value = postUsername;
        storageUuidRef.value = storageUuid;

        if (ImageCacheService.isInitialized) {
          ImageCacheService.instance.cancelPrefetchBatch(
            prefetchKeysRef.value.toList(growable: false),
            thumbnail: false,
          );
        }
        prefetchKeysRef.value.clear();
        loadedIndicesRef.value.clear();

        final maxIdx = itemCount == 0 ? 0 : itemCount - 1;
        final clampedIndex = externalIndex.clamp(0, maxIdx);
        currentIndexState.value = clampedIndex;
        updateLoadedIndices(clampedIndex);

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!isMounted()) return;
          if (pageController.hasClients) {
            pageController.jumpToPage(clampedIndex);
          }
        });

        prefetchAdjacentImages(clampedIndex);
      } else if (externalIndex != externalIndexRef.value) {
        if (externalIndex != currentIndexState.value) {
          logMessage(
            'didUpdateWidget: externalIndexChange oldCurrent=${currentIndexState.value} newWidgetCurrent=$externalIndex',
          );
          currentIndexState.value = externalIndex;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!isMounted()) return;
            if (pageController.hasClients) {
              pageController.jumpToPage(externalIndex);
            }
          });
          updateLoadedIndices(externalIndex);
          prefetchAdjacentImages(externalIndex);
        }
      }

      externalIndexRef.value = externalIndex;

      return null;
    }, [items, postUsername, storageUuid, externalIndex]);

    useEffect(() {
      return () {
        if (ImageCacheService.isInitialized) {
          ImageCacheService.instance.cancelPrefetchBatch(
            prefetchKeysRef.value.toList(growable: false),
            thumbnail: false,
          );
        }
      };
    }, const []);

    if (items.isEmpty) {
      return _buildEmptyState(appColors);
    }

    logMessage(
      'build: items=$itemCount currentIndex=${currentIndexState.value} widget.currentIndex=$externalIndex',
    );
    final displayIndex = currentIndexState.value + 1;
    final totalCount = itemCount;

    final loadedIndices = loadedIndicesRef.value;

    return Stack(
      children: [
        PageView.builder(
          controller: pageController,
          itemCount: itemCount,
          onPageChanged: (index) {
            logMessage(
              'onPageChanged: index=$index oldCurrent=${currentIndexState.value} items=$itemCount',
            );
            currentIndexState.value = index;
            updateLoadedIndices(index);
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!isMounted()) return;
              onIndexChanged?.call(index);
            });

            prefetchAdjacentImages(index);
          },
          itemBuilder: (context, index) {
            final item = items[index];
            final isLoaded = loadedIndices.contains(index);
            return _buildMediaItem(context, item, index, appColors, isLoaded);
          },
        ),
        if (itemCount > 1)
          Positioned(
            top: 16.h,
            right: 16.w,
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 12.h),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(32.r),
              ),
              child: Text(
                '$displayIndex / $totalCount',
                style: TextStyle(fontSize: 26.sp, color: Colors.white),
              ),
            ),
          ),
        if (showIndicator && itemCount > 1)
          Positioned(
            bottom: 32.h,
            left: 0,
            right: 0,
            child: _buildPageIndicator(
              appColors,
              currentIndexState.value,
              itemCount,
            ),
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
    bool isLoaded,
  ) {
    return GestureDetector(
      onTap: () => onItemTap?.call(index, item),
      child: _buildMediaContent(context, item, index, appColors, isLoaded),
    );
  }

  Widget _buildMediaContent(
    BuildContext context,
    PostAttachment item,
    int index,
    AppColors? appColors,
    bool isLoaded,
  ) {
    switch (item.mediaType) {
      case MediaType.image:
        return _buildImageContent(context, item, index, appColors, isLoaded);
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
    bool isLoaded,
  ) {
    final uuid = item.storageUuid ?? storageUuid ?? '';

    if (!isLoaded) {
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

    // 公共帖子使用绝对路径模式
    if (item.isAbsolutePath) {
      return NasCachedImage.absolutePath(
        path: item.fullPath,
        fit: BoxFit.contain,
        width: double.infinity,
        memCacheWidth: targetWidthPx,
        thumbnail: false,
        preferOriginal: true,
        placeholder: (context) =>
            Container(color: appColors?.cardBackground ?? Colors.grey[100]),
        errorWidget: (context, error) =>
            _buildErrorPlaceholder(appColors, Icons.broken_image_outlined),
      );
    }

    return NasCachedImage(
      storageUuid: uuid,
      postUsername: postUsername,
      path: item.fullPath,
      fit: BoxFit.contain, // 保持原始比例，不拉伸
      width: double.infinity,
      // 只限制宽度，让高度自适应，避免拉伸
      memCacheWidth: targetWidthPx,
      thumbnail: false, // 默认使用原图
      preferOriginal: true,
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

  Widget _buildPageIndicator(
    AppColors? appColors,
    int currentIndex,
    int itemCount,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(itemCount, (index) {
        final isActive = index == currentIndex;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: EdgeInsets.symmetric(horizontal: 6.w),
          width: 12.w,
          height: 12.w,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isActive
                ? (appColors?.primaryBlue ?? Colors.blue)
                : Colors.white.withValues(alpha: 0.5),
            boxShadow: isActive
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
        );
      }),
    );
  }
}
