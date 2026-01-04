import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// 主操作按钮 - 带箭头的胶囊形按钮
///
/// 用于页面底部的主要操作，如"创建"、"下一步"、"确认"等
///
/// 使用示例：
/// ```dart
/// PrimaryActionButton(
///   text: '创 建',
///   onPressed: () => doSomething(),
/// )
/// ```
class PrimaryActionButton extends StatelessWidget {
  /// 按钮文字
  final String text;

  /// 点击回调，为 null 时按钮禁用
  final VoidCallback? onPressed;

  /// 按钮宽度，默认 666.w
  final double? width;

  /// 按钮高度，默认 110.h
  final double? height;

  /// 是否显示箭头图标，默认 true
  final bool showArrow;

  /// 文字是否居中，默认 false（左对齐）
  final bool centerText;

  /// 背景颜色，默认 #1D2129
  final Color? backgroundColor;

  /// 禁用时的背景颜色，默认 #E5E6EB
  final Color? disabledBackgroundColor;

  /// 文字颜色，默认白色
  final Color? textColor;

  const PrimaryActionButton({
    super.key,
    required this.text,
    this.onPressed,
    this.width,
    this.height,
    this.showArrow = true,
    this.centerText = false,
    this.backgroundColor,
    this.disabledBackgroundColor,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    final buttonWidth = width ?? 500.w;
    final buttonHeight = height ?? 110.h;
    final bgColor = backgroundColor ?? const Color(0xFF1D2129);
    final disabledBgColor = disabledBackgroundColor ?? const Color(0xFFE5E6EB);
    final txtColor = textColor ?? Colors.white;

    return SizedBox(
      width: buttonWidth,
      height: buttonHeight,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: bgColor,
          disabledBackgroundColor: disabledBgColor,
          elevation: 0,
          padding: EdgeInsets.symmetric(vertical: 12, horizontal: 30),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(buttonHeight / 2),
          ),
        ),
        child: centerText && !showArrow
            ? Text(
                text,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w300,
                  color: txtColor,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    text,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w300,
                      color: txtColor,
                    ),
                  ),
                  if (showArrow)
                    Icon(Icons.arrow_forward, color: txtColor, size: 22),
                ],
              ),
      ),
    );
  }
}
