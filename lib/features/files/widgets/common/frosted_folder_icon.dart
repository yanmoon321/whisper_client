import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';

/// 带毛玻璃效果的文件夹图标
///
/// 三层结构：绿色标签页（左倾） + 蓝色标签页（右倾） + 白色毛玻璃主体
class FrostedFolderIcon extends StatelessWidget {
  final double width;
  final double height;
  final String? bodyAsset;

  const FrostedFolderIcon({
    super.key,
    required this.width,
    required this.height,
    this.bodyAsset,
  });

  @override
  Widget build(BuildContext context) {
    // 单个标签页尺寸
    final tabWidth = width * (93 / 132);
    final tabHeight = tabWidth * (77 / 93);

    // 主体尺寸（基于 folder_icon.svg 的比例 131.888 : 75.6591）
    final bodyWidth = width;
    final bodyHeight = width * (75.6591 / 131.888);

    // 主体位置（底部）
    final bodyTop = height - bodyHeight;

    // 蓝色相对于绿色的偏移
    final blueOffsetX = tabWidth * 0.08;
    final blueOffsetY = tabHeight * 0.15;

    // 标签页容器距离文件夹底部的距离
    final tabsBottomMargin = width * (21 / 132);
    // 标签页组合的高度（蓝色底部）
    final tabsHeight = blueOffsetY + tabHeight;
    // 标签页容器的顶部位置
    final tabsTop = height - tabsBottomMargin - tabsHeight;

    final greenOffsetY = tabHeight * (10 / 77);

    // 计算旋转后绿色向左超出的距离
    const rotationAngle = -16 * math.pi / 180;
    final greenOverhang = tabHeight * math.sin(-rotationAngle);

    // 计算组合的实际宽度（绿色超出 + 蓝色右边界）
    final actualWidth = greenOverhang + blueOffsetX + tabWidth;

    // 居中偏移：让组合视觉居中
    final startX = (width - actualWidth) / 2 + greenOverhang;

    // RepaintBoundary 缓存整个图标，避免滚动时重绘
    return RepaintBoundary(
      child: SizedBox(
        width: width,
        height: height,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // 绿色标签页（旋转 -10 度）
            Positioned(
              left: startX,
              top: tabsTop + greenOffsetY,
              child: Transform.rotate(
                angle: rotationAngle,
                alignment: Alignment.bottomLeft,
                child: FolderTabShape(
                  width: tabWidth,
                  height: tabHeight,
                  child: Container(color: const Color(0xFF0EC724)),
                ),
              ),
            ),
            // 蓝色标签页
            Positioned(
              left: startX + blueOffsetX,
              top: tabsTop + blueOffsetY,
              child: FolderTabShape(
                width: tabWidth,
                height: tabHeight,
                child: Container(color: const Color(0xFF317EF9)),
              ),
            ),
            Positioned(
              left: 0,
              top: bodyTop,
              child: ClipPath(
                clipper: _BodyClipper(),
                child: SizedBox(
                  width: bodyWidth,
                  height: bodyHeight,
                  child: Builder(
                    builder: (context) {
                      final asset = bodyAsset;
                      if (asset != null) {
                        return Image.asset(
                          asset,
                          fit: BoxFit.contain,
                          filterQuality: FilterQuality.high,
                        );
                      }
                      return BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                        child: CustomPaint(
                          size: Size(bodyWidth, bodyHeight),
                          painter: _FrostedBodyPainter(),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AppFolderIcon extends StatelessWidget {
  final double size;
  final String bodyAsset;

  const AppFolderIcon({
    super.key,
    required this.size,
    this.bodyAsset = 'assets/icons/backdrop_folder_icon.png',
  });

  @override
  Widget build(BuildContext context) {
    return FrostedFolderIcon(width: size, height: size, bodyAsset: bodyAsset);
  }
}

/// 文件夹标签页形状组件
///
/// 可以包裹任何 child（颜色、图片等），都会被裁剪成标签页形状
class FolderTabShape extends StatelessWidget {
  final double width;
  final double height;
  final bool flipHorizontal;
  final Widget child;

  const FolderTabShape({
    super.key,
    required this.width,
    required this.height,
    this.flipHorizontal = false,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    Widget clippedChild = ClipPath(
      clipper: _TabClipper(),
      child: SizedBox(width: width, height: height, child: child),
    );

    if (flipHorizontal) {
      clippedChild = Transform.flip(flipX: true, child: clippedChild);
    }

    return SizedBox(width: width, height: height, child: clippedChild);
  }
}

/// 标签页裁剪器（基于 SVG 路径）
class _TabClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    return _createTabPath(size);
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

/// 基于 SVG 路径创建标签页形状
/// 原始 SVG viewBox: 93x77
Path _createTabPath(Size size) {
  final path = Path();
  final sx = size.width / 93;
  final sy = size.height / 77;

  path.moveTo(5.19 * sx, 8.95 * sy);
  path.cubicTo(
    5.77 * sx,
    3.46 * sy,
    10.69 * sx,
    -0.52 * sy,
    16.18 * sx,
    0.06 * sy,
  );
  path.lineTo(54.55 * sx, 4.09 * sy);
  path.cubicTo(
    57.25 * sx,
    4.37 * sy,
    59.72 * sx,
    5.74 * sy,
    61.39 * sx,
    7.87 * sy,
  );
  path.lineTo(90.28 * sx, 44.83 * sy);
  path.cubicTo(
    91.88 * sx,
    46.87 * sy,
    92.62 * sx,
    49.45 * sy,
    92.35 * sx,
    52.03 * sy,
  );
  path.lineTo(90.74 * sx, 67.35 * sy);
  path.cubicTo(
    90.17 * sx,
    72.84 * sy,
    85.25 * sx,
    76.82 * sy,
    79.75 * sx,
    76.25 * sy,
  );
  path.lineTo(8.96 * sx, 68.80 * sy);
  path.cubicTo(
    3.46 * sx,
    68.23 * sy,
    -0.52 * sx,
    63.31 * sy,
    0.06 * sx,
    57.81 * sy,
  );
  path.lineTo(5.19 * sx, 8.95 * sy);
  path.close();

  return path;
}

/// 主体裁剪器
class _BodyClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    return _createBodyPath(size);
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

/// 主体绘制器（半透明白色叠加）
class _FrostedBodyPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = _createBodyPath(size);
    final rect = Rect.fromLTWH(0, 0, size.width, size.height);

    // 先裁剪到路径形状
    canvas.save();
    canvas.clipPath(path);

    // 半透明白色渐变叠加 - 降低透明度让背后的颜色能透过来
    final basePaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0x20FFFFFF), Color(0x60FFFFFF)],
      ).createShader(rect);
    canvas.drawRect(rect, basePaint);

    canvas.restore();

    // 白色边框
    final borderPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawPath(path, borderPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// 创建主体路径（基于 folder_icon.svg 中白色文件夹的精确 SVG 路径）
/// 原始 SVG viewBox: 135x114，白色文件夹路径 y 范围: 36.9639 ~ 112.623
/// 路径高度: 112.623 - 36.9639 = 75.6591
Path _createBodyPath(Size size) {
  final path = Path();

  // SVG 原始尺寸
  const svgWidth = 131.888; // 路径宽度 (0.5 ~ 131.888)
  const svgHeight = 75.6591; // 路径高度 (112.623 - 36.9639)
  const svgTop = 36.9639; // 路径起始 y

  // 缩放因子
  final sx = size.width / svgWidth;
  final sy = size.height / svgHeight;

  // 将 SVG 坐标转换为本地坐标的辅助函数
  double x(double svgX) => (svgX - 0.5) * sx;
  double y(double svgY) => (svgY - svgTop) * sy;

  // 基于 folder_icon.svg 的精确路径
  // M16 36.9639H54.4551
  path.moveTo(x(16), y(36.9639));
  path.lineTo(x(54.4551), y(36.9639));

  // C57.5988 36.964 60.6681 37.92 63.2559 39.7051
  path.cubicTo(
    x(57.5988),
    y(36.964),
    x(60.6681),
    y(37.92),
    x(63.2559),
    y(39.7051),
  );

  // L74.6377 47.5566
  path.lineTo(x(74.6377), y(47.5566));

  // C77.3925 49.4571 80.6601 50.4755 84.0068 50.4756
  path.cubicTo(
    x(77.3925),
    y(49.4571),
    x(80.6601),
    y(50.4755),
    x(84.0068),
    y(50.4756),
  );

  // L116.388 50.4756 (H116.388)
  path.lineTo(x(116.388), y(50.4756));

  // C124.948 50.4757 131.888 57.4153 131.888 65.9756
  path.cubicTo(
    x(124.948),
    y(50.4757),
    x(131.888),
    y(57.4153),
    x(131.888),
    y(65.9756),
  );

  // V97.123
  path.lineTo(x(131.888), y(97.123));

  // C131.887 105.683 124.948 112.623 116.388 112.623
  path.cubicTo(
    x(131.887),
    y(105.683),
    x(124.948),
    y(112.623),
    x(116.388),
    y(112.623),
  );

  // H16
  path.lineTo(x(16), y(112.623));

  // C7.43974 112.623 0.500247 105.683 0.5 97.123
  path.cubicTo(
    x(7.43974),
    y(112.623),
    x(0.500247),
    y(105.683),
    x(0.5),
    y(97.123),
  );

  // V52.4639
  path.lineTo(x(0.5), y(52.4639));

  // C0.500003 43.9035 7.43959 36.9639 16 36.9639
  path.cubicTo(
    x(0.500003),
    y(43.9035),
    x(7.43959),
    y(36.9639),
    x(16),
    y(36.9639),
  );

  path.close();

  return path;
}
