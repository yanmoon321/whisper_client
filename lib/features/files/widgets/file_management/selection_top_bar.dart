import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/theme/app_colors.dart';

class SelectionTopBar extends StatelessWidget {
  final bool isSelectionMode;
  final int selectedCount;
  final int totalCount;
  final double topPadding;
  final VoidCallback onCancel;
  final VoidCallback onSelectAll;

  const SelectionTopBar({
    super.key,
    required this.isSelectionMode,
    required this.selectedCount,
    required this.totalCount,
    required this.topPadding,
    required this.onCancel,
    required this.onSelectAll,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final isAllSelected = totalCount > 0 && selectedCount == totalCount;

    return Positioned(
      top: topPadding,
      left: 0,
      right: 0,
      height: kToolbarHeight,
      child: ClipRect(
        child: AnimatedSlide(
          offset: isSelectionMode ? Offset.zero : const Offset(0, -1),
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          child: Material(
            // elevation: 0,//去掉阴影 不使用任何修饰
            color: appColors?.scaffoldBackground,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(
                    onPressed: onCancel,
                    child: Text(
                      '取消',
                      style: TextStyle(
                        fontSize: 30.sp,
                        color: appColors?.defaultTextColor,
                      ),
                    ),
                  ),
                  Text(
                    '已选 $selectedCount 项',
                    style: TextStyle(
                      fontSize: 32.sp,
                      fontWeight: FontWeight.bold,
                      color: appColors?.defaultTextColor,
                    ),
                  ),
                  TextButton(
                    onPressed: totalCount > 0 ? onSelectAll : null,
                    child: Text(
                      isAllSelected ? '取消全选' : '全选',
                      style: TextStyle(
                        fontSize: 30.sp,
                        color: appColors?.primaryBlue,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
