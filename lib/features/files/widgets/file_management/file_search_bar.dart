import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../../core/theme/app_colors.dart';
import '../../pages/file_search_page.dart';

/// 假搜索框 - 点击后跳转到搜索页面
class FileSearchBar extends StatelessWidget {
  const FileSearchBar({super.key});

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    return GestureDetector(
      onTap: () => Navigator.push(context, FileSearchPage.route()),
      child: Container(
        height: 96.h,
        decoration: BoxDecoration(
          color: appColors?.searchBoxBackground ?? Colors.white,
          borderRadius: BorderRadius.circular(48.r),
          border: Border.all(
            color: appColors?.searchBoxBorder ?? const Color(0xFF2A2E31),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            SizedBox(width: 28.w),
            SvgPicture.asset(
              'assets/icons/search_icon.svg',
              width: 44.r,
              height: 44.r,
              colorFilter: ColorFilter.mode(
                appColors?.searchIconColor ?? const Color(0xFF2A2E31),
                BlendMode.srcIn,
              ),
            ),
            SizedBox(width: 24.w),
            Text(
              '搜索文件',
              style: TextStyle(fontSize: 32.sp, color: appColors?.hintText),
            ),
          ],
        ),
      ),
    );
  }
}
