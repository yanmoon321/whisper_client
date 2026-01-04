import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../models/nas_disk_device.dart';
import 'disk_card.dart';

/// 步骤2: 选择磁盘
class StepSelectDisk extends StatelessWidget {
  final List<NasDiskDevice> disks;
  final NasDiskDevice? selectedDisk;
  final bool isLoading;
  final ValueChanged<NasDiskDevice> onChanged;
  final VoidCallback onRefresh;

  const StepSelectDisk({
    super.key,
    required this.disks,
    required this.selectedDisk,
    required this.isLoading,
    required this.onChanged,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (disks.isEmpty) {
      return _buildEmptyState();
    }

    return ListView.separated(
      padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 16.h),
      itemCount: disks.length,
      separatorBuilder: (_, __) => SizedBox(height: 16.h),
      itemBuilder: (_, index) {
        final disk = disks[index];
        return DiskCard(
          disk: disk,
          isSelected: selectedDisk?.name == disk.name,
          onTap: () => onChanged(disk),
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SvgPicture.asset(
            'assets/icons/disk_icon.svg',
            width: 80.w,
            height: 80.w,
            colorFilter: const ColorFilter.mode(
              Color(0xFFE5E6EB),
              BlendMode.srcIn,
            ),
          ),
          SizedBox(height: 24.h),
          Text(
            '暂无可用磁盘',
            style: TextStyle(
              fontSize: 30.sp,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF1D2129),
            ),
          ),
          SizedBox(height: 12.h),
          Text(
            '请连接未格式化的磁盘后重试',
            style: TextStyle(fontSize: 26.sp, color: const Color(0xFF86909C)),
          ),
          SizedBox(height: 32.h),
          TextButton(
            onPressed: onRefresh,
            child: Text('刷新', style: TextStyle(fontSize: 28.sp)),
          ),
        ],
      ),
    );
  }
}
