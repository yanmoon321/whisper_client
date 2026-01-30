import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../theme/app_colors.dart';

/// AppBar 图标配置项
class AppBarActionItem {
  /// SVG 资源路径（与 icon 二选一）
  final String? svgAsset;

  /// IconData 图标（与 svgAsset 二选一）
  final IconData? icon;

  /// 点击回调
  final VoidCallback onTap;

  const AppBarActionItem({this.svgAsset, this.icon, required this.onTap})
    : assert(svgAsset != null || icon != null, '必须提供 svgAsset 或 icon');
}

/// 统一的 AppBar 图标组组件
/// 支持传入单个或多个图标配置
class AppBarActions extends StatelessWidget {
  /// 图标配置列表
  final List<AppBarActionItem> items;

  /// 图标大小，默认 56.r
  final double? iconSize;

  /// 右边距，默认 16.w
  final double? rightPadding;

  const AppBarActions({
    super.key,
    required this.items,
    this.iconSize,
    this.rightPadding,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(right: rightPadding ?? 16.w),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: items
            .map(
              (item) => _AppBarIconButton(
                svgAsset: item.svgAsset,
                icon: item.icon,
                onTap: item.onTap,
                size: iconSize,
              ),
            )
            .toList(),
      ),
    );
  }
}

class CommonBackButton extends StatelessWidget {
  final VoidCallback onPressed;
  final Color? color;
  final double? size;
  final EdgeInsetsGeometry? padding;

  const CommonBackButton({
    super.key,
    required this.onPressed,
    this.color,
    this.size,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final resolvedSize = size ?? 46.r;
    final resolvedColor = color ?? appColors?.iconColor ?? Colors.black;

    return IconButton(
      padding: padding ?? EdgeInsets.zero,
      iconSize: resolvedSize,
      icon: Icon(
        Icons.arrow_back_ios_new,
        size: resolvedSize,
        color: resolvedColor,
      ),
      onPressed: onPressed,
    );
  }
}

class _AppBarIconButton extends StatefulWidget {
  final String? svgAsset;
  final IconData? icon;
  final VoidCallback onTap;
  final double? size;

  const _AppBarIconButton({
    this.svgAsset,
    this.icon,
    required this.onTap,
    this.size,
  });

  @override
  State<_AppBarIconButton> createState() => _AppBarIconButtonState();
}

class _AppBarIconButtonState extends State<_AppBarIconButton> {
  bool _isNavigating = false;

  void _handleTap() {
    if (_isNavigating) return;
    _isNavigating = true;
    widget.onTap();
    Future.delayed(const Duration(milliseconds: 500), () {
      if (!mounted) return;
      _isNavigating = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final iconSize = widget.size ?? 56.r;
    final iconColor = appColors?.iconColor ?? Colors.black;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: _handleTap,
        child: Padding(
          padding: EdgeInsets.all(12.r),
          child: widget.svgAsset != null
              ? SvgPicture.asset(
                  widget.svgAsset!,
                  width: iconSize,
                  height: iconSize,
                  colorFilter: ColorFilter.mode(iconColor, BlendMode.srcIn),
                )
              : Icon(widget.icon, size: iconSize, color: iconColor),
        ),
      ),
    );
  }
}
