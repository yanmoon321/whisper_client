import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/connection_provider.dart';
import '../../../../core/services/image/file_image_cache_service.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../models/file_node.dart';
import '../../utils/file_format_utils.dart';

/// 文件管理图片缓存组件
///
/// 用于显示文件管理中的图片，支持缩略图和原图缓存
/// 自动处理内存缓存、文件缓存和网络下载
class FileCachedImage extends ConsumerStatefulWidget {
  final FileNode file;
  final bool thumbnail;
  final BoxFit fit;
  final double? width;
  final double? height;
  final Widget? placeholder;
  final Widget? errorWidget;

  const FileCachedImage({
    super.key,
    required this.file,
    this.thumbnail = true,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.placeholder,
    this.errorWidget,
  });

  @override
  ConsumerState<FileCachedImage> createState() => _FileCachedImageState();
}

class _FileCachedImageState extends ConsumerState<FileCachedImage> {
  Uint8List? _data;
  // ignore: unused_field
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant FileCachedImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.file.nodeid != widget.file.nodeid ||
        oldWidget.thumbnail != widget.thumbnail) {
      _data = null;
      _error = null;
      _load();
    }
  }

  String _buildFileKey() {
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

  Future<void> _load() async {
    final fileKey = _buildFileKey();

    // 1. 尝试同步获取内存缓存
    if (FileImageCacheService.isInitialized) {
      final memData = FileImageCacheService.instance.getFromMemoryCacheSync(
        fileKey,
        thumbnail: widget.thumbnail,
      );
      if (memData != null) {
        if (mounted) setState(() => _data = memData);
        return;
      }
    }

    // 2. 异步加载
    if (mounted) setState(() => _loading = true);

    try {
      // 确保服务已初始化（防止极快操作导致的未初始化）
      if (!FileImageCacheService.isInitialized) {
        // 等待一小会儿或由上层保证初始化
        // 这里简单处理：如果未初始化则暂不加载
        if (mounted) setState(() => _loading = false);
        return;
      }

      final api = ref.read(connectionProvider.notifier).api;
      final data = await FileImageCacheService.instance.getOrDownload(
        fileKey,
        thumbnail: widget.thumbnail,
        downloader: () {
          final storageUuid = widget.file.storageUuid;
          final username = ref.read(authProvider).username;
          final fileUuidName = widget.file.fileUuidName ?? widget.file.name;
          final normalizedPath = widget.file.path.startsWith('/')
              ? widget.file.path.substring(1)
              : widget.file.path;
          final lastSlash = normalizedPath.lastIndexOf('/');
          final dirPath = lastSlash >= 0
              ? normalizedPath.substring(0, lastSlash)
              : normalizedPath;
          if (storageUuid != null && (username ?? '').isNotEmpty) {
            return api.downloadByKey(fileKey, thumbnail: widget.thumbnail);
          }
          return api.downloadNormalFile(
            path: '/$dirPath/$fileUuidName',
            thumbnail: widget.thumbnail,
          );
        },
      );

      if (mounted) {
        setState(() {
          _data = data;
          _loading = false;
          _error = data == null ? '加载失败' : null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_data != null) {
      return Image.memory(
        _data!,
        fit: widget.fit,
        width: widget.width,
        height: widget.height,
        gaplessPlayback: true,
      );
    }

    if (_error != null) {
      if (widget.errorWidget != null) return widget.errorWidget!;
      // 默认错误显示：文件图标
      return _buildDefaultIcon();
    }

    if (widget.placeholder != null) {
      return widget.placeholder!;
    }

    // 默认占位：文件图标
    return _buildDefaultIcon();
  }

  Widget _buildDefaultIcon() {
    final (iconData, iconColor) = FileFormatUtils.getFileIcon(widget.file.name);
    return Container(
      width: widget.width,
      height: widget.height,
      color: Colors.grey[100],
      child: Center(child: Icon(iconData, color: iconColor, size: 32)),
    );
  }
}
