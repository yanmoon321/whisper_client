import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../core/services/toast/app_toast.dart';
import '../../../core/theme/app_colors.dart';
import '../data/repositories/file_repository.dart';
import '../models/file_node.dart';
import 'folder_browser_page.dart';
import '../utils/file_format_utils.dart';

/// 文件分类枚举
enum FileCategory {
  all('全部'),
  image('图片'),
  video('视频'),
  folder('文件夹'),
  file('文件'),
  app('应用');

  final String label;
  const FileCategory(this.label);
}

/// 文件搜索页面
class FileSearchPage extends ConsumerStatefulWidget {
  const FileSearchPage({super.key});

  static Route<void> route() {
    return PageRouteBuilder(
      opaque: true,
      pageBuilder: (context, animation, secondaryAnimation) =>
          const FileSearchPage(),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.ease),
          child: child,
        );
      },
      transitionDuration: const Duration(milliseconds: 80),
      reverseTransitionDuration: const Duration(milliseconds: 80),
    );
  }

  @override
  ConsumerState<FileSearchPage> createState() => _FileSearchPageState();
}

class _FileSearchPageState extends ConsumerState<FileSearchPage> {
  final TextEditingController _searchCtrl = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  String _searchText = '';
  FileCategory _selectedCategory = FileCategory.all;

  List<FileNode> _allResults = [];
  List<FileNode> _filteredResults = [];
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    _searchCtrl.addListener(_onSearchChanged);
    _ensureDirTreeLoaded();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });
  }

  Future<void> _ensureDirTreeLoaded() async {
    final repository = ref.read(fileRepositoryProvider);
    await repository.refreshDirTree();
    if (mounted && _searchText.isNotEmpty) {
      _performSearch(_searchText);
    }
  }

  @override
  void dispose() {
    _searchCtrl.removeListener(_onSearchChanged);
    _searchCtrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final text = _searchCtrl.text;
    setState(() => _searchText = text);

    if (text.isNotEmpty) {
      _performSearch(text);
    } else {
      setState(() {
        _allResults = [];
        _filteredResults = [];
        _isSearching = false;
      });
    }
  }

  void _performSearch(String keyword) {
    setState(() => _isSearching = true);

    final repository = ref.read(fileRepositoryProvider);
    final results = repository.searchNodes(keyword);

    if (mounted) {
      setState(() {
        _allResults = results;
        _filteredResults = _filterByCategory(results, _selectedCategory);
        _isSearching = false;
      });
    }
  }

  void _onCategoryChanged(FileCategory category) {
    setState(() {
      _selectedCategory = category;
      _filteredResults = _filterByCategory(_allResults, category);
    });
  }

  List<FileNode> _filterByCategory(
    List<FileNode> nodes,
    FileCategory category,
  ) {
    if (category == FileCategory.all) return nodes;

    return nodes.where((node) {
      switch (category) {
        case FileCategory.folder:
          return node.isDirectory;
        case FileCategory.image:
          return _isImageFile(node.name);
        case FileCategory.video:
          return _isVideoFile(node.name);
        case FileCategory.app:
          return _isAppFile(node.name);
        case FileCategory.file:
          return !node.isDirectory &&
              !_isImageFile(node.name) &&
              !_isVideoFile(node.name) &&
              !_isAppFile(node.name);
        default:
          return true;
      }
    }).toList();
  }

  bool _isImageFile(String name) {
    final ext = name.split('.').last.toLowerCase();
    return [
      'jpg',
      'jpeg',
      'png',
      'gif',
      'bmp',
      'webp',
      'svg',
      'heic',
    ].contains(ext);
  }

  bool _isVideoFile(String name) {
    final ext = name.split('.').last.toLowerCase();
    return [
      'mp4',
      'mov',
      'avi',
      'mkv',
      'wmv',
      'flv',
      'webm',
      'm4v',
    ].contains(ext);
  }

  bool _isAppFile(String name) {
    final ext = name.split('.').last.toLowerCase();
    return ['apk', 'ipa', 'exe', 'dmg', 'app'].contains(ext);
  }

  void _clearSearch() {
    _searchCtrl.clear();
    _focusNode.requestFocus();
  }

  void _navigateToFile(FileNode node) {
    _focusNode.unfocus();

    final path = node.path;
    // 文件夹：直接进入该文件夹；文件：进入其父目录
    final targetPath = node.isDirectory ? path : _getParentPath(path);

    final repository = ref.read(fileRepositoryProvider);
    final volumes = repository.getStorageVolumes();

    if (volumes.isEmpty) {
      AppToast.warning('无法获取存储信息', context: context);
      return;
    }

    final volume = volumes.first;
    final storageName = volume['storagename']?.toString() ?? '';
    final storageUuid = volume['uuid']?.toString() ?? '';

    Navigator.of(context).push(
      FolderBrowserPage.slideRoute(
        FolderBrowserPage(
          storageName: storageName,
          storageUuid: storageUuid,
          initialPath: targetPath.isEmpty ? '/' : targetPath,
          rootLabel: '文件',
        ),
      ),
    );
  }

  String _getParentPath(String path) {
    if (path.isEmpty || path == '/') return '/';
    final lastSlash = path.lastIndexOf('/');
    if (lastSlash <= 0) return '/';
    return path.substring(0, lastSlash);
  }

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    return Scaffold(
      backgroundColor: appColors?.scaffoldBackground ?? Colors.white,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildTopBar(appColors),
            SizedBox(height: 24.h),
            _buildSearchBox(appColors),
            SizedBox(height: 24.h),
            _buildCategoryTabs(appColors),
            SizedBox(height: 24.h),
            _buildResultCount(appColors),
            Expanded(child: _buildSearchResults(appColors)),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(AppColors? appColors) {
    return Padding(
      padding: EdgeInsets.only(left: 30.w, top: 24.h, bottom: 8.h),
      child: GestureDetector(
        onTap: () => Navigator.pop(context),
        child: Padding(
          padding: EdgeInsets.all(8.r),
          child: Icon(
            Icons.arrow_back_ios_new,
            size: 46.r,
            color: appColors?.iconColor ?? Colors.black87,
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBox(AppColors? appColors) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 30.w),
      child: Container(
        height: 96.h,
        decoration: BoxDecoration(
          color: appColors?.searchBoxBackground ?? Colors.white,
          borderRadius: BorderRadius.circular(48.r),
          border: Border.all(
            color: appColors?.searchBoxBorder ?? const Color(0xFF2A2E31),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            SizedBox(width: 28.w),
            SvgPicture.asset(
              'assets/icons/search_icon.svg',
              width: 44.r,
              height: 44.r,
              colorFilter: ColorFilter.mode(
                appColors?.searchIconColor ?? const Color(0xFF2A2E31),
                BlendMode.srcIn,
              ),
            ),
            SizedBox(width: 24.w),
            Expanded(
              child: TextField(
                controller: _searchCtrl,
                focusNode: _focusNode,
                style: TextStyle(
                  fontSize: 32.sp,
                  color: appColors?.defaultTextColor,
                ),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: '搜索文件',
                  hintStyle: TextStyle(
                    fontSize: 32.sp,
                    color: appColors?.hintText ?? const Color(0xFFBBBBBB),
                  ),
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
            if (_searchText.isNotEmpty)
              GestureDetector(
                onTap: _clearSearch,
                child: Container(
                  width: 40.r,
                  height: 40.r,
                  margin: EdgeInsets.only(right: 24.w),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD8D8D8),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.close, size: 24.r, color: Colors.white),
                ),
              ),
            if (_searchText.isEmpty) SizedBox(width: 24.w),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryTabs(AppColors? appColors) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.symmetric(horizontal: 30.w),
      child: Row(
        children: FileCategory.values.map((category) {
          final isSelected = _selectedCategory == category;
          return GestureDetector(
            onTap: () => _onCategoryChanged(category),
            child: Padding(
              padding: EdgeInsets.only(right: 40.w),
              child: Text(
                category.label,
                style: TextStyle(
                  fontSize: 30.sp,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                  color: isSelected
                      ? (appColors?.defaultTextColor ?? Colors.black87)
                      : (appColors?.hintText ?? Colors.grey),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildResultCount(AppColors? appColors) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 30.w),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 10.h),
        decoration: BoxDecoration(
          color: appColors?.inputBackground ?? const Color(0xFFF5F5F5),
          borderRadius: BorderRadius.circular(8.r),
        ),
        child: Text(
          '${_filteredResults.length}个搜索结果',
          style: TextStyle(
            fontSize: 24.sp,
            color: appColors?.hintText ?? Colors.grey,
          ),
        ),
      ),
    );
  }

  Widget _buildSearchResults(AppColors? appColors) {
    if (_isSearching) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_searchText.isEmpty) {
      return const SizedBox.shrink();
    }

    if (_filteredResults.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.search_off,
              size: 80.r,
              color: Colors.grey.withValues(alpha: 0.5),
            ),
            SizedBox(height: 16.h),
            Text(
              '未找到匹配的文件',
              style: TextStyle(
                fontSize: 28.sp,
                color: appColors?.hintText ?? Colors.grey,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: EdgeInsets.symmetric(horizontal: 30.w, vertical: 16.h),
      itemCount: _filteredResults.length,
      itemBuilder: (context, index) {
        final node = _filteredResults[index];
        return _buildSearchResultItem(node, appColors);
      },
    );
  }

  Widget _buildSearchResultItem(FileNode node, AppColors? appColors) {
    return InkWell(
      onTap: () => _navigateToFile(node),
      borderRadius: BorderRadius.circular(12.r),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 16.h),
        child: Row(
          children: [
            _buildFileIcon(node),
            SizedBox(width: 20.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    node.name,
                    style: TextStyle(
                      fontSize: 28.sp,
                      fontWeight: FontWeight.w500,
                      color: appColors?.defaultTextColor ?? Colors.black87,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: 8.h),
                  Text(
                    _buildSubtitle(node),
                    style: TextStyle(
                      fontSize: 20.sp,
                      color: appColors?.hintText ?? Colors.grey,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFileIcon(FileNode node) {
    // 使用固定大小容器确保对齐
    return SizedBox(
      width: 72.w,
      height: 60.h,
      child: Center(
        child: node.isDirectory
            ? SvgPicture.asset(
                'assets/icons/folder_icon.svg',
                width: 72.w,
                height: 60.h,
              )
            : Builder(
                builder: (context) {
                  final (iconData, iconColor) = FileFormatUtils.getFileIcon(
                    node.name,
                  );
                  return Icon(iconData, size: 48.r, color: iconColor);
                },
              ),
      ),
    );
  }

  String _buildSubtitle(FileNode node) {
    final storageName = node.storageName ?? '';
    final date = FileFormatUtils.formatDate(node.modifiedAt);
    if (node.isDirectory) {
      return storageName.isNotEmpty ? '$storageName    $date' : date;
    }
    final size = FileFormatUtils.formatBytes(node.sizeBytes);
    if (storageName.isNotEmpty) {
      return '$storageName    $size    $date';
    }
    return '$size    $date';
  }
}
