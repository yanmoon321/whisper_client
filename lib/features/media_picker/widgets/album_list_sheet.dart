import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:photo_manager/photo_manager.dart';
import '../../../core/theme/app_colors.dart';
import '../models/models.dart';

/// 相册列表底部弹窗
///
/// 显示所有可用相册，支持选择切换
/// 满足需求 4.2, 4.3
class AlbumListSheet extends StatelessWidget {
  /// 相册列表
  final List<Album> albums;

  /// 当前选中的相册 ID
  final String currentAlbumId;

  /// 相册选择回调
  final ValueChanged<Album> onAlbumSelected;

  const AlbumListSheet({
    super.key,
    required this.albums,
    required this.currentAlbumId,
    required this.onAlbumSelected,
  });

  /// 显示相册列表底部弹窗
  static Future<void> show({
    required BuildContext context,
    required List<Album> albums,
    required String currentAlbumId,
    required ValueChanged<Album> onAlbumSelected,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AlbumListSheet(
        albums: albums,
        currentAlbumId: currentAlbumId,
        onAlbumSelected: (album) {
          Navigator.of(context).pop();
          onAlbumSelected(album);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final cardBg = appColors?.cardBackground ?? Colors.white;
    final maxHeight = MediaQuery.of(context).size.height * 0.6;

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(16.r)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 拖动指示条
          Container(
            margin: EdgeInsets.symmetric(vertical: 12.h),
            width: 40.w,
            height: 4.h,
            decoration: BoxDecoration(
              color: appColors?.hintText ?? Colors.grey[300],
              borderRadius: BorderRadius.circular(2.r),
            ),
          ),
          // 标题
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
            child: Text(
              '选择相册',
              style: TextStyle(
                fontSize: 32.sp,
                fontWeight: FontWeight.w600,
                color: appColors?.defaultTextColor ?? const Color(0xFF1F2329),
              ),
            ),
          ),
          Divider(height: 1, color: appColors?.dividerColor),
          // 相册列表
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: albums.length,
              itemBuilder: (context, index) {
                final album = albums[index];
                final isSelected = album.id == currentAlbumId;
                return _AlbumListItem(
                  album: album,
                  isSelected: isSelected,
                  onTap: () => onAlbumSelected(album),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// 相册列表项
class _AlbumListItem extends StatelessWidget {
  final Album album;
  final bool isSelected;
  final VoidCallback onTap;

  const _AlbumListItem({
    required this.album,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final textColor = appColors?.defaultTextColor ?? const Color(0xFF1F2329);
    final hintColor = appColors?.hintText ?? const Color(0xFF9AA2AE);
    final primaryBlue = appColors?.primaryBlue ?? const Color(0xFF317EF9);
    final selectedBg = appColors?.selectedBackground ?? const Color(0xFFE3F2FD);

    return InkWell(
      onTap: onTap,
      child: Container(
        color: isSelected ? selectedBg : null,
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
        child: Row(
          children: [
            // 封面图
            ClipRRect(
              borderRadius: BorderRadius.circular(8.r),
              child: SizedBox(
                width: 100.w,
                height: 100.w,
                child: album.coverAsset != null
                    ? _AlbumCoverImage(entity: album.coverAsset!.entity)
                    : Container(
                        color: appColors?.inputBackground ?? Colors.grey[200],
                        child: Icon(
                          Icons.photo_library_outlined,
                          color: hintColor,
                          size: 40.r,
                        ),
                      ),
              ),
            ),
            SizedBox(width: 16.w),
            // 相册信息
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    album.name,
                    style: TextStyle(
                      fontSize: 28.sp,
                      fontWeight: FontWeight.w500,
                      color: textColor,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    '${album.assetCount} 项',
                    style: TextStyle(fontSize: 24.sp, color: hintColor),
                  ),
                ],
              ),
            ),
            // 选中指示
            if (isSelected) Icon(Icons.check, color: primaryBlue, size: 24.r),
          ],
        ),
      ),
    );
  }
}

/// 相册封面图组件
class _AlbumCoverImage extends StatefulWidget {
  final AssetEntity entity;

  const _AlbumCoverImage({required this.entity});

  @override
  State<_AlbumCoverImage> createState() => _AlbumCoverImageState();
}

class _AlbumCoverImageState extends State<_AlbumCoverImage> {
  Uint8List? _thumbnailData;

  @override
  void initState() {
    super.initState();
    _loadThumbnail();
  }

  Future<void> _loadThumbnail() async {
    try {
      final data = await widget.entity.thumbnailDataWithSize(
        const ThumbnailSize(200, 200),
        format: ThumbnailFormat.jpeg,
        quality: 80,
      );
      if (mounted) {
        setState(() => _thumbnailData = data);
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    if (_thumbnailData == null) {
      return Container(color: Colors.grey[200]);
    }
    return Image.memory(
      _thumbnailData!,
      fit: BoxFit.cover,
      gaplessPlayback: true,
    );
  }
}
