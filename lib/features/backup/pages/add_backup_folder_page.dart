import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../core/services/nas/nas_bridge.dart';
import '../../../core/services/toast/app_toast.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/file_data_utils.dart';
import '../models/backup_repo.dart';
import '../providers/backup_coordinator.dart';

/// 添加备份目录页面
///
/// 表单：选择仓库（下拉）+ 选择文件夹（文件选择器）
/// 文件夹节点自带 uuid（存储空间 UUID），无需单独选择存储空间
/// 满足需求 4.1, 4.2, 4.3, 4.4, 4.5
class AddBackupFolderPage extends ConsumerStatefulWidget {
  const AddBackupFolderPage({super.key});

  @override
  ConsumerState<AddBackupFolderPage> createState() =>
      _AddBackupFolderPageState();
}

class _AddBackupFolderPageState extends ConsumerState<AddBackupFolderPage> {
  // 表单状态
  BackupRepo? _selectedRepo;
  // 选中的文件夹节点（包含 uuid, nodename 等信息）
  Map<String, dynamic>? _selectedFolder;

  // 提交状态
  bool _isSubmitting = false;

  /// 获取选中文件夹的显示路径
  String get _displayPath {
    if (_selectedFolder == null) return '';
    final name = _selectedFolder!['nodename'] as String? ?? '';
    return '/$name';
  }

  /// 提交表单
  ///
  /// 满足需求 4.3, 4.4, 4.5
  Future<void> _submit() async {
    // 验证表单
    if (_selectedRepo == null) {
      AppToast.error('请选择远程仓库');
      return;
    }
    if (_selectedFolder == null) {
      AppToast.error('请选择备份文件夹');
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final coordinator = ref.read(backupCoordinatorProvider.notifier);
      // 从选中的文件夹节点获取 uuid
      final storageUuid = _selectedFolder!['uuid'] as String? ?? '';
      final folderName = _selectedFolder!['nodename'] as String? ?? '';
      // 路径格式：文件夹名（不带前导斜杠）
      final path = folderName;

      final success = await coordinator.addFolder(
        repoId: _selectedRepo!.repoId,
        storageUuid: storageUuid,
        path: path,
      );

      if (success) {
        // 成功后返回并显示成功反馈
        // 满足需求 4.4
        AppToast.success('添加备份目录成功');
        if (mounted) {
          context.pop();
        }
      }
      // 失败时 Coordinator 已经显示了错误消息
      // 满足需求 4.5：保留用户输入
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final state = ref.watch(backupCoordinatorProvider);

    return Scaffold(
      backgroundColor: appColors?.scaffoldBackground ?? Colors.white,
      appBar: _buildAppBar(appColors),
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 24.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 选择仓库
            _buildRepoSelector(appColors, state.repos),
            SizedBox(height: 32.h),
            // 选择文件夹
            _buildFolderSelector(appColors),
            SizedBox(height: 48.h),
            // 提交按钮
            _buildSubmitButton(appColors),
          ],
        ),
      ),
    );
  }

  /// 构建 AppBar
  PreferredSizeWidget _buildAppBar(AppColors? appColors) {
    return AppBar(
      backgroundColor: appColors?.scaffoldBackground ?? Colors.white,
      elevation: 0,
      leading: IconButton(
        padding: EdgeInsets.zero,
        iconSize: 46.r,
        icon: Icon(
          Icons.arrow_back_ios_new,
          color: appColors?.defaultTextColor ?? const Color(0xFF1F2329),
          size: 46.r,
        ),
        onPressed: () => context.pop(),
      ),
      centerTitle: true,
      title: Text(
        '添加备份目录',
        style: TextStyle(
          fontSize: 36.sp,
          fontWeight: FontWeight.w600,
          color: appColors?.defaultTextColor ?? const Color(0xFF1F2329),
        ),
      ),
    );
  }

  /// 构建仓库选择器
  ///
  /// 满足需求 4.2
  Widget _buildRepoSelector(AppColors? appColors, List<BackupRepo> repos) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle(appColors, '选择远程仓库'),
        SizedBox(height: 16.h),
        Container(
          decoration: BoxDecoration(
            color: appColors?.cardBackground ?? Colors.white,
            borderRadius: BorderRadius.circular(16.r),
            border: Border.all(
              color: appColors?.dividerColor ?? const Color(0xFFE5E6EB),
            ),
          ),
          child: repos.isEmpty
              ? _buildEmptyRepoHint(appColors)
              : _buildRepoDropdown(appColors, repos),
        ),
      ],
    );
  }

  /// 构建空仓库提示
  Widget _buildEmptyRepoHint(AppColors? appColors) {
    return Padding(
      padding: EdgeInsets.all(24.r),
      child: Row(
        children: [
          Icon(
            Icons.info_outline,
            size: 40.r,
            color: appColors?.hintText ?? const Color(0xFFBBBFC4),
          ),
          SizedBox(width: 16.w),
          Expanded(
            child: Text(
              '暂无可用的远程仓库，请先在后台创建仓库',
              style: TextStyle(
                fontSize: 28.sp,
                color: appColors?.hintText ?? const Color(0xFFBBBFC4),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 构建仓库下拉选择器
  Widget _buildRepoDropdown(AppColors? appColors, List<BackupRepo> repos) {
    return DropdownButtonHideUnderline(
      child: DropdownButton<BackupRepo>(
        value: _selectedRepo,
        hint: Padding(
          padding: EdgeInsets.symmetric(horizontal: 24.w),
          child: Text(
            '请选择仓库',
            style: TextStyle(
              fontSize: 30.sp,
              color: appColors?.hintText ?? const Color(0xFFBBBFC4),
            ),
          ),
        ),
        isExpanded: true,
        icon: Padding(
          padding: EdgeInsets.only(right: 16.w),
          child: Icon(
            Icons.keyboard_arrow_down,
            size: 48.r,
            color: appColors?.explainTextColor ?? const Color(0xFF6C737E),
          ),
        ),
        items: repos.map((repo) {
          return DropdownMenuItem<BackupRepo>(
            value: repo,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 24.w),
              child: Row(
                children: [
                  _buildRepoCategoryIcon(repo.category),
                  SizedBox(width: 16.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          repo.repository,
                          style: TextStyle(
                            fontSize: 28.sp,
                            color:
                                appColors?.defaultTextColor ??
                                const Color(0xFF1F2329),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          repo.category.toUpperCase(),
                          style: TextStyle(
                            fontSize: 22.sp,
                            color:
                                appColors?.explainTextColor ??
                                const Color(0xFF6C737E),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
        onChanged: (repo) {
          setState(() => _selectedRepo = repo);
        },
      ),
    );
  }

  /// 构建仓库类型图标
  Widget _buildRepoCategoryIcon(String category) {
    IconData iconData;
    Color iconColor;

    switch (category.toLowerCase()) {
      case 'b2':
        iconData = Icons.cloud_outlined;
        iconColor = Colors.blue;
        break;
      case 'sftp':
        iconData = Icons.folder_shared_outlined;
        iconColor = Colors.orange;
        break;
      case 'rest':
        iconData = Icons.api_outlined;
        iconColor = Colors.green;
        break;
      default:
        iconData = Icons.storage_outlined;
        iconColor = const Color(0xFF6C737E);
    }

    return Container(
      width: 56.r,
      height: 56.r,
      decoration: BoxDecoration(
        color: iconColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Icon(iconData, size: 32.r, color: iconColor),
    );
  }

  /// 构建文件夹选择器
  ///
  /// 满足需求 4.2
  Widget _buildFolderSelector(AppColors? appColors) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle(appColors, '选择备份文件夹'),
        SizedBox(height: 16.h),
        GestureDetector(
          onTap: _openFolderPicker,
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 20.h),
            decoration: BoxDecoration(
              color: appColors?.cardBackground ?? Colors.white,
              borderRadius: BorderRadius.circular(16.r),
              border: Border.all(
                color: appColors?.dividerColor ?? const Color(0xFFE5E6EB),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 56.r,
                  height: 56.r,
                  decoration: BoxDecoration(
                    color: Colors.amber.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: Icon(
                    Icons.folder_outlined,
                    size: 32.r,
                    color: Colors.amber.shade700,
                  ),
                ),
                SizedBox(width: 16.w),
                Expanded(
                  child: Text(
                    _selectedFolder == null ? '点击选择文件夹' : _displayPath,
                    style: TextStyle(
                      fontSize: 30.sp,
                      color: _selectedFolder == null
                          ? (appColors?.hintText ?? const Color(0xFFBBBFC4))
                          : (appColors?.defaultTextColor ??
                                const Color(0xFF1F2329)),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios,
                  size: 32.r,
                  color: appColors?.explainTextColor ?? const Color(0xFF6C737E),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// 打开文件夹选择器
  Future<void> _openFolderPicker() async {
    if ((NasBridge.dirTree ?? const <Map<String, dynamic>>[]).isEmpty) {
      await FileDataUtils.refreshDirTree(ref);
    }

    // 使用底部弹窗显示文件夹选择器
    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _FolderPickerSheet(selectedFolder: _selectedFolder),
    );

    if (result != null) {
      setState(() => _selectedFolder = result);
    }
  }

  /// 构建 Section 标题
  Widget _buildSectionTitle(AppColors? appColors, String title) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 28.sp,
        fontWeight: FontWeight.w500,
        color: appColors?.explainTextColor ?? const Color(0xFF6C737E),
      ),
    );
  }

  /// 构建提交按钮
  Widget _buildSubmitButton(AppColors? appColors) {
    final isEnabled =
        _selectedRepo != null && _selectedFolder != null && !_isSubmitting;

    return SizedBox(
      width: double.infinity,
      height: 96.h,
      child: ElevatedButton(
        onPressed: isEnabled ? _submit : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: appColors?.primaryBlue ?? Colors.blue,
          disabledBackgroundColor: (appColors?.primaryBlue ?? Colors.blue)
              .withValues(alpha: 0.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16.r),
          ),
          elevation: 0,
        ),
        child: _isSubmitting
            ? SizedBox(
                width: 40.r,
                height: 40.r,
                child: const CircularProgressIndicator(
                  strokeWidth: 3,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : Text(
                '确认添加',
                style: TextStyle(
                  fontSize: 32.sp,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
      ),
    );
  }
}

/// 文件夹选择器底部弹窗
///
/// 显示所有一级文件夹（parentid == 0 且 isdir == true）
/// 选中后返回完整的节点数据（包含 uuid）
class _FolderPickerSheet extends StatefulWidget {
  final Map<String, dynamic>? selectedFolder;

  const _FolderPickerSheet({this.selectedFolder});

  @override
  State<_FolderPickerSheet> createState() => _FolderPickerSheetState();
}

class _FolderPickerSheetState extends State<_FolderPickerSheet> {
  // 选中的文件夹节点
  Map<String, dynamic>? _selectedFolder;
  // 一级文件夹列表
  List<Map<String, dynamic>> _folders = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _selectedFolder = widget.selectedFolder;
    _loadFolders();
  }

  /// 加载一级文件夹列表
  ///
  /// dirTree 结构说明：
  /// - API 返回嵌套结构，setDirTree 会扁平化
  /// - 存储空间根节点：parentid == 0
  /// - 一级文件夹：parentid == 存储空间的 nodeid
  ///
  /// 所以需要先找存储空间根节点，再找它们的直接子文件夹
  void _loadFolders() {
    setState(() => _isLoading = true);

    final tree = NasBridge.dirTree ?? [];
    final folders = tree.where((node) {
      final parentId = node['parentid'] as int? ?? -1;
      if (parentId != 0) return false;
      final type = node['type']?.toString();
      return type == 'dir';
    }).toList();

    // 按名称排序
    folders.sort((a, b) {
      final nameA = (a['nodename'] as String? ?? '').toLowerCase();
      final nameB = (b['nodename'] as String? ?? '').toLowerCase();
      return nameA.compareTo(nameB);
    });

    setState(() {
      _folders = folders;
      _isLoading = false;
    });
  }

  /// 选择文件夹
  void _selectFolder(Map<String, dynamic> folder) {
    setState(() => _selectedFolder = folder);
  }

  /// 确认选择
  void _confirmSelection() {
    if (_selectedFolder != null) {
      Navigator.of(context).pop(_selectedFolder);
    }
  }

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    return Container(
      height: MediaQuery.of(context).size.height * 0.6,
      decoration: BoxDecoration(
        color: appColors?.scaffoldBackground ?? Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      child: Column(
        children: [
          // 顶部拖动条
          Container(
            margin: EdgeInsets.only(top: 12.h),
            width: 80.w,
            height: 8.h,
            decoration: BoxDecoration(
              color: appColors?.dividerColor ?? const Color(0xFFE5E6EB),
              borderRadius: BorderRadius.circular(4.r),
            ),
          ),
          // 标题栏
          _buildHeader(appColors),
          // 分隔线
          Container(
            height: 1,
            color: appColors?.dividerColor ?? const Color(0xFFE5E6EB),
          ),
          // 文件夹列表
          Expanded(child: _buildFolderList(appColors)),
          // 底部操作栏
          _buildBottomBar(appColors),
        ],
      ),
    );
  }

  /// 构建标题栏
  Widget _buildHeader(AppColors? appColors) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 16.h),
      child: Row(
        children: [
          SizedBox(width: 48.r),
          // 标题
          Expanded(
            child: Text(
              '选择备份文件夹',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 34.sp,
                fontWeight: FontWeight.w600,
                color: appColors?.defaultTextColor ?? const Color(0xFF1F2329),
              ),
            ),
          ),
          // 关闭按钮
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: Icon(
              Icons.close,
              size: 44.r,
              color: appColors?.explainTextColor ?? const Color(0xFF6C737E),
            ),
          ),
        ],
      ),
    );
  }

  /// 构建文件夹列表
  Widget _buildFolderList(AppColors? appColors) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_folders.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.folder_off_outlined,
              size: 80.r,
              color: appColors?.hintText ?? const Color(0xFFBBBFC4),
            ),
            SizedBox(height: 16.h),
            Text(
              '暂无可用的文件夹',
              style: TextStyle(
                fontSize: 28.sp,
                color: appColors?.hintText ?? const Color(0xFFBBBFC4),
              ),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: EdgeInsets.symmetric(vertical: 8.h),
      itemCount: _folders.length,
      separatorBuilder: (context, index) => Container(
        height: 1,
        margin: EdgeInsets.symmetric(horizontal: 32.w),
        color: appColors?.dividerColor ?? const Color(0xFFE5E6EB),
      ),
      itemBuilder: (context, index) {
        final folder = _folders[index];
        return _buildFolderItem(appColors, folder);
      },
    );
  }

  /// 构建文件夹列表项
  Widget _buildFolderItem(AppColors? appColors, Map<String, dynamic> folder) {
    final name = folder['nodename'] as String? ?? '';
    final storageName = folder['storagename'] as String? ?? '';
    final selectedNodeId = _selectedFolder?['nodeid'] as int?;
    final currentNodeId = folder['nodeid'] as int?;
    final isSelected = selectedNodeId == currentNodeId;

    return InkWell(
      onTap: () => _selectFolder(folder),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 20.h),
        child: Row(
          children: [
            Container(
              width: 64.r,
              height: 64.r,
              decoration: BoxDecoration(
                color: Colors.amber.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Icon(
                Icons.folder_outlined,
                size: 36.r,
                color: Colors.amber.shade700,
              ),
            ),
            SizedBox(width: 20.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: TextStyle(
                      fontSize: 30.sp,
                      color:
                          appColors?.defaultTextColor ??
                          const Color(0xFF1F2329),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (storageName.isNotEmpty)
                    Text(
                      storageName,
                      style: TextStyle(
                        fontSize: 24.sp,
                        color:
                            appColors?.explainTextColor ??
                            const Color(0xFF6C737E),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            // 选中状态图标
            if (isSelected)
              Icon(
                Icons.check_circle,
                size: 40.r,
                color: appColors?.primaryBlue ?? Colors.blue,
              ),
          ],
        ),
      ),
    );
  }

  /// 构建底部操作栏
  Widget _buildBottomBar(AppColors? appColors) {
    final isEnabled = _selectedFolder != null;

    return Container(
      padding: EdgeInsets.fromLTRB(32.w, 16.h, 32.w, 32.h),
      decoration: BoxDecoration(
        color: appColors?.cardBackground ?? Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          height: 88.h,
          child: ElevatedButton(
            onPressed: isEnabled ? _confirmSelection : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: appColors?.primaryBlue ?? Colors.blue,
              disabledBackgroundColor: (appColors?.primaryBlue ?? Colors.blue)
                  .withValues(alpha: 0.5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16.r),
              ),
              elevation: 0,
            ),
            child: Text(
              '确认选择',
              style: TextStyle(
                fontSize: 30.sp,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
