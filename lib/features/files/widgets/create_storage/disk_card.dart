import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../models/nas_disk_device.dart';

/// 磁盘选项卡片
class DiskCard extends StatelessWidget {
  final NasDiskDevice disk;
  final bool isSelected;
  final VoidCallback onTap;

  const DiskCard({
    super.key,
    required this.disk,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(24.w),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFEDF4FF) : const Color(0xFFF7F8FA),
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF1F7AF9)
                : const Color(0xFFE5E6EB),
            width: 2,
          ),
        ),
        child: Row(
          children: [
            SvgPicture.asset(
              'assets/icons/disk_icon.svg',
              width: 56.w,
              height: 56.w,
            ),
            SizedBox(width: 20.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    disk.name,
                    style: TextStyle(
                      fontSize: 30.sp,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF1D2129),
                    ),
                  ),
                  SizedBox(height: 8.h),
                  Text(
                    '${disk.size}  •  ${disk.fstype.isEmpty ? '未格式化' : disk.fstype}',
                    style: TextStyle(
                      fontSize: 24.sp,
                      color: const Color(0xFF86909C),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: 40.w,
              height: 40.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected
                      ? const Color(0xFF1F7AF9)
                      : const Color(0xFFE5E6EB),
                  width: 2,
                ),
                color: isSelected ? const Color(0xFF1F7AF9) : Colors.white,
              ),
              child: isSelected
                  ? Icon(Icons.check, size: 24.w, color: Colors.white)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
