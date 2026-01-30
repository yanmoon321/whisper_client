import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:geolocator/geolocator.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/services/location/location_service.dart';

// 重新导出 LocationInfo 供外部使用
export '../../../../core/services/location/location_service.dart'
    show LocationInfo;

/// 位置选择器底部弹窗
///
/// 功能：
/// - 自动获取当前 GPS 定位
/// - 显示当前位置（逆地理编码）
/// - 支持搜索地址（Photon API）
/// - 显示搜索结果列表
/// - 支持手动输入自定义地址
class LocationPickerSheet extends StatefulWidget {
  /// 当前已选择的位置
  final String? currentLocation;

  /// 位置选择回调
  final Function(LocationInfo?) onLocationSelected;

  const LocationPickerSheet({
    super.key,
    this.currentLocation,
    required this.onLocationSelected,
  });

  /// 显示位置选择器
  static Future<void> show(
    BuildContext context, {
    String? currentLocation,
    required Function(LocationInfo?) onLocationSelected,
  }) {
    return showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => LocationPickerSheet(
        currentLocation: currentLocation,
        onLocationSelected: onLocationSelected,
      ),
    );
  }

  @override
  State<LocationPickerSheet> createState() => _LocationPickerSheetState();
}

class _LocationPickerSheetState extends State<LocationPickerSheet>
    with WidgetsBindingObserver {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final LocationService _locationService = LocationService();

  /// 搜索防抖定时器
  Timer? _debounceTimer;

  /// 是否正在获取当前位置
  bool _isLoadingCurrentLocation = false;

  /// 是否正在搜索
  bool _isSearching = false;

  /// 当前位置信息
  LocationInfo? _currentLocationInfo;

  /// 搜索结果列表
  List<LocationInfo> _searchResults = [];

  /// 是否显示搜索结果
  bool _showSearchResults = false;

  /// 定位错误信息
  String? _locationError;

  /// 权限状态
  /// null: 未检查, true: 已授权, false: 被拒绝
  bool? _hasPermission;

  /// 是否正在等待从设置返回
  bool _waitingForSettingsReturn = false;

  @override
  void initState() {
    super.initState();
    // 注册生命周期监听
    WidgetsBinding.instance.addObserver(this);
    _searchController.addListener(_onSearchChanged);
    // 进入时检查权限并获取位置
    _checkPermissionAndGetLocation();
  }

  @override
  void dispose() {
    // 移除生命周期监听
    WidgetsBinding.instance.removeObserver(this);
    _debounceTimer?.cancel();
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  /// 监听应用生命周期变化
  /// 从设置页面返回时自动重新检查权限
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _waitingForSettingsReturn) {
      debugPrint('[LocationPicker] 从设置返回，重新检查权限...');
      _waitingForSettingsReturn = false;
      _checkPermissionAndGetLocation();
    }
  }

  /// 搜索内容变化（带防抖）
  void _onSearchChanged() {
    final query = _searchController.text.trim();

    // 取消之前的定时器
    _debounceTimer?.cancel();

    if (query.isEmpty) {
      setState(() {
        _showSearchResults = false;
        _searchResults = [];
      });
      return;
    }

    // 立即显示搜索状态
    setState(() {
      _showSearchResults = true;
      _isSearching = true;
    });

    // 防抖 300ms
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      _searchLocation(query);
    });
  }

  /// 检查权限并获取位置
  Future<void> _checkPermissionAndGetLocation() async {
    setState(() {
      _isLoadingCurrentLocation = true;
      _locationError = null;
      _hasPermission = null;
    });

    try {
      debugPrint('[LocationPicker] 开始检查定位服务...');

      // 检查定位服务是否开启
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      debugPrint('[LocationPicker] 定位服务状态: $serviceEnabled');

      if (!serviceEnabled) {
        if (mounted) {
          setState(() {
            _isLoadingCurrentLocation = false;
            _hasPermission = false;
            _locationError = '定位服务未开启';
          });
        }
        return;
      }

      debugPrint('[LocationPicker] 检查定位权限...');
      // 检查权限
      LocationPermission permission = await Geolocator.checkPermission();
      debugPrint('[LocationPicker] 当前权限状态: $permission');

      if (permission == LocationPermission.denied) {
        debugPrint('[LocationPicker] 请求定位权限...');
        // 请求权限
        permission = await Geolocator.requestPermission();
        debugPrint('[LocationPicker] 请求后权限状态: $permission');
      }

      if (permission == LocationPermission.denied) {
        // 用户拒绝了权限
        if (mounted) {
          setState(() {
            _isLoadingCurrentLocation = false;
            _hasPermission = false;
            _locationError = '无法获取位置，请检查定位权限';
          });
        }
        return;
      }

      if (permission == LocationPermission.deniedForever) {
        // 用户永久拒绝了权限
        if (mounted) {
          setState(() {
            _isLoadingCurrentLocation = false;
            _hasPermission = false;
            _locationError = '定位权限被永久拒绝，请在设置中开启';
          });
        }
        return;
      }

      // 权限已授予
      debugPrint('[LocationPicker] 权限已授予，开始获取位置...');
      if (mounted) {
        setState(() {
          _hasPermission = true;
        });
      }

      // 获取位置
      await _getCurrentLocation();
    } catch (e) {
      debugPrint('[LocationPicker] 检查权限时发生异常: $e');
      if (mounted) {
        setState(() {
          _isLoadingCurrentLocation = false;
          _hasPermission = false;
          _locationError = '检查定位权限失败';
        });
      }
    }
  }

  /// 获取当前位置
  Future<void> _getCurrentLocation() async {
    if (_hasPermission != true) {
      // 如果没有权限，重新检查
      await _checkPermissionAndGetLocation();
      return;
    }

    setState(() {
      _isLoadingCurrentLocation = true;
      _locationError = null;
    });

    try {
      final locationInfo = await _locationService.getCurrentLocationInfo();

      if (mounted) {
        setState(() {
          _currentLocationInfo = locationInfo;
          _isLoadingCurrentLocation = false;
          if (locationInfo == null) {
            _locationError = '获取位置失败，请重试';
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingCurrentLocation = false;
          _locationError = '获取位置失败';
        });
      }
      debugPrint('[LocationPicker] 获取位置失败: $e');
    }
  }

  /// 打开应用设置
  Future<void> _openAppSettings() async {
    _waitingForSettingsReturn = true;
    await Geolocator.openAppSettings();
  }

  /// 打开位置设置
  Future<void> _openLocationSettings() async {
    _waitingForSettingsReturn = true;
    await Geolocator.openLocationSettings();
  }

  /// 搜索位置
  Future<void> _searchLocation(String query) async {
    try {
      // 如果有当前位置，传递坐标以优先显示附近结果
      final results = await _locationService.searchLocation(
        query,
        limit: 10,
        nearLat: _currentLocationInfo?.latitude,
        nearLon: _currentLocationInfo?.longitude,
      );

      if (mounted) {
        setState(() {
          _searchResults = results;
          _isSearching = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSearching = false;
          _searchResults = [];
        });
      }
      debugPrint('[LocationPicker] 搜索失败: $e');
    }
  }

  /// 选择位置
  void _selectLocation(LocationInfo location) {
    widget.onLocationSelected(location);
    Navigator.pop(context);
  }

  /// 使用自定义输入的地址
  /// 采用微信模式：自定义输入只保存名称，不关联坐标
  /// 用户想要坐标/距离功能，需要从搜索结果中选择
  void _useCustomLocation() {
    final text = _searchController.text.trim();
    if (text.isNotEmpty) {
      final location = LocationInfo(name: text);
      widget.onLocationSelected(location);
      Navigator.pop(context);
    }
  }

  // /// 使用自定义输入的地址（自动搜索坐标版本）
  // /// 尝试从搜索结果中获取第一个匹配项的坐标，如果没有则只保存名称
  // /// 注意：此方案可能超出用户预期，暂时弃用
  // Future<void> _useCustomLocationWithCoords() async {
  //   final text = _searchController.text.trim();
  //   if (text.isEmpty) return;
  //
  //   // 如果已有搜索结果，尝试使用第一个结果的坐标
  //   if (_searchResults.isNotEmpty) {
  //     final firstResult = _searchResults.first;
  //     // 使用用户输入的名称，但用搜索结果的坐标
  //     final location = LocationInfo(
  //       name: text,
  //       latitude: firstResult.latitude,
  //       longitude: firstResult.longitude,
  //     );
  //     widget.onLocationSelected(location);
  //     Navigator.pop(context);
  //     return;
  //   }
  //
  //   // 没有搜索结果，尝试搜索一次
  //   final results = await _locationService.searchLocation(text, limit: 1);
  //   if (results.isNotEmpty) {
  //     final firstResult = results.first;
  //     final location = LocationInfo(
  //       name: text,
  //       latitude: firstResult.latitude,
  //       longitude: firstResult.longitude,
  //     );
  //     widget.onLocationSelected(location);
  //   } else {
  //     // 搜不到就只保存名称，不显示距离
  //     final location = LocationInfo(name: text);
  //     widget.onLocationSelected(location);
  //   }
  //   Navigator.pop(context);
  // }

  /// 清除位置
  void _clearLocation() {
    widget.onLocationSelected(null);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    return Container(
      // 高度占屏幕 80%
      height: MediaQuery.of(context).size.height * 0.8,
      decoration: BoxDecoration(
        color: appColors?.scaffoldBackground ?? Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32.r)),
      ),
      child: Column(
        children: [
          // 拖动指示器
          _buildDragHandle(appColors),
          // 标题栏
          _buildHeader(appColors),
          // 搜索框
          _buildSearchBar(appColors),
          // 内容区域
          Expanded(
            child: _showSearchResults
                ? _buildSearchResults(appColors)
                : _buildDefaultContent(appColors),
          ),
        ],
      ),
    );
  }

  /// 构建拖动指示器
  Widget _buildDragHandle(AppColors? appColors) {
    return Container(
      margin: EdgeInsets.only(top: 24.h),
      width: 80.w,
      height: 8.h,
      decoration: BoxDecoration(
        color: appColors?.dividerColor ?? Colors.grey[300],
        borderRadius: BorderRadius.circular(4.r),
      ),
    );
  }

  /// 构建标题栏
  Widget _buildHeader(AppColors? appColors) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 24.h),
      child: Row(
        children: [
          // 关闭按钮
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Icon(Icons.close, size: 48.r, color: appColors?.iconColor),
          ),
          // 标题
          Expanded(
            child: Center(
              child: Text(
                '选择位置',
                style: TextStyle(
                  fontSize: 36.sp,
                  fontWeight: FontWeight.w600,
                  color: appColors?.defaultTextColor,
                ),
              ),
            ),
          ),
          // 清除按钮（如果有已选位置）
          if (widget.currentLocation != null)
            GestureDetector(
              onTap: _clearLocation,
              child: Text(
                '清除',
                style: TextStyle(
                  fontSize: 28.sp,
                  color: appColors?.primaryBlue,
                ),
              ),
            )
          else
            SizedBox(width: 48.r),
        ],
      ),
    );
  }

  /// 构建搜索框
  Widget _buildSearchBar(AppColors? appColors) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 32.w),
      child: Container(
        height: 88.h,
        decoration: BoxDecoration(
          color: appColors?.cardBackground ?? Colors.grey[100],
          borderRadius: BorderRadius.circular(16.r),
        ),
        child: Row(
          children: [
            SizedBox(width: 24.w),
            Icon(Icons.search, size: 40.r, color: appColors?.hintText),
            SizedBox(width: 16.w),
            Expanded(
              child: TextField(
                controller: _searchController,
                focusNode: _searchFocusNode,
                style: TextStyle(
                  fontSize: 30.sp,
                  color: appColors?.defaultTextColor,
                ),
                decoration: InputDecoration(
                  hintText: '搜索地点或输入地址',
                  hintStyle: TextStyle(
                    fontSize: 30.sp,
                    color: appColors?.hintText,
                  ),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                ),
                onSubmitted: (_) => _useCustomLocation(),
              ),
            ),
            // 清除搜索内容按钮
            if (_searchController.text.isNotEmpty)
              GestureDetector(
                onTap: () {
                  _searchController.clear();
                  setState(() {
                    _showSearchResults = false;
                    _searchResults = [];
                  });
                },
                child: Padding(
                  padding: EdgeInsets.all(16.w),
                  child: Icon(
                    Icons.cancel,
                    size: 36.r,
                    color: appColors?.hintText,
                  ),
                ),
              ),
            SizedBox(width: 8.w),
          ],
        ),
      ),
    );
  }

  /// 构建默认内容（当前位置 + 不显示位置选项）
  Widget _buildDefaultContent(AppColors? appColors) {
    return ListView(
      padding: EdgeInsets.symmetric(vertical: 24.h),
      children: [
        // 当前位置
        _buildCurrentLocationItem(appColors),
        Divider(height: 1, color: appColors?.dividerColor),
        // 不显示位置
        _buildNoLocationItem(appColors),
        Divider(height: 1, color: appColors?.dividerColor),
      ],
    );
  }

  /// 构建当前位置项
  Widget _buildCurrentLocationItem(AppColors? appColors) {
    // 判断是否可以点击选择
    final canSelect =
        _currentLocationInfo != null && !_isLoadingCurrentLocation;

    // 判断是否显示权限错误
    final showPermissionError =
        _hasPermission == false && !_isLoadingCurrentLocation;

    return InkWell(
      onTap: canSelect ? () => _selectLocation(_currentLocationInfo!) : null,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 32.h),
        child: Row(
          children: [
            // 定位图标
            Container(
              width: 80.r,
              height: 80.r,
              decoration: BoxDecoration(
                color: showPermissionError
                    ? Colors.red.withValues(alpha: 0.1)
                    : (appColors?.primaryBlue?.withValues(alpha: 0.1) ??
                          Colors.blue.withValues(alpha: 0.1)),
                shape: BoxShape.circle,
              ),
              child: _isLoadingCurrentLocation
                  ? Padding(
                      padding: EdgeInsets.all(20.r),
                      child: CircularProgressIndicator(
                        strokeWidth: 3,
                        color: appColors?.primaryBlue,
                      ),
                    )
                  : Icon(
                      showPermissionError
                          ? Icons.location_off
                          : Icons.my_location,
                      size: 40.r,
                      color: showPermissionError
                          ? Colors.red
                          : appColors?.primaryBlue,
                    ),
            ),
            SizedBox(width: 24.w),
            // 文字
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '当前位置',
                    style: TextStyle(
                      fontSize: 32.sp,
                      fontWeight: FontWeight.w500,
                      color: appColors?.defaultTextColor,
                    ),
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    _isLoadingCurrentLocation
                        ? '正在获取...'
                        : (_locationError ??
                              _currentLocationInfo?.name ??
                              '无法获取位置'),
                    style: TextStyle(
                      fontSize: 26.sp,
                      color: showPermissionError
                          ? Colors.red
                          : appColors?.explainTextColor,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            // 操作按钮
            if (!_isLoadingCurrentLocation) ...[
              if (showPermissionError)
                // 权限被拒绝时显示"去设置"按钮
                GestureDetector(
                  onTap: _locationError?.contains('永久') == true
                      ? _openAppSettings
                      : (_locationError?.contains('服务') == true
                            ? _openLocationSettings
                            : _checkPermissionAndGetLocation),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 16.w,
                      vertical: 8.h,
                    ),
                    decoration: BoxDecoration(
                      color: appColors?.primaryBlue,
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    child: Text(
                      _locationError?.contains('永久') == true ||
                              _locationError?.contains('服务') == true
                          ? '去设置'
                          : '重试',
                      style: TextStyle(fontSize: 24.sp, color: Colors.white),
                    ),
                  ),
                )
              else
                // 正常情况显示刷新按钮
                GestureDetector(
                  onTap: _getCurrentLocation,
                  child: Icon(
                    Icons.refresh,
                    size: 40.r,
                    color: appColors?.secondaryIconColor,
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  /// 构建不显示位置项
  Widget _buildNoLocationItem(AppColors? appColors) {
    return InkWell(
      onTap: _clearLocation,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 32.h),
        child: Row(
          children: [
            // 图标
            Container(
              width: 80.r,
              height: 80.r,
              decoration: BoxDecoration(
                color: appColors?.cardBackground ?? Colors.grey[100],
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.location_off_outlined,
                size: 40.r,
                color: appColors?.secondaryIconColor,
              ),
            ),
            SizedBox(width: 24.w),
            // 文字
            Text(
              '不显示位置',
              style: TextStyle(
                fontSize: 32.sp,
                color: appColors?.defaultTextColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 构建搜索结果列表
  Widget _buildSearchResults(AppColors? appColors) {
    if (_isSearching) {
      return Center(
        child: Padding(
          padding: EdgeInsets.all(64.r),
          child: CircularProgressIndicator(color: appColors?.primaryBlue),
        ),
      );
    }

    if (_searchResults.isEmpty) {
      return _buildEmptySearchResult(appColors);
    }

    return ListView.separated(
      padding: EdgeInsets.symmetric(vertical: 24.h),
      itemCount: _searchResults.length + 1, // +1 是"使用输入的地址"选项
      separatorBuilder: (context, index) =>
          Divider(height: 1, color: appColors?.dividerColor, indent: 136.w),
      itemBuilder: (context, index) {
        if (index == 0) {
          // 第一项：使用输入的地址
          return _buildUseInputItem(appColors);
        }
        return _buildSearchResultItem(appColors, _searchResults[index - 1]);
      },
    );
  }

  /// 构建"使用输入的地址"项
  Widget _buildUseInputItem(AppColors? appColors) {
    final text = _searchController.text.trim();
    return InkWell(
      onTap: _useCustomLocation,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 32.h),
        child: Row(
          children: [
            // 图标
            Container(
              width: 80.r,
              height: 80.r,
              decoration: BoxDecoration(
                color:
                    appColors?.primaryBlue?.withValues(alpha: 0.1) ??
                    Colors.blue.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.edit_location_alt_outlined,
                size: 40.r,
                color: appColors?.primaryBlue,
              ),
            ),
            SizedBox(width: 24.w),
            // 文字
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '使用「$text」',
                    style: TextStyle(
                      fontSize: 32.sp,
                      fontWeight: FontWeight.w500,
                      color: appColors?.primaryBlue,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    '自定义位置名称',
                    style: TextStyle(
                      fontSize: 26.sp,
                      color: appColors?.explainTextColor,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 构建搜索结果项
  Widget _buildSearchResultItem(AppColors? appColors, LocationInfo location) {
    return InkWell(
      onTap: () => _selectLocation(location),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 32.h),
        child: Row(
          children: [
            // 图标
            Container(
              width: 80.r,
              height: 80.r,
              decoration: BoxDecoration(
                color: appColors?.cardBackground ?? Colors.grey[100],
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.location_on_outlined,
                size: 40.r,
                color: appColors?.secondaryIconColor,
              ),
            ),
            SizedBox(width: 24.w),
            // 文字
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    location.name,
                    style: TextStyle(
                      fontSize: 32.sp,
                      color: appColors?.defaultTextColor,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (location.detail != null) ...[
                    SizedBox(height: 4.h),
                    Text(
                      location.detail!,
                      style: TextStyle(
                        fontSize: 26.sp,
                        color: appColors?.explainTextColor,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 构建空搜索结果
  Widget _buildEmptySearchResult(AppColors? appColors) {
    final text = _searchController.text.trim();
    return Column(
      children: [
        // 使用输入的地址选项
        _buildUseInputItem(appColors),
        Divider(height: 1, color: appColors?.dividerColor),
        // 空状态提示
        Expanded(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.search_off, size: 96.r, color: appColors?.hintText),
                SizedBox(height: 24.h),
                Text(
                  '未找到「$text」相关地点',
                  style: TextStyle(
                    fontSize: 28.sp,
                    color: appColors?.explainTextColor,
                  ),
                ),
                SizedBox(height: 8.h),
                Text(
                  '你可以直接使用输入的地址',
                  style: TextStyle(fontSize: 26.sp, color: appColors?.hintText),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
