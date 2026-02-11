import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../nas/nas_api.dart';
import 'image_cache_service.dart';

@immutable
class NasImageKey {
  final String storageUuid;
  final String postUsername;
  final String path;
  final bool thumbnail;
  final int? cacheWidth;
  final int? cacheHeight;

  const NasImageKey({
    required this.storageUuid,
    required this.postUsername,
    required this.path,
    required this.thumbnail,
    required this.cacheWidth,
    required this.cacheHeight,
  });

  /// 是否为绝对路径模式（公共帖子）
  bool get isAbsolutePathMode => storageUuid.isEmpty && postUsername.isEmpty;

  String get cacheKey {
    // 绝对路径模式：直接使用路径作为 key
    if (isAbsolutePathMode) {
      return path;
    }
    // 标准模式：storageUuid/username/path
    final normalizedPath = path.startsWith('/') ? path.substring(1) : path;
    return '$storageUuid/$postUsername/$normalizedPath';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is NasImageKey &&
        other.storageUuid == storageUuid &&
        other.postUsername == postUsername &&
        other.path == path &&
        other.thumbnail == thumbnail &&
        other.cacheWidth == cacheWidth &&
        other.cacheHeight == cacheHeight;
  }

  @override
  int get hashCode => Object.hash(
    storageUuid,
    postUsername,
    path,
    thumbnail,
    cacheWidth,
    cacheHeight,
  );

  @override
  String toString() {
    return 'NasImageKey('
        'cacheKey: $cacheKey, '
        'thumbnail: $thumbnail, '
        'cacheWidth: $cacheWidth, '
        'cacheHeight: $cacheHeight'
        ')';
  }
}

class NasImageProvider extends ImageProvider<NasImageKey> {
  final Api api;
  final String storageUuid;
  final String postUsername;
  final String path;
  final bool thumbnail;
  final int? cacheWidth;
  final int? cacheHeight;

  const NasImageProvider({
    required this.api,
    required this.storageUuid,
    required this.postUsername,
    required this.path,
    required this.thumbnail,
    required this.cacheWidth,
    required this.cacheHeight,
  });

  int? _normalizeDimension(int? value) {
    if (value == null) return null;
    if (value <= 0) return null;
    final bucket = 64;
    final normalized = ((value + bucket - 1) ~/ bucket) * bucket;
    return normalized.clamp(1, 2048);
  }

  @override
  Future<NasImageKey> obtainKey(ImageConfiguration configuration) {
    return SynchronousFuture(
      NasImageKey(
        storageUuid: storageUuid,
        postUsername: postUsername,
        path: path,
        thumbnail: thumbnail,
        cacheWidth: _normalizeDimension(cacheWidth),
        cacheHeight: _normalizeDimension(cacheHeight),
      ),
    );
  }

  @override
  ImageStreamCompleter loadImage(NasImageKey key, ImageDecoderCallback decode) {
    return MultiFrameImageStreamCompleter(
      codec: _loadAsync(key),
      scale: 1.0,
      debugLabel: key.toString(),
      informationCollector: () sync* {
        yield ErrorDescription('NasImageProvider failed for $key');
      },
    );
  }

  Future<ui.Codec> _loadAsync(NasImageKey key) async {
    final cacheService = ImageCacheService.instance;

    // 根据路径模式选择不同的下载方式
    final bytes = await cacheService.getOrDownload(
      key.cacheKey,
      thumbnail: key.thumbnail,
      downloader: () {
        if (key.isAbsolutePathMode) {
          // 绝对路径模式（公共帖子）：使用 downloadByKey
          // downloadByKey 会根据路径前缀自动处理是否添加前导 /
          return api.downloadByKey(key.cacheKey, thumbnail: key.thumbnail);
        } else {
          // 标准模式：使用 downloadByKey
          return api.downloadByKey(key.cacheKey, thumbnail: key.thumbnail);
        }
      },
    );

    if (bytes == null || bytes.isEmpty) {
      throw StateError('Image bytes is empty for ${key.cacheKey}');
    }

    final codec = await ui.instantiateImageCodec(
      bytes,
      targetWidth: key.cacheWidth,
      targetHeight: key.cacheHeight,
    );
    return codec;
  }
}
