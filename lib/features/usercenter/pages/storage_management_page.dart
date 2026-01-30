import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/providers/connection_provider.dart';

/// 存储空间数据模型
class StorageInfo {
  final String uuid;
  final String name;
  final String type; // basic, raid1, etc.
  final String fstype; // ext4, btrfs, etc.
  final String totalSize; // "20G", "196G"
  final String usedSize; // "120M", "28K"

  StorageInfo({
    required this.uuid,
    required this.name,
    required this.type,
    required this.fstype,
    required this.totalSize,
    required this.usedSize,
  });

  factory StorageInfo.fromJson(Map<String, dynamic> json) {
    return StorageInfo(
      uuid: json['uuid']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      type: json['type']?.toString() ?? 'basic',
      fstype: json['fstype']?.toString() ?? '',
      totalSize: json['totalsize']?.toString() ?? '0',
      usedSize: json['usedsize']?.toString() ?? '0',
    );
  }

  /// 解析大小字符串为字节数
  static int _parseSize(String size) {
    if (size.isEmpty) return 0;
    final match = RegExp(
      r'^([\d.]+)([KMGTP]?)B?$',
      caseSensitive: false,
    ).firstMatch(size);
    if (match == null) return 0;

    final value = double.tryParse(match.group(1) ?? '0') ?? 0;
    final unit = match.group(2)?.toUpperCase() ?? '';

    switch (unit) {
      case 'K':
        return (value * 1024).toInt();
      case 'M':
        return (value * 1024 * 1024).toInt();
      case 'G':
        return (value * 1024 * 1024 * 1024).toInt();
      case 'T':
        return (value * 1024 * 1024 * 1024 * 1024).toInt();
      case 'P':
        return (value * 1024 * 1024 * 1024 * 1024 * 1024).toInt();
      default:
        return value.toInt();
    }
  }

  int get totalBytes => _parseSize(totalSize);
  int get usedBytes => _parseSize(usedSize);
  double get usagePercent => totalBytes > 0 ? usedBytes / totalBytes : 0;
}

/// 存储空间管理页面
class StorageManagementPage extends ConsumerStatefulWidget {
  const StorageManagementPage({super.key});

  @override
  ConsumerState<StorageManagementPage> createState() =>
      _StorageManagementPageState();
}

class _StorageManagementPageState extends ConsumerState<StorageManagementPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late PageController _pageController;
  int _currentTabIndex = 0;

  List<StorageInfo> _storageSpaces = [];
  List<dynamic> _disks = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _pageController = PageController();
    _loadStorageInfo();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _loadStorageInfo() async {
    try {
      final api = ref.read(connectionProvider.notifier).api;
      final res = await api.getStorageInfo();
      final data = res.data;

      debugPrint('[StorageManagement] 响应: $data');

      if (data is Map && data['data'] is List) {
        final list = (data['data'] as List)
            .map((e) => StorageInfo.fromJson(e as Map<String, dynamic>))
            .toList();
        setState(() {
          _storageSpaces = list;
          _isLoading = false;
        });
      } else {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      debugPrint('[StorageManagement] 加载失败: $e');
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    return Scaffold(
      backgroundColor: appColors?.scaffoldBackground ?? Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(appColors),
            _buildTabBar(appColors),
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (index) {
                  setState(() => _currentTabIndex = index);
                },
                children: [
                  _buildStorageSpaceTab(appColors),
                  _buildDiskTab(appColors),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar(AppColors? appColors) {
    return Container(
      height: 100.h,
      padding: EdgeInsets.symmetric(horizontal: 24.w),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Icon(
              Icons.arrow_back_ios_new,
              size: 46.r,
              color: appColors?.iconColor ?? const Color(0xFF1F2329),
            ),
          ),
          Expanded(
            child: Center(
              child: Text(
                '存储空间管理',
                style: TextStyle(
                  fontSize: 36.sp,
                  fontWeight: FontWeight.w600,
                  color: appColors?.defaultTextColor ?? const Color(0xFF1F2329),
                ),
              ),
            ),
          ),
          // 占位，保持标题居中
          SizedBox(width: 40.r),
        ],
      ),
    );
  }

  Widget _buildTabBar(AppColors? appColors) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _buildTabItem('存储空间', 0, appColors),
        SizedBox(width: 40.w),
        _buildTabItem('硬盘/SSD', 1, appColors),
      ],
    );
  }

  Widget _buildTabItem(String title, int index, AppColors? appColors) {
    final isSelected = _currentTabIndex == index;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        setState(() => _currentTabIndex = index);
        _pageController.animateToPage(
          index,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      },
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 20.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 30.sp,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                color: isSelected
                    ? (appColors?.defaultTextColor ?? const Color(0xFF1F2329))
                    : (appColors?.explainTextColor ?? const Color(0xFF6C737E)),
              ),
            ),
            SizedBox(height: 8.h),
            Container(
              width: 40.w,
              height: 4.h,
              decoration: BoxDecoration(
                color: isSelected
                    ? (appColors?.defaultTextColor ?? const Color(0xFF1F2329))
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(2.r),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStorageSpaceTab(AppColors? appColors) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    // 没有存储空间时显示创建卡片和空状态
    if (_storageSpaces.isEmpty) {
      return SingleChildScrollView(
        padding: EdgeInsets.all(32.w),
        child: Column(
          children: [
            _buildCreateStorageCard(appColors),
            SizedBox(height: 32.h),
            _buildEmptyState(appColors),
          ],
        ),
      );
    }

    // 有存储空间时只显示存储列表
    return SingleChildScrollView(
      padding: EdgeInsets.all(32.w),
      child: _buildStorageGrid(),
    );
  }

  Widget _buildDiskTab(AppColors? appColors) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(32.w),
      child: _disks.isEmpty
          ? _buildEmptyState(appColors)
          : _buildDiskList(appColors),
    );
  }

  Widget _buildCreateStorageCard(AppColors? appColors) {
    return GestureDetector(
      onTap: _handleCreateStorage,
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20.r),
          color: const Color(0xFF1F2329),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Positioned(
              left: -20.w,
              top: -40.h,
              child: Container(
                width: 300.w,
                height: 200.h,
                decoration: const BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(-0.2, -0.2),
                    radius: 0.8,
                    colors: [Color(0xFF1A5A3A), Color(0x001F2329)],
                  ),
                ),
              ),
            ),
            Positioned.fill(child: CustomPaint(painter: _DotPatternPainter())),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 28.h),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '创建存储空间',
                          style: TextStyle(
                            fontSize: 32.sp,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(height: 8.h),
                        Text(
                          '用于存储文件和安装应用',
                          style: TextStyle(
                            fontSize: 24.sp,
                            color: const Color(0xFF9AA2AE),
                          ),
                        ),
                      ],
                    ),
                  ),
                  _buildGlowingButton(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGlowingButton() {
    return Container(
      width: 80.r,
      height: 80.r,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF317EF9).withValues(alpha: 0.4),
            blurRadius: 20,
            spreadRadius: 4,
          ),
          BoxShadow(
            color: const Color(0xFF317EF9).withValues(alpha: 0.3),
            blurRadius: 10,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Container(
        decoration: const BoxDecoration(
          color: Color(0xFF317EF9),
          shape: BoxShape.circle,
        ),
        child: Center(
          child: Icon(Icons.arrow_forward, size: 36.r, color: Colors.white),
        ),
      ),
    );
  }

  Widget _buildStorageGrid() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final spacing = 24.w;
        // 计算每个卡片宽度：(可用宽度 - 间距) / 2，最大360
        final cardWidth = ((constraints.maxWidth - spacing) / 2).clamp(
          0.0,
          360.0,
        );

        return Wrap(
          spacing: spacing,
          runSpacing: 24.h,
          children: _storageSpaces.asMap().entries.map((entry) {
            final index = entry.key;
            final storage = entry.value;
            final isNormal = index == 0;
            return _buildStorageCard(
              storage,
              isNormal: isNormal,
              width: cardWidth,
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildStorageCard(
    StorageInfo storage, {
    bool isNormal = true,
    double? width,
  }) {
    // 背景色：正常=深绿色，异常=深红色
    final bgColor = isNormal
        ? const Color(0xFF1A3D2E)
        : const Color(0xFF3D1A1A);
    // 进度条颜色：正常=绿色，异常=红色
    final progressColor = isNormal
        ? const Color(0xFF4CAF50)
        : const Color(0xFFE53935);
    // 状态文字和边框颜色
    final statusText = isNormal ? '正常' : '异常';
    final statusBorderColor = isNormal
        ? const Color(0xFF4CAF50)
        : const Color(0xFFE53935);

    // 存储模式显示（使用真实数据）
    final storageType = _formatStorageType(storage.type);
    // 模拟数据（后端未返回）
    const ssdCount = 1;
    const hddCount = 2;

    return Container(
      width: width ?? 360,
      padding: EdgeInsets.only(
        left: 24.w,
        right: 10.w,
        top: 10.h,
        bottom: 24.h,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 顶部：状态标签（右上角贴边）
          Align(
            alignment: Alignment.topRight,
            child: _buildStatusBadge(statusText, statusBorderColor),
          ),
          // 存储名称
          Padding(
            padding: EdgeInsets.only(right: 24.w),
            child: Text(
              storage.name,
              style: TextStyle(
                fontSize: 32.sp,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
          SizedBox(height: 5.h),
          // 存储模式
          Text(
            storageType,
            style: TextStyle(fontSize: 26.sp, color: Colors.white70),
          ),
          SizedBox(height: 24.h),
          // SSD 和 HDD 数量
          Row(
            children: [
              Text(
                'SSD × $ssdCount',
                style: TextStyle(fontSize: 24.sp, color: Colors.white60),
              ),
              SizedBox(width: 32.w),
              Text(
                'HDD × $hddCount',
                style: TextStyle(fontSize: 24.sp, color: Colors.white60),
              ),
            ],
          ),
          SizedBox(height: 14.h),
          // 进度条（带圆形指示器和发光效果）
          Padding(
            padding: EdgeInsets.only(right: 24.w),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final maxWidth = constraints.maxWidth;
                final progress = storage.usagePercent.clamp(0.0, 1.0);
                final indicatorPosition = maxWidth * progress;
                final indicatorSize = 24.r;

                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // 背景轨道
                    Container(
                      height: 10.h,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(5.r),
                      ),
                    ),
                    // 进度条
                    Container(
                      height: 10.h,
                      width: indicatorPosition,
                      decoration: BoxDecoration(
                        color: progressColor,
                        borderRadius: BorderRadius.circular(5.r),
                      ),
                    ),
                    // 圆形指示器（实心圆点 + 发光效果）
                    Positioned(
                      left: indicatorPosition - indicatorSize / 2,
                      top: (10.h - indicatorSize) / 2,
                      child: Container(
                        width: indicatorSize,
                        height: indicatorSize,
                        decoration: BoxDecoration(
                          color: progressColor,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: progressColor.withValues(alpha: 0.8),
                              blurRadius: 12,
                              spreadRadius: 4,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          SizedBox(height: 20.h),
          // 容量信息
          Text(
            '${storage.usedSize} / ${storage.totalSize}',
            style: TextStyle(fontSize: 24.sp, color: Colors.white60),
          ),
        ],
      ),
    );
  }

  /// 构建状态标签（右边和上下有边框，左边渐变透明）
  Widget _buildStatusBadge(String text, Color borderColor) {
    return CustomPaint(
      painter: _StatusBadgePainter(borderColor: borderColor),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 8.h),
        child: Text(
          text,
          style: TextStyle(fontSize: 22.sp, color: Colors.white),
        ),
      ),
    );
  }

  Widget _buildEmptyState(AppColors? appColors) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox(height: 80.h),
        SvgPicture.asset(
          'assets/icons/empty_file_icon.svg',
          width: 200.w,
          height: 200.h,
        ),
        SizedBox(height: 32.h),
        Text(
          '什么都没有留下',
          style: TextStyle(
            fontSize: 28.sp,
            color: appColors?.explainTextColor ?? const Color(0xFF6C737E),
          ),
        ),
      ],
    );
  }

  Widget _buildDiskList(AppColors? appColors) {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _disks.length,
      itemBuilder: (context, index) => const SizedBox.shrink(),
    );
  }

  void _handleCreateStorage() {
    context.push('/create_storage_wizard');
  }

  /// 格式化存储类型显示
  String _formatStorageType(String type) {
    switch (type.toLowerCase()) {
      case 'basic':
        return 'Basic';
      case 'raid0':
        return 'RAID 0';
      case 'raid1':
        return 'RAID 1';
      case 'raid5':
        return 'RAID 5';
      case 'raid6':
        return 'RAID 6';
      case 'raid10':
        return 'RAID 10';
      default:
        return type.toUpperCase();
    }
  }
}

/// 点阵图案绘制器
class _DotPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    const double spacing = 6;
    const double dotRadius = 1.0;
    final maxHeight = size.height * 0.7;

    for (double x = 0; x < size.width * 0.3; x += spacing) {
      for (double y = 0; y < maxHeight; y += spacing) {
        final xFactor = 1 - (x / (size.width * 0.3));
        final yFactor = 1 - (y / maxHeight);
        final opacity = xFactor * yFactor * 0.6;
        if (opacity > 0.05) {
          paint.color = Color.fromRGBO(80, 130, 100, opacity);
          canvas.drawCircle(Offset(x, y), dotRadius, paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// 状态标签绘制器（圆角矩形边框，从右往左渐变透明）
class _StatusBadgePainter extends CustomPainter {
  final Color borderColor;

  _StatusBadgePainter({required this.borderColor});

  @override
  void paint(Canvas canvas, Size size) {
    final radius = size.height / 2;
    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Radius.circular(radius),
    );

    // 创建从右到左的渐变（右边不透明，左边透明）
    final gradient = LinearGradient(
      begin: Alignment.centerRight,
      end: Alignment.centerLeft,
      colors: [borderColor, borderColor.withValues(alpha: 0)],
      stops: [0.0, 0.9], // 右边40%位置开始渐变到透明
    ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..shader = gradient;

    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
