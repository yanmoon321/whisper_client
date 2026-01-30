import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/theme/app_colors.dart';
import '../../media_picker/providers/media_picker_provider.dart';
import '../../media_picker/widgets/widgets.dart';
import '../../media_picker/models/models.dart' as media_models;
import '../models/post_attachment.dart';

/// 帖子媒体选择器页面
///
/// 用于帖子编辑时选择图片/视频
/// 选择完成后返回 PostAttachment 列表
class PostMediaPickerPage extends ConsumerStatefulWidget {
  /// 是否选择视频（默认选择图片）
  final bool isVideo;

  /// 最大选择数量
  final int maxCount;

  const PostMediaPickerPage({
    super.key,
    this.isVideo = false,
    this.maxCount = 9,
  });

  @override
  ConsumerState<PostMediaPickerPage> createState() =>
      _PostMediaPickerPageState();
}

class _PostMediaPickerPageState extends ConsumerState<PostMediaPickerPage> {
  @override
  void initState() {
    super.initState();
    // 页面打开时先重置状态，再加载相册
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final notifier = widget.isVideo
          ? ref.read(videoPickerProvider.notifier)
          : ref.read(photoPickerProvider.notifier);
      notifier.reset();
      notifier.loadAlbums();
    });
  }

  @override
  void dispose() {
    // 页面退出时清理缩略图缓存
    MediaGrid.clearCache();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final scaffoldBg = appColors?.scaffoldBackground ?? Colors.white;
    final textColor = appColors?.defaultTextColor ?? const Color(0xFF1F2329);
    final primaryBlue = appColors?.primaryBlue ?? const Color(0xFF317EF9);

    final state = widget.isVideo
        ? ref.watch(videoPickerProvider)
        : ref.watch(photoPickerProvider);
    final notifier = widget.isVideo
        ? ref.read(videoPickerProvider.notifier)
        : ref.read(photoPickerProvider.notifier);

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
              isAllSelected: notifier.isAllSelected,
              onBack: () => Navigator.pop(context),
              onAlbumTap: () => _showAlbumList(context, state, notifier),
              onSelectAll: notifier.toggleSelectAll,
            ),
            // 内容区域
            Expanded(child: _buildContent(context, state, notifier)),
            // 底部确认栏
            _buildBottomBar(context, state, notifier, appColors, primaryBlue),
          ],
        ),
      ),
    );
  }

  /// 构建顶部栏
  Widget _buildTopBar(
    BuildContext context, {
    required AppColors? appColors,
    required Color textColor,
    required Color primaryBlue,
    required String albumName,
    required bool isAllSelected,
    required VoidCallback onBack,
    required VoidCallback onAlbumTap,
    required VoidCallback onSelectAll,
  }) {
    return Container(
      height: 88.h,
      padding: EdgeInsets.symmetric(horizontal: 8.w),
      child: Row(
        children: [
          // 返回按钮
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
          // 相册名称和下拉箭头（居中）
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
          // 全选按钮
          TextButton(
            onPressed: onSelectAll,
            child: Text(
              '全选',
              style: TextStyle(fontSize: 28.sp, color: primaryBlue),
            ),
          ),
        ],
      ),
    );
  }

  /// 构建内容区域
  Widget _buildContent(
    BuildContext context,
    MediaPickerState state,
    MediaPickerNotifier notifier,
  ) {
    final appColors = AppColors.of(context);
    final hintColor = appColors?.hintText ?? const Color(0xFF9AA2AE);

    // 加载中
    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    // 错误状态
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
              onPressed: () => notifier.loadAlbums(),
              child: const Text('重试'),
            ),
          ],
        ),
      );
    }

    // 空状态
    if (state.dateGroups.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              widget.isVideo
                  ? Icons.videocam_outlined
                  : Icons.photo_library_outlined,
              size: 64.r,
              color: hintColor,
            ),
            SizedBox(height: 16.h),
            Text(
              widget.isVideo ? '暂无视频' : '暂无图片',
              style: TextStyle(fontSize: 28.sp, color: hintColor),
            ),
          ],
        ),
      );
    }

    // 媒体网格
    return MediaGrid(
      dateGroups: state.dateGroups,
      selectedIds: state.selectedIds,
      onItemTap: notifier.toggleSelection,
      onGroupSelectAll: notifier.toggleGroupSelection,
      isVideo: widget.isVideo,
      onLoadMore: notifier.loadMoreAssets,
      hasMore: notifier.hasMore,
    );
  }

  /// 构建底部确认栏
  Widget _buildBottomBar(
    BuildContext context,
    MediaPickerState state,
    MediaPickerNotifier notifier,
    AppColors? appColors,
    Color primaryBlue,
  ) {
    final selectedCount = state.selectedIds.length;
    final canConfirm = selectedCount > 0 && selectedCount <= widget.maxCount;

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
      child: Row(
        children: [
          // 已选数量提示
          Expanded(
            child: Text(
              selectedCount > 0
                  ? '已选择 $selectedCount/${widget.maxCount}'
                  : '请选择${widget.isVideo ? '视频' : '图片'}',
              style: TextStyle(
                fontSize: 28.sp,
                color: appColors?.explainTextColor,
              ),
            ),
          ),
          // 确认按钮
          ElevatedButton(
            onPressed: canConfirm ? () => _handleConfirm(notifier) : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryBlue,
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(horizontal: 48.w, vertical: 24.h),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(40.r),
              ),
            ),
            child: Text(
              '确定',
              style: TextStyle(fontSize: 32.sp, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  /// 显示相册列表
  void _showAlbumList(
    BuildContext context,
    MediaPickerState state,
    MediaPickerNotifier notifier,
  ) {
    AlbumListSheet.show(
      context: context,
      albums: state.albums,
      currentAlbumId: state.currentAlbum?.id ?? '',
      onAlbumSelected: (album) {
        // 如果选择的是 "全部"（第一个相册），传 null
        if (state.albums.isNotEmpty && album.id == state.albums.first.id) {
          notifier.selectAlbum(null);
        } else {
          notifier.selectAlbum(album);
        }
      },
    );
  }

  /// 处理确认选择
  Future<void> _handleConfirm(MediaPickerNotifier notifier) async {
    final selectedAssets = notifier.getSelectedAssets();
    if (selectedAssets.isEmpty) return;

    // 转换为 PostAttachment 列表
    final attachments = <PostAttachment>[];

    for (final asset in selectedAssets) {
      // 获取文件路径
      final file = await asset.entity.file;
      if (file == null) continue;

      final filePath = file.path;
      final fileName = filePath.split('/').last;

      // 获取目录路径
      final dirPath = filePath.substring(0, filePath.lastIndexOf('/'));

      // 确定文件类型
      String fileType;
      if (asset.type == media_models.MediaType.video) {
        fileType = 'video/${fileName.split('.').last}';
      } else {
        final ext = fileName.split('.').last.toLowerCase();
        fileType = 'image/$ext';
      }

      attachments.add(
        PostAttachment(
          id: 0, // 新附件，ID为0
          path: dirPath,
          fileName: fileName,
          fileType: fileType,
        ),
      );
    }

    // 清空选择状态
    notifier.clearSelection();

    // 返回选中的附件列表
    if (mounted) {
      Navigator.pop(context, attachments);
    }
  }
}
