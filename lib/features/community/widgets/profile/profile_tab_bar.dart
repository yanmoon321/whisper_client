import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/theme/app_colors.dart';
import '../../providers/user_profile_state.dart';

/// 个人主页标签栏组件
///
/// 显示发布的/收藏/喜欢三个标签页
/// 满足需求 11.1
class ProfileTabBar extends StatelessWidget {
  /// 当前选中的标签页
  final ProfileTab currentTab;

  /// 标签页切换回调
  final ValueChanged<ProfileTab> onTabChanged;

  /// 背景颜色（用于圆角后方的背景填充）
  final Color? backgroundColor;

  /// 圆角半径（0 = 无圆角，1 = 完整圆角）
  final double cornerRadiusFactor;

  /// 固定高度，与 ProfileTabBarDelegate 保持一致
  static double get height => 96.h;

  const ProfileTabBar({
    super.key,
    required this.currentTab,
    required this.onTabChanged,
    this.backgroundColor,
    this.cornerRadiusFactor = 1.0,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final cornerRadius = 28.r * cornerRadiusFactor;

    return Container(
      color: backgroundColor ?? const Color(0xFF2B2F33),
      child: Material(
        color: Colors.transparent,
        child: Container(
          height: height,
          decoration: BoxDecoration(
            color: appColors?.scaffoldBackground ?? Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(cornerRadius),
              topRight: Radius.circular(cornerRadius),
            ),
            boxShadow: cornerRadiusFactor > 0
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : null,
          ),
          child: Row(
            children: ProfileTab.values.map((tab) {
              final isSelected = tab == currentTab;

              return Expanded(
                child: _buildTabItem(
                  context,
                  tab: tab,
                  isSelected: isSelected,
                  appColors: appColors,
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  /// 构建单个标签项
  Widget _buildTabItem(
    BuildContext context, {
    required ProfileTab tab,
    required bool isSelected,
    AppColors? appColors,
  }) {
    final activeColor = appColors?.defaultTextColor ?? Colors.black;
    final inactiveColor =
        appColors?.explainTextColor ?? const Color(0xFF6C737E);

    return InkWell(
      onTap: () => onTabChanged(tab),
      overlayColor: WidgetStateProperty.all(
        (appColors?.primaryBlue ?? const Color(0xFF317EF9)).withValues(
          alpha: 0.08,
        ),
      ),
      child: Center(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (tab == ProfileTab.published) ...[
              Transform.rotate(
                angle: -0.8,
                child: Icon(
                  Icons.send,
                  size: 32.r,
                  color: isSelected ? activeColor : inactiveColor,
                ),
              ),
              SizedBox(width: 10.w),
            ],
            Text(
              tab.displayName,
              style: TextStyle(
                fontSize: 28.sp,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                color: isSelected ? activeColor : inactiveColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 用于 SliverPersistentHeader 的代理
///
/// 性能优化：
/// - 直接监听 ValueNotifier，避免外部 ValueListenableBuilder 重建整个 Sliver
/// - 使用 RepaintBoundary 隔离重绘区域
class ProfileTabBarDelegate extends SliverPersistentHeaderDelegate {
  final ProfileTab currentTab;
  final ValueChanged<ProfileTab> onTabChanged;
  final Color? backgroundColor;

  /// 圆角因子监听器（0 = 无圆角，1 = 完整圆角）
  final ValueNotifier<double>? cornerRadiusNotifier;

  ProfileTabBarDelegate({
    required this.currentTab,
    required this.onTabChanged,
    this.backgroundColor,
    this.cornerRadiusNotifier,
  });

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    if (cornerRadiusNotifier != null) {
      // 使用 ValueListenableBuilder 只重建 TabBar，不重建整个 Sliver
      return ValueListenableBuilder<double>(
        valueListenable: cornerRadiusNotifier!,
        builder: (context, opacity, _) {
          final cornerRadiusFactor = 1 - opacity;
          return RepaintBoundary(
            child: ProfileTabBar(
              currentTab: currentTab,
              onTabChanged: onTabChanged,
              backgroundColor: backgroundColor,
              cornerRadiusFactor: cornerRadiusFactor,
            ),
          );
        },
      );
    }

    // 无动态圆角时的静态版本
    return RepaintBoundary(
      child: ProfileTabBar(
        currentTab: currentTab,
        onTabChanged: onTabChanged,
        backgroundColor: backgroundColor,
      ),
    );
  }

  @override
  double get maxExtent => ProfileTabBar.height;

  @override
  double get minExtent => ProfileTabBar.height;

  @override
  bool shouldRebuild(covariant ProfileTabBarDelegate oldDelegate) {
    // 只在 tab 或背景色变化时触发重建
    // 圆角变化由内部 ValueListenableBuilder 处理
    return currentTab != oldDelegate.currentTab ||
        backgroundColor != oldDelegate.backgroundColor;
  }
}
