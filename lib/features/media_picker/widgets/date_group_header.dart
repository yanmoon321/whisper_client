import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/theme/app_colors.dart';
import '../utils/date_format_utils.dart';

/// 日期分组头部组件
///
/// 显示日期和全选按钮
/// 满足需求 2.4, 6.4
class DateGroupHeader extends StatelessWidget {
  /// 分组日期
  final DateTime date;

  /// 该组是否全部选中
  final bool isAllSelected;

  /// 全选按钮点击回调
  final VoidCallback onSelectAll;

  /// 是否显示全选按钮
  final bool showSelectAll;

  const DateGroupHeader({
    super.key,
    required this.date,
    required this.isAllSelected,
    required this.onSelectAll,
    this.showSelectAll = true,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final textColor = appColors?.defaultTextColor ?? const Color(0xFF1F2329);
    final primaryBlue = appColors?.primaryBlue ?? const Color(0xFF317EF9);
    final cardBg = appColors?.cardBackground ?? Colors.white;
    final borderColor = appColors?.hintText ?? const Color(0xFFD9D9D9);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // 日期文本
          Text(
            formatMediaDate(date),
            style: TextStyle(
              fontSize: 28.sp,
              fontWeight: FontWeight.w500,
              color: textColor,
            ),
          ),
          // 全选按钮（圆形选中按钮）
          if (showSelectAll)
            GestureDetector(
              onTap: onSelectAll,
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                child: Container(
                  width: 28.r,
                  height: 28.r,
                  decoration: BoxDecoration(
                    color: isAllSelected ? primaryBlue : cardBg,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isAllSelected ? primaryBlue : borderColor,
                      width: 1,
                    ),
                  ),
                  child: isAllSelected
                      ? Icon(Icons.check, size: 18.r, color: cardBg)
                      : null,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
