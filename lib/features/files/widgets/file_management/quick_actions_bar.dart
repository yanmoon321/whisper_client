import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/services/toast/app_toast.dart';

class QuickActionsBar extends StatelessWidget {
  const QuickActionsBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: const [
        _QuickAction(
          svgPath: 'assets/quick_application/recent_access.svg',
          label: '最近访问',
        ),
        _QuickAction(
          svgPath: 'assets/quick_application/favorites.svg',
          label: '收藏',
        ),
        _QuickAction(
          svgPath: 'assets/quick_application/cloud_mount.svg',
          label: '网盘挂载',
        ),
        _QuickAction(
          svgPath: 'assets/quick_application/shared_files.svg',
          label: '共享文件',
        ),
        _QuickAction(
          svgPath: 'assets/quick_application/external_storage.svg',
          label: '外接存储',
        ),
      ],
    );
  }
}

class _QuickAction extends StatelessWidget {
  final String svgPath;
  final String label;
  const _QuickAction({required this.svgPath, required this.label});

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(16.r),
      onTap: () {
        AppToast.info('打开$label', context: context);
      },
      child: Column(
        children: [
          Container(
            width: 72.w,
            height: 72.h,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16.r),
            ),
            alignment: Alignment.center,
            child: SvgPicture.asset(svgPath, width: 58.w, height: 58.h),
          ),
          const SizedBox.shrink(),
          Text(
            label,
            style: TextStyle(
              fontSize: 26.sp,
              color: appColors?.explainTextColor,
            ),
          ),
        ],
      ),
    );
  }
}
