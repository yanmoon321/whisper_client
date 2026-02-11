import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/connection_provider.dart';
import '../../services/image/image_cache_service.dart';
import '../../services/image/nas_image_provider.dart';

/// NAS 图片缓存组件
///
/// 通过 Dio 下载 NAS 图片并缓存到本地
/// 支持 Relay 模式下的图片加载（CachedNetworkImage 无法在 Relay 模式下工作）
///
/// 竞态保护机制：
/// - 使用 _requestToken 标识每次请求
/// - 异步下载完成后校验令牌，防止显示错误图片
/// - 参数变化时自动使旧请求失效
///
/// 内存优化：
/// - 不在 state 中持有 bytes，从 ImageCacheService 获取
/// - ImageCacheService 是图片 bytes 的单一数据源
///
/// Requirements: 1.1, 1.2, 1.3, 1.4, 2.1, 2.2, 2.3
///
/// 使用示例：
/// ```dart
/// NasCachedImage(
///   storageUuid: 'uuid-xxx',
///   postUsername: 'Suzy',
///   path: '777/photo.jpg',
///   thumbnail: true,
///   fit: BoxFit.cover,
/// )
/// ```
class NasCachedImage extends ConsumerStatefulWidget {
  /// 是否启用日志输出（避免 release 下噪音）
  // TODO: 调试完成后改回 false
  static bool enableLogging = false;

  /// 存储空间 UUID
  final String storageUuid;

  /// 用户名
  final String postUsername;

  /// 相对路径（如 `777/file_uuid_name.jpg`）
  final String path;

  /// 是否使用缩略图
  final bool thumbnail;

  /// 是否优先使用原图缓存
  ///
  /// 当为 true 时，会先检查原图缓存是否存在：
  /// - 如果原图已缓存，直接使用原图
  /// - 如果原图未缓存，使用 thumbnail 参数指定的版本
  ///
  /// 适用场景：全屏查看器加载原图后，轮播图自动切换到原图
  final bool preferOriginal;

  /// 图片填充方式
  final BoxFit? fit;

  /// 宽度
  final double? width;

  /// 高度
  final double? height;

  /// 内存缓存宽度限制（优化内存占用）
  final int? memCacheWidth;

  /// 内存缓存高度限制
  final int? memCacheHeight;

  /// 占位组件构建器
  final Widget Function(BuildContext context)? placeholder;

  /// 错误组件构建器
  final Widget Function(BuildContext context, Object error)? errorWidget;

  final VoidCallback? onFirstFrame;

  const NasCachedImage({
    super.key,
    required this.storageUuid,
    required this.postUsername,
    required this.path,
    this.thumbnail = true,
    this.preferOriginal = false,
    this.fit,
    this.width,
    this.height,
    this.memCacheWidth,
    this.memCacheHeight,
    this.placeholder,
    this.errorWidget,
    this.onFirstFrame,
  });

  /// 使用绝对路径创建图片组件（用于公共帖子）
  ///
  /// 公共帖子的图片路径是绝对路径，不需要 storageUuid 和 postUsername
  /// 路径格式: /home/wxbnas/runtime/received_posts/{postId}/{imagename}
  ///
  /// 使用示例：
  /// ```dart
  /// NasCachedImage.absolutePath(
  ///   path: '/home/wxbnas/runtime/received_posts/xxx/img.jpg',
  ///   thumbnail: true,
  ///   fit: BoxFit.cover,
  /// )
  /// ```
  factory NasCachedImage.absolutePath({
    Key? key,
    required String path,
    bool thumbnail = true,
    bool preferOriginal = false,
    BoxFit? fit,
    double? width,
    double? height,
    int? memCacheWidth,
    int? memCacheHeight,
    Widget Function(BuildContext context)? placeholder,
    Widget Function(BuildContext context, Object error)? errorWidget,
    VoidCallback? onFirstFrame,
  }) {
    // 使用特殊标记表示绝对路径模式
    // storageUuid 和 postUsername 设为空字符串，path 保持完整路径
    return NasCachedImage(
      key: key,
      storageUuid: '', // 空字符串表示绝对路径模式
      postUsername: '',
      path: path,
      thumbnail: thumbnail,
      preferOriginal: preferOriginal,
      fit: fit,
      width: width,
      height: height,
      memCacheWidth: memCacheWidth,
      memCacheHeight: memCacheHeight,
      placeholder: placeholder,
      errorWidget: errorWidget,
      onFirstFrame: onFirstFrame,
    );
  }

  /// 是否为绝对路径模式（公共帖子）
  bool get isAbsolutePathMode => storageUuid.isEmpty && postUsername.isEmpty;

  @override
  ConsumerState<NasCachedImage> createState() => _NasCachedImageState();

  static void _log(String message) {
    if (NasCachedImage.enableLogging) {
      debugPrint('[NasCachedImage] $message');
    }
  }
}

class _NasCachedImageState extends ConsumerState<NasCachedImage> {
  /// 是否已记录 decode wait 日志
  bool _loggedDecodeWait = false;

  /// 是否已记录 first frame 日志
  bool _loggedFirstFrame = false;

  /// 当前是否使用原图
  bool _usingOriginal = false;

  /// 性能计时器
  Stopwatch? _stopwatch;

  /// 原图缓存事件订阅
  StreamSubscription<String>? _originalCachedSubscription;

  /// 生成缓存 key
  String get _cacheKey {
    // 绝对路径模式：直接使用路径作为 key
    if (widget.isAbsolutePathMode) {
      return widget.path;
    }
    // 标准模式：storageUuid/username/path
    final normalizedPath = widget.path.startsWith('/')
        ? widget.path.substring(1)
        : widget.path;
    return '${widget.storageUuid}/${widget.postUsername}/$normalizedPath';
  }

  @override
  void initState() {
    super.initState();
    _stopwatch = Stopwatch()..start();

    NasCachedImage._log(
      'init [${_stopwatch!.elapsedMilliseconds}ms] key=$_cacheKey thumbnail=${widget.thumbnail}',
    );

    if (widget.preferOriginal) {
      _subscribeToOriginalCached();
    }

    if (widget.preferOriginal) {
      final originalData = ImageCacheService.instance.getFromMemoryCacheSync(
        _cacheKey,
        thumbnail: false,
      );
      if (originalData != null) {
        _usingOriginal = true;
      }
    }
  }

  void _subscribeToOriginalCached() {
    _originalCachedSubscription?.cancel();
    _originalCachedSubscription = ImageCacheService.instance.onOriginalCached
        .listen(_onOriginalCached);
  }

  void _onOriginalCached(String key) {
    if (key == _cacheKey && mounted && !_usingOriginal) {
      NasCachedImage._log(
        'original cached event received, switching to original: $key',
      );
      setState(() {
        _usingOriginal = true;
      });
    }
  }

  @override
  void dispose() {
    _originalCachedSubscription?.cancel();
    super.dispose();
  }

  @override
  void didUpdateWidget(NasCachedImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    _loggedDecodeWait = false;
    _loggedFirstFrame = false;
    _stopwatch?.reset();

    if (!widget.preferOriginal) return;
    final originalData = ImageCacheService.instance.getFromMemoryCacheSync(
      _cacheKey,
      thumbnail: false,
    );
    setState(() {
      _usingOriginal = originalData != null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final api = ref.read(connectionProvider.notifier).api;
    final useThumbnail = _usingOriginal ? false : widget.thumbnail;

    final provider = NasImageProvider(
      api: api,
      storageUuid: widget.storageUuid,
      postUsername: widget.postUsername,
      path: widget.path,
      thumbnail: useThumbnail,
      cacheWidth: widget.memCacheWidth,
      cacheHeight: widget.memCacheHeight,
    );

    return KeyedSubtree(
      key: ValueKey(_cacheKey),
      child: Image(
        image: provider,
        fit: widget.fit,
        width: widget.width,
        height: widget.height,
        gaplessPlayback: true,
        frameBuilder: _buildFrame,
        errorBuilder: _buildImageError,
      ),
    );
  }

  Widget _buildPlaceholder() {
    return widget.placeholder?.call(context) ??
        Container(
          width: widget.width,
          height: widget.height,
          color: Colors.grey.withValues(alpha: 0.1),
          child: const Center(
            child: SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        );
  }

  Widget _buildError(Object error) {
    return widget.errorWidget?.call(context, error) ??
        Container(
          width: widget.width,
          height: widget.height,
          color: Colors.grey.withValues(alpha: 0.1),
          child: const Center(
            child: Icon(Icons.image_not_supported_outlined, color: Colors.grey),
          ),
        );
  }

  Widget _buildFrame(
    BuildContext context,
    Widget child,
    int? frame,
    bool wasSynchronouslyLoaded,
  ) {
    if (frame == null) {
      if (!_loggedDecodeWait) {
        _loggedDecodeWait = true;
        NasCachedImage._log(
          'frameBuilder: DECODE WAIT (frame=null) [${_stopwatch?.elapsedMilliseconds}ms] key=$_cacheKey',
        );
        ImageCacheService.instance.recordDecodeWait();
      }
      final placeholder = _buildPlaceholder();
      return Stack(fit: StackFit.passthrough, children: [placeholder, child]);
    }

    if (!_loggedFirstFrame) {
      _loggedFirstFrame = true;
      widget.onFirstFrame?.call();
      NasCachedImage._log(
        'frameBuilder: FIRST FRAME DONE [${_stopwatch?.elapsedMilliseconds}ms] frame=$frame sync=$wasSynchronouslyLoaded key=$_cacheKey',
      );
    }

    if (wasSynchronouslyLoaded) {
      return child;
    }

    // 预取优化后，移除淡入动画以减少视觉上的"慢"
    // return TweenAnimationBuilder<double>(
    //   tween: Tween(begin: 0.0, end: 1.0),
    //   duration: const Duration(milliseconds: 250),
    //   curve: Curves.easeOut,
    //   builder: (context, opacity, _) => Opacity(opacity: opacity, child: child),
    // );

    // 直接返回，不做任何动画
    return child;
  }

  Widget _buildImageError(
    BuildContext context,
    Object error,
    StackTrace? stackTrace,
  ) {
    NasCachedImage._log('image decode error key=$_cacheKey error=$error');
    return _buildError(error);
  }
}
