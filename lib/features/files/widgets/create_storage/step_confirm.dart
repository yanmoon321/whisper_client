import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../models/nas_disk_device.dart';

/// 步骤3: 确认信息
class StepConfirm extends StatelessWidget {
  final NasDiskDevice? selectedDisk;
  final String fsType;
  final TextEditingController descController;
  final bool diskCheck;
  final ValueChanged<bool> onDiskCheckChanged;

  const StepConfirm({
    super.key,
    required this.selectedDisk,
    required this.fsType,
    required this.descController,
    required this.diskCheck,
    required this.onDiskCheckChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 16.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 已选磁盘
          _InfoCard(
            title: '已选磁盘',
            child: Row(
              children: [
                SvgPicture.asset(
                  'assets/icons/disk_icon.svg',
                  width: 48.w,
                  height: 48.w,
                ),
                SizedBox(width: 16.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        selectedDisk?.name ?? '',
                        style: TextStyle(
                          fontSize: 28.sp,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF1D2129),
                        ),
                      ),
                      SizedBox(height: 4.h),
                      Text(
                        '${selectedDisk?.size ?? ''}  •  ${selectedDisk?.fstype.isEmpty == true ? '未格式化' : selectedDisk?.fstype}',
                        style: TextStyle(
                          fontSize: 24.sp,
                          color: const Color(0xFF86909C),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 24.h),
          // 文件系统
          _InfoCard(
            title: '文件系统',
            child: Text(
              fsType.toUpperCase(),
              style: TextStyle(
                fontSize: 28.sp,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF1D2129),
              ),
            ),
          ),
          SizedBox(height: 24.h),
          // 存储模式
          _InfoCard(
            title: '存储模式',
            child: Text(
              '基本模式 (Basic)',
              style: TextStyle(
                fontSize: 28.sp,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF1D2129),
              ),
            ),
          ),
          SizedBox(height: 32.h),
          // 存储空间描述
          Text(
            '存储空间描述（可选）',
            style: TextStyle(fontSize: 26.sp, color: const Color(0xFF4E5969)),
          ),
          SizedBox(height: 12.h),
          TextField(
            controller: descController,
            maxLength: 32,
            decoration: InputDecoration(
              hintText: '为存储空间添加描述',
              hintStyle: TextStyle(
                fontSize: 26.sp,
                color: const Color(0xFFC9CDD4),
              ),
              filled: true,
              fillColor: const Color(0xFFF7F8FA),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.r),
                borderSide: const BorderSide(color: Color(0xFFE5E6EB)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.r),
                borderSide: const BorderSide(color: Color(0xFFE5E6EB)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.r),
                borderSide: const BorderSide(color: Color(0xFF1F7AF9)),
              ),
              counterStyle: TextStyle(
                fontSize: 22.sp,
                color: const Color(0xFF86909C),
              ),
            ),
            style: TextStyle(fontSize: 26.sp, color: const Color(0xFF1D2129)),
          ),
          SizedBox(height: 24.h),
          // 磁盘读写检查
          Container(
            padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
            decoration: BoxDecoration(
              color: const Color(0xFFF7F8FA),
              borderRadius: BorderRadius.circular(12.r),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '磁盘读写检查',
                        style: TextStyle(
                          fontSize: 26.sp,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFF1D2129),
                        ),
                      ),
                      SizedBox(height: 4.h),
                      Text(
                        '创建前检查磁盘健康状态',
                        style: TextStyle(
                          fontSize: 22.sp,
                          color: const Color(0xFF86909C),
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: diskCheck,
                  onChanged: onDiskCheckChanged,
                  activeColor: const Color(0xFF1F7AF9),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 信息卡片
class _InfoCard extends StatelessWidget {
  final String title;
  final Widget child;

  const _InfoCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(20.w),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F8FA),
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(fontSize: 24.sp, color: const Color(0xFF86909C)),
          ),
          SizedBox(height: 12.h),
          child,
        ],
      ),
    );
  }
}
