import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../files/data/repositories/file_repository.dart';
import '../../../files/models/file_node.dart';
import '../../../files/utils/file_format_utils.dart';
import '../../../files/widgets/common/file_cached_image.dart';
import '../../../files/widgets/detail/file_fullscreen_image_viewer.dart';
import '../../models/post_attachment.dart';
import 'picker_config.dart';

/// NAS 媒体选择器控制器
class NasMediaController {
  _NasMediaTabState? _state;

  void _bind(_NasMediaTabState state) {
    _state = state;
  }

  void _unbind() {
    _state = null;
  }

  List<PostAttachment> getSelectedAttachments() {
    return _state?._getSelectedAttachments() ?? [];
  }

  /// 处理返回按键
  /// 返回 true 表示已处理（返回上一级目录），false 表示未处理（已在根目录）
  bool handleBack() {
    return _state?._handleBack() ?? false;
  }
}

/// NAS 媒体选择 Tab（专门用于图片/视频选择，后续可改为相册形式）
class NasMediaTab extends ConsumerStatefulWidget {
  final PickerConfig config;
  final NasMediaController controller;
  final Function(int count) onSelectionChanged;

  /// 另一个 Tab 的选中数量（用于计算总数限制）
  final int otherTabSelectedCount;

  /// 获取全局选择序号（从 1 开始，未选中返回 null）
  final int? Function(String id)? getGlobalSelectionIndex;

  /// 添加到全局选择列表
  final void Function(String id)? onAddToGlobalSelection;

  /// 从全局选择列表移除
  final void Function(String id)? onRemoveFromGlobalSelection;

  const NasMediaTab({
    super.key,
    required this.config,
    required this.controller,
    required this.onSelectionChanged,
    this.otherTabSelectedCount = 0,
    this.getGlobalSelectionIndex,
    this.onAddToGlobalSelection,
    this.onRemoveFromGlobalSelection,
  });

  @override
  ConsumerState<NasMediaTab> createState() => _NasMediaTabState();
}

class _NasMediaTabState extends ConsumerState<NasMediaTab>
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

  /// 媒体选择器强制使用网格模式
  bool get _isGridMode => true;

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
      final fileType = node.fileType ?? 'application/octet-stream';
      final fullPath = node.path;
      final dirPath = fullPath.substring(0, fullPath.lastIndexOf('/'));

      return PostAttachment(
        id: node.nodeid,
        path: dirPath.isEmpty ? '/' : dirPath,
        fileName: node.name,
        fileType: fileType,
        storageUuid: node.storageUuid,
        source: AttachmentSourceType.nas,
        fileUuidName: node.fileUuidName,
      );
    }).toList();
  }

  /// 加载节点
  void _loadNodes() {
    final result = _repository.getChildNodesByPathWithInfo(_currentPath);
    final nodes = result.nodes;

    // 过滤：只显示文件夹和媒体文件（图片/视频）
    final filtered = _filterMediaNodes(nodes);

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

  /// 过滤节点（只显示文件夹和媒体文件）
  List<FileNode> _filterMediaNodes(List<FileNode> nodes) {
    return nodes.where((node) {
      if (node.isDirectory) return true;

      final ext = node.name.split('.').last.toLowerCase();

      if (widget.config.fileType == 'image') {
        return _isImageExtension(ext);
      } else if (widget.config.fileType == 'video') {
        return _isVideoExtension(ext);
      } else {
        // media - 显示图片和视频
        return _isImageExtension(ext) || _isVideoExtension(ext);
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
      // 图片点击直接预览
      final ext = node.name.split('.').last.toLowerCase();
      if (_isImageExtension(ext)) {
        _openImagePreview(node);
      } else {
        // 视频暂时切换选择
        _toggleSelection(node);
      }
    }
  }

  /// 打开图片预览
  void _openImagePreview(FileNode node) {
    // 获取当前目录下所有图片文件
    final imageFiles = _filteredNodes
        .where(
          (n) =>
              !n.isDirectory &&
              _isImageExtension(n.name.split('.').last.toLowerCase()),
        )
        .toList();

    if (imageFiles.isEmpty) return;

    // 找到当前图片的索引
    final currentIndex = imageFiles.indexWhere((n) => n.nodeid == node.nodeid);
    if (currentIndex < 0) return;

    // 打开全屏查看器
    FileFullscreenImageViewer.show(
      context,
      files: imageFiles,
      initialIndex: currentIndex,
    );
  }

  /// 切换选择状态
  void _toggleSelection(FileNode node) {
    if (node.isDirectory) return;

    setState(() {
      final newSelectedIds = Set<int>.from(_selectedNodeIds);
      final maxTotal =
          widget.config.maxCount - widget.config.alreadySelectedCount;
      final nodeIdStr = node.nodeid.toString();

      if (newSelectedIds.contains(node.nodeid)) {
        // 取消选择
        newSelectedIds.remove(node.nodeid);
        widget.onRemoveFromGlobalSelection?.call(nodeIdStr);
      } else {
        // 添加选择
        final remainingLimit =
            widget.config.maxCount -
            widget.config.alreadySelectedCount -
            widget.otherTabSelectedCount;
        if (remainingLimit <= 0 || newSelectedIds.length >= remainingLimit) {
          final message = remainingLimit <= 0
              ? '已达到最大可选数量（最多可选 $maxTotal 个）'
              : '最多还能选择 $remainingLimit 个媒体（总共最多 $maxTotal 个）';
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(message),
              duration: const Duration(seconds: 2),
            ),
          );
          return;
        }
        newSelectedIds.add(node.nodeid);
        widget.onAddToGlobalSelection?.call(nodeIdStr);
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

  /// 处理返回按键（供 Controller 调用）
  bool _handleBack() {
    if (_currentPageIndex > 0) {
      _goBack();
      return true;
    }
    return false;
  }

  /// 面包屑点击
  void _onBreadcrumbTap(int index) {
    if (index < 0) {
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

    return Column(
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
              return _buildMediaList(pageData.nodes, appColors);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildBreadcrumb(
    BuildContext context,
    List<String> segs,
    AppColors? appColors,
  ) {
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
            Icons.photo_library_outlined,
            size: 96.r,
            color: appColors?.hintText,
          ),
          SizedBox(height: 24.h),
          Text(
            '此文件夹没有图片或视频',
            style: TextStyle(fontSize: 28.sp, color: appColors?.hintText),
          ),
        ],
      ),
    );
  }

  Widget _buildMediaList(List<FileNode> nodes, AppColors? appColors) {
    final bottomPadding = 20.h;

    // 计算是否禁用选择
    final remainingLimit =
        widget.config.maxCount -
        widget.config.alreadySelectedCount -
        widget.otherTabSelectedCount -
        _selectedNodeIds.length;
    final isSelectionDisabled = remainingLimit <= 0;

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
          final isDisabled = !isSelected && isSelectionDisabled;
          return _buildGridItem(node, isSelected, appColors, isDisabled);
        },
      );
    } else {
      return ListView.builder(
        padding: EdgeInsets.only(bottom: bottomPadding),
        itemCount: nodes.length,
        itemBuilder: (context, index) {
          final node = nodes[index];
          final isSelected = _selectedNodeIds.contains(node.nodeid);
          final isDisabled = !isSelected && isSelectionDisabled;
          return _buildListItem(node, isSelected, appColors, isDisabled);
        },
      );
    }
  }

  /// 构建网格项
  Widget _buildGridItem(
    FileNode node,
    bool isSelected,
    AppColors? appColors,
    bool isDisabled,
  ) {
    final selectedBgColor =
        appColors?.selectedBackground ?? const Color(0xFFE3F2FD);
    final normalBgColor = appColors?.cardBackground ?? Colors.white;
    final textColor = appColors?.defaultTextColor ?? const Color(0xFF1D2129);
    final primaryBlue = appColors?.primaryBlue ?? Colors.blue;

    final selectionNumber = widget.getGlobalSelectionIndex?.call(
      node.nodeid.toString(),
    );

    // 判断是否为图片文件
    final ext = node.name.split('.').last.toLowerCase();
    final isImage = _isImageExtension(ext);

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
                    borderRadius: BorderRadius.circular(16.r),
                    border: isSelected
                        ? Border.all(color: primaryBlue, width: 2)
                        : null,
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: node.isDirectory
                      ? Center(
                          child: SvgPicture.asset(
                            'assets/icons/folder_icon.svg',
                            width: 130.w,
                            height: 130.h,
                          ),
                        )
                      : isImage
                      // 图片文件显示缩略图
                      ? FileCachedImage(
                          file: node,
                          thumbnail: true,
                          fit: BoxFit.cover,
                          placeholder: Center(
                            child: Icon(
                              Icons.image,
                              size: 56.r,
                              color: const Color(0xFF52C41A),
                            ),
                          ),
                        )
                      // 视频文件显示图标
                      : Center(child: _buildMediaIcon(node, appColors)),
                ),
                // 视频文件显示播放图标
                if (!node.isDirectory && _isVideoExtension(ext))
                  Positioned.fill(
                    child: Center(
                      child: Container(
                        width: 48.r,
                        height: 48.r,
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.5),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.play_arrow,
                          color: Colors.white,
                          size: 32.r,
                        ),
                      ),
                    ),
                  ),
                // 只有媒体文件才显示选择框（可单独点击）
                if (!node.isDirectory)
                  Positioned(
                    top: 8.r,
                    right: 8.r,
                    child: GestureDetector(
                      onTap: () => _toggleSelection(node),
                      child: _buildCheckbox(
                        isSelected,
                        appColors,
                        selectionNumber: selectionNumber,
                        isDisabled: isDisabled,
                      ),
                    ),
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
  Widget _buildListItem(
    FileNode node,
    bool isSelected,
    AppColors? appColors,
    bool isDisabled,
  ) {
    final textColor = appColors?.defaultTextColor ?? const Color(0xFF1F2329);
    final hintColor = appColors?.hintText ?? const Color(0xFF9AA2AE);
    final primaryBlue = appColors?.primaryBlue ?? const Color(0xFF317EF9);
    final iconBg = appColors?.cardBackground ?? const Color(0xFFF5F5F7);

    final selectionNumber = widget.getGlobalSelectionIndex?.call(
      node.nodeid.toString(),
    );

    // 判断是否为图片文件
    final ext = node.name.split('.').last.toLowerCase();
    final isImage = _isImageExtension(ext);

    return GestureDetector(
      onTap: () => _onNodeTap(node),
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
        child: Row(
          children: [
            // 图标/缩略图
            Container(
              width: 80.r,
              height: 80.r,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(8.r),
              ),
              clipBehavior: Clip.antiAlias,
              child: node.isDirectory
                  ? Center(
                      child: SvgPicture.asset(
                        'assets/icons/folder_icon.svg',
                        width: 48.r,
                        height: 48.r,
                      ),
                    )
                  : isImage
                  // 图片文件显示缩略图
                  ? FileCachedImage(
                      file: node,
                      thumbnail: true,
                      fit: BoxFit.cover,
                      placeholder: Center(
                        child: Icon(
                          Icons.image,
                          size: 40.r,
                          color: const Color(0xFF52C41A),
                        ),
                      ),
                    )
                  // 视频文件显示图标
                  : Center(child: _buildListMediaIcon(node, appColors)),
            ),
            SizedBox(width: 16.w),

            // 文件信息
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    node.name,
                    style: TextStyle(
                      fontSize: 28.sp,
                      fontWeight: FontWeight.w500,
                      color: textColor,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    _formatFileInfo(node),
                    style: TextStyle(fontSize: 20.sp, color: hintColor),
                  ),
                ],
              ),
            ),

            // 选择指示器或箭头
            if (node.isDirectory)
              Icon(Icons.chevron_right, size: 40.r, color: hintColor)
            else
              Container(
                width: 40.r,
                height: 40.r,
                decoration: BoxDecoration(
                  color: isSelected ? primaryBlue : Colors.transparent,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isSelected
                        ? primaryBlue
                        : (isDisabled ? Colors.grey[300]! : hintColor),
                    width: 1.5,
                  ),
                ),
                child: isSelected && selectionNumber != null
                    ? Center(
                        child: Text(
                          '$selectionNumber',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 22.sp,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      )
                    : null,
              ),
          ],
        ),
      ),
    );
  }

  /// 构建媒体图标（网格模式）
  Widget _buildMediaIcon(FileNode node, AppColors? appColors) {
    final ext = node.name.split('.').last.toLowerCase();
    if (_isImageExtension(ext)) {
      return Icon(Icons.image, size: 56.r, color: const Color(0xFF52C41A));
    } else if (_isVideoExtension(ext)) {
      return Icon(Icons.videocam, size: 56.r, color: const Color(0xFFFA541C));
    }
    final (iconData, iconColor) = FileFormatUtils.getFileIcon(node.name);
    return Icon(iconData, size: 56.r, color: iconColor);
  }

  /// 构建媒体图标（列表模式）
  Widget _buildListMediaIcon(FileNode node, AppColors? appColors) {
    final ext = node.name.split('.').last.toLowerCase();
    if (_isImageExtension(ext)) {
      return Icon(Icons.image, size: 40.r, color: const Color(0xFF52C41A));
    } else if (_isVideoExtension(ext)) {
      return Icon(Icons.videocam, size: 40.r, color: const Color(0xFFFA541C));
    }
    final (iconData, iconColor) = FileFormatUtils.getFileIcon(node.name);
    return Icon(iconData, size: 40.r, color: iconColor);
  }

  /// 构建选择框
  Widget _buildCheckbox(
    bool isSelected,
    AppColors? appColors, {
    int? selectionNumber,
    bool isDisabled = false,
  }) {
    final primaryBlue = appColors?.primaryBlue ?? Colors.blue;
    final cardBg = appColors?.cardBackground ?? Colors.white;
    final borderColor = appColors?.hintText ?? const Color(0xFFD9D9D9);

    return Container(
      width: 40.r,
      height: 40.r,
      decoration: BoxDecoration(
        color: isSelected ? primaryBlue : cardBg.withValues(alpha: 0.7),
        shape: BoxShape.circle,
        border: Border.all(
          color: isSelected
              ? primaryBlue
              : (isDisabled ? Colors.grey[300]! : borderColor),
          width: 2,
        ),
      ),
      child: isSelected && selectionNumber != null
          ? Center(
              child: Text(
                '$selectionNumber',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22.sp,
                  fontWeight: FontWeight.bold,
                ),
              ),
            )
          : null,
    );
  }

  /// 格式化文件信息
  String _formatFileInfo(FileNode node) {
    final parts = <String>[];

    if (!node.isDirectory && node.sizeBytes != null && node.sizeBytes! > 0) {
      parts.add(_formatFileSize(node.sizeBytes!));
    }

    if (node.modifiedAt != null) {
      parts.add(_formatDate(node.modifiedAt!));
    }

    return parts.isNotEmpty ? parts.join('   ') : '';
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    final time = '$hour:$minute';

    if (date.year == now.year) {
      return '${date.month}/${date.day} $time';
    } else {
      return '${date.year}/${date.month}/${date.day} $time';
    }
  }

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
