import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../core/theme/app_colors.dart';
import '../models/app_tool_item.dart';

/// 应用工具网格组件，以 4 列布局显示应用工具项
///
/// 每个项目渲染为 SVG 图标和标签，并响应点击事件。
/// 用于 UserCenterPage 显示文件管理、下载等应用入口。
class AppToolsGrid extends StatefulWidget {
  /// 要在网格中显示的应用工具项列表
  final List<AppToolItem> apps;

  const AppToolsGrid({super.key, required this.apps});

  @override
  State<AppToolsGrid> createState() => _AppToolsGridState();
}

class _AppToolsGridState extends State<AppToolsGrid> {
  /// 防抖标记，防止重复点击
  bool _isNavigating = false;

  /// 带防抖的点击处理
  void _handleTap(VoidCallback? onTap) {
    if (_isNavigating || onTap == null) return;
    _isNavigating = true;
    onTap();
    // 500ms 后重置，允许下次点击
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        _isNavigating = false;
      }
    });
  }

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
      child: widget.apps.isEmpty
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
              itemCount: widget.apps.length,
              itemBuilder: (context, index) {
                final app = widget.apps[index];
                return _buildAppItem(app, appColors);
              },
            ),
    );
  }

  /// 构建单个应用项，包含 SVG 图标和标签
  Widget _buildAppItem(AppToolItem app, AppColors? appColors) {
    return GestureDetector(
      onTap: () => _handleTap(app.onTap),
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
