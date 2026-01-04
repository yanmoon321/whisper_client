import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/providers/auth_provider.dart';
import '../../files/utils/file_upload_helper.dart';
import '../providers/media_picker_provider.dart';
import '../widgets/widgets.dart';

/// 图片选择页面
///
/// 从右向左滑入显示，支持：
/// - 按日期分组显示图片
/// - 相册切换
/// - 多级全选（日期组全选、全局全选）
/// - 上传功能
///
/// 满足需求 1.1, 1.2, 1.3, 3.1, 4.1
class PhotoPickerPage extends ConsumerStatefulWidget {
  /// 上传目标路径
  final String uploadPath;

  /// 父文件夹 ID
  final int parentId;

  /// 存储空间 UUID
  final String storageUuid;

  /// 存储空间名称
  final String storageName;

  const PhotoPickerPage({
    super.key,
    required this.uploadPath,
    required this.parentId,
    required this.storageUuid,
    this.storageName = '',
  });

  @override
  ConsumerState<PhotoPickerPage> createState() => _PhotoPickerPageState();
}

class _PhotoPickerPageState extends ConsumerState<PhotoPickerPage> {
  @override
  void initState() {
    super.initState();
    // 页面打开时先重置状态，再加载相册
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final notifier = ref.read(photoPickerProvider.notifier);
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

    final state = ref.watch(photoPickerProvider);
    final notifier = ref.read(photoPickerProvider.notifier);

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
              onBack: () => context.pop(),
              onAlbumTap: () => _showAlbumList(context, state, notifier),
              onSelectAll: notifier.toggleSelectAll,
            ),
            // 内容区域
            Expanded(child: _buildContent(context, state, notifier)),
            // 底部上传栏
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
            onPressed: onBack,
            icon: Icon(Icons.arrow_back_ios, size: 40.r, color: textColor),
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
            Icon(Icons.photo_library_outlined, size: 64.r, color: hintColor),
            SizedBox(height: 16.h),
            Text(
              '暂无图片',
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
      isVideo: false,
      onLoadMore: notifier.loadMoreAssets,
      hasMore: notifier.hasMore,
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

  /// 处理上传
  ///
  /// 将选中的媒体资源转换为文件路径并启动上传
  /// 满足需求 8.4, 8.5
  Future<void> _handleUpload(
    BuildContext context,
    MediaPickerNotifier notifier,
  ) async {
    final selectedAssets = notifier.getSelectedAssets();
    if (selectedAssets.isEmpty) return;

    debugPrint(
      '[PhotoPickerPage] Upload ${selectedAssets.length} photos to ${widget.uploadPath}',
    );

    // 使用 FileUploadHelper 上传媒体资源
    final currentUsername = ref.read(authProvider).username ?? '';
    await FileUploadHelper.uploadMediaAssets(
      context: context,
      ref: ref,
      assets: selectedAssets,
      currentPath: widget.uploadPath,
      storageUuid: widget.storageUuid,
      storageName: widget.storageName,
      username: currentUsername,
      parentId: widget.parentId,
    );

    // 清空选择状态
    notifier.clearSelection();

    // 返回上一页
    if (context.mounted) {
      context.pop();
    }
  }
}
