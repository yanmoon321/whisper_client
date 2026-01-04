import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../theme/app_colors.dart'; // 自定义主题扩展（可为空）

/// 图片 + 文案竖直排列组件
/// - 不强制居中：父级可自行使用 `Center/Align/Padding` 控制位置
/// - 提供尺寸、间距与文本宽度等参数，避免重复布局逻辑
class ImageTextColumn extends StatelessWidget {
  /// 图片资源路径（建议使用 svg）
  final String imagePath;

  /// 展示文案
  final String text;

  /// 文案颜色（为空时，使用主题 AppColors.defaultTextColor；仍为空则用黑色）
  final Color? textColor;

  /// 图片尺寸（宽高相等）
  final double imageSize;

  /// 文案最大宽度
  final double textWidth;

  /// 图片与文案之间的垂直间距
  final double spacing;

  /// 文案对齐方式
  final TextAlign textAlign;

  /// 列的交叉轴对齐（影响文本与图片的水平对齐）
  final CrossAxisAlignment crossAxisAlignment;

  const ImageTextColumn({
    super.key,
    this.imagePath = 'assets/icons/ellipsis_icon.svg',
    required this.text,
    this.textColor,
    this.imageSize = 100.0,
    this.textWidth = 300.0,
    this.spacing = 8.0,
    this.textAlign = TextAlign.center,
    this.crossAxisAlignment = CrossAxisAlignment.center,
  });

  @override
  Widget build(BuildContext context) {
    final AppColors? appColors = AppColors.of(context);
    final Color? resolvedTextColor =
        textColor ?? appColors?.defaultTextColor ?? appColors?.hintText;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: crossAxisAlignment,
      children: [
        // 图片：使用固定尺寸，父级控制定位
        SizedBox(
          width: imageSize,
          height: imageSize,
          child: SvgPicture.asset(imagePath, fit: BoxFit.contain),
        ),
        SizedBox(height: spacing),
        // 文案：限制最大宽度 + 文本对齐
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: textWidth),
          child: Text(
            text,
            textAlign: textAlign,
            style: TextStyle(
              color: resolvedTextColor,
              fontSize: 16, // 默认文字大小
            ),
          ),
        ),
      ],
    );
  }
}
