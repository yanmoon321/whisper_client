import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../core/theme/app_colors.dart';
import '../models/app_tool_item.dart';

/// 应用工具网格组件，以 4 列布局显示应用工具项
///
/// 每个项目渲染为 SVG 图标和标签，并响应点击事件。
/// 用于 UserCenterPage 显示文件管理、下载等应用入口。
class AppToolsGrid extends StatelessWidget {
  /// 要在网格中显示的应用工具项列表
  final List<AppToolItem> apps;

  const AppToolsGrid({super.key, required this.apps});

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    return Container(
      padding: EdgeInsets.all(32.w),
      decoration: BoxDecoration(
        color: appColors?.elevatedCardBackground ?? Colors.white,
        borderRadius: BorderRadius.circular(24.r),
        boxShadow: [
          BoxShadow(
            color: (appColors?.iconColor ?? Colors.black).withValues(
              alpha: 0.05,
            ),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: apps.isEmpty
          ? _buildEmptyState(appColors)
          : GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                mainAxisSpacing: 32.h,
                crossAxisSpacing: 24.w,
                childAspectRatio: 0.8,
              ),
              itemCount: apps.length,
              itemBuilder: (context, index) {
                final app = apps[index];
                return _AppToolItem(app: app, appColors: appColors);
              },
            ),
    );
  }

  /// 当没有应用时构建空状态
  Widget _buildEmptyState(AppColors? appColors) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 40.h),
        child: Text(
          '暂无应用',
          style: TextStyle(
            fontSize: 26.sp,
            color: appColors?.explainTextColor ?? const Color(0xFF6C737E),
          ),
        ),
      ),
    );
  }
}

/// 单个应用项，包含 SVG 图标和标签，内部处理轻量防抖
class _AppToolItem extends StatefulWidget {
  final AppToolItem app;
  final AppColors? appColors;

  const _AppToolItem({required this.app, required this.appColors});

  @override
  State<_AppToolItem> createState() => _AppToolItemState();
}

class _AppToolItemState extends State<_AppToolItem> {
  bool _isNavigating = false;

  void _handleTap() {
    if (_isNavigating) return;
    _isNavigating = true;
    widget.app.onTap();
    Future.delayed(const Duration(milliseconds: 500), () {
      if (!mounted) return;
      _isNavigating = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    final appColors = widget.appColors;

    return GestureDetector(
      onTap: _handleTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(24.r),
            child: SvgPicture.asset(app.svgPath, width: 96.w, height: 96.h),
          ),
          SizedBox(height: 12.h),
          Text(
            app.label,
            style: TextStyle(
              fontSize: 22.sp,
              color: appColors?.explainTextColor ?? const Color(0xFF6C737E),
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
