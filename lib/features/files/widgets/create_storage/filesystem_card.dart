import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:dotted_border/dotted_border.dart';

/// 文件系统选项卡片
class FilesystemCard extends StatelessWidget {
  final String title;
  final bool isSelected;
  final bool isRecommended;
  final String pros;
  final String cons;
  final String useCase;
  final VoidCallback onTap;

  const FilesystemCard({
    super.key,
    required this.title,
    required this.isSelected,
    this.isRecommended = false,
    required this.pros,
    required this.cons,
    required this.useCase,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(16.r);
    const borderWidth = 2.0;

    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // 卡片主体
          if (isSelected)
            // 选中状态：渐变实线边框
            Container(
              decoration: BoxDecoration(
                borderRadius: borderRadius,
                gradient: const LinearGradient(
                  colors: [Color(0xFF19DD30), Color(0xFF00A4FF)],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
              ),
              child: Container(
                margin: const EdgeInsets.all(borderWidth),
                padding: EdgeInsets.all(24.w),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14.r),
                ),
                child: _buildContent(),
              ),
            )
          else
            // 未选中状态：虚线边框
            DottedBorder(
              borderType: BorderType.RRect,
              radius: Radius.circular(16.r),
              color: const Color(0xFFCED3DA),
              strokeWidth: 1,
              dashPattern: const [4, 4],
              child: Container(
                padding: EdgeInsets.all(24.w),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14.r),
                ),
                child: _buildContent(),
              ),
            ),
          // 推荐图标（仅推荐选项显示）
          if (isRecommended)
            Positioned(
              top: 18.h,
              right: -8.w,
              child: SvgPicture.asset(
                'assets/icons/recommend_icon.svg',
                width: 64.w,
                height: 64.w,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 30.sp,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF1D2129),
          ),
        ),
        SizedBox(height: 16.h),
        _buildInfoRow('优点', pros, const Color(0xFF00B42A)),
        SizedBox(height: 12.h),
        _buildInfoRow('缺点', cons, const Color(0xFFFF7D00)),
        SizedBox(height: 12.h),
        _buildInfoRow('适用场景', useCase, const Color(0xFF86909C)),
      ],
    );
  }

  Widget _buildInfoRow(String label, String value, Color labelColor) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$label：',
          style: TextStyle(
            fontSize: 24.sp,
            color: labelColor,
            fontWeight: FontWeight.w500,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(fontSize: 24.sp, color: const Color(0xFF4E5969)),
          ),
        ),
      ],
    );
  }
}
