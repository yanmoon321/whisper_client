import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';

import '../../../../core/providers/connection_provider.dart';
import '../../../../core/services/image/file_image_cache_service.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../models/file_node.dart';

/// 文件管理全屏图片查看器
class FileFullscreenImageViewer extends ConsumerStatefulWidget {
  final List<FileNode> files;
  final int initialIndex;

  const FileFullscreenImageViewer({
    super.key,
    required this.files,
    this.initialIndex = 0,
  });

  static Future<void> show(
    BuildContext context, {
    required List<FileNode> files,
    int initialIndex = 0,
  }) {
    return Navigator.of(context).push(
      PageRouteBuilder(
        opaque: false,
        barrierColor: Colors.black,
        transitionDuration: const Duration(milliseconds: 150),
        reverseTransitionDuration: const Duration(milliseconds: 0),
        pageBuilder: (context, animation, secondaryAnimation) {
          return FileFullscreenImageViewer(
            files: files,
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
  ConsumerState<FileFullscreenImageViewer> createState() =>
      _FileFullscreenImageViewerState();
}

class _FileFullscreenImageViewerState
    extends ConsumerState<FileFullscreenImageViewer> {
  late PageController _pageController;
  late int _currentIndex;

  // 用于检测快速点击（tap）的状态
  Offset? _pointerDownPosition;
  DateTime? _pointerDownTime;

  // 跟踪每个页面是否已加载原图
  final Map<int, bool> _hasOriginalMap = {};
  // 跟踪每个页面是否正在加载原图
  final Map<int, bool> _loadingOriginalMap = {};

  // 用于触发子组件加载原图的回调
  final Map<int, VoidCallback> _loadOriginalCallbacks = {};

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

  /// 注册加载原图的回调
  void _registerLoadOriginalCallback(int index, VoidCallback callback) {
    _loadOriginalCallbacks[index] = callback;
  }

  /// 更新原图加载状态
  void _updateOriginalStatus(
    int index, {
    required bool hasOriginal,
    required bool loading,
  }) {
    setState(() {
      _hasOriginalMap[index] = hasOriginal;
      _loadingOriginalMap[index] = loading;
    });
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
    final hasOriginal = _hasOriginalMap[_currentIndex] ?? false;
    final loadingOriginal = _loadingOriginalMap[_currentIndex] ?? false;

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
            // 这样不会被 PhotoView 的双击检测延迟影响
            Listener(
              onPointerDown: _onPointerDown,
              onPointerUp: _onPointerUp,
              child: PhotoViewGallery.builder(
                scrollPhysics: const BouncingScrollPhysics(),
                pageController: _pageController,
                itemCount: widget.files.length,
                onPageChanged: (index) {
                  setState(() => _currentIndex = index);
                },
                builder: (context, index) {
                  return _buildPhotoViewItem(widget.files[index], index);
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
            _buildTopBar(),
            if (widget.files.length > 1) _buildBottomIndicator(),
            // 查看原图按钮 - 放在 Listener 外层，不会触发关闭
            if (!hasOriginal) _buildLoadOriginalButton(loadingOriginal),
          ],
        ),
      ),
    );
  }

  /// 构建"查看原图"按钮
  Widget _buildLoadOriginalButton(bool loading) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    return Positioned(
      bottom: bottomPadding + 120.h,
      left: 0,
      right: 0,
      child: Center(
        child: GestureDetector(
          onTap: () {
            final callback = _loadOriginalCallbacks[_currentIndex];
            callback?.call();
          },
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 16.h),
            decoration: BoxDecoration(
              color: Colors.black54,
              borderRadius: BorderRadius.circular(48.r),
              border: Border.all(color: Colors.white54),
            ),
            child: loading
                ? SizedBox(
                    width: 24.r,
                    height: 24.r,
                    child: const CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : Text(
                    '查看原图',
                    style: TextStyle(color: Colors.white, fontSize: 28.sp),
                  ),
          ),
        ),
      ),
    );
  }

  PhotoViewGalleryPageOptions _buildPhotoViewItem(FileNode file, int index) {
    final mediaQuery = MediaQuery.of(context);

    return PhotoViewGalleryPageOptions.customChild(
      child: _FilePhotoViewChild(
        file: file,
        index: index,
        topPadding: mediaQuery.padding.top,
        bottomPadding: mediaQuery.padding.bottom,
        onStatusChanged: (hasOriginal, loading) {
          _updateOriginalStatus(
            index,
            hasOriginal: hasOriginal,
            loading: loading,
          );
        },
        onRegisterCallback: (callback) {
          _registerLoadOriginalCallback(index, callback);
        },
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
              if (widget.files.length > 1)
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
                    '${_currentIndex + 1} / ${widget.files.length}',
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
            children: List.generate(widget.files.length, (index) {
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

class _FilePhotoViewChild extends ConsumerStatefulWidget {
  final FileNode file;
  final int index;
  final double topPadding;
  final double bottomPadding;
  final void Function(bool hasOriginal, bool loading) onStatusChanged;
  final void Function(VoidCallback callback) onRegisterCallback;

  const _FilePhotoViewChild({
    required this.file,
    required this.index,
    required this.topPadding,
    required this.bottomPadding,
    required this.onStatusChanged,
    required this.onRegisterCallback,
  });

  @override
  ConsumerState<_FilePhotoViewChild> createState() =>
      _FilePhotoViewChildState();
}

class _FilePhotoViewChildState extends ConsumerState<_FilePhotoViewChild> {
  bool _loading = true;
  String? _error;
  bool _loadingOriginal = false;

  /// 当前显示的图片数据（缩略图或原图）
  /// 使用单一数据源 + gaplessPlayback 实现无感切换
  Uint8List? _displayData;

  /// 是否已加载原图
  bool _hasOriginal = false;

  /// PhotoView 缩放控制器
  late PhotoViewController _photoViewController;

  @override
  void initState() {
    super.initState();
    _photoViewController = PhotoViewController();
    // 注册加载原图的回调
    widget.onRegisterCallback(_loadOriginal);
    _loadInitial();
  }

  @override
  void dispose() {
    _photoViewController.dispose();
    super.dispose();
  }

  String get _fileKey {
    final storageUuid = widget.file.storageUuid ?? '';
    final username = ref.read(authProvider).username ?? '';
    final fileUuidName = widget.file.fileUuidName ?? widget.file.name;
    final normalizedPath = widget.file.path.startsWith('/')
        ? widget.file.path.substring(1)
        : widget.file.path;
    final lastSlash = normalizedPath.lastIndexOf('/');
    final dirPath = lastSlash >= 0
        ? normalizedPath.substring(0, lastSlash)
        : normalizedPath;
    if (storageUuid.isEmpty || username.isEmpty) {
      return '$dirPath/$fileUuidName';
    }
    return '$storageUuid/$username/$dirPath/$fileUuidName';
  }

  Future<void> _loadInitial() async {
    if (!FileImageCacheService.isInitialized) {
      // 即使未初始化也要通知父组件，确保按钮显示
      widget.onStatusChanged(false, false);
      return;
    }

    setState(() => _loading = true);

    try {
      final cacheService = FileImageCacheService.instance;

      // 1. 尝试获取原图缓存（不下载）
      final originalData = await cacheService.getOrDownload(
        _fileKey,
        thumbnail: false,
        downloader: () async => null,
      );

      if (originalData != null && mounted) {
        setState(() {
          _displayData = originalData;
          _hasOriginal = true;
          _loading = false;
        });
        // 通知父组件状态变化
        widget.onStatusChanged(true, false);
        return;
      }

      // 2. 获取缩略图（如果没缓存则下载缩略图）
      final api = ref.read(connectionProvider.notifier).api;
      final thumbData = await cacheService.getOrDownload(
        _fileKey,
        thumbnail: true,
        downloader: () => api.downloadByKey(_fileKey, thumbnail: true),
      );

      if (mounted) {
        setState(() {
          _displayData = thumbData;
          _hasOriginal = false;
          _loading = false;
          _error = thumbData == null ? '图片加载失败' : null;
        });
        // 通知父组件状态变化
        widget.onStatusChanged(false, false);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e.toString();
        });
        widget.onStatusChanged(false, false);
      }
    }
  }

  Future<void> _loadOriginal() async {
    if (_loadingOriginal || _hasOriginal) return;

    setState(() => _loadingOriginal = true);
    widget.onStatusChanged(false, true);

    try {
      final api = ref.read(connectionProvider.notifier).api;
      final originalData = await FileImageCacheService.instance.getOrDownload(
        _fileKey,
        thumbnail: false,
        downloader: () => api.downloadByKey(_fileKey, thumbnail: false),
      );

      if (mounted) {
        if (originalData != null) {
          // 直接替换数据源，gaplessPlayback 会保证无闪烁切换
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
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.white),
      );
    }

    if (_error != null || _displayData == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.broken_image, color: Colors.white, size: 48),
            const SizedBox(height: 16),
            Text(_error ?? '加载失败', style: const TextStyle(color: Colors.white)),
          ],
        ),
      );
    }

    return Center(
      child: Padding(
        padding: EdgeInsets.only(
          top: widget.topPadding,
          bottom: widget.bottomPadding,
        ),
        child: Image.memory(
          _displayData!,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.high,
          // 关键：gaplessPlayback 保证新图片解码完成前保持显示旧图片
          // 这样切换时不会有空白闪烁
          gaplessPlayback: true,
        ),
      ),
    );
  }
}
