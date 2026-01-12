import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/connection_provider.dart';
import '../../services/image/image_cache_service.dart';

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
  static bool enableLogging = kDebugMode;

  /// 存储空间 UUID
  final String storageUuid;

  /// 用户名
  final String postUsername;

  /// 相对路径（如 `777/file_uuid_name.jpg`）
  final String path;

  /// 是否使用缩略图
  final bool thumbnail;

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

  const NasCachedImage({
    super.key,
    required this.storageUuid,
    required this.postUsername,
    required this.path,
    this.thumbnail = true,
    this.fit,
    this.width,
    this.height,
    this.memCacheWidth,
    this.memCacheHeight,
    this.placeholder,
    this.errorWidget,
  });

  @override
  ConsumerState<NasCachedImage> createState() => _NasCachedImageState();
}

class _NasCachedImageState extends ConsumerState<NasCachedImage> {
  /// 请求令牌（用于竞态保护）
  ///
  /// 每次发起新请求时递增，异步完成后校验令牌是否匹配
  /// 如果不匹配说明请求已过期，应丢弃结果
  /// Requirements: 1.1
  int _requestToken = 0;

  /// 当前缓存 key
  ///
  /// 用于快速判断参数是否变化
  String? _currentCacheKey;

  /// 加载状态
  bool _isLoading = true;

  /// 错误信息
  Object? _error;

  /// 是否已记录 decode wait 日志（避免重复输出）
  bool _loggedDecodeWait = false;

  /// 是否已记录 first frame 日志
  bool _loggedFirstFrame = false;

  /// 生成缓存 key（用于本地缓存）
  String get _cacheKey {
    // 移除 path 开头的斜杠，避免双斜杠
    final normalizedPath = widget.path.startsWith('/')
        ? widget.path.substring(1)
        : widget.path;
    return '${widget.storageUuid}/${widget.postUsername}/$normalizedPath';
  }

  @override
  void initState() {
    super.initState();
    _currentCacheKey = _cacheKey;

    _log(
      'init key=$_cacheKey thumbnail=${widget.thumbnail} path=${widget.path}',
    );

    // 同步检查内存缓存，避免闪烁
    final cachedData = ImageCacheService.instance.getFromMemoryCacheSync(
      _cacheKey,
      thumbnail: widget.thumbnail,
    );

    if (cachedData != null) {
      _log(
        'memory hit key=$_cacheKey thumbnail=${widget.thumbnail} bytes=${cachedData.length}',
      );
      _isLoading = false;
    } else {
      _log('memory miss key=$_cacheKey thumbnail=${widget.thumbnail}');
      _loadImage();
    }
  }

  @override
  void didUpdateWidget(NasCachedImage oldWidget) {
    super.didUpdateWidget(oldWidget);

    // 检查参数是否变化
    if (_cacheKey != _currentCacheKey) {
      _currentCacheKey = _cacheKey;

      // 参数变化，使旧请求失效
      // Requirements: 1.4
      _requestToken++;

      // 重置日志标记
      _loggedDecodeWait = false;
      _loggedFirstFrame = false;

      _log('update: params changed, invalidating token=$_requestToken');
      _log(
        '  oldKey=${_buildOldKey(oldWidget)} oldThumb=${oldWidget.thumbnail}',
      );
      _log('  newKey=$_cacheKey newThumb=${widget.thumbnail}');

      // 同步检查内存缓存
      final cachedData = ImageCacheService.instance.getFromMemoryCacheSync(
        _cacheKey,
        thumbnail: widget.thumbnail,
      );

      if (cachedData != null) {
        _log('memory hit(update) key=$_cacheKey bytes=${cachedData.length}');
        setState(() {
          _isLoading = false;
          _error = null;
        });
      } else {
        _log('memory miss(update) key=$_cacheKey');
        _loadImage();
      }
    }
  }

  /// 构建旧 widget 的缓存 key（用于日志）
  String _buildOldKey(NasCachedImage oldWidget) {
    final normalizedPath = oldWidget.path.startsWith('/')
        ? oldWidget.path.substring(1)
        : oldWidget.path;
    return '${oldWidget.storageUuid}/${oldWidget.postUsername}/$normalizedPath';
  }

  /// 加载图片
  ///
  /// 使用请求令牌机制防止竞态条件
  /// Requirements: 1.1, 1.2, 1.3
  Future<void> _loadImage() async {
    if (!mounted) return;

    // 生成新的请求令牌
    // Requirements: 1.1
    final token = ++_requestToken;
    final keyAtStart = _cacheKey;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    // 重置日志标记
    _loggedDecodeWait = false;
    _loggedFirstFrame = false;

    _log('load start key=$keyAtStart token=$token');

    try {
      final api = ref.read(connectionProvider.notifier).api;
      final cacheService = ImageCacheService.instance;

      final data = await cacheService.getOrDownload(
        keyAtStart,
        thumbnail: widget.thumbnail,
        downloader: () => api.downloadNormalFile(
          storageUuid: widget.storageUuid,
          postUsername: widget.postUsername,
          path: widget.path,
          thumbnail: widget.thumbnail,
        ),
      );

      if (!mounted) return;

      // 竞态检查：令牌和 key 都必须匹配
      // Requirements: 1.2, 1.3
      if (token != _requestToken || keyAtStart != _cacheKey) {
        _log(
          'request expired, discarding result: token=$token current=$_requestToken key=$keyAtStart',
        );
        return;
      }

      if (data != null) {
        _log('load success key=$keyAtStart bytes=${data.length}');
        setState(() => _isLoading = false);
      } else {
        _log('load failed(null) key=$keyAtStart');
        setState(() {
          _error = Exception('图片加载失败');
          _isLoading = false;
        });
      }
    } catch (e) {
      _log('load error key=$keyAtStart error=$e');

      if (!mounted) return;

      // 竞态检查
      if (token != _requestToken || keyAtStart != _cacheKey) {
        _log('request expired after error, discarding: token=$token');
        return;
      }

      setState(() {
        _error = e;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // 加载中
    if (_isLoading) {
      return _buildPlaceholder();
    }

    // 加载失败
    if (_error != null) {
      return _buildError(_error!);
    }

    // 从缓存服务获取 bytes（不在 state 中持有）
    // Requirements: 2.2, 2.4
    final imageData = ImageCacheService.instance.getFromMemoryCacheSync(
      _cacheKey,
      thumbnail: widget.thumbnail,
    );

    if (imageData == null) {
      // 缓存被淘汰，重新加载
      // Requirements: 2.3
      _log('cache evicted, reloading key=$_cacheKey');
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadImage();
      });
      return _buildPlaceholder();
    }

    // 显示图片
    return Image.memory(
      imageData,
      fit: widget.fit,
      width: widget.width,
      height: widget.height,
      gaplessPlayback: true,
      cacheWidth: widget.memCacheWidth,
      cacheHeight: widget.memCacheHeight,
      frameBuilder: _buildFrame,
      errorBuilder: _buildImageError,
    );
  }

  /// 构建占位组件
  ///
  /// 统一的占位行为，避免白闪
  /// Requirements: 10.5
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

  /// 构建错误组件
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

  /// frameBuilder：处理解码等待状态和淡入动画
  ///
  /// 检测 decode wait 并统计，显示统一占位组件
  /// 异步加载完成后使用淡入动画，避免白闪
  /// Requirements: 5.4, 10.5
  Widget _buildFrame(
    BuildContext context,
    Widget child,
    int? frame,
    bool wasSynchronouslyLoaded,
  ) {
    // frame == null 表示正在解码（Decode_Wait 状态）
    if (frame == null) {
      // 记录 decode wait 统计
      // Requirements: 5.4
      if (!_loggedDecodeWait) {
        _loggedDecodeWait = true;
        _log('decode wait key=$_cacheKey thumbnail=${widget.thumbnail}');

        // 记录到统计服务
        ImageCacheService.instance.recordDecodeWait();
      }

      // 返回统一占位组件
      // Requirements: 10.5
      return widget.placeholder?.call(context) ??
          Container(
            width: widget.width,
            height: widget.height,
            color: Colors.grey.withValues(alpha: 0.1),
          );
    }

    // 首帧已解码
    if (!_loggedFirstFrame) {
      _loggedFirstFrame = true;
      _log(
        'first frame key=$_cacheKey frame=$frame sync=$wasSynchronouslyLoaded',
      );
    }

    // 同步加载（内存缓存命中）不需要动画，直接显示
    if (wasSynchronouslyLoaded) {
      return child;
    }

    // 异步加载使用淡入动画，避免图片突然出现的白闪
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
      builder: (context, opacity, _) => Opacity(opacity: opacity, child: child),
    );
  }

  /// 图片解码错误处理
  Widget _buildImageError(
    BuildContext context,
    Object error,
    StackTrace? stackTrace,
  ) {
    _log('image decode error key=$_cacheKey error=$error');
    return _buildError(error);
  }

  /// 日志输出（受 enableLogging 控制）
  void _log(String message) {
    if (NasCachedImage.enableLogging) {
      debugPrint('[NasCachedImage] $message');
    }
  }
}
