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
  static bool enableLogging = true;

  /// 存储空间 UUID
  final String storageUuid;

  /// 用户名
  final String postUsername;

  /// 相对路径（如 `777/photo.jpg`）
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
  Uint8List? _imageData;
  bool _isLoading = true;
  Object? _error;
  bool _loggedDecodeWait = false;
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
    if (NasCachedImage.enableLogging) {
      debugPrint(
        '[NasCachedImage] init key=$_cacheKey thumbnail=${widget.thumbnail} path=${widget.path}',
      );
    }
    // 先同步检查内存缓存，避免闪烁
    final cachedData = ImageCacheService.instance.getFromMemoryCacheSync(
      _cacheKey,
      thumbnail: widget.thumbnail,
    );
    if (cachedData != null) {
      if (NasCachedImage.enableLogging) {
        debugPrint(
          '[NasCachedImage] memory hit key=$_cacheKey thumbnail=${widget.thumbnail} bytes=${cachedData.length}',
        );
      }
      _imageData = cachedData;
      _isLoading = false;
    } else {
      if (NasCachedImage.enableLogging) {
        debugPrint(
          '[NasCachedImage] memory miss key=$_cacheKey thumbnail=${widget.thumbnail}',
        );
      }
      _loadImage();
    }
  }

  @override
  void didUpdateWidget(NasCachedImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 如果参数变化，重新加载
    if (oldWidget.storageUuid != widget.storageUuid ||
        oldWidget.postUsername != widget.postUsername ||
        oldWidget.path != widget.path ||
        oldWidget.thumbnail != widget.thumbnail) {
      _loggedDecodeWait = false;
      _loggedFirstFrame = false;
      if (NasCachedImage.enableLogging) {
        final oldNormalizedPath = oldWidget.path.startsWith('/')
            ? oldWidget.path.substring(1)
            : oldWidget.path;
        final oldKey =
            '${oldWidget.storageUuid}/${oldWidget.postUsername}/$oldNormalizedPath';
        debugPrint(
          '[NasCachedImage] update oldKey=$oldKey oldThumb=${oldWidget.thumbnail}',
        );
        debugPrint(
          '[NasCachedImage] update newKey=$_cacheKey newThumb=${widget.thumbnail} path=${widget.path}',
        );
      }
      // 先同步检查内存缓存
      final cachedData = ImageCacheService.instance.getFromMemoryCacheSync(
        _cacheKey,
        thumbnail: widget.thumbnail,
      );
      if (cachedData != null) {
        if (NasCachedImage.enableLogging) {
          debugPrint(
            '[NasCachedImage] memory hit(update) key=$_cacheKey thumbnail=${widget.thumbnail} bytes=${cachedData.length}',
          );
        }
        setState(() {
          _imageData = cachedData;
          _isLoading = false;
          _error = null;
        });
      } else {
        if (NasCachedImage.enableLogging) {
          debugPrint(
            '[NasCachedImage] memory miss(update) key=$_cacheKey thumbnail=${widget.thumbnail}',
          );
        }
        _loadImage();
      }
    }
  }

  Future<void> _loadImage() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      _loggedDecodeWait = false;
      _loggedFirstFrame = false;
      final api = ref.read(connectionProvider.notifier).api;
      final cacheService = ImageCacheService.instance;

      if (NasCachedImage.enableLogging) {
        debugPrint(
          '[NasCachedImage] load start key=$_cacheKey thumbnail=${widget.thumbnail}',
        );
      }

      final data = await cacheService.getOrDownload(
        _cacheKey,
        thumbnail: widget.thumbnail,
        downloader: () => api.downloadNormalFile(
          storageUuid: widget.storageUuid,
          postUsername: widget.postUsername,
          path: widget.path,
          thumbnail: widget.thumbnail,
        ),
      );

      if (!mounted) return;

      if (data != null) {
        if (NasCachedImage.enableLogging) {
          debugPrint(
            '[NasCachedImage] load success key=$_cacheKey thumbnail=${widget.thumbnail} bytes=${data.length}',
          );
        }
        setState(() {
          _imageData = data;
          _isLoading = false;
        });
      } else {
        if (NasCachedImage.enableLogging) {
          debugPrint(
            '[NasCachedImage] load failed(null) key=$_cacheKey thumbnail=${widget.thumbnail}',
          );
        }
        setState(() {
          _error = Exception('图片加载失败');
          _isLoading = false;
        });
      }
    } catch (e) {
      if (NasCachedImage.enableLogging) {
        debugPrint(
          '[NasCachedImage] load error key=$_cacheKey thumbnail=${widget.thumbnail} error=$e',
        );
      }
      if (!mounted) return;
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

    // 加载失败
    if (_error != null || _imageData == null) {
      return widget.errorWidget?.call(context, _error ?? Exception('未知错误')) ??
          Container(
            width: widget.width,
            height: widget.height,
            color: Colors.grey.withValues(alpha: 0.1),
            child: const Center(
              child: Icon(
                Icons.image_not_supported_outlined,
                color: Colors.grey,
              ),
            ),
          );
    }

    // 显示图片
    return Image.memory(
      _imageData!,
      fit: widget.fit,
      width: widget.width,
      height: widget.height,
      gaplessPlayback: true,
      cacheWidth: widget.memCacheWidth,
      cacheHeight: widget.memCacheHeight,
      frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
        if (frame == null) {
          if (NasCachedImage.enableLogging && !_loggedDecodeWait) {
            _loggedDecodeWait = true;
            debugPrint(
              '[NasCachedImage] decode wait key=$_cacheKey thumbnail=${widget.thumbnail}',
            );
          }
          return widget.placeholder?.call(context) ??
              Container(
                width: widget.width,
                height: widget.height,
                color: Colors.grey.withValues(alpha: 0.1),
              );
        }

        if (NasCachedImage.enableLogging && !_loggedFirstFrame) {
          _loggedFirstFrame = true;
          debugPrint(
            '[NasCachedImage] first frame key=$_cacheKey thumbnail=${widget.thumbnail} frame=$frame sync=$wasSynchronouslyLoaded',
          );
        }

        return child;
      },
      errorBuilder: (context, error, stackTrace) {
        return widget.errorWidget?.call(context, error) ??
            Container(
              width: widget.width,
              height: widget.height,
              color: Colors.grey.withValues(alpha: 0.1),
              child: const Center(
                child: Icon(Icons.broken_image_outlined, color: Colors.grey),
              ),
            );
      },
    );
  }
}
