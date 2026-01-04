import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// 创建文件夹卡片
class CreateFolderCard extends StatelessWidget {
  final VoidCallback onTap;

  const CreateFolderCard({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(24.w),
        decoration: BoxDecoration(
          color: const Color(0xFFF7F8FA),
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: const Color(0xFFE5E6EB)),
        ),
        child: Row(
          children: [
            Container(
              width: 56.w,
              height: 56.w,
              decoration: BoxDecoration(
                color: const Color(0xFF1F7AF9).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Icon(
                Icons.create_new_folder_outlined,
                size: 32.w,
                color: const Color(0xFF1F7AF9),
              ),
            ),
            SizedBox(width: 20.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '创建文件夹',
                    style: TextStyle(
                      fontSize: 28.sp,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF1D2129),
                    ),
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    '立即创建您的第一个文件夹',
                    style: TextStyle(
                      fontSize: 24.sp,
                      color: const Color(0xFF86909C),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right,
              size: 32.w,
              color: const Color(0xFF86909C),
            ),
          ],
        ),
      ),
    );
  }
}
