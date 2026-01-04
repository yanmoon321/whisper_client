import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../core/theme/app_colors.dart';
import '../models/function_item.dart';

/// 功能项组件，支持编辑模式下的徽章显示
///
/// 在编辑模式下：
/// - 快捷功能显示减号徽章（红色）
/// - 其他功能显示加号徽章（蓝色）
/// - 当快捷功能已满4个时，加号徽章显示为禁用状态（灰色）
///
/// Requirements: 2.3, 2.4, 2.5
class FunctionItemWidget extends StatelessWidget {
  /// 功能项数据
  final FunctionItem item;

  /// 是否处于编辑模式
  final bool isEditMode;

  /// 是否为快捷功能（true显示减号，false显示加号）
  final bool isQuickFunction;

  /// 当快捷功能已满4个时禁用加号徽章
  final bool isAddDisabled;

  /// 点击徽章时的回调
  final VoidCallback? onBadgeTap;

  const FunctionItemWidget({
    super.key,
    required this.item,
    this.isEditMode = false,
    this.isQuickFunction = false,
    this.isAddDisabled = false,
    this.onBadgeTap,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    return GestureDetector(
      onTap: isEditMode ? onBadgeTap : item.onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              // 功能图标
              ClipRRect(
                borderRadius: BorderRadius.circular(24.r),
                child: SvgPicture.asset(
                  item.svgPath,
                  width: 96.w,
                  height: 96.h,
                ),
              ),
              // 编辑模式下的徽章
              if (isEditMode) _buildBadge(appColors),
            ],
          ),
          SizedBox(height: 12.h),
          // 功能标签
          Text(
            item.label,
            style: TextStyle(
              fontSize: 22.sp,
              color: appColors?.explainTextColor ?? const Color(0xFF6C737E),
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  /// 构建编辑模式下的徽章
  Widget _buildBadge(AppColors? appColors) {
    final bool isMinus = isQuickFunction;
    final bool isDisabled = !isQuickFunction && isAddDisabled;

    // 徽章颜色
    Color badgeColor;
    if (isDisabled) {
      badgeColor = const Color(0xFFBDBDBD); // 禁用状态灰色
    } else if (isMinus) {
      badgeColor = const Color(0xFFFF5252); // 减号红色
    } else {
      badgeColor = appColors?.primaryBlue ?? const Color(0xFF317EF9); // 加号蓝色
    }

    return Positioned(
      top: -8.w,
      right: -8.w,
      child: GestureDetector(
        onTap: isDisabled ? null : onBadgeTap,
        child: Container(
          width: 32.w,
          height: 32.w,
          decoration: BoxDecoration(
            color: badgeColor,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.2),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Icon(
            isMinus ? Icons.remove : Icons.add,
            color: Colors.white,
            size: 20.w,
          ),
        ),
      ),
    );
  }
}
