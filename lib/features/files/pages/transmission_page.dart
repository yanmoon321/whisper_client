import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/theme/app_colors.dart';
import '../widgets/transmission/upload_task_list.dart';

class TransmissionPage extends StatefulWidget {
  /// 初始选项卡索引：0=下载, 1=上传, 2=外部传输
  final int initialTabIndex;

  const TransmissionPage({super.key, this.initialTabIndex = 1});

  @override
  State<TransmissionPage> createState() => _TransmissionPageState();
}

class _TransmissionPageState extends State<TransmissionPage> {
  late PageController _pageController;
  late int _currentTabIndex;

  @override
  void initState() {
    super.initState();
    _currentTabIndex = widget.initialTabIndex;
    _pageController = PageController(initialPage: widget.initialTabIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    return Scaffold(
      backgroundColor: appColors?.scaffoldBackground,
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
                  // 下载列表
                  _buildEmptyState(
                    context,
                    '暂无下载任务',
                    Icons.cloud_download_outlined,
                  ),
                  // 上传列表
                  const UploadTaskList(),
                  // 外部传输列表
                  _buildEmptyState(
                    context,
                    '暂无外部传输任务',
                    Icons.swap_horiz_outlined,
                  ),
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
              Icons.arrow_back_ios,
              size: 40.r,
              color: appColors?.iconColor ?? const Color(0xFF1F2329),
            ),
          ),
          SizedBox(width: 24.w),
          Text(
            '传输中心',
            style: TextStyle(
              fontSize: 36.sp,
              fontWeight: FontWeight.w600,
              color: appColors?.defaultTextColor ?? const Color(0xFF1F2329),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabBar(AppColors? appColors) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _buildTabItem('下载', 0, appColors),
        _buildTabItem('上传', 1, appColors),
        _buildTabItem('外部传输', 2, appColors),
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

  /// 构建空状态
  Widget _buildEmptyState(BuildContext context, String message, IconData icon) {
    final appColors = AppColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 128.r,
            color: isDark ? const Color(0xFF3B4046) : const Color(0xFFE8E8E8),
          ),
          SizedBox(height: 32.h),
          Text(
            message,
            style: TextStyle(fontSize: 28.sp, color: appColors?.hintText),
          ),
        ],
      ),
    );
  }
}
