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
  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    return DefaultTabController(
      length: 3,
      initialIndex: widget.initialTabIndex,
      child: Scaffold(
        backgroundColor: appColors?.scaffoldBackground,
        body: SafeArea(
          child: Column(
            children: [
              _buildAppBar(appColors),
              _buildTabBar(appColors),
              Expanded(
                child: TabBarView(
                  children: [
                    _buildEmptyState(
                      context,
                      '暂无下载任务',
                      Icons.cloud_download_outlined,
                    ),
                    const UploadTaskList(),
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
    final selectedColor =
        appColors?.defaultTextColor ?? const Color(0xFF1F2329);
    final unselectedColor =
        appColors?.explainTextColor ?? const Color(0xFF6C737E);

    return TabBar(
      isScrollable: false,
      labelColor: selectedColor,
      dividerColor: Colors.transparent, //透明颜色divider线
      unselectedLabelColor: unselectedColor,
      indicatorColor: Colors.transparent, //透明颜色指示器
      labelStyle: TextStyle(fontSize: 30.sp, fontWeight: FontWeight.w600),
      unselectedLabelStyle: TextStyle(
        fontSize: 30.sp,
        fontWeight: FontWeight.w400,
      ),
      tabs: [
        Tab(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 20.h),
            child: const Align(alignment: Alignment.center, child: Text('下载')),
          ),
        ),
        Tab(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 20.h),
            child: const Align(alignment: Alignment.center, child: Text('上传')),
          ),
        ),
        Tab(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 20.h),
            child: const Align(
              alignment: Alignment.center,
              child: Text('外部传输'),
            ),
          ),
        ),
      ],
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
