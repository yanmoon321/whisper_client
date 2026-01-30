import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/utils/permission_utils.dart';
import '../../../core/widgets/common/permission_denied_view.dart';
import '../../files/utils/file_upload_helper.dart';
import '../providers/media_picker_provider.dart';
import '../widgets/widgets.dart';

/// 视频选择页面
///
/// 从右向左滑入显示，支持：
/// - 按日期分组显示视频
/// - 多级全选（日期组全选、全局全选）
/// - 上传功能
///
/// 注意：视频选择页面没有相册切换功能，固定显示所有视频
///
/// 满足需求 5.1, 5.2, 5.3, 7.1
class VideoPickerPage extends ConsumerStatefulWidget {
  /// 上传目标路径
  final String uploadPath;

  /// 父文件夹 ID
  final int parentId;

  /// 存储空间 UUID
  final String storageUuid;

  /// 存储空间名称
  final String storageName;

  const VideoPickerPage({
    super.key,
    required this.uploadPath,
    required this.parentId,
    required this.storageUuid,
    this.storageName = '',
  });

  @override
  ConsumerState<VideoPickerPage> createState() => _VideoPickerPageState();
}

class _VideoPickerPageState extends ConsumerState<VideoPickerPage>
    with WidgetsBindingObserver {
  /// 权限请求结果
  PermissionResult? _permissionResult;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _requestPermissionAndInitialize();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    // 从设置页返回时重新检查权限
    if (state == AppLifecycleState.resumed) {
      _checkPermissionOnResume();
    }
  }

  /// 应用恢复时检查权限状态（不触发权限请求弹窗）
  Future<void> _checkPermissionOnResume() async {
    // 只有在之前权限被拒绝的情况下才重新检查
    if (_permissionResult != null && !_permissionResult!.isGranted) {
      debugPrint('[VideoPickerPage] 应用恢复，检查权限状态...');
      // 使用 checkMediaPermission 只检查状态，不触发权限请求弹窗
      final result = await PermissionUtils.checkMediaPermission();
      debugPrint(
        '[VideoPickerPage] 检查结果: ${result.status}, isGranted: ${result.isGranted}',
      );

      if (!mounted) return;

      // 只有当权限状态变化时才更新
      if (result.isGranted && !_permissionResult!.isGranted) {
        setState(() {
          _permissionResult = result;
        });
        // 权限已授予，初始化媒体加载
        final notifier = ref.read(videoPickerProvider.notifier);
        notifier.reset();
        notifier.loadAlbumsWithoutPermissionCheck();
      }
    }
  }

  /// 请求权限并初始化
  Future<void> _requestPermissionAndInitialize() async {
    debugPrint('[VideoPickerPage] 开始请求媒体权限...');
    final result = await PermissionUtils.requestMediaPermission();
    debugPrint(
      '[VideoPickerPage] 权限结果: ${result.status}, isGranted: ${result.isGranted}',
    );

    if (!mounted) return;

    setState(() {
      _permissionResult = result;
    });

    if (result.isGranted) {
      final notifier = ref.read(videoPickerProvider.notifier);
      notifier.reset();
      notifier.loadAlbumsWithoutPermissionCheck();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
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

    final state = ref.watch(videoPickerProvider);
    final notifier = ref.read(videoPickerProvider.notifier);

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
              isAllSelected: notifier.isAllSelected,
              onBack: () => context.pop(),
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
  ///
  /// 视频选择页面的顶部栏固定显示 "视频" 标题，没有相册切换功能
  Widget _buildTopBar(
    BuildContext context, {
    required AppColors? appColors,
    required Color textColor,
    required Color primaryBlue,
    required bool isAllSelected,
    required VoidCallback onBack,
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
          // 标题（居中）
          Expanded(
            child: Center(
              child: Text(
                '视频',
                style: TextStyle(
                  fontSize: 32.sp,
                  fontWeight: FontWeight.w600,
                  color: textColor,
                ),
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

    // 权限检查中
    if (_permissionResult == null) {
      return const Center(child: CircularProgressIndicator());
    }

    // 权限未授予（使用统一的权限错误 UI）
    if (!_permissionResult!.isGranted) {
      return PermissionDeniedView(
        permissionType: PermissionType.media,
        permissionResult: _permissionResult,
        onRequestPermission: _requestPermissionAndInitialize,
      );
    }

    // 加载中
    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    // Provider 错误状态（非权限错误）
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
              onPressed: () => notifier.loadAlbumsWithoutPermissionCheck(),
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
            Icon(Icons.videocam_outlined, size: 64.r, color: hintColor),
            SizedBox(height: 16.h),
            Text(
              '暂无视频',
              style: TextStyle(fontSize: 28.sp, color: hintColor),
            ),
          ],
        ),
      );
    }

    // 媒体网格（视频模式）
    return MediaGrid(
      dateGroups: state.dateGroups,
      selectedIds: state.selectedIds,
      onItemTap: notifier.toggleSelection,
      onGroupSelectAll: notifier.toggleGroupSelection,
      isVideo: true,
      onLoadMore: notifier.loadMoreAssets,
      hasMore: notifier.hasMore,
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
      '[VideoPickerPage] Upload ${selectedAssets.length} videos to ${widget.uploadPath}',
    );

    final currentUsername = ref.read(authProvider).username ?? '';

    FileUploadHelper.uploadMediaAssets(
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
