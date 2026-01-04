import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';
import '../../../../core/providers/connection_provider.dart';
import '../../../../core/services/image/image_cache_service.dart';
import '../../models/post_attachment.dart';

/// 全屏图片查看器
/// 使用 photo_view 库实现，支持缩放、滑动切换、双击放大
class FullscreenImageViewer extends ConsumerStatefulWidget {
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
        transitionDuration: const Duration(milliseconds: 200),
        reverseTransitionDuration: const Duration(milliseconds: 150),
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
  ConsumerState<FullscreenImageViewer> createState() =>
      _FullscreenImageViewerState();
}

class _FullscreenImageViewerState extends ConsumerState<FullscreenImageViewer> {
  late PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: _currentIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
            // PhotoViewGallery 占满全屏
            PhotoViewGallery.builder(
              scrollPhysics: const BouncingScrollPhysics(),
              pageController: _pageController,
              itemCount: widget.images.length,
              onPageChanged: (index) {
                setState(() => _currentIndex = index);
              },
              builder: (context, index) {
                return _buildPhotoViewItem(widget.images[index]);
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
            // 点击关闭的透明层
            Positioned.fill(
              child: GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                behavior: HitTestBehavior.translucent,
                child: const SizedBox.expand(),
              ),
            ),
            // 顶部栏
            _buildTopBar(),
            // 底部指示器
            if (widget.images.length > 1) _buildBottomIndicator(),
          ],
        ),
      ),
    );
  }

  PhotoViewGalleryPageOptions _buildPhotoViewItem(PostAttachment image) {
    final uuid = image.storageUuid ?? widget.storageUuid ?? '';
    final api = ref.read(connectionProvider.notifier).api;
    final mediaQuery = MediaQuery.of(context);
    final topPadding = mediaQuery.padding.top;
    final bottomPadding = mediaQuery.padding.bottom;

    // 使用 customChild 包装带 padding 的图片
    // 这样默认状态下图片在安全区域内，放大后可以穿过状态栏
    return PhotoViewGalleryPageOptions.customChild(
      child: _NasPhotoViewChild(
        storageUuid: uuid,
        postUsername: widget.postUsername,
        path: image.fullPath,
        api: api,
        topPadding: topPadding,
        bottomPadding: bottomPadding,
      ),
      minScale: PhotoViewComputedScale.contained,
      maxScale: PhotoViewComputedScale.covered * 3,
      initialScale: PhotoViewComputedScale.contained,
      basePosition: Alignment.center,
    );
  }

  Widget _buildTopBar() {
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
              const Spacer(),
              if (widget.images.length > 1)
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 24.w,
                    vertical: 12.h,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(32.r),
                  ),
                  child: Text(
                    '${_currentIndex + 1} / ${widget.images.length}',
                    style: TextStyle(fontSize: 28.sp, color: Colors.white),
                  ),
                ),
              const Spacer(),
              SizedBox(width: 96.w),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomIndicator() {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        child: Container(
          padding: EdgeInsets.symmetric(vertical: 32.h),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(widget.images.length, (index) {
              final isActive = index == _currentIndex;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: EdgeInsets.symmetric(horizontal: 6.w),
                width: isActive ? 32.w : 12.w,
                height: 12.h,
                decoration: BoxDecoration(
                  color: isActive
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(6.r),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

/// NAS 图片加载组件（用于 PhotoView.customChild）
class _NasPhotoViewChild extends StatefulWidget {
  final String storageUuid;
  final String postUsername;
  final String path;
  final dynamic api;
  final double topPadding;
  final double bottomPadding;

  const _NasPhotoViewChild({
    required this.storageUuid,
    required this.postUsername,
    required this.path,
    required this.api,
    required this.topPadding,
    required this.bottomPadding,
  });

  @override
  State<_NasPhotoViewChild> createState() => _NasPhotoViewChildState();
}

class _NasPhotoViewChildState extends State<_NasPhotoViewChild> {
  Uint8List? _imageData;
  bool _isLoading = true;
  Object? _error;

  String get _cacheKey {
    final normalizedPath = widget.path.startsWith('/')
        ? widget.path.substring(1)
        : widget.path;
    return '${widget.storageUuid}/${widget.postUsername}/$normalizedPath';
  }

  @override
  void initState() {
    super.initState();
    _loadImage();
  }

  Future<void> _loadImage() async {
    try {
      final cacheService = ImageCacheService.instance;
      final data = await cacheService.getOrDownload(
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

      if (data != null && data.isNotEmpty) {
        setState(() {
          _imageData = data;
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = Exception('图片加载失败');
          _isLoading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Center(
        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3),
      );
    }

    if (_error != null || _imageData == null) {
      return Padding(
        padding: EdgeInsets.only(
          top: widget.topPadding,
          bottom: widget.bottomPadding,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.broken_image_outlined,
              size: 128.r,
              color: Colors.white54,
            ),
            SizedBox(height: 32.h),
            Text(
              '图片加载失败',
              style: TextStyle(fontSize: 28.sp, color: Colors.white54),
            ),
          ],
        ),
      );
    }

    // 给图片添加安全区域 padding
    // 默认状态下图片在安全区域内，放大后可以穿过状态栏
    return Padding(
      padding: EdgeInsets.only(
        top: widget.topPadding,
        bottom: widget.bottomPadding,
      ),
      child: Image.memory(
        _imageData!,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
      ),
    );
  }
}

/// 自定义 ImageProvider（保留用于其他场景）
class NasImageProvider extends ImageProvider<NasImageProvider> {
  final String storageUuid;
  final String postUsername;
  final String path;
  final dynamic api;

  NasImageProvider({
    required this.storageUuid,
    required this.postUsername,
    required this.path,
    required this.api,
  });

  String get _cacheKey {
    final normalizedPath = path.startsWith('/') ? path.substring(1) : path;
    return '$storageUuid/$postUsername/$normalizedPath';
  }

  @override
  Future<NasImageProvider> obtainKey(ImageConfiguration configuration) {
    return SynchronousFuture<NasImageProvider>(this);
  }

  @override
  ImageStreamCompleter loadImage(
    NasImageProvider key,
    ImageDecoderCallback decode,
  ) {
    return MultiFrameImageStreamCompleter(
      codec: _loadAsync(key, decode),
      scale: 1.0,
      informationCollector: () => <DiagnosticsNode>[
        DiagnosticsProperty<NasImageProvider>('Image provider', this),
      ],
    );
  }

  Future<ui.Codec> _loadAsync(
    NasImageProvider key,
    ImageDecoderCallback decode,
  ) async {
    final cacheService = ImageCacheService.instance;
    final data = await cacheService.getOrDownload(
      _cacheKey,
      thumbnail: false,
      downloader: () => api.downloadNormalFile(
        storageUuid: storageUuid,
        postUsername: postUsername,
        path: path,
        thumbnail: false,
      ),
    );

    if (data == null || data.isEmpty) {
      throw Exception('图片加载失败: $_cacheKey');
    }

    final buffer = await ui.ImmutableBuffer.fromUint8List(data);
    return decode(buffer);
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is NasImageProvider &&
        other.storageUuid == storageUuid &&
        other.postUsername == postUsername &&
        other.path == path;
  }

  @override
  int get hashCode => Object.hash(storageUuid, postUsername, path);

  @override
  String toString() => 'NasImageProvider($_cacheKey)';
}
