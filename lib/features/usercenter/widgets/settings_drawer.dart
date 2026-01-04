import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/theme/app_colors.dart';
import 'theme_settings_sheet.dart';

/// 设置抽屉菜单组件
/// 从右侧滑入的抽屉，包含各种设置选项
class SettingsDrawer extends StatelessWidget {
  final VoidCallback? onScanTap;
  final VoidCallback? onThemeTap;
  final VoidCallback? onPrivacyTap;
  final VoidCallback? onLanguageTap;
  final VoidCallback? onSecurityTap;
  final VoidCallback? onVersionTap;
  final VoidCallback? onHelpTap;
  final VoidCallback? onAboutTap;
  final VoidCallback? onSwitchAccountTap;
  final VoidCallback onLogoutTap;

  const SettingsDrawer({
    super.key,
    this.onScanTap,
    this.onThemeTap,
    this.onPrivacyTap,
    this.onLanguageTap,
    this.onSecurityTap,
    this.onVersionTap,
    this.onHelpTap,
    this.onAboutTap,
    this.onSwitchAccountTap,
    required this.onLogoutTap,
  });

  /// 显示设置抽屉
  static void show(
    BuildContext context, {
    VoidCallback? onScanTap,
    VoidCallback? onThemeTap,
    VoidCallback? onPrivacyTap,
    VoidCallback? onLanguageTap,
    VoidCallback? onSecurityTap,
    VoidCallback? onVersionTap,
    VoidCallback? onHelpTap,
    VoidCallback? onAboutTap,
    VoidCallback? onSwitchAccountTap,
    required VoidCallback onLogoutTap,
  }) {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, animation, secondaryAnimation) {
        return SettingsDrawer(
          onScanTap: onScanTap,
          onThemeTap: onThemeTap,
          onPrivacyTap: onPrivacyTap,
          onLanguageTap: onLanguageTap,
          onSecurityTap: onSecurityTap,
          onVersionTap: onVersionTap,
          onHelpTap: onHelpTap,
          onAboutTap: onAboutTap,
          onSwitchAccountTap: onSwitchAccountTap,
          onLogoutTap: onLogoutTap,
        );
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        final slideAnimation = Tween<Offset>(
          begin: const Offset(1.0, 0.0),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: animation, curve: Curves.ease));
        return SlideTransition(position: slideAnimation, child: child);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    return Align(
      alignment: Alignment.centerRight,
      child: Material(
        color: Colors.transparent,
        child: Container(
          width: 520.w,
          height: double.infinity,
          decoration: BoxDecoration(
            color: appColors?.scaffoldBackground ?? const Color(0xFFF5F5F7),
          ),
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(height: 40.h),
                // 主菜单列表
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        // 扫一扫（单独）
                        _buildMenuGroup(context, appColors, [
                          _MenuItemData(
                            icon: Icons.qr_code_scanner_outlined,
                            label: '扫一扫',
                            onTap: onScanTap,
                          ),
                        ]),
                        SizedBox(height: 24.h),
                        // 主题（单独）
                        _buildMenuGroup(context, appColors, [
                          _MenuItemData(
                            icon: Icons.auto_awesome_outlined,
                            label: '主题',
                            onTap: () => ThemeSettingsSheet.show(context),
                            autoPop: false,
                          ),
                        ]),
                        SizedBox(height: 24.h),
                        // 隐私管理、语言（一组）
                        _buildMenuGroup(context, appColors, [
                          _MenuItemData(
                            icon: Icons.shield_outlined,
                            label: '隐私管理',
                            onTap: onPrivacyTap,
                          ),
                          _MenuItemData(
                            icon: Icons.language_outlined,
                            label: '语言',
                            onTap: onLanguageTap,
                          ),
                        ]),
                        SizedBox(height: 24.h),
                        // 安全、版本更新（一组）
                        _buildMenuGroup(context, appColors, [
                          _MenuItemData(
                            icon: Icons.verified_user_outlined,
                            label: '安全',
                            onTap: onSecurityTap,
                          ),
                          _MenuItemData(
                            icon: Icons.system_update_outlined,
                            label: '版本更新',
                            onTap: onVersionTap,
                          ),
                        ]),
                        SizedBox(height: 24.h),
                        // 帮助与反馈、关于Whisper（一组）
                        _buildMenuGroup(context, appColors, [
                          _MenuItemData(
                            icon: Icons.help_outline,
                            label: '帮助与反馈',
                            onTap: onHelpTap,
                          ),
                          _MenuItemData(
                            icon: Icons.info_outline,
                            label: '关于Whisper',
                            onTap: onAboutTap,
                          ),
                        ]),
                      ],
                    ),
                  ),
                ),
                // 底部账号操作（固定在底部）
                SizedBox(height: 24.h),
                _buildMenuGroup(context, appColors, [
                  _MenuItemData(
                    icon: Icons.people_outline,
                    label: '切换账号',
                    onTap: onSwitchAccountTap,
                  ),
                  _MenuItemData(
                    icon: Icons.exit_to_app_outlined,
                    label: '退出账号',
                    onTap: onLogoutTap,
                    isDestructive: true,
                    autoPop: false,
                  ),
                ]),
                SizedBox(height: 40.h),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// 构建菜单组（白色背景卡片）
  Widget _buildMenuGroup(
    BuildContext context,
    AppColors? appColors,
    List<_MenuItemData> items,
  ) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 24.w),
      decoration: BoxDecoration(
        color: appColors?.cardBackground ?? Colors.white,
        borderRadius: BorderRadius.circular(16.r),
      ),
      child: Column(
        children: items.asMap().entries.map((entry) {
          final index = entry.key;
          final item = entry.value;
          final isLast = index == items.length - 1;
          return _buildMenuItem(
            context,
            appColors,
            icon: item.icon,
            label: item.label,
            onTap: item.onTap,
            isDestructive: item.isDestructive,
            autoPop: item.autoPop,
            showDivider: !isLast,
          );
        }).toList(),
      ),
    );
  }

  Widget _buildMenuItem(
    BuildContext context,
    AppColors? appColors, {
    required IconData icon,
    required String label,
    VoidCallback? onTap,
    bool isDestructive = false,
    bool autoPop = true,
    bool showDivider = false,
  }) {
    final color = isDestructive
        ? const Color(0xFFE34D59)
        : appColors?.iconColor ?? const Color(0xFF1F2329);

    return Column(
      children: [
        InkWell(
          onTap: onTap != null
              ? () {
                  if (autoPop) {
                    Navigator.pop(context);
                  }
                  onTap();
                }
              : null,
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 28.h),
            child: Row(
              children: [
                Icon(icon, size: 44.w, color: color),
                SizedBox(width: 24.w),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 30.sp,
                    color: color,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (showDivider)
          Container(
            margin: EdgeInsets.symmetric(horizontal: 32.w),
            height: 0.5,
            color: appColors?.dividerColor ?? const Color(0xFFE5E6EB),
          ),
      ],
    );
  }
}

/// 菜单项数据
class _MenuItemData {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool isDestructive;
  final bool autoPop;

  const _MenuItemData({
    required this.icon,
    required this.label,
    this.onTap,
    this.isDestructive = false,
    this.autoPop = true,
  });
}
