import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:photo_manager/photo_manager.dart';
import '../../../core/theme/app_colors.dart';
import '../../community/models/post_attachment.dart' hide MediaType;
import '../models/models.dart';
import '../providers/mixed_media_picker_provider.dart';
import '../widgets/widgets.dart';

/// 混合媒体选择器页面
///
/// 同时支持选择图片和视频，用于帖子编辑页面
/// 选中样式：右上角蓝色小圆，圆内显示选中顺序数字（1, 2, 3...）
class MixedMediaPickerPage extends ConsumerStatefulWidget {
  /// 最大选择数量
  final int maxCount;

  /// 已选择的数量（用于计算剩余可选数量）
  final int alreadySelectedCount;

  const MixedMediaPickerPage({
    super.key,
    this.maxCount = 9,
    this.alreadySelectedCount = 0,
  });

  /// 打开选择器并返回选中的附件列表
  static Future<List<PostAttachment>?> show(
    BuildContext context, {
    int maxCount = 9,
    int alreadySelectedCount = 0,
  }) async {
    return Navigator.of(context).push<List<PostAttachment>>(
      MaterialPageRoute(
        builder: (context) => MixedMediaPickerPage(
          maxCount: maxCount,
          alreadySelectedCount: alreadySelectedCount,
        ),
      ),
    );
  }

  @override
  ConsumerState<MixedMediaPickerPage> createState() =>
      _MixedMediaPickerPageState();
}

class _MixedMediaPickerPageState extends ConsumerState<MixedMediaPickerPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final remainingCount = widget.maxCount - widget.alreadySelectedCount;
      ref
          .read(mixedMediaPickerProvider.notifier)
          .initialize(maxCount: remainingCount > 0 ? remainingCount : 0);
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
            // 顶部栏
            _buildTopBar(
              context,
              appColors: appColors,
              textColor: textColor,
              primaryBlue: primaryBlue,
              albumName: notifier.currentAlbumName,
              onBack: () => Navigator.of(context).pop(),
              onAlbumTap: () => _showAlbumList(context, state, notifier),
            ),
            // 内容区域
            Expanded(child: _buildContent(context, state, notifier)),
            // 底部确认栏
            _buildBottomBar(context, state, appColors),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(
    BuildContext context, {
    required AppColors? appColors,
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
            icon: Icon(
              Icons.arrow_back_ios_new,
              size: 46.r,
              color: textColor,
            ),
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
          SizedBox(width: 88.w), // 占位平衡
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

    // 使用自定义的带序号的网格
    return _MixedMediaGrid(
      dateGroups: state.dateGroups,
      selectedIds: state.selectedIds,
      maxCount: state.maxCount,
      onItemTap: notifier.toggleSelection,
      onLoadMore: notifier.loadMoreAssets,
      hasMore: notifier.hasMore,
    );
  }

  Widget _buildBottomBar(
    BuildContext context,
    MixedMediaPickerState state,
    AppColors? appColors,
  ) {
    final hasSelection = state.selectedIds.isNotEmpty;
    final primaryBlue = appColors?.primaryBlue ?? const Color(0xFF317EF9);

    return Container(
      padding: EdgeInsets.only(
        left: 32.w,
        right: 32.w,
        top: 24.h,
        bottom: MediaQuery.of(context).padding.bottom + 24.h,
      ),
      decoration: BoxDecoration(
        color: appColors?.scaffoldBackground,
        border: Border(
          top: BorderSide(color: appColors?.dividerColor ?? Colors.grey[200]!),
        ),
      ),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: hasSelection ? () => _confirmSelection(state) : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryBlue,
            foregroundColor: Colors.white,
            disabledBackgroundColor: Colors.grey[300],
            disabledForegroundColor: Colors.grey[500],
            padding: EdgeInsets.symmetric(vertical: 28.h),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16.r),
            ),
          ),
          child: Text(
            hasSelection
                ? '确定 (${state.selectedIds.length}/${state.maxCount})'
                : '请选择图片或视频',
            style: TextStyle(fontSize: 32.sp),
          ),
        ),
      ),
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

  Future<void> _confirmSelection(MixedMediaPickerState state) async {
    final notifier = ref.read(mixedMediaPickerProvider.notifier);
    final selectedAssets = notifier.getSelectedAssets();

    // 转换为 PostAttachment 列表，同时获取缩略图数据
    final attachments = <PostAttachment>[];
    for (final asset in selectedAssets) {
      final file = await asset.entity.file;
      if (file != null) {
        final mediaType = asset.type == MediaType.video ? 'video' : 'image';

        // 获取缩略图数据用于编辑器显示
        Uint8List? thumbnailData;
        try {
          thumbnailData = await asset.entity.thumbnailDataWithSize(
            const ThumbnailSize.square(512),
            format: ThumbnailFormat.jpeg,
            quality: 85,
          );
        } catch (e) {
          debugPrint('[MixedMediaPicker] 获取缩略图失败: $e');
        }

        attachments.add(
          PostAttachment(
            path: file.parent.path,
            fileName: file.path.split('/').last,
            fileType: mediaType,
            width: asset.width,
            height: asset.height,
            thumbnailData: thumbnailData,
          ),
        );
      }
    }

    notifier.reset();
    if (mounted) {
      Navigator.of(context).pop(attachments);
    }
  }
}

/// 混合媒体网格（显示序号而非对钩）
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
    final thumbSizePx = (itemWidthDp * MediaQuery.of(context).devicePixelRatio)
        .round();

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

/// 混合媒体网格项（显示序号）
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
          // 缩略图
          _ThumbnailWidget(
            entity: asset.entity,
            appColors: appColors,
            thumbSizePx: thumbSizePx,
          ),
          // 选择指示器（序号或空心圆）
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
          // 视频图标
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
          // 不可选时的遮罩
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

/// 简化的缩略图组件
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
