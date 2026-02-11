import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../core/providers/connection_provider.dart';
import '../../../core/theme/app_colors.dart';

/// 设备信息卡片组件
///
/// 显示 NAS 设备连接状态，包括：
/// - 设备名称和在线状态指示器
/// - 连接类型（局域网/中继/连接中/未连接）
/// - IP 地址（局域网模式下可点击显示IP）
/// - PeerID（中继模式下可点击显示PeerID）
/// - 设备图标
///
/// Requirements: 2.1, 2.2, 2.3, 2.4, 2.5, 2.6
class DeviceCard extends ConsumerWidget {
  /// 设备名称
  final String deviceName;

  /// IP 地址点击回调（局域网连接时触发）
  final VoidCallback? onIpTap;

  /// 中继连接点击回调（中继连接时触发，显示PeerID）
  final VoidCallback? onRelayTap;

  const DeviceCard({
    super.key,
    required this.deviceName,
    this.onIpTap,
    this.onRelayTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appColors = AppColors.of(context);

    // 监听连接状态
    final connectionState = ref.watch(connectionProvider);
    final status = connectionState.status;
    final hasRelayBackup =
        (connectionState.availablePathMask & 4) != 0 &&
        connectionState.primaryPath != 'relay';

    // 根据连接状态获取显示信息
    final displayInfo = getConnectionDisplayInfo(status, appColors);

    return Padding(
      padding: EdgeInsets.all(32.w),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 设备名称和在线状态指示器
                Row(
                  children: [
                    Text(
                      deviceName,
                      style: TextStyle(
                        fontSize: 40.sp,
                        fontWeight: FontWeight.w600,
                        color:
                            appColors?.defaultTextColor ??
                            const Color(0xFF1F2329),
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Container(
                      width: 16.w,
                      height: 16.w,
                      decoration: BoxDecoration(
                        color: displayInfo.isOnline
                            ? const Color(0xFF4CD964)
                            : const Color(0xFFFF3B30),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 16.h),
                Row(
                  children: [
                    Text(
                      displayInfo.connectionText,
                      style: TextStyle(
                        fontSize: 26.sp,
                        color:
                            appColors?.explainTextColor ??
                            const Color(0xFF6C737E),
                      ),
                    ),
                    // if (hasRelayBackup) ...[
                    //   SizedBox(width: 12.w),
                    //   Text(
                    //     '备用：中继',
                    //     style: TextStyle(
                    //       fontSize: 24.sp,
                    //       color:
                    //           appColors?.explainTextColor ??
                    //           const Color(0xFF6C737E),
                    //     ),
                    //   ),
                    // ],
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: status == ConnectionStatus.connectedLan
                          ? onIpTap
                          : status == ConnectionStatus.connectedRelay
                          ? onRelayTap
                          : null,
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          vertical: 8.h,
                          horizontal: 4.w,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Text(
                              ' | ',
                              style: TextStyle(
                                fontSize: 26.sp,
                                color:
                                    appColors?.explainTextColor ??
                                    const Color(0xFF6C737E),
                              ),
                            ),
                            // 9个自绘六角星，跨平台一致
                            for (int i = 0; i < 9; i++) ...[
                              _SixPointStar(
                                size: 10.w,
                                color:
                                    appColors?.explainTextColor ??
                                    const Color(0xFF6C737E),
                              ),
                              if (i < 8) SizedBox(width: 4.w),
                            ],
                          ],
                        ),
                      ),
                    ),
                    SizedBox(width: 16.w),
                    Builder(
                      builder: (context) {
                        final iconColor =
                            appColors?.primaryBlue ?? const Color(0xFF317EF9);
                        if (status == ConnectionStatus.connecting) {
                          return _RotatingIcon(
                            icon: displayInfo.iconData,
                            size: 32.w,
                            color: iconColor,
                          );
                        }
                        if (status == ConnectionStatus.disconnected) {
                          return GestureDetector(
                            onTap: () {
                              ref
                                  .read(connectionProvider.notifier)
                                  .checkConnection();
                            },
                            child: Icon(
                              Icons.refresh,
                              size: 32.w,
                              color: iconColor,
                            ),
                          );
                        }
                        return Icon(
                          displayInfo.iconData,
                          size: 32.w,
                          color: iconColor,
                        );
                      },
                    ),
                    SizedBox(width: 12.w),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 16.w,
                        vertical: 6.h,
                      ),
                      decoration: BoxDecoration(
                        color: displayInfo.statusColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20.r),
                      ),
                      child: Text(
                        displayInfo.statusText,
                        style: TextStyle(
                          fontSize: 22.sp,
                          color: displayInfo.statusColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // 设备图标 - 使用自定义 NAS 图标，指示灯颜色随连接状态变化
          _NasIcon(
            size: 100.w,
            indicatorColor: displayInfo.isOnline
                ? const Color(0xFF19DD30) // 绿色 - 在线
                : const Color(0xFFFF3B30), // 红色 - 离线
          ),
        ],
      ),
    );
  }

  /// 根据连接状态获取显示信息
  ///
  /// Requirements: 2.2, 2.3, 2.4, 2.5
  static ConnectionDisplayInfo getConnectionDisplayInfo(
    ConnectionStatus status,
    AppColors? appColors,
  ) {
    switch (status) {
      case ConnectionStatus.connectedLan:
        return ConnectionDisplayInfo(
          connectionText: '局域网连接',
          statusText: '正常',
          statusColor: const Color(0xFF19A84C), // 绿色
          iconData: Icons.wifi,
          isOnline: true,
        );
      case ConnectionStatus.connectedRelay:
        return ConnectionDisplayInfo(
          connectionText: '中继连接',
          statusText: '正常',
          statusColor: const Color(0xFF19A84C), // 绿色
          iconData: Icons.cloud_outlined,
          isOnline: true,
        );
      case ConnectionStatus.connecting:
        return ConnectionDisplayInfo(
          connectionText: '连接中...',
          statusText: '连接中',
          statusColor: const Color(0xFFFF9500),
          iconData: Icons.sync,
          isOnline: false,
        );
      case ConnectionStatus.disconnected:
        return ConnectionDisplayInfo(
          connectionText: '未连接',
          statusText: '离线',
          statusColor: const Color(0xFFFF3B30),
          iconData: Icons.wifi_off,
          isOnline: false,
        );
    }
  }
}

/// 连接状态显示信息
class ConnectionDisplayInfo {
  /// 连接类型文本
  final String connectionText;

  /// 状态文本
  final String statusText;

  /// 状态颜色
  final Color statusColor;

  /// 图标
  final IconData iconData;

  /// 是否在线
  final bool isOnline;

  const ConnectionDisplayInfo({
    required this.connectionText,
    required this.statusText,
    required this.statusColor,
    required this.iconData,
    required this.isOnline,
  });
}

/// 旋转图标组件 - 用于连接中状态
///
/// Requirements: 2.4
class _RotatingIcon extends StatefulWidget {
  final IconData icon;
  final double size;
  final Color color;

  const _RotatingIcon({
    required this.icon,
    required this.size,
    required this.color,
  });

  @override
  State<_RotatingIcon> createState() => _RotatingIconState();
}

class _RotatingIconState extends State<_RotatingIcon>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 1),
      vsync: this,
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Transform.rotate(
          angle: _controller.value * 2 * 3.14159,
          child: Icon(widget.icon, size: widget.size, color: widget.color),
        );
      },
    );
  }
}

/// 六角星组件 - 自绘实现，跨平台一致
class _SixPointStar extends StatelessWidget {
  final double size;
  final Color color;

  const _SixPointStar({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _SixPointStarPainter(color: color),
    );
  }
}

/// 六角星绘制器 - 绘制 ✱ (U+2731) 样式的放射状星号
/// 6条等宽直线从中心向外辐射
class _SixPointStarPainter extends CustomPainter {
  final Color color;

  _SixPointStarPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth =
          size.width *
          0.18 // 线条粗细
      ..strokeCap = StrokeCap.round; // 圆角端点

    final centerX = size.width / 2;
    final centerY = size.height / 2;
    final radius = size.width / 2;

    // 绘制6条放射状直线（每隔60度一条）
    for (int i = 0; i < 6; i++) {
      final angle = (i * 60) * math.pi / 180;
      final endX = centerX + radius * math.cos(angle);
      final endY = centerY + radius * math.sin(angle);
      canvas.drawLine(Offset(centerX, centerY), Offset(endX, endY), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// NAS 设备图标组件 - 使用 SVG 并支持动态指示灯颜色
///
/// 三个小圆点的颜色会根据连接状态动态变化：
/// - 在线：绿色 (#19DD30)
/// - 离线：红色 (#FF3B30)
class _NasIcon extends StatelessWidget {
  final double size;
  final Color indicatorColor;

  const _NasIcon({required this.size, required this.indicatorColor});

  @override
  Widget build(BuildContext context) {
    // SVG 原始尺寸
    const svgWidth = 105.0;
    const svgHeight = 115.0;

    // 计算实际高度保持宽高比
    final actualHeight = size * (svgHeight / svgWidth);

    // 缩放因子
    final sx = size / svgWidth;
    final sy = actualHeight / svgHeight;

    // 三个圆点的位置（基于 SVG 坐标）
    // transform="matrix(0 1 1 0 23.7803 104.544)" 表示圆心在 (23.7803 + r, 104.544 + r)
    final dot1Center = Offset((23.7803 + 1.422) * sx, (104.544 + 1.422) * sy);
    final dot2Center = Offset((29.2832 + 1.422) * sx, (104.544 + 1.422) * sy);
    final dot3Center = Offset((34.7861 + 1.422) * sx, (104.544 + 1.422) * sy);
    final dotRadius = 1.422 * sx;

    return SizedBox(
      width: size,
      height: actualHeight,
      child: Stack(
        children: [
          // SVG 图标（底层）
          SvgPicture.asset(
            'assets/icons/NasIcon.svg',
            width: size,
            height: actualHeight,
          ),
          // 动态颜色的圆点覆盖层
          Positioned(
            left: dot1Center.dx - dotRadius,
            top: dot1Center.dy - dotRadius,
            child: Container(
              width: dotRadius * 2,
              height: dotRadius * 2,
              decoration: BoxDecoration(
                color: indicatorColor,
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            left: dot2Center.dx - dotRadius,
            top: dot2Center.dy - dotRadius,
            child: Container(
              width: dotRadius * 2,
              height: dotRadius * 2,
              decoration: BoxDecoration(
                color: indicatorColor,
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            left: dot3Center.dx - dotRadius,
            top: dot3Center.dy - dotRadius,
            child: Container(
              width: dotRadius * 2,
              height: dotRadius * 2,
              decoration: BoxDecoration(
                color: indicatorColor,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
