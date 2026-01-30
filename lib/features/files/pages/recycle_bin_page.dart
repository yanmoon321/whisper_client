import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../core/theme/app_colors.dart';
import '../models/file_node.dart';
import '../utils/file_format_utils.dart';
import '../providers/recycle_bin_provider.dart';
import '../providers/file_browser_provider.dart';
import '../data/repositories/file_repository.dart';
import '../widgets/common/sort_selector.dart';
import '../widgets/common/skeleton_item.dart';
import '../../../core/services/toast/app_toast.dart';

/// 回收站页面
///
/// 显示已删除的文件和文件夹，支持多选恢复和永久删除
class RecycleBinPage extends ConsumerStatefulWidget {
  const RecycleBinPage({super.key});

  @override
  ConsumerState<RecycleBinPage> createState() => _RecycleBinPageState();
}

class _RecycleBinPageState extends ConsumerState<RecycleBinPage> {
  /// 选中的节点ID集合
  final Set<int> _selectedIds = {};

  /// 是否处于选择模式
  bool get _isSelectionMode => _selectedIds.isNotEmpty;

  /// 排序配置
  SortConfig _sortConfig = const SortConfig();

  /// 是否应该显示骨架屏（延迟显示，避免快速加载时闪烁）
  bool _shouldShowSkeleton = false;

  @override
  void initState() {
    super.initState();
    // 进入页面时从接口加载回收站列表
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(recycleBinProvider.notifier).loadFromApi();
      // 延迟 200ms 后才显示骨架屏，避免快速加载时闪烁
      Future.delayed(const Duration(milliseconds: 300), () {
        if (mounted && ref.read(recycleBinProvider).isLoading) {
          setState(() {
            _shouldShowSkeleton = true;
          });
        }
      });
    });
  }

  /// 切换选中状态
  void _toggleSelection(FileNode item) {
    setState(() {
      if (_selectedIds.contains(item.nodeid)) {
        _selectedIds.remove(item.nodeid);
      } else {
        _selectedIds.add(item.nodeid);
      }
    });
  }

  /// 取消选择
  void _cancelSelection() {
    setState(() {
      _selectedIds.clear();
    });
  }

  /// 全选/取消全选
  void _toggleSelectAll() {
    final items = ref.read(recycleBinProvider).items;
    setState(() {
      if (_selectedIds.length == items.length) {
        _selectedIds.clear();
      } else {
        _selectedIds.clear();
        _selectedIds.addAll(items.map((e) => e.nodeid));
      }
    });
  }

  /// 恢复选中的文件
  Future<void> _restoreSelected() async {
    if (_selectedIds.isEmpty) return;

    final count = _selectedIds.length;
    final nodeIds = _selectedIds.toList();

    // 乐观更新：先从本地状态移除
    ref.read(recycleBinProvider.notifier).removeItems(nodeIds);

    setState(() {
      _selectedIds.clear();
    });

    // 调用 Repository 恢复文件（内部会刷新目录树缓存）
    final repository = ref.read(fileRepositoryProvider);
    final restoredCount = await repository.restoreNodesFromRecycleBin(nodeIds);

    if (restoredCount > 0) {
      // 通知文件管理页面重新加载当前目录（从缓存读取）
      ref.read(fileBrowserProvider.notifier).reloadCurrentDirectory();
    }

    if (mounted) {
      if (restoredCount == count) {
        AppToast.success('已恢复 $restoredCount 个项目', context: context);
      } else if (restoredCount > 0) {
        AppToast.warning('已恢复 $restoredCount/$count 个项目', context: context);
        // 部分失败时重新拉取以同步状态
        ref.read(recycleBinProvider.notifier).refresh();
      } else {
        AppToast.error('恢复失败', context: context);
        // 全部失败时重新拉取以恢复状态
        ref.read(recycleBinProvider.notifier).refresh();
      }
    }
  }

  /// 永久删除选中的文件
  Future<void> _deleteSelected() async {
    if (_selectedIds.isEmpty) return;
    final confirmed = await _showDeleteConfirmDialog();
    if (!confirmed) return;

    final count = _selectedIds.length;
    final nodeIds = _selectedIds.toList();

    // 乐观更新：先从本地状态移除
    ref.read(recycleBinProvider.notifier).removeItems(nodeIds);

    setState(() {
      _selectedIds.clear();
    });

    // 调用 Repository 永久删除
    final repository = ref.read(fileRepositoryProvider);
    final success = await repository.deleteNodes(nodeIds);

    if (mounted) {
      if (success) {
        AppToast.success('已永久删除 $count 个项目', context: context);
      } else {
        AppToast.error('删除失败', context: context);
        // 失败时重新拉取以恢复状态
        ref.read(recycleBinProvider.notifier).refresh();
      }
    }
  }

  /// 显示删除确认对话框
  Future<bool> _showDeleteConfirmDialog() async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('确认删除'),
            content: Text('确定要永久删除选中的 ${_selectedIds.length} 个项目吗？此操作不可恢复。'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('取消'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                style: TextButton.styleFrom(foregroundColor: Colors.red),
                child: const Text('删除'),
              ),
            ],
          ),
        ) ??
        false;
  }

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final recycleBinState = ref.watch(recycleBinProvider);
    final items = recycleBinState.items;
    final isLoading = recycleBinState.isLoading;
    final isAllSelected =
        _selectedIds.length == items.length && items.isNotEmpty;
    final bottomPadding = MediaQuery.of(context).viewPadding.bottom;

    return Scaffold(
      backgroundColor: appColors?.scaffoldBackground,
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                // 普通顶部栏
                _buildNormalAppBar(appColors),
                // 排序控制栏
                _buildSortBar(appColors),
                // 列表内容
                Expanded(
                  child: _buildContent(appColors, _sortItems(items), isLoading),
                ),
              ],
            ),
            // 选择模式顶部栏（动画滑入）
            _buildSelectionTopBar(appColors, isAllSelected),
            // 底部操作栏（动画滑入）
            _buildBottomActionBar(appColors, bottomPadding),
          ],
        ),
      ),
    );
  }

  /// 构建普通顶部栏
  Widget _buildNormalAppBar(AppColors? appColors) {
    return Container(
      height: 100.h,
      padding: EdgeInsets.symmetric(horizontal: 24.w),
      color: appColors?.scaffoldBackground,
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Icon(
              Icons.arrow_back_ios_new,
              size: 46.r,
              color: appColors?.iconColor,
            ),
          ),
          SizedBox(width: 24.w),
          Text(
            '回收站',
            style: TextStyle(
              fontSize: 36.sp,
              fontWeight: FontWeight.w600,
              color: appColors?.defaultTextColor,
            ),
          ),
        ],
      ),
    );
  }

  /// 构建排序控制栏
  Widget _buildSortBar(AppColors? appColors) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 16.h),
      child: Align(
        alignment: Alignment.centerLeft,
        child: SortSelector(
          config: _sortConfig,
          onChanged: (config) {
            setState(() {
              _sortConfig = config;
            });
          },
        ),
      ),
    );
  }

  /// 对回收站项目进行排序
  List<FileNode> _sortItems(List<FileNode> items) {
    if (items.isEmpty) return items;

    final sortedItems = List<FileNode>.from(items);
    sortedItems.sort((a, b) {
      int result;
      switch (_sortConfig.field) {
        case SortField.name:
          result = a.name.toLowerCase().compareTo(b.name.toLowerCase());
          break;
        case SortField.createTime:
        case SortField.modifyTime:
          final aTime = a.modifiedAt ?? DateTime(1970);
          final bTime = b.modifiedAt ?? DateTime(1970);
          result = aTime.compareTo(bTime);
          break;
        case SortField.size:
          final aSize = a.sizeBytes ?? 0;
          final bSize = b.sizeBytes ?? 0;
          result = aSize.compareTo(bSize);
          break;
      }

      if (_sortConfig.direction == SortDirection.desc) {
        result = -result;
      }

      return result;
    });

    return sortedItems;
  }

  /// 构建选择模式顶部栏
  Widget _buildSelectionTopBar(AppColors? appColors, bool isAllSelected) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      height: kToolbarHeight,
      child: ClipRect(
        child: AnimatedSlide(
          offset: _isSelectionMode ? Offset.zero : const Offset(0, -1),
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          child: Material(
            color: appColors?.scaffoldBackground,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(
                    onPressed: _cancelSelection,
                    child: Text(
                      '取消',
                      style: TextStyle(
                        fontSize: 30.sp,
                        color: appColors?.defaultTextColor,
                      ),
                    ),
                  ),
                  Text(
                    '已选 ${_selectedIds.length} 项',
                    style: TextStyle(
                      fontSize: 32.sp,
                      fontWeight: FontWeight.bold,
                      color: appColors?.defaultTextColor,
                    ),
                  ),
                  TextButton(
                    onPressed: _toggleSelectAll,
                    child: Text(
                      isAllSelected ? '取消全选' : '全选',
                      style: TextStyle(
                        fontSize: 30.sp,
                        color: appColors?.primaryBlue,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// 构建底部操作栏（胶囊形式）
  Widget _buildBottomActionBar(AppColors? appColors, double bottomPadding) {
    return Positioned(
      bottom: 40.h,
      left: 0,
      right: 0,
      child: Center(
        child: AnimatedSlide(
          offset: _isSelectionMode ? Offset.zero : const Offset(0, 2),
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          child: AnimatedOpacity(
            opacity: _isSelectionMode ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 200),
            child: Container(
              height: 110.h,
              padding: EdgeInsets.symmetric(horizontal: 68.w),
              decoration: BoxDecoration(
                color: appColors?.scaffoldBackground,
                borderRadius: BorderRadius.circular(64),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x40000000),
                    blurRadius: 16,
                    offset: Offset(0, 8),
                    spreadRadius: -4,
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildBottomAction(
                    appColors: appColors,
                    icon: Icons.restore,
                    label: '恢复',
                    onTap: _restoreSelected,
                  ),
                  SizedBox(width: 80.w),
                  _buildBottomAction(
                    appColors: appColors,
                    icon: Icons.delete_forever,
                    label: '删除',
                    onTap: _deleteSelected,
                    color: Colors.red,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// 构建底部操作按钮
  Widget _buildBottomAction({
    required AppColors? appColors,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    Color? color,
  }) {
    final defaultColor = appColors?.iconColor ?? Colors.black87;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(64),
      child: SizedBox(
        height: 80.h,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.w),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 44.r, color: color ?? defaultColor),
              SizedBox(height: 4.h),
              Text(
                label,
                style: TextStyle(fontSize: 22.sp, color: color ?? defaultColor),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 构建内容区域
  Widget _buildContent(
    AppColors? appColors,
    List<FileNode> items,
    bool isLoading,
  ) {
    // 只有加载超过 200ms 才显示骨架屏，避免快速加载时闪烁
    if (isLoading && _shouldShowSkeleton) {
      return const SkeletonList();
    }
    // 加载中但还没到显示骨架屏的时间，显示空白
    if (isLoading) {
      return const SizedBox.shrink();
    }
    if (items.isEmpty) {
      return _buildEmptyState(appColors);
    }
    return ListView.builder(
      padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 16.h),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        return _buildListItem(item, appColors);
      },
    );
  }

  /// 构建空状态
  Widget _buildEmptyState(AppColors? appColors) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.delete_outline, size: 120.r, color: appColors?.hintText),
          SizedBox(height: 24.h),
          Text(
            '回收站为空',
            style: TextStyle(
              fontSize: 32.sp,
              color: appColors?.explainTextColor,
            ),
          ),
        ],
      ),
    );
  }

  /// 构建列表项
  Widget _buildListItem(FileNode item, AppColors? appColors) {
    final isSelected = _selectedIds.contains(item.nodeid);

    return GestureDetector(
      onTap: () => _toggleSelection(item),
      child: Container(
        margin: EdgeInsets.only(bottom: 16.h),
        padding: EdgeInsets.symmetric(vertical: 20.h, horizontal: 16.w),
        decoration: BoxDecoration(
          color: isSelected
              ? appColors?.selectedBackground
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12.r),
        ),
        child: Row(
          children: [
            _buildIcon(item),
            SizedBox(width: 20.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    style: TextStyle(
                      fontSize: 28.sp,
                      fontWeight: FontWeight.w500,
                      color: appColors?.defaultTextColor,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: 8.h),
                  Text(
                    _buildSubtitle(item),
                    style: TextStyle(
                      fontSize: 20.sp,
                      color: appColors?.explainTextColor,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            _buildSelectionCircle(isSelected, appColors),
          ],
        ),
      ),
    );
  }

  /// 构建文件/文件夹图标
  Widget _buildIcon(FileNode item) {
    // 使用固定大小容器确保对齐
    return SizedBox(
      width: 70.w,
      height: 70.h,
      child: Center(
        child: item.isDirectory
            ? SvgPicture.asset(
                'assets/icons/folder_icon.svg',
                width: 70.w,
                height: 70.h,
              )
            : Builder(
                builder: (context) {
                  final (iconData, iconColor) = FileFormatUtils.getFileIcon(
                    item.name,
                  );
                  return Icon(iconData, size: 56.r, color: iconColor);
                },
              ),
      ),
    );
  }

  /// 构建副标题
  String _buildSubtitle(FileNode item) {
    final storageName = item.storageName ?? '';
    final date = FileFormatUtils.formatDate(item.modifiedAt);
    if (item.isDirectory) {
      return storageName.isNotEmpty ? '$storageName    $date' : date;
    }
    final size = FileFormatUtils.formatBytes(item.sizeBytes);
    if (storageName.isNotEmpty) {
      return '$storageName    $size    $date';
    }
    return '$size    $date';
  }

  /// 构建选择圆圈
  Widget _buildSelectionCircle(bool isSelected, AppColors? appColors) {
    final primaryBlue = appColors?.primaryBlue ?? Colors.blue;
    final borderColor = appColors?.hintText ?? const Color(0xFFD9D9D9);

    return Container(
      width: 40.r,
      height: 40.r,
      decoration: BoxDecoration(
        color: isSelected ? primaryBlue : Colors.transparent,
        shape: BoxShape.circle,
        border: Border.all(
          color: isSelected ? primaryBlue : borderColor,
          width: 1,
        ),
      ),
      child: isSelected
          ? Icon(Icons.check, size: 28.r, color: Colors.white)
          : null,
    );
  }
}
