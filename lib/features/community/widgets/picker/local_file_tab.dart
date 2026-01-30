import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/mime_utils.dart';
import '../../../../core/utils/permission_utils.dart';
import '../../../../core/widgets/common/permission_denied_view.dart';
import '../../../local_file_picker/providers/local_file_picker_provider.dart';
import '../../../local_file_picker/widgets/local_file_list.dart';
import '../../models/post_attachment.dart';
import 'picker_config.dart';

/// 本地文件选择 Tab
class LocalFileTab extends ConsumerStatefulWidget {
  final PickerConfig config;
  final Function(int count) onSelectionChanged;
  final LocalFileTabController? controller;

  /// 另一个 Tab 的选中数量（用于计算总数限制）
  final int otherTabSelectedCount;

  /// 获取全局选择序号（从 1 开始，未选中返回 null）
  final int? Function(String path)? getGlobalSelectionIndex;

  /// 添加到全局选择列表
  final void Function(String path)? onAddToGlobalSelection;

  /// 从全局选择列表移除
  final void Function(String path)? onRemoveFromGlobalSelection;

  const LocalFileTab({
    super.key,
    required this.config,
    required this.onSelectionChanged,
    this.controller,
    this.otherTabSelectedCount = 0,
    this.getGlobalSelectionIndex,
    this.onAddToGlobalSelection,
    this.onRemoveFromGlobalSelection,
  });

  @override
  ConsumerState<LocalFileTab> createState() => _LocalFileTabState();
}

class LocalFileTabController {
  _LocalFileTabState? _state;

  void _bind(_LocalFileTabState state) {
    _state = state;
  }

  void _unbind() {
    _state = null;
  }

  /// 处理返回按键
  /// 返回 true 表示已处理（不需要退出页面），false 表示未处理（可以退出页面）
  bool handleBack() {
    return _state?._handleBack() ?? false;
  }

  /// 获取选中的附件列表
  /// 将选中的本地文件转换为 PostAttachment
  List<PostAttachment> getSelectedAttachments() {
    return _state?._getSelectedAttachments() ?? [];
  }
}

class _LocalFileTabState extends ConsumerState<LocalFileTab>
    with AutomaticKeepAliveClientMixin, WidgetsBindingObserver {
  @override
  bool get wantKeepAlive => true;

  /// 权限请求结果
  PermissionResult? _permissionResult;

  /// 计算剩余可选数量
  int get _remainingLimit =>
      widget.config.maxCount -
      widget.config.alreadySelectedCount -
      widget.otherTabSelectedCount;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.controller?._bind(this);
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
      debugPrint('[LocalFileTab] 应用恢复，检查权限状态...');
      final result = await PermissionUtils.checkStoragePermission();
      debugPrint(
        '[LocalFileTab] 检查结果: ${result.status}, isGranted: ${result.isGranted}',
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
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.controller?._unbind();
    super.dispose();
  }

  bool _handleBack() {
    // 如果权限未授予，允许直接退出选择器
    if (_permissionResult?.isGranted != true) {
      return false;
    }

    final state = ref.read(localFilePickerProvider);
    final notifier = ref.read(localFilePickerProvider.notifier);
    if (!state.isAtRoot) {
      notifier.goBack();
      return true;
    }
    return false;
  }

  /// 处理文件选择，检查数量限制
  void _handleFileSelection(
    dynamic file,
    LocalFilePickerState state,
    LocalFilePickerNotifier notifier,
  ) {
    final maxTotal =
        widget.config.maxCount - widget.config.alreadySelectedCount;
    final isSelected = state.selectedPaths.contains(file.path);

    if (isSelected) {
      // 取消选择：先从全局列表移除，再更新本地状态
      widget.onRemoveFromGlobalSelection?.call(file.path);
      notifier.toggleSelection(file.path);
      return;
    }

    final currentCount = state.selectedFileCount;
    final remainingLimit = _remainingLimit;
    if (remainingLimit <= 0 || currentCount >= remainingLimit) {
      final message = remainingLimit <= 0
          ? '已达到最大可选数量（最多可选 $maxTotal 个）'
          : '最多还能选择 ${remainingLimit - currentCount} 个文件（总共最多 $maxTotal 个）';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
      );
      return;
    }

    // 选择：先更新本地状态，再添加到全局列表
    notifier.toggleSelection(file.path);
    widget.onAddToGlobalSelection?.call(file.path);
  }

  /// 获取选中的附件列表
  List<PostAttachment> _getSelectedAttachments() {
    final state = ref.read(localFilePickerProvider);
    final selectedFiles = state.selectedFilesList;

    return selectedFiles.map((file) {
      // 使用 MimeUtils 获取 MIME 类型
      final mimeType = MimeUtils.getMimeType(file.name);

      return PostAttachment(
        path: '', // 本地文件不需要 NAS 路径
        fileName: file.name,
        fileType: mimeType,
        source: AttachmentSourceType.local,
        localFilePath: file.path, // 本地文件完整路径，用于上传
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final appColors = AppColors.of(context);
    final textColor = appColors?.defaultTextColor ?? const Color(0xFF1F2329);
    final primaryBlue = appColors?.primaryBlue ?? const Color(0xFF317EF9);

    final state = ref.watch(localFilePickerProvider);
    final notifier = ref.read(localFilePickerProvider.notifier);

    // 监听选中数量变化
    ref.listen(
      localFilePickerProvider.select((s) => s.selectedFileCount),
      (_, count) => widget.onSelectionChanged(count),
    );

    return Column(
      children: [
        // 顶部导航栏（仅在权限已授予时显示）
        if (_permissionResult?.isGranted == true)
          _buildNavBar(
            context,
            appColors: appColors,
            textColor: textColor,
            primaryBlue: primaryBlue,
            state: state,
            notifier: notifier,
          ),
        // 内容区域
        Expanded(child: _buildContent(context, state, notifier)),
      ],
    );
  }

  /// 从路径中提取面包屑段（相对于内部存储根目录）
  List<String> _getPathSegments(String currentPath) {
    const rootPath = '/storage/emulated/0';
    if (currentPath.isEmpty || currentPath == rootPath) {
      return [];
    }
    // 移除根路径前缀，获取相对路径
    final relativePath = currentPath.startsWith(rootPath)
        ? currentPath.substring(rootPath.length)
        : currentPath;
    return relativePath.split('/').where((s) => s.isNotEmpty).toList();
  }

  /// 面包屑点击跳转
  Future<void> _onBreadcrumbTap(
    int index,
    LocalFilePickerNotifier notifier,
  ) async {
    const rootPath = '/storage/emulated/0';
    if (index < 0) {
      // 点击根目录
      await notifier.navigateToPath(rootPath);
      return;
    }

    final state = ref.read(localFilePickerProvider);
    final segments = _getPathSegments(state.currentPath);
    if (index >= segments.length) return;

    // 构建目标路径
    final targetSegments = segments.sublist(0, index + 1);
    final targetPath = '$rootPath/${targetSegments.join('/')}';

    await notifier.navigateToPath(targetPath);
  }

  /// 构建面包屑导航（与 NAS 选择器样式一致）
  Widget _buildNavBar(
    BuildContext context, {
    required AppColors? appColors,
    required Color textColor,
    required Color primaryBlue,
    required LocalFilePickerState state,
    required LocalFilePickerNotifier notifier,
  }) {
    final segments = _getPathSegments(state.currentPath);

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 16.h),
      alignment: Alignment.centerLeft,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
        decoration: BoxDecoration(
          color: appColors?.cardBackground ?? Colors.white,
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(
            color: appColors?.dividerColor ?? Colors.grey[300]!,
          ),
        ),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 根目录（内部存储）
              GestureDetector(
                onTap: () => _onBreadcrumbTap(-1, notifier),
                child: Text(
                  '内部存储',
                  style: TextStyle(
                    fontSize: 26.sp,
                    fontWeight: FontWeight.w600,
                    color: segments.isEmpty
                        ? appColors?.explainTextColor
                        : appColors?.defaultTextColor,
                  ),
                ),
              ),
              // 子目录
              ...segments.asMap().entries.map((entry) {
                final index = entry.key;
                final segment = entry.value;
                final isLast = index == segments.length - 1;
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6.w),
                      child: Text(
                        '>',
                        style: TextStyle(
                          fontSize: 26.sp,
                          color: isLast
                              ? appColors?.explainTextColor
                              : appColors?.defaultTextColor,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => _onBreadcrumbTap(index, notifier),
                      child: Text(
                        segment,
                        style: TextStyle(
                          fontSize: 26.sp,
                          fontWeight: FontWeight.w600,
                          color: isLast
                              ? appColors?.explainTextColor
                              : appColors?.defaultTextColor,
                        ),
                      ),
                    ),
                  ],
                );
              }),
            ],
          ),
        ),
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
    // 计算是否禁用选择（已达到最大数量）
    final isSelectionDisabled = _remainingLimit - state.selectedFileCount <= 0;

    return LocalFileList(
      files: state.files,
      selectedPaths: state.selectedPaths,
      onFileTap: (file) => _handleFileSelection(file, state, notifier),
      onFolderTap: (folder) => notifier.enterDirectory(folder.path),
      getSelectionNumber: widget.getGlobalSelectionIndex,
      isSelectionDisabled: isSelectionDisabled,
    );
  }
}
