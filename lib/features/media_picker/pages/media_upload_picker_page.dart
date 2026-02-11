import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:photo_manager/photo_manager.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../files/utils/file_upload_helper.dart';
import '../models/models.dart';
import '../providers/mixed_media_picker_provider.dart';
import '../widgets/widgets.dart';

class MediaUploadPickerPage extends ConsumerStatefulWidget {
  final String uploadPath;
  final int parentId;
  final String storageUuid;
  final String storageName;

  const MediaUploadPickerPage({
    super.key,
    required this.uploadPath,
    required this.parentId,
    required this.storageUuid,
    this.storageName = '',
  });

  @override
  ConsumerState<MediaUploadPickerPage> createState() =>
      _MediaUploadPickerPageState();
}

class _MediaUploadPickerPageState extends ConsumerState<MediaUploadPickerPage> {
  static const int _maxCount = 9999;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(mixedMediaPickerProvider.notifier).initialize(maxCount: _maxCount);
    });
  }

  @override
  void dispose() {
    MediaGrid.clearCache();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final scaffoldBg = appColors?.scaffoldBackground ?? Colors.white;
    final textColor = appColors?.defaultTextColor ?? const Color(0xFF1F2329);
    final primaryBlue = appColors?.primaryBlue ?? const Color(0xFF317EF9);

    final state = ref.watch(mixedMediaPickerProvider);
    final notifier = ref.read(mixedMediaPickerProvider.notifier);

    return Scaffold(
      backgroundColor: scaffoldBg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _buildTopBar(
              context,
              textColor: textColor,
              primaryBlue: primaryBlue,
              albumName: notifier.currentAlbumName,
              onBack: () => context.pop(),
              onAlbumTap: () => _showAlbumList(context, state, notifier),
            ),
            Expanded(child: _buildContent(context, state, notifier)),
            UploadBottomBar(
              uploadPath: widget.uploadPath,
              selectedCount: state.selectedIds.length,
              onUpload: () => _handleUpload(context, notifier),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(
    BuildContext context, {
    required Color textColor,
    required Color primaryBlue,
    required String albumName,
    required VoidCallback onBack,
    required VoidCallback onAlbumTap,
  }) {
    return Container(
      height: 88.h,
      padding: EdgeInsets.symmetric(horizontal: 8.w),
      child: Row(
        children: [
          IconButton(
            padding: EdgeInsets.zero,
            iconSize: 46.r,
            onPressed: onBack,
            icon: Icon(Icons.arrow_back_ios_new, size: 46.r, color: textColor),
          ),
          Expanded(
            child: GestureDetector(
              onTap: onAlbumTap,
              behavior: HitTestBehavior.opaque,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      albumName,
                      style: TextStyle(
                        fontSize: 32.sp,
                        fontWeight: FontWeight.w600,
                        color: textColor,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  SizedBox(width: 4.w),
                  Icon(Icons.keyboard_arrow_down, size: 40.r, color: textColor),
                ],
              ),
            ),
          ),
          SizedBox(width: 88.w),
        ],
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    MixedMediaPickerState state,
    MixedMediaPickerNotifier notifier,
  ) {
    final appColors = AppColors.of(context);
    final hintColor = appColors?.hintText ?? const Color(0xFF9AA2AE);

    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64.r, color: hintColor),
            SizedBox(height: 16.h),
            Text(
              state.error!,
              style: TextStyle(fontSize: 28.sp, color: hintColor),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 24.h),
            ElevatedButton(
              onPressed: () => notifier.initialize(maxCount: state.maxCount),
              child: const Text('重试'),
            ),
          ],
        ),
      );
    }

    if (state.dateGroups.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.photo_library_outlined, size: 64.r, color: hintColor),
            SizedBox(height: 16.h),
            Text(
              '暂无图片或视频',
              style: TextStyle(fontSize: 28.sp, color: hintColor),
            ),
          ],
        ),
      );
    }

    return _MixedMediaGrid(
      dateGroups: state.dateGroups,
      selectedIds: state.selectedIds,
      maxCount: state.maxCount,
      onItemTap: notifier.toggleSelection,
      onLoadMore: notifier.loadMoreAssets,
      hasMore: notifier.hasMore,
    );
  }

  void _showAlbumList(
    BuildContext context,
    MixedMediaPickerState state,
    MixedMediaPickerNotifier notifier,
  ) {
    AlbumListSheet.show(
      context: context,
      albums: state.albums,
      currentAlbumId: state.currentAlbum?.id ?? '',
      onAlbumSelected: (album) {
        if (state.albums.isNotEmpty && album.id == state.albums.first.id) {
          notifier.selectAlbum(null);
        } else {
          notifier.selectAlbum(album);
        }
      },
    );
  }

  Future<void> _handleUpload(
    BuildContext context,
    MixedMediaPickerNotifier notifier,
  ) async {
    final selectedAssets = notifier.getSelectedAssets();
    if (selectedAssets.isEmpty) return;

    debugPrint(
      '[MediaUploadPickerPage] Upload ${selectedAssets.length} assets to ${widget.uploadPath}',
    );

    final currentUsername = ref.read(authProvider).username ?? '';

    await FileUploadHelper.uploadMediaAssets(
      ref: ref,
      assets: selectedAssets,
      currentPath: widget.uploadPath,
      storageUuid: widget.storageUuid,
      storageName: widget.storageName,
      username: currentUsername,
      parentId: widget.parentId,
    );

    notifier.clearSelection();

    if (context.mounted) {
      context.pop();
    }
  }
}

class _MixedMediaGrid extends StatefulWidget {
  final List<DateGroup> dateGroups;
  final List<String> selectedIds;
  final int maxCount;
  final ValueChanged<String> onItemTap;
  final VoidCallback? onLoadMore;
  final bool hasMore;

  const _MixedMediaGrid({
    required this.dateGroups,
    required this.selectedIds,
    required this.maxCount,
    required this.onItemTap,
    this.onLoadMore,
    this.hasMore = false,
  });

  @override
  State<_MixedMediaGrid> createState() => _MixedMediaGridState();
}

class _MixedMediaGridState extends State<_MixedMediaGrid> {
  final ScrollController _scrollController = ScrollController();
  bool _isLoadingMore = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!widget.hasMore || widget.onLoadMore == null || _isLoadingMore) return;

    final threshold = _scrollController.position.maxScrollExtent - 1500;
    if (_scrollController.position.pixels >= threshold) {
      _isLoadingMore = true;
      widget.onLoadMore!();
      Future.delayed(const Duration(milliseconds: 300), () {
        _isLoadingMore = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = 150.h + MediaQuery.of(context).viewPadding.bottom;
    final screenWidth = MediaQuery.of(context).size.width;
    const columns = 4;
    final spacing = 4.w;
    final horizontalPadding = 32.w;
    final itemWidthDp =
        (screenWidth - horizontalPadding - spacing * (columns - 1)) / columns;
    final thumbSizePx =
        (itemWidthDp * MediaQuery.of(context).devicePixelRatio).round();

    return CustomScrollView(
      controller: _scrollController,
      slivers: [
        for (final group in widget.dateGroups) ...[
          SliverToBoxAdapter(
            child: DateGroupHeader(
              date: group.date,
              isAllSelected: false,
              onSelectAll: () {},
              showSelectAll: false,
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: 16.w),
            sliver: SliverGrid(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                mainAxisSpacing: 4.w,
                crossAxisSpacing: 4.w,
                childAspectRatio: 1,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final asset = group.assets[index];
                  final selectionIndex = widget.selectedIds.indexOf(asset.id);
                  final isSelected = selectionIndex >= 0;
                  final canSelect = widget.selectedIds.length < widget.maxCount;

                  return _MixedMediaGridItem(
                    key: ValueKey(asset.id),
                    asset: asset,
                    isSelected: isSelected,
                    selectionNumber: isSelected ? selectionIndex + 1 : null,
                    canSelect: canSelect,
                    onTap: () => widget.onItemTap(asset.id),
                    thumbSizePx: thumbSizePx,
                  );
                },
                childCount: group.assets.length,
                addAutomaticKeepAlives: true,
              ),
            ),
          ),
        ],
        if (widget.hasMore)
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 16.h),
              child: const Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
          ),
        SliverToBoxAdapter(child: SizedBox(height: bottomPadding)),
      ],
    );
  }
}

class _MixedMediaGridItem extends StatelessWidget {
  final MediaAsset asset;
  final bool isSelected;
  final int? selectionNumber;
  final bool canSelect;
  final VoidCallback onTap;
  final int thumbSizePx;

  const _MixedMediaGridItem({
    super.key,
    required this.asset,
    required this.isSelected,
    this.selectionNumber,
    required this.canSelect,
    required this.onTap,
    required this.thumbSizePx,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final primaryBlue = appColors?.primaryBlue ?? const Color(0xFF317EF9);
    final cardBg = appColors?.cardBackground ?? Colors.white;
    final borderColor = appColors?.hintText ?? const Color(0xFFD9D9D9);

    return GestureDetector(
      onTap: (isSelected || canSelect) ? onTap : null,
      child: Stack(
        fit: StackFit.expand,
        children: [
          _ThumbnailWidget(
            entity: asset.entity,
            appColors: appColors,
            thumbSizePx: thumbSizePx,
          ),
          Positioned(
            top: 6.r,
            right: 6.r,
            child: Container(
              width: 36.r,
              height: 36.r,
              decoration: BoxDecoration(
                color: isSelected ? primaryBlue : cardBg.withValues(alpha: 0.7),
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? primaryBlue : borderColor,
                  width: 2,
                ),
              ),
              child: isSelected && selectionNumber != null
                  ? Center(
                      child: Text(
                        '$selectionNumber',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    )
                  : null,
            ),
          ),
          if (asset.type == MediaType.video)
            Positioned(
              bottom: 4.r,
              left: 4.r,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(4.r),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.play_arrow, size: 16.r, color: Colors.white),
                    if (asset.duration != null) ...[
                      SizedBox(width: 2.w),
                      Text(
                        _formatDuration(asset.duration!),
                        style: TextStyle(color: Colors.white, fontSize: 18.sp),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          if (!isSelected && !canSelect)
            Container(color: Colors.white.withValues(alpha: 0.6)),
        ],
      ),
    );
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }
}

class _ThumbnailWidget extends StatefulWidget {
  final dynamic entity;
  final AppColors? appColors;
  final int thumbSizePx;

  const _ThumbnailWidget({
    required this.entity,
    this.appColors,
    required this.thumbSizePx,
  });

  @override
  State<_ThumbnailWidget> createState() => _ThumbnailWidgetState();
}

class _ThumbnailWidgetState extends State<_ThumbnailWidget> {
  Uint8List? _data;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _loadThumbnail();
  }

  Future<void> _loadThumbnail() async {
    try {
      final data = await widget.entity.thumbnailDataWithSize(
        ThumbnailSize.square(widget.thumbSizePx),
        format: ThumbnailFormat.jpeg,
        quality: 80,
      );
      if (mounted) {
        setState(() {
          _data = data;
          _hasError = data == null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _hasError = true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = widget.appColors?.inputBackground ?? Colors.grey[200];

    if (_hasError) {
      return Container(
        color: bgColor,
        child: Center(
          child: Icon(
            Icons.broken_image_outlined,
            color: widget.appColors?.hintText ?? Colors.grey,
            size: 32.r,
          ),
        ),
      );
    }

    if (_data == null) {
      return Container(color: bgColor);
    }

    return Image.memory(_data!, fit: BoxFit.cover, gaplessPlayback: true);
  }
}
