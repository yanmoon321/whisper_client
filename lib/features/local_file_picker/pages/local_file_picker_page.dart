import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/utils/permission_utils.dart';
import '../../../core/widgets/common/permission_denied_view.dart';
import '../../files/utils/file_upload_helper.dart';
import '../../media_picker/widgets/upload_bottom_bar.dart';
import '../providers/local_file_picker_provider.dart';
import '../widgets/local_file_list.dart';

/// 本地文件选择器页面
class LocalFilePickerPage extends ConsumerStatefulWidget {
  /// 上传目标路径
  final String uploadPath;

  /// 父文件夹 ID
  final int parentId;

  /// 存储空间 UUID
  final String storageUuid;

  /// 存储空间名称
  final String storageName;

  const LocalFilePickerPage({
    super.key,
    required this.uploadPath,
    required this.parentId,
    required this.storageUuid,
    this.storageName = '',
  });

  @override
  ConsumerState<LocalFilePickerPage> createState() =>
      _LocalFilePickerPageState();
}

class _LocalFilePickerPageState extends ConsumerState<LocalFilePickerPage>
    with WidgetsBindingObserver {
  /// 权限状态：null=未检查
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

  /// 应用恢复时检查权限状态（不触发权限请求）
  Future<void> _checkPermissionOnResume() async {
    // 只有在之前权限被拒绝的情况下才重新检查
    if (_permissionResult != null && !_permissionResult!.isGranted) {
      debugPrint('[LocalFilePickerPage] 应用恢复，检查权限状态...');
      final result = await PermissionUtils.checkStoragePermission();
      debugPrint(
        '[LocalFilePickerPage] 检查结果: ${result.status}, isGranted: ${result.isGranted}',
      );

      if (!mounted) return;

      // 只有当权限状态变化时才更新
      if (result.isGranted && !_permissionResult!.isGranted) {
        setState(() {
          _permissionResult = result;
        });
        // 权限已授予，初始化文件加载
        final notifier = ref.read(localFilePickerProvider.notifier);
        notifier.reset();
        notifier.initialize();
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// 请求权限并初始化
  Future<void> _requestPermissionAndInitialize() async {
    final result = await PermissionUtils.requestStoragePermission();

    if (!mounted) return;

    setState(() {
      _permissionResult = result;
    });

    if (result.isGranted) {
      final notifier = ref.read(localFilePickerProvider.notifier);
      notifier.reset();
      notifier.initialize();
    }
  }

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final scaffoldBg = appColors?.scaffoldBackground ?? Colors.white;
    final textColor = appColors?.defaultTextColor ?? const Color(0xFF1F2329);
    final primaryBlue = appColors?.primaryBlue ?? const Color(0xFF317EF9);

    final state = ref.watch(localFilePickerProvider);
    final notifier = ref.read(localFilePickerProvider.notifier);

    return PopScope(
      canPop: state.isAtRoot,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          notifier.goBack();
        }
      },
      child: Scaffold(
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
                state: state,
                notifier: notifier,
              ),
              // 内容区域
              Expanded(child: _buildContent(context, state, notifier)),
              // 底部上传栏
              UploadBottomBar(
                uploadPath: widget.uploadPath,
                selectedCount: state.selectedFileCount,
                onUpload: () => _handleUpload(context, state),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(
    BuildContext context, {
    required AppColors? appColors,
    required Color textColor,
    required Color primaryBlue,
    required LocalFilePickerState state,
    required LocalFilePickerNotifier notifier,
  }) {
    return Container(
      height: 88.h,
      padding: EdgeInsets.symmetric(horizontal: 8.w),
      child: Row(
        children: [
          // 返回按钮
          SizedBox(
            width: 80.w,
            child: IconButton(
              padding: EdgeInsets.zero,
              iconSize: 46.r,
              onPressed: () {
                if (state.isAtRoot) {
                  context.pop();
                } else {
                  notifier.goBack();
                }
              },
              icon: Icon(
                Icons.arrow_back_ios_new,
                size: 46.r,
                color: textColor,
              ),
            ),
          ),
          // 标题
          Expanded(
            child: Text(
              state.currentName.isEmpty ? '选择文件' : state.currentName,
              style: TextStyle(
                fontSize: 32.sp,
                fontWeight: FontWeight.w600,
                color: textColor,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          // 全选按钮 - 固定宽度防止标题偏移
          SizedBox(
            width: 80.w,
            child: TextButton(
              onPressed: notifier.selectAll,
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              child: Text(
                notifier.isAllSelected ? '取消' : '全选',
                style: TextStyle(fontSize: 28.sp, color: primaryBlue),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    LocalFilePickerState state,
    LocalFilePickerNotifier notifier,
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
        permissionType: PermissionType.storage,
        permissionResult: _permissionResult,
        onRequestPermission: _requestPermissionAndInitialize,
      );
    }

    // 加载中
    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    // 错误状态（使用统一的权限错误 UI）
    if (state.error != null) {
      // 判断是否是权限相关错误
      final isPermissionError =
          state.error!.contains('权限') ||
          state.error!.contains('Permission') ||
          state.error!.contains('denied');
      if (isPermissionError) {
        return PermissionDeniedView(
          permissionType: PermissionType.storage,
          message: state.error,
          onRequestPermission: _requestPermissionAndInitialize,
          showOpenSettings: true,
        );
      }

      // 其他错误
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
              onPressed: () => notifier.initialize(),
              child: const Text('重试'),
            ),
          ],
        ),
      );
    }

    // 文件列表
    return LocalFileList(
      files: state.files,
      selectedPaths: state.selectedPaths,
      onFileTap: (file) => notifier.toggleSelection(file.path),
      onFolderTap: (folder) => notifier.enterDirectory(folder.path),
    );
  }

  Future<void> _handleUpload(
    BuildContext context,
    LocalFilePickerState state,
  ) async {
    final selectedFiles = state.selectedFilesList;
    if (selectedFiles.isEmpty) return;

    debugPrint(
      '[LocalFilePicker] 上传 ${selectedFiles.length} 个文件到 ${widget.uploadPath}',
    );

    final currentUsername = ref.read(authProvider).username ?? '';

    FileUploadHelper.uploadLocalFiles(
      ref: ref,
      files: selectedFiles,
      currentPath: widget.uploadPath,
      storageUuid: widget.storageUuid,
      storageName: widget.storageName,
      username: currentUsername,
      parentId: widget.parentId,
    );

    ref.read(localFilePickerProvider.notifier).clearSelection();

    if (context.mounted) {
      context.pop();
    }
  }
}
