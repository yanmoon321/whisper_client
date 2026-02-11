import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';

/// NAS设置页面
class NasSettingsPage extends StatelessWidget {
  const NasSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    return Scaffold(
      backgroundColor: appColors?.scaffoldBackground ?? Colors.white,
      appBar: AppBar(
        backgroundColor: appColors?.scaffoldBackground ?? Colors.white,
        elevation: 0,
        leading: IconButton(
          padding: EdgeInsets.zero,
          iconSize: 46.r,
          icon: Icon(
            Icons.arrow_back_ios_new,
            color: appColors?.defaultTextColor ?? const Color(0xFF1F2329),
            size: 46.r,
          ),
          onPressed: () => context.pop(),
        ),
        centerTitle: true,
        title: Text(
          '设置',
          style: TextStyle(
            fontSize: 36.sp,
            fontWeight: FontWeight.w600,
            color: appColors?.defaultTextColor ?? const Color(0xFF1F2329),
          ),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 第一组：设备相关设置
            _SettingsSection(
              items: [
                _SettingsItem(
                  icon: Icons.phone_android_outlined,
                  title: '设备信息',
                  onTap: () {},
                ),
                _SettingsItem(
                  icon: Icons.people_outline,
                  title: '用户管理',
                  onTap: () => context.push('/user_management'),
                ),
                _SettingsItem(
                  icon: Icons.storage_outlined,
                  title: '存储空间管理',
                  onTap: () => context.push('/storage_management'),
                ),
                _SettingsItem(
                  icon: Icons.dns_outlined,
                  title: '硬盘信息',
                  onTap: () {},
                  showDivider: false,
                ),
              ],
            ),
            SizedBox(height: 20.h),
            // 第二组：网络和安全设置
            _SettingsSection(
              items: [
                _SettingsItem(
                  icon: Icons.language_outlined,
                  title: '网络设置',
                  onTap: () {},
                ),
                _SettingsItem(
                  icon: Icons.terminal_outlined,
                  title: 'SSH',
                  onTap: () {},
                ),
                _SettingsItem(
                  icon: Icons.open_in_new_outlined,
                  title: '远程访问',
                  onTap: () {},
                ),
                _SettingsItem(
                  icon: Icons.verified_user_outlined,
                  title: '安全性',
                  onTap: () {},
                ),
                _SettingsItem(
                  icon: Icons.description_outlined,
                  title: '文件共享协议',
                  onTap: () {},
                ),
                _SettingsItem(
                  icon: Icons.notifications_outlined,
                  title: '通知设置',
                  onTap: () {},
                ),
                _SettingsItem(
                  icon: Icons.backup_outlined,
                  title: '备份和还原',
                  onTap: () => context.push('/backup'),
                  showDivider: false,
                ),
              ],
            ),
            SizedBox(height: 20.h),
            // 第三组：应用
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 32.w),
              child: Text(
                '应用',
                style: TextStyle(
                  fontSize: 28.sp,
                  fontWeight: FontWeight.w400,
                  color: appColors?.explainTextColor ?? const Color(0xFF6C737E),
                ),
              ),
            ),
            SizedBox(height: 16.h),
            _SettingsSection(
              items: [
                _SettingsItem(
                  svgPath: 'assets/icons/album_icon.svg',
                  title: '相册',
                  onTap: () {},
                  showDivider: false,
                ),
              ],
            ),
            SizedBox(height: 40.h),
          ],
        ),
      ),
    );
  }
}

/// 设置分组容器
class _SettingsSection extends StatelessWidget {
  final List<_SettingsItem> items;

  const _SettingsSection({required this.items});

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    return Container(
      margin: EdgeInsets.symmetric(horizontal: 32.w),
      decoration: BoxDecoration(
        color: appColors?.cardBackground ?? Colors.white,
        borderRadius: BorderRadius.circular(24.r),
      ),
      child: Column(children: items),
    );
  }
}

/// 设置项
class _SettingsItem extends StatelessWidget {
  final IconData? icon;
  final String? svgPath;
  final String title;
  final VoidCallback onTap;
  final bool showDivider;

  const _SettingsItem({
    this.icon,
    this.svgPath,
    required this.title,
    required this.onTap,
    this.showDivider = true,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    return InkWell(
      onTap: onTap,
      borderRadius: showDivider ? null : BorderRadius.circular(24.r),
      child: Container(
        height: 110.h,
        padding: EdgeInsets.symmetric(horizontal: 32.w),
        child: Column(
          children: [
            Expanded(
              child: Row(
                children: [
                  // 图标
                  if (svgPath != null)
                    SvgPicture.asset(
                      svgPath!,
                      width: 48.w,
                      height: 48.w,
                      colorFilter: ColorFilter.mode(
                        appColors?.defaultTextColor ?? const Color(0xFF1F2329),
                        BlendMode.srcIn,
                      ),
                    )
                  else if (icon != null)
                    Icon(
                      icon,
                      size: 48.w,
                      color:
                          appColors?.defaultTextColor ??
                          const Color(0xFF1F2329),
                    ),
                  SizedBox(width: 24.w),
                  // 标题
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(
                        fontSize: 32.sp,
                        fontWeight: FontWeight.w400,
                        color:
                            appColors?.defaultTextColor ??
                            const Color(0xFF1F2329),
                      ),
                    ),
                  ),
                  // 箭头
                  Icon(
                    Icons.arrow_forward_ios,
                    size: 32.w,
                    color:
                        appColors?.explainTextColor ?? const Color(0xFF6C737E),
                  ),
                ],
              ),
            ),
            // 分隔线（从图标右侧开始）
            if (showDivider)
              Row(
                children: [
                  // SizedBox(width: 0.w), // 图标宽度48 + 间距24
                  Expanded(
                    child: Container(
                      height: 1,
                      color: appColors?.dividerColor ?? const Color(0xFFE5E6EB),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
