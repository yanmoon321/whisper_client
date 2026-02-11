import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';
import '../../../../core/providers/connection_provider.dart';
import '../../../../core/services/image/image_cache_service.dart';
import '../../models/post_attachment.dart';

/// 全屏图片/视频查看器
///
/// 功能特性：
/// - 使用 photo_view 库实现缩放、滑动切换
/// - 默认显示缩略图
/// - 视频显示播放图标
/// - 快速点击关闭（不影响缩放手势）
class FullscreenImageViewer extends HookConsumerWidget {
  final List<PostAttachment> images;
  final int initialIndex;
  final String postUsername;
  final String? storageUuid;

  const FullscreenImageViewer({
    super.key,
    required this.images,
    required this.postUsername,
    this.initialIndex = 0,
    this.storageUuid,
  });

  static Future<void> show(
    BuildContext context, {
    required List<PostAttachment> images,
    required String postUsername,
    String? storageUuid,
    int initialIndex = 0,
  }) {
    return Navigator.of(context).push(
      PageRouteBuilder(
        opaque: false,
        barrierColor: Colors.black,
        transitionDuration: const Duration(milliseconds: 150),
        reverseTransitionDuration: Duration.zero,
        pageBuilder: (context, animation, secondaryAnimation) {
          return FullscreenImageViewer(
            images: images,
            postUsername: postUsername,
            storageUuid: storageUuid,
            initialIndex: initialIndex,
          );
        },
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pageController = usePageController(initialPage: initialIndex);
    final currentIndex = useState<int>(initialIndex);
    final pointerDownPosition = useRef<Offset?>(null);
    final pointerDownTime = useRef<DateTime?>(null);
    final activePointerCount = useState<int>(0);

    void onPointerDown(PointerDownEvent event) {
      activePointerCount.value = activePointerCount.value + 1;
      pointerDownPosition.value = event.position;
      pointerDownTime.value = DateTime.now();
    }

    void onPointerUp(PointerUpEvent event) {
      final pointerCountBeforeUp = activePointerCount.value;
      final downPosition = pointerDownPosition.value;
      final downTime = pointerDownTime.value;
      if (downPosition == null || downTime == null) {
        if (pointerCountBeforeUp > 0) {
          activePointerCount.value = pointerCountBeforeUp - 1;
        }
        return;
      }

      final distance = (event.position - downPosition).distance;
      final duration = DateTime.now().difference(downTime);

      if (pointerCountBeforeUp == 1 &&
          distance < 20 &&
          duration.inMilliseconds < 200) {
        Navigator.of(context).pop();
      }

      if (pointerCountBeforeUp > 0) {
        activePointerCount.value = pointerCountBeforeUp - 1;
      }
      pointerDownPosition.value = null;
      pointerDownTime.value = null;
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: Colors.black,
        extendBody: true,
        extendBodyBehindAppBar: true,
        body: Stack(
          children: [
            Listener(
              onPointerDown: onPointerDown,
              onPointerUp: onPointerUp,
              child: PhotoViewGallery.builder(
                scrollPhysics: const BouncingScrollPhysics(),
                pageController: pageController,
                itemCount: images.length,
                onPageChanged: (index) {
                  currentIndex.value = index;
                },
                builder: (context, index) {
                  return _buildPhotoViewItem(
                    context: context,
                    ref: ref,
                    image: images[index],
                    index: index,
                  );
                },
                backgroundDecoration: const BoxDecoration(color: Colors.black),
                loadingBuilder: (context, event) => Center(
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 3,
                    value: event == null
                        ? null
                        : event.cumulativeBytesLoaded /
                              (event.expectedTotalBytes ?? 1),
                  ),
                ),
              ),
            ),
            _buildTopBar(context),
          ],
        ),
      ),
    );
  }

  PhotoViewGalleryPageOptions _buildPhotoViewItem({
    required BuildContext context,
    required WidgetRef ref,
    required PostAttachment image,
    required int index,
  }) {
    final uuid = image.storageUuid ?? storageUuid ?? '';
    final api = ref.read(connectionProvider.notifier).api;
    final mediaQuery = MediaQuery.of(context);
    final topPadding = mediaQuery.padding.top;
    final bottomPadding = mediaQuery.padding.bottom;

    // 公共帖子使用绝对路径模式
    final isAbsolutePath = image.isAbsolutePath;

    return PhotoViewGalleryPageOptions.customChild(
      child: _NasPhotoViewChild(
        index: index,
        storageUuid: isAbsolutePath ? '' : uuid,
        postUsername: isAbsolutePath ? '' : postUsername,
        path: image.fullPath,
        api: api,
        topPadding: topPadding,
        bottomPadding: bottomPadding,
        isVideo: image.mediaType == MediaType.video,
        isAbsolutePath: isAbsolutePath,
        onStatusChanged: (_, __) {},
        onRegisterCallback: (_) {},
      ),
      minScale: PhotoViewComputedScale.contained,
      maxScale: PhotoViewComputedScale.covered * 3,
      initialScale: PhotoViewComputedScale.contained,
      basePosition: Alignment.center,
    );
  }

  Widget _buildTopBar(BuildContext context) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
          child: Row(
            children: [
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: Icon(Icons.close, color: Colors.white, size: 48.r),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// NAS 图片加载组件（用于 PhotoView.customChild）
///
/// 功能特性：
/// - 默认加载缩略图
/// - 通过回调通知父组件原图加载状态
/// - 使用 gaplessPlayback 实现无闪烁切换
/// - 视频显示播放图标
class _NasPhotoViewChild extends StatefulWidget {
  final int index;
  final String storageUuid;
  final String postUsername;
  final String path;
  final dynamic api;
  final double topPadding;
  final double bottomPadding;
  final bool isVideo;
  final void Function(bool hasOriginal, bool loading) onStatusChanged;
  final void Function(VoidCallback callback) onRegisterCallback;

  /// 是否使用绝对路径（公共帖子使用）
  final bool isAbsolutePath;

  const _NasPhotoViewChild({
    required this.index,
    required this.storageUuid,
    required this.postUsername,
    required this.path,
    required this.api,
    required this.topPadding,
    required this.bottomPadding,
    required this.onStatusChanged,
    required this.onRegisterCallback,
    this.isVideo = false,
    this.isAbsolutePath = false,
  });

  @override
  State<_NasPhotoViewChild> createState() => _NasPhotoViewChildState();
}

class _NasPhotoViewChildState extends State<_NasPhotoViewChild> {
  bool _isLoading = true;
  String? _error;
  bool _loadingOriginal = false;

  /// 当前显示的图片数据（缩略图或原图）
  Uint8List? _displayData;

  /// 是否已加载原图
  bool _hasOriginal = false;

  /// 请求令牌（用于竞态保护）
  int _requestToken = 0;

  String get _cacheKey {
    // 公共帖子使用绝对路径作为缓存 key
    if (widget.isAbsolutePath) {
      return widget.path;
    }
    // 本地帖子使用 storageUuid/username/path 格式
    final normalizedPath = widget.path.startsWith('/')
        ? widget.path.substring(1)
        : widget.path;
    return '${widget.storageUuid}/${widget.postUsername}/$normalizedPath';
  }

  @override
  void initState() {
    super.initState();
    // 注册加载原图的回调
    widget.onRegisterCallback(_loadOriginal);
    _loadInitial();
  }

  @override
  void didUpdateWidget(_NasPhotoViewChild oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.storageUuid != oldWidget.storageUuid ||
        widget.postUsername != oldWidget.postUsername ||
        widget.path != oldWidget.path) {
      _requestToken++;
      _loadInitial();
    }
  }

  Future<void> _loadInitial() async {
    final token = ++_requestToken;

    setState(() {
      _isLoading = true;
      _error = null;
      _hasOriginal = false;
    });

    try {
      final cacheService = ImageCacheService.instance;

      // 1. 尝试获取原图缓存（不下载）
      final originalData = await cacheService.getOrDownload(
        _cacheKey,
        thumbnail: false,
        downloader: () async => null,
      );

      if (!mounted || token != _requestToken) return;

      if (originalData != null) {
        setState(() {
          _displayData = originalData;
          _hasOriginal = true;
          _isLoading = false;
        });
        widget.onStatusChanged(true, false);
        return;
      }

      // 2. 获取缩略图（如果没缓存则下载）
      final thumbData = await cacheService.getOrDownload(
        _cacheKey,
        thumbnail: true,
        downloader: () => widget.api.downloadNormalFile(
          storageUuid: widget.storageUuid,
          postUsername: widget.postUsername,
          path: widget.path,
          thumbnail: true,
        ),
      );

      if (!mounted || token != _requestToken) return;

      setState(() {
        _displayData = thumbData;
        _hasOriginal = false;
        _isLoading = false;
        _error = thumbData == null ? '图片加载失败' : null;
      });
      widget.onStatusChanged(false, false);
    } catch (e) {
      if (!mounted || token != _requestToken) return;
      setState(() {
        _isLoading = false;
        _error = e.toString();
      });
      widget.onStatusChanged(false, false);
    }
  }

  Future<void> _loadOriginal() async {
    if (_loadingOriginal || _hasOriginal) return;

    setState(() => _loadingOriginal = true);
    widget.onStatusChanged(false, true);

    try {
      final originalData = await ImageCacheService.instance.getOrDownload(
        _cacheKey,
        thumbnail: false,
        downloader: () => widget.api.downloadNormalFile(
          storageUuid: widget.storageUuid,
          postUsername: widget.postUsername,
          path: widget.path,
          thumbnail: false,
        ),
      );

      if (!mounted) return;

      if (originalData != null) {
        setState(() {
          _displayData = originalData;
          _hasOriginal = true;
          _loadingOriginal = false;
        });
        widget.onStatusChanged(true, false);
      } else {
        setState(() => _loadingOriginal = false);
        widget.onStatusChanged(false, false);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loadingOriginal = false);
        widget.onStatusChanged(false, false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3),
      );
    }

    if (_error != null || _displayData == null) {
      return _buildErrorWidget();
    }

    return Stack(
      children: [
        // 图片 - 使用 gaplessPlayback 实现无闪烁切换
        Center(
          child: Padding(
            padding: EdgeInsets.only(
              top: widget.topPadding,
              bottom: widget.bottomPadding,
            ),
            child: Image.memory(
              _displayData!,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.high,
              gaplessPlayback: true,
            ),
          ),
        ),

        // 视频播放图标
        if (widget.isVideo)
          Center(
            child: Container(
              width: 96.r,
              height: 96.r,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.9),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.play_arrow, size: 64.r, color: Colors.black87),
            ),
          ),
      ],
    );
  }

  Widget _buildErrorWidget() {
    return Padding(
      padding: EdgeInsets.only(
        top: widget.topPadding,
        bottom: widget.bottomPadding,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.broken_image_outlined, size: 128.r, color: Colors.white54),
          SizedBox(height: 32.h),
          Text(
            _error ?? '图片加载失败',
            style: TextStyle(fontSize: 28.sp, color: Colors.white54),
          ),
        ],
      ),
    );
  }
}
