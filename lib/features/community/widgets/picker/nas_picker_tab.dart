import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../files/data/repositories/file_repository.dart';
import '../../../files/models/file_node.dart';
import '../../../files/providers/file_browser_provider.dart';
import '../../../files/utils/file_format_utils.dart';
import '../../models/post_attachment.dart';
import 'picker_config.dart';

/// NAS 选择器控制器
class NasPickerController {
  _NasPickerTabState? _state;

  void _bind(_NasPickerTabState state) {
    _state = state;
  }

  void _unbind() {
    _state = null;
  }

  List<PostAttachment> getSelectedAttachments() {
    return _state?._getSelectedAttachments() ?? [];
  }
}

/// NAS 选择器 Tab
class NasPickerTab extends ConsumerStatefulWidget {
  final PickerConfig config;
  final NasPickerController controller;
  final Function(int count) onSelectionChanged;

  const NasPickerTab({
    super.key,
    required this.config,
    required this.controller,
    required this.onSelectionChanged,
  });

  @override
  ConsumerState<NasPickerTab> createState() => _NasPickerTabState();
}

class _NasPickerTabState extends ConsumerState<NasPickerTab>
    with AutomaticKeepAliveClientMixin {
  late String _currentPath;
  List<FileNode> _filteredNodes = [];

  // 选择状态
  Set<int> _selectedNodeIds = {};

  // 页面历史栈
  final List<_PageData> _pageHistory = [];
  int _currentPageIndex = 0;
  late PageController _pageController;

  FileRepository get _repository => ref.read(fileRepositoryProvider);
  bool get _isGridMode => ref.watch(fileBrowserProvider).isGridMode;

  List<String> get _segments =>
      _currentPath.split('/').where((e) => e.isNotEmpty).toList();

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    widget.controller._bind(this);
    _currentPath = '/'; // 默认根目录
    _pageController = PageController();
    _pageHistory.add(_PageData(path: _currentPath, nodes: [], loading: true));

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadNodes();
    });
  }

  @override
  void dispose() {
    widget.controller._unbind();
    _pageController.dispose();
    super.dispose();
  }

  /// 获取选中的附件列表
  List<PostAttachment> _getSelectedAttachments() {
    if (_selectedNodeIds.isEmpty) return [];

    // 获取所有页面中选中的节点
    final selectedNodes = <FileNode>[];
    for (final page in _pageHistory) {
      for (final node in page.nodes) {
        if (_selectedNodeIds.contains(node.nodeid) && !node.isDirectory) {
          selectedNodes.add(node);
        }
      }
    }
    // 也检查当前页面
    for (final node in _filteredNodes) {
      if (_selectedNodeIds.contains(node.nodeid) &&
          !node.isDirectory &&
          !selectedNodes.any((n) => n.nodeid == node.nodeid)) {
        selectedNodes.add(node);
      }
    }

    // 转换为 PostAttachment
    return selectedNodes.map((node) {
      // 直接使用 node.fileType（后端提供的 MIME 类型）
      final fileType = node.fileType ?? 'application/octet-stream';

      // 获取目录路径（不包含文件名）
      final fullPath = node.path;
      final dirPath = fullPath.substring(0, fullPath.lastIndexOf('/'));

      debugPrint('[NasPickerTab] 选中文件: ${node.name}');
      debugPrint('[NasPickerTab]   path: $dirPath');
      debugPrint('[NasPickerTab]   storageUuid: ${node.storageUuid}');
      debugPrint('[NasPickerTab]   fileUuidName: ${node.fileUuidName}');

      return PostAttachment(
        id: node.nodeid,
        // path 是文件在存储空间内的路径（不含 storageUuid）
        // 后续在 PostEditorProvider 中会拼接成完整路径
        path: dirPath.isEmpty ? '/' : dirPath,
        fileName: node.name,
        fileType: fileType,
        // 设置 storageUuid，用于构建完整的 NAS 路径
        storageUuid: node.storageUuid,
        // NAS 文件来源
        source: AttachmentSourceType.nas,
        // 文件 UUID 名称（后端 getDirs 返回）
        fileUuidName: node.fileUuidName,
      );
    }).toList();
  }

  /// 加载节点
  void _loadNodes() {
    final result = _repository.getChildNodesByPathWithInfo(_currentPath);
    final nodes = result.nodes;

    // 过滤文件类型
    final filtered = _filterNodes(nodes);

    setState(() {
      _filteredNodes = filtered;

      if (_pageHistory.isNotEmpty && _currentPageIndex < _pageHistory.length) {
        _pageHistory[_currentPageIndex] = _PageData(
          path: _currentPath,
          nodes: filtered,
          loading: false,
        );
      }
    });
  }

  /// 过滤节点（只显示文件夹和指定类型的文件）
  List<FileNode> _filterNodes(List<FileNode> nodes) {
    return nodes.where((node) {
      // 文件夹始终显示
      if (node.isDirectory) return true;

      // 根据文件类型过滤
      final ext = node.name.split('.').last.toLowerCase();

      if (widget.config.fileType == 'image') {
        return _isImageExtension(ext);
      } else if (widget.config.fileType == 'video') {
        return _isVideoExtension(ext);
      } else if (widget.config.fileType == 'media') {
        // media - 显示图片和视频
        return _isImageExtension(ext) || _isVideoExtension(ext);
      } else {
        // all - 显示所有
        return true;
      }
    }).toList();
  }

  bool _isImageExtension(String ext) {
    const imageExtensions = ['jpg', 'jpeg', 'png', 'gif', 'webp', 'bmp', 'svg'];
    return imageExtensions.contains(ext);
  }

  bool _isVideoExtension(String ext) {
    const videoExtensions = ['mp4', 'mov', 'avi', 'mkv', 'wmv', 'flv', 'webm'];
    return videoExtensions.contains(ext);
  }

  /// 进入文件夹
  void _openFolder(FileNode node) {
    if (!node.isDirectory) return;

    final newPath = node.path;

    setState(() {
      while (_pageHistory.length > _currentPageIndex + 1) {
        _pageHistory.removeLast();
      }
      _pageHistory.add(_PageData(path: newPath, nodes: [], loading: true));
      _currentPageIndex = _pageHistory.length - 1;
      _currentPath = newPath;
    });

    _pageController.animateToPage(
      _currentPageIndex,
      duration: const Duration(milliseconds: 300),
      curve: Curves.linear,
    );

    _loadNodes();
  }

  /// 点击节点
  void _onNodeTap(FileNode node) {
    if (node.isDirectory) {
      _openFolder(node);
    } else {
      _toggleSelection(node);
    }
  }

  /// 切换选择状态
  void _toggleSelection(FileNode node) {
    if (node.isDirectory) return;

    setState(() {
      final newSelectedIds = Set<int>.from(_selectedNodeIds);
      if (newSelectedIds.contains(node.nodeid)) {
        newSelectedIds.remove(node.nodeid);
      } else {
        // 检查是否超过最大数量
        // 计算剩余可选数量 = 配置的最大数量 - 外部已选数量
        final remainingLimit =
            widget.config.maxCount - widget.config.alreadySelectedCount;
        // 如果当前已选数量已经达到限制
        if (newSelectedIds.length >= remainingLimit) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('最多只能选择 $remainingLimit 个文件'),
              duration: const Duration(seconds: 2),
            ),
          );
          return;
        }
        newSelectedIds.add(node.nodeid);
      }
      _selectedNodeIds = newSelectedIds;
      widget.onSelectionChanged(_selectedNodeIds.length);
    });
  }

  /// 返回上一级
  void _goBack() {
    if (_currentPageIndex > 0) {
      final targetIndex = _currentPageIndex - 1;
      setState(() {
        _currentPageIndex = targetIndex;
        _currentPath = _pageHistory[targetIndex].path;
        _filteredNodes = _pageHistory[targetIndex].nodes;
      });
      _pageController.animateToPage(
        targetIndex,
        duration: const Duration(milliseconds: 250),
        curve: Curves.linear,
      );
    }
  }

  /// 面包屑点击
  void _onBreadcrumbTap(int index) {
    if (index < 0) {
      // 根目录，这里不需要 pop，只是回到第一页
      if (_currentPageIndex > 0) {
        setState(() {
          _currentPageIndex = 0;
          _currentPath = _pageHistory[0].path;
          _filteredNodes = _pageHistory[0].nodes;
        });
        _pageController.animateToPage(
          0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.linear,
        );
      }
      return;
    }

    final segs = _segments;
    if (index >= segs.length) return;

    final targetDepth = index + 1;
    final currentDepth = segs.length;
    final targetPageIndex = _currentPageIndex - (currentDepth - targetDepth);

    if (targetPageIndex >= 0 && targetPageIndex < _pageHistory.length) {
      setState(() {
        _currentPageIndex = targetPageIndex;
        _currentPath = _pageHistory[targetPageIndex].path;
        _filteredNodes = _pageHistory[targetPageIndex].nodes;
      });
      _pageController.animateToPage(
        targetPageIndex,
        duration: const Duration(milliseconds: 300),
        curve: Curves.linear,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final appColors = AppColors.of(context);
    final segs = _segments;

    return PopScope(
      canPop: _currentPageIndex == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _currentPageIndex > 0) {
          _goBack();
        }
      },
      child: Column(
        children: [
          // 面包屑导航
          _buildBreadcrumb(context, segs, appColors),
          // 内容区域
          Expanded(
            child: PageView.builder(
              controller: _pageController,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _pageHistory.length,
              itemBuilder: (context, index) {
                final pageData = _pageHistory[index];
                if (pageData.loading) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (pageData.nodes.isEmpty) {
                  return _buildEmptyState(appColors);
                }
                return _buildFileList(pageData.nodes, appColors);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBreadcrumb(
    BuildContext context,
    List<String> segs,
    AppColors? appColors,
  ) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 16.h),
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
            children: [
              // 根目录
              GestureDetector(
                onTap: () => _onBreadcrumbTap(-1),
                child: Text(
                  widget.config.storageName,
                  style: TextStyle(
                    fontSize: 26.sp,
                    fontWeight: FontWeight.w600,
                    color: segs.isEmpty
                        ? appColors?.explainTextColor
                        : appColors?.defaultTextColor,
                  ),
                ),
              ),
              // 子目录
              ...segs.asMap().entries.map((entry) {
                final index = entry.key;
                final segment = entry.value;
                final isLast = index == segs.length - 1;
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
                      onTap: () => _onBreadcrumbTap(index),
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

  Widget _buildEmptyState(AppColors? appColors) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.folder_open_outlined,
            size: 96.r,
            color: appColors?.hintText,
          ),
          SizedBox(height: 24.h),
          Text(
            '此文件夹为空',
            style: TextStyle(fontSize: 28.sp, color: appColors?.hintText),
          ),
        ],
      ),
    );
  }

  Widget _buildFileList(List<FileNode> nodes, AppColors? appColors) {
    // 底部留白，避免被 BottomBar 遮挡
    // 父组件 UniversalPickerPage 的 BottomBar 高度大约是 150.h 左右
    final bottomPadding = 20.h;

    if (_isGridMode) {
      return GridView.builder(
        padding: EdgeInsets.only(
          bottom: bottomPadding,
          left: 16.w,
          right: 16.w,
        ),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisSpacing: 12.h,
          crossAxisSpacing: 12.w,
          childAspectRatio: 0.85,
        ),
        itemCount: nodes.length,
        itemBuilder: (context, index) {
          final node = nodes[index];
          final isSelected = _selectedNodeIds.contains(node.nodeid);
          return _buildGridItem(node, isSelected, appColors);
        },
      );
    } else {
      return ListView.builder(
        padding: EdgeInsets.only(bottom: bottomPadding),
        itemCount: nodes.length,
        itemBuilder: (context, index) {
          final node = nodes[index];
          final isSelected = _selectedNodeIds.contains(node.nodeid);
          return _buildListItem(node, isSelected, appColors);
        },
      );
    }
  }

  /// 构建网格项
  Widget _buildGridItem(FileNode node, bool isSelected, AppColors? appColors) {
    final selectedBgColor =
        appColors?.selectedBackground ?? const Color(0xFFE3F2FD);
    final normalBgColor = appColors?.cardBackground ?? Colors.white;
    final textColor = appColors?.defaultTextColor ?? const Color(0xFF1D2129);
    final primaryBlue = appColors?.primaryBlue ?? Colors.blue;

    return GestureDetector(
      onTap: () => _onNodeTap(node),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          AspectRatio(
            aspectRatio: 235 / 176,
            child: Stack(
              children: [
                Container(
                  width: double.infinity,
                  height: double.infinity,
                  decoration: BoxDecoration(
                    color: isSelected ? selectedBgColor : normalBgColor,
                    borderRadius: BorderRadius.circular(32.r),
                    border: isSelected
                        ? Border.all(color: primaryBlue, width: 2)
                        : null,
                  ),
                  child: Center(
                    child: node.isDirectory
                        ? SvgPicture.asset(
                            'assets/icons/folder_icon.svg',
                            width: 130.w,
                            height: 130.h,
                          )
                        : _buildFileIcon(node, appColors),
                  ),
                ),
                // 只有文件才显示选择框
                if (!node.isDirectory)
                  Positioned(
                    top: 8.r,
                    right: 8.r,
                    child: _buildCheckbox(isSelected, appColors),
                  ),
              ],
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            node.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 28.sp,
              fontWeight: FontWeight.w500,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }

  /// 构建列表项
  Widget _buildListItem(FileNode node, bool isSelected, AppColors? appColors) {
    final selectedBgColor =
        appColors?.selectedBackground ?? const Color(0xFFE3F2FD);
    final normalBgColor = appColors?.cardBackground ?? Colors.white;
    final textColor = appColors?.defaultTextColor ?? const Color(0xFF1D2129);
    final hintColor = appColors?.hintText ?? const Color(0xFF86909C);
    final primaryBlue = appColors?.primaryBlue ?? Colors.blue;

    return GestureDetector(
      onTap: () => _onNodeTap(node),
      child: Container(
        margin: EdgeInsets.symmetric(horizontal: 16.w, vertical: 6.h),
        padding: EdgeInsets.all(16.w),
        decoration: BoxDecoration(
          color: isSelected ? selectedBgColor : normalBgColor,
          borderRadius: BorderRadius.circular(16.r),
          border: isSelected ? Border.all(color: primaryBlue, width: 2) : null,
        ),
        child: Row(
          children: [
            // 图标
            SizedBox(
              width: 80.r,
              height: 80.r,
              child: Center(
                child: node.isDirectory
                    ? SvgPicture.asset(
                        'assets/icons/folder_icon.svg',
                        width: 64.w,
                        height: 64.h,
                      )
                    : _buildFileIcon(node, appColors),
              ),
            ),
            SizedBox(width: 16.w),
            // 文件名
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    node.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 28.sp,
                      fontWeight: FontWeight.w500,
                      color: textColor,
                    ),
                  ),
                  if (!node.isDirectory && node.sizeBytes != null)
                    Text(
                      _formatFileSize(node.sizeBytes!),
                      style: TextStyle(fontSize: 24.sp, color: hintColor),
                    ),
                ],
              ),
            ),
            // 只有文件才显示选择框
            if (!node.isDirectory) _buildCheckbox(isSelected, appColors),
          ],
        ),
      ),
    );
  }

  /// 构建文件图标
  Widget _buildFileIcon(FileNode node, AppColors? appColors) {
    final (iconData, iconColor) = FileFormatUtils.getFileIcon(node.name);
    return Icon(iconData, size: 56.r, color: iconColor);
  }

  /// 构建选择框
  Widget _buildCheckbox(bool isSelected, AppColors? appColors) {
    final primaryBlue = appColors?.primaryBlue ?? Colors.blue;
    final cardBg = appColors?.cardBackground ?? Colors.white;
    final borderColor = appColors?.hintText ?? const Color(0xFFD9D9D9);

    return Container(
      width: 40.r,
      height: 40.r,
      decoration: BoxDecoration(
        color: isSelected ? primaryBlue : cardBg,
        shape: BoxShape.circle,
        border: Border.all(
          color: isSelected ? primaryBlue : borderColor,
          width: 2,
        ),
      ),
      child: isSelected ? Icon(Icons.check, size: 28.r, color: cardBg) : null,
    );
  }

  /// 格式化文件大小
  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }
}

class _PageData {
  final String path;
  final List<FileNode> nodes;
  final bool loading;

  _PageData({required this.path, required this.nodes, this.loading = false});
}
