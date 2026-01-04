import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/providers/theme_provider.dart';
import '../../../core/theme/app_colors.dart';

/// 主题设置底部弹窗
class ThemeSettingsSheet extends ConsumerWidget {
  const ThemeSettingsSheet({super.key});

  /// 显示主题设置弹窗
  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => const ThemeSettingsSheet(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appColors = AppColors.of(context);
    final themeModeState = ref.watch(themeModeProvider);
    final currentMode = themeModeState.themeMode;

    return Container(
      decoration: BoxDecoration(
        color: appColors?.cardBackground ?? Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(16.r)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 顶部拖动指示器
            Container(
              margin: EdgeInsets.only(top: 12.h),
              width: 36.w,
              height: 4.h,
              decoration: BoxDecoration(
                color: appColors?.dividerColor ?? Colors.black12,
                borderRadius: BorderRadius.circular(2.r),
              ),
            ),
            // 标题
            Padding(
              padding: EdgeInsets.symmetric(vertical: 16.h),
              child: Text(
                '选择主题',
                style: TextStyle(
                  fontSize: 32.sp,
                  fontWeight: FontWeight.w600,
                  color: appColors?.defaultTextColor ?? const Color(0xFF1F2329),
                ),
              ),
            ),
            // 选项列表
            _buildOption(
              context,
              ref,
              appColors: appColors,
              icon: Icons.light_mode_outlined,
              title: '浅色模式',
              mode: ThemeMode.light,
              isSelected: currentMode == ThemeMode.light,
            ),
            _buildOption(
              context,
              ref,
              appColors: appColors,
              icon: Icons.dark_mode_outlined,
              title: '深色模式',
              mode: ThemeMode.dark,
              isSelected: currentMode == ThemeMode.dark,
            ),
            _buildOption(
              context,
              ref,
              appColors: appColors,
              icon: Icons.brightness_auto_outlined,
              title: '跟随系统',
              mode: ThemeMode.system,
              isSelected: currentMode == ThemeMode.system,
            ),
            SizedBox(height: 16.h),
          ],
        ),
      ),
    );
  }

  Widget _buildOption(
    BuildContext context,
    WidgetRef ref, {
    required AppColors? appColors,
    required IconData icon,
    required String title,
    required ThemeMode mode,
    required bool isSelected,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          ref.read(themeModeProvider.notifier).setThemeMode(mode);
          Navigator.pop(context);
        },
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 28.h),
          child: Row(
            children: [
              Icon(
                icon,
                size: 44.sp,
                color: isSelected
                    ? (appColors?.primaryBlue ?? const Color(0xFF317EF9))
                    : (appColors?.explainTextColor ?? const Color(0xFF6C737E)),
              ),
              SizedBox(width: 24.w),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 30.sp,
                    color:
                        appColors?.defaultTextColor ?? const Color(0xFF1F2329),
                  ),
                ),
              ),
              if (isSelected)
                Icon(
                  Icons.check,
                  size: 44.sp,
                  color: appColors?.primaryBlue ?? const Color(0xFF317EF9),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
