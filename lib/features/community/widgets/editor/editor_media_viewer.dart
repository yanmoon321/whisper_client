import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';
import '../../../../core/providers/connection_provider.dart';
import '../../../../core/services/image/image_cache_service.dart';
import '../../models/post_attachment.dart';

/// 编辑器专用全屏媒体查看器
///
/// 功能特性：
/// - 设置封面功能
/// - 左右滑动切换媒体
/// - 快速点击关闭（不影响缩放手势）
class EditorMediaViewer extends ConsumerStatefulWidget {
  /// 媒体列表
  final List<PostAttachment> mediaItems;

  /// 初始索引
  final int initialIndex;

  /// 当前封面索引
  final int? coverIndex;

  /// 用户名（用于下载图片）
  final String postUsername;

  /// 存储空间UUID
  final String? storageUuid;

  /// 设置封面回调
  final Function(int index) onSetCover;

  const EditorMediaViewer({
    super.key,
    required this.mediaItems,
    required this.initialIndex,
    this.coverIndex,
    required this.postUsername,
    this.storageUuid,
    required this.onSetCover,
  });

  /// 显示查看器（使用透明路由支持下滑透明效果）
  static Future<void> show(
    BuildContext context, {
    required List<PostAttachment> mediaItems,
    required int initialIndex,
    int? coverIndex,
    required String postUsername,
    String? storageUuid,
    required Function(int index) onSetCover,
  }) {
    return Navigator.of(context).push(
      PageRouteBuilder(
        opaque: false,
        barrierColor: Colors.black,
        transitionDuration: const Duration(milliseconds: 150),
        reverseTransitionDuration: Duration.zero,
        pageBuilder: (context, animation, secondaryAnimation) {
          return EditorMediaViewer(
            mediaItems: mediaItems,
            initialIndex: initialIndex,
            coverIndex: coverIndex,
            postUsername: postUsername,
            storageUuid: storageUuid,
            onSetCover: onSetCover,
          );
        },
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  @override
  ConsumerState<EditorMediaViewer> createState() => _EditorMediaViewerState();
}

class _EditorMediaViewerState extends ConsumerState<EditorMediaViewer> {
  late PageController _pageController;
  late int _currentIndex;

  // 快速点击检测
  Offset? _pointerDownPosition;
  DateTime? _pointerDownTime;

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

  /// 处理 pointer down 事件
  void _onPointerDown(PointerDownEvent event) {
    _pointerDownPosition = event.position;
    _pointerDownTime = DateTime.now();
  }

  /// 处理 pointer up 事件，检测是否为快速点击
  void _onPointerUp(PointerUpEvent event) {
    if (_pointerDownPosition == null || _pointerDownTime == null) return;

    final distance = (event.position - _pointerDownPosition!).distance;
    final duration = DateTime.now().difference(_pointerDownTime!);

    // 快速点击判定：移动距离 < 20 像素，按下时间 < 200ms
    // 长按（> 300ms）不触发关闭，为以后添加长按功能做准备
    if (distance < 20 && duration.inMilliseconds < 200) {
      Navigator.of(context).pop();
    }

    _pointerDownPosition = null;
    _pointerDownTime = null;
  }

  @override
  Widget build(BuildContext context) {
    final isCover = widget.coverIndex == _currentIndex;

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
            // 使用 Listener 捕获原始 pointer 事件，实现快速点击关闭
            Listener(
              onPointerDown: _onPointerDown,
              onPointerUp: _onPointerUp,
              child: PhotoViewGallery.builder(
                scrollPhysics: const BouncingScrollPhysics(),
                pageController: _pageController,
                itemCount: widget.mediaItems.length,
                onPageChanged: (index) {
                  setState(() => _currentIndex = index);
                },
                builder: (context, index) {
                  return _buildPhotoViewItem(index, widget.mediaItems[index]);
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
            // 顶部栏
            Positioned(top: 0, left: 0, right: 0, child: _buildTopBarContent()),
            // 底部指示器
            if (widget.mediaItems.length > 1) _buildBottomIndicator(),
            // 设为封面按钮（非封面时显示）
            if (!isCover) _buildSetCoverButton(),
          ],
        ),
      ),
    );
  }

  PhotoViewGalleryPageOptions _buildPhotoViewItem(
    int index,
    PostAttachment media,
  ) {
    final uuid = media.storageUuid ?? widget.storageUuid ?? '';
    final api = ref.read(connectionProvider.notifier).api;
    final mediaQuery = MediaQuery.of(context);
    final topPadding = mediaQuery.padding.top;
    final bottomPadding = mediaQuery.padding.bottom;

    return PhotoViewGalleryPageOptions.customChild(
      child: _EditorPhotoViewChild(
        storageUuid: uuid,
        postUsername: widget.postUsername,
        path: media.fullPath,
        api: api,
        topPadding: topPadding,
        bottomPadding: bottomPadding,
        thumbnailData: media.thumbnailData,
        localFilePath: media.localFilePath,
        isVideo: media.mediaType == MediaType.video,
      ),
      minScale: PhotoViewComputedScale.contained,
      maxScale: PhotoViewComputedScale.covered * 3,
      initialScale: PhotoViewComputedScale.contained,
      basePosition: Alignment.center,
    );
  }

  Widget _buildTopBarContent() {
    return SafeArea(
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
        child: Row(
          children: [
            IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: Icon(Icons.close, color: Colors.white, size: 48.r),
            ),
            const Spacer(),
            if (widget.mediaItems.length > 1)
              Container(
                padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 12.h),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(32.r),
                ),
                child: Text(
                  '${_currentIndex + 1} / ${widget.mediaItems.length}',
                  style: TextStyle(fontSize: 28.sp, color: Colors.white),
                ),
              ),
            const Spacer(),
            SizedBox(width: 96.w),
          ],
        ),
      ),
    );
  }

  /// 构建底部指示器（与其他查看器一致的圆点样式）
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
            children: List.generate(widget.mediaItems.length, (index) {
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

  /// 构建"设为封面"按钮（与"查看原图"按钮样式一致）
  Widget _buildSetCoverButton() {
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    return Positioned(
      bottom: bottomPadding + 120.h,
      left: 0,
      right: 0,
      child: Center(
        child: GestureDetector(
          onTap: () {
            widget.onSetCover(_currentIndex);
            Navigator.of(context).pop();
          },
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 16.h),
            decoration: BoxDecoration(
              color: Colors.black54,
              borderRadius: BorderRadius.circular(48.r),
              border: Border.all(color: Colors.white54),
            ),
            child: Text(
              '设为封面',
              style: TextStyle(color: Colors.white, fontSize: 28.sp),
            ),
          ),
        ),
      ),
    );
  }
}

/// 编辑器图片加载组件
class _EditorPhotoViewChild extends StatefulWidget {
  final String storageUuid;
  final String postUsername;
  final String path;
  final dynamic api;
  final double topPadding;
  final double bottomPadding;
  final Uint8List? thumbnailData;
  final String? localFilePath;
  final bool isVideo;

  const _EditorPhotoViewChild({
    required this.storageUuid,
    required this.postUsername,
    required this.path,
    required this.api,
    required this.topPadding,
    required this.bottomPadding,
    this.thumbnailData,
    this.localFilePath,
    this.isVideo = false,
  });

  @override
  State<_EditorPhotoViewChild> createState() => _EditorPhotoViewChildState();
}

class _EditorPhotoViewChildState extends State<_EditorPhotoViewChild> {
  bool _isLoading = true;
  Object? _error;
  int _requestToken = 0;

  String get _cacheKey {
    final normalizedPath = widget.path.startsWith('/')
        ? widget.path.substring(1)
        : widget.path;
    return '${widget.storageUuid}/${widget.postUsername}/$normalizedPath';
  }

  @override
  void initState() {
    super.initState();
    // 如果有缩略图数据或本地文件路径，直接使用
    if ((widget.thumbnailData != null && widget.thumbnailData!.isNotEmpty) ||
        (widget.localFilePath != null && widget.localFilePath!.isNotEmpty)) {
      _isLoading = false;
    } else {
      _loadImage();
    }
  }

  @override
  void didUpdateWidget(_EditorPhotoViewChild oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.path != oldWidget.path) {
      _requestToken++;
      if ((widget.thumbnailData != null && widget.thumbnailData!.isNotEmpty) ||
          (widget.localFilePath != null && widget.localFilePath!.isNotEmpty)) {
        setState(() => _isLoading = false);
      } else {
        _loadImage();
      }
    }
  }

  Future<void> _loadImage() async {
    if (widget.localFilePath != null && widget.localFilePath!.isNotEmpty)
      return;

    final token = ++_requestToken;
    final keyAtStart = _cacheKey;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final cacheService = ImageCacheService.instance;
      final data = await cacheService.getOrDownload(
        keyAtStart,
        thumbnail: false,
        downloader: () => widget.api.downloadNormalFile(
          storageUuid: widget.storageUuid,
          postUsername: widget.postUsername,
          path: widget.path,
          thumbnail: false,
        ),
      );

      if (!mounted) return;
      if (token != _requestToken) return;

      if (data != null && data.isNotEmpty) {
        setState(() => _isLoading = false);
      } else {
        setState(() {
          _error = Exception('图片加载失败');
          _isLoading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      if (token != _requestToken) return;
      setState(() {
        _error = e;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // 优先使用已有的缩略图数据
    final imageData =
        widget.thumbnailData ??
        ImageCacheService.instance.getFromMemoryCacheSync(
          _cacheKey,
          thumbnail: false,
        );

    if (_isLoading && imageData == null && widget.localFilePath == null) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3),
      );
    }

    if (_error != null && imageData == null && widget.localFilePath == null) {
      return _buildErrorWidget();
    }

    if (imageData == null && widget.localFilePath == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadImage();
      });
      return const Center(
        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3),
      );
    }

    // 只设置宽度约束，让 Flutter 自动保持原图比例
    final mediaQuery = MediaQuery.of(context);
    final dpr = mediaQuery.devicePixelRatio;
    final screenWidth = mediaQuery.size.width;
    final targetWidth = (screenWidth * dpr * 2).round().clamp(1, 4096);

    return Stack(
      children: [
        Center(
          child: Padding(
            padding: EdgeInsets.only(
              top: widget.topPadding,
              bottom: widget.bottomPadding,
            ),
            child: widget.localFilePath != null
                ? Image.file(
                    File(widget.localFilePath!),
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.high,
                    cacheWidth: targetWidth,
                  )
                : Image.memory(
                    imageData!,
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.high,
                    cacheWidth: targetWidth,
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
            '图片加载失败',
            style: TextStyle(fontSize: 28.sp, color: Colors.white54),
          ),
        ],
      ),
    );
  }
}
