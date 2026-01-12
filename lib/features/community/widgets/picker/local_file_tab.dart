import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/mime_utils.dart';
import '../../../local_file_picker/providers/local_file_picker_provider.dart';
import '../../../local_file_picker/widgets/local_file_list.dart';
import '../../models/post_attachment.dart';
import 'picker_config.dart';

/// 本地文件选择 Tab
class LocalFileTab extends ConsumerStatefulWidget {
  final PickerConfig config;
  final Function(int count) onSelectionChanged;
  final LocalFileTabController? controller;

  const LocalFileTab({
    super.key,
    required this.config,
    required this.onSelectionChanged,
    this.controller,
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
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    widget.controller?._bind(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final notifier = ref.read(localFilePickerProvider.notifier);
      notifier.reset();
      notifier.initialize();
    });
  }

  @override
  void dispose() {
    widget.controller?._unbind();
    super.dispose();
  }

  bool _handleBack() {
    final state = ref.read(localFilePickerProvider);
    final notifier = ref.read(localFilePickerProvider.notifier);
    if (!state.isAtRoot) {
      notifier.goBack();
      return true;
    }
    return false;
  }

  /// 获取选中的附件列表
  List<PostAttachment> _getSelectedAttachments() {
    final state = ref.read(localFilePickerProvider);
    final selectedFiles = state.selectedFiles;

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
        // 顶部导航栏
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

  Widget _buildNavBar(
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
      decoration: BoxDecoration(
        color: appColors?.scaffoldBackground,
        border: Border(
          bottom: BorderSide(
            color: appColors?.dividerColor ?? Colors.grey[200]!,
          ),
        ),
      ),
      child: Row(
        children: [
          // 返回上一级按钮
          if (!state.isAtRoot)
            SizedBox(
              width: 80.w,
              child: IconButton(
                onPressed: notifier.goBack,
                icon: Icon(Icons.arrow_back_ios, size: 40.r, color: textColor),
              ),
            )
          else
            SizedBox(width: 80.w), // 占位
          // 当前目录名称
          Expanded(
            child: Text(
              state.currentName.isEmpty ? '内部存储' : state.currentName,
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

          // 全选按钮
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
              onPressed: () => notifier.initialize(),
              child: const Text('重试'),
            ),
            SizedBox(height: 12.h),
            ElevatedButton(
              onPressed: () => openAppSettings(),
              child: const Text('打开设置授予“所有文件访问”权限'),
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
}
