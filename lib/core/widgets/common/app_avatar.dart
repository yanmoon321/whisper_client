import 'dart:io';
import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/connection_provider.dart';
import '../../services/image/image_cache_service.dart';
import '../../theme/app_colors.dart';

class BuiltinAvatars {
  static const defaultKey = 'avatar_builtin_cowboy_01';
  static final List<String> keys = List.unmodifiable(<String>[
    defaultKey,
    'avatar_builtin_santa_01',
  ]);

  static bool isBuiltinKey(String? key) {
    return key != null && keys.contains(key);
  }

  static bool looksLikeBuiltinKey(String? key) {
    return key != null && key.startsWith('avatar_builtin_');
  }

  static String assetPathForKey(String key) {
    return 'assets/avatars/$key.png';
  }
}

class AppAvatar extends ConsumerStatefulWidget {
  final String? avatar;
  final double size;
  final bool showBorder;
  final Color? borderColor;
  final double borderWidth;

  const AppAvatar({
    super.key,
    required this.avatar,
    required this.size,
    this.showBorder = false,
    this.borderColor,
    this.borderWidth = 1,
  });

  @override
  ConsumerState<AppAvatar> createState() => _AppAvatarState();
}

class _AppAvatarState extends ConsumerState<AppAvatar> {
  Uint8List? _nasBytes;
  int _requestToken = 0;

  @override
  void initState() {
    super.initState();
    _loadIfNeeded();
  }

  @override
  void didUpdateWidget(covariant AppAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.avatar != widget.avatar) {
      _loadIfNeeded();
    }
  }

  void _loadIfNeeded() {
    _requestToken++;
    _nasBytes = null;
    final avatar = widget.avatar?.trim();
    if (avatar == null || avatar.isEmpty) return;
    if (BuiltinAvatars.looksLikeBuiltinKey(avatar)) return;
    if (BuiltinAvatars.isBuiltinKey(avatar)) return;
    if (_isNetworkUrl(avatar)) return;
    if (_isExistingLocalFile(avatar)) return;
    _loadNasAvatar(avatar, _requestToken);
  }

  Future<void> _loadNasAvatar(String path, int token) async {
    try {
      final api = ref.read(connectionProvider.notifier).api;
      List<int>? bytes;
      if (ImageCacheService.isInitialized) {
        final normalizedPath = path.startsWith('/') ? path.substring(1) : path;
        bytes = await ImageCacheService.instance.getOrDownload(
          normalizedPath,
          thumbnail: true,
          downloader: () => api.downloadNormalFile(path: path, thumbnail: true),
        );
      } else {
        bytes = await api.downloadNormalFile(path: path, thumbnail: true);
      }

      if (!mounted || token != _requestToken) return;

      setState(() {
        _nasBytes = bytes != null ? Uint8List.fromList(bytes) : null;
      });
    } catch (_) {
      if (!mounted || token != _requestToken) return;
      setState(() {
        _nasBytes = null;
      });
    }
  }

  bool _isNetworkUrl(String value) {
    return value.startsWith('http://') || value.startsWith('https://');
  }

  bool _isExistingLocalFile(String value) {
    if (value.startsWith('file://')) return true;
    if (value.contains('://')) return false;
    try {
      return File(value).existsSync();
    } catch (_) {
      return false;
    }
  }

  Widget _buildDefaultAvatar(AppColors? appColors) {
    return Container(
      color:
          appColors?.dividerColor?.withValues(alpha: 0.55) ??
          Colors.grey.withValues(alpha: 0.35),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final avatar = widget.avatar?.trim();

    final borderColor =
        widget.borderColor ??
        (appColors?.hintText?.withValues(alpha: 0.2) ??
            Colors.grey.withValues(alpha: 0.2));

    final child = ClipOval(
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: _buildImage(appColors, avatar),
      ),
    );

    if (!widget.showBorder) return child;

    return Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: borderColor, width: widget.borderWidth),
      ),
      child: child,
    );
  }

  Widget _buildImage(AppColors? appColors, String? avatar) {
    if (avatar == null || avatar.isEmpty) {
      return _buildDefaultAvatar(appColors);
    }

    if (BuiltinAvatars.isBuiltinKey(avatar)) {
      return Image.asset(
        BuiltinAvatars.assetPathForKey(avatar),
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _buildDefaultAvatar(appColors),
      );
    }

    if (BuiltinAvatars.looksLikeBuiltinKey(avatar)) {
      return _buildDefaultAvatar(appColors);
    }

    if (_isNetworkUrl(avatar)) {
      return CachedNetworkImage(
        imageUrl: avatar,
        fit: BoxFit.cover,
        placeholder: (context, url) {
          return Container(color: appColors?.cardBackground);
        },
        errorWidget: (context, url, error) => _buildDefaultAvatar(appColors),
      );
    }

    if (avatar.startsWith('file://')) {
      final filePath = Uri.parse(avatar).toFilePath();
      return Image.file(
        File(filePath),
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _buildDefaultAvatar(appColors),
      );
    }

    if (_isExistingLocalFile(avatar)) {
      return Image.file(
        File(avatar),
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _buildDefaultAvatar(appColors),
      );
    }

    if (_nasBytes != null) {
      return Image.memory(_nasBytes!, fit: BoxFit.cover);
    }

    return _buildDefaultAvatar(appColors);
  }
}
