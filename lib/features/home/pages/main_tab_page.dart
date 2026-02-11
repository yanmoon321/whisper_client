import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/theme/app_colors.dart';
import '../../community/pages/community_page.dart';
import '../../community/providers/community_provider.dart';
import '../../message/pages/message_list_page.dart';
import '../../files/pages/file_management_page.dart';
import '../../files/providers/file_selection_provider.dart';
import '../../usercenter/pages/user_center_page.dart';

class MainTabPage extends ConsumerStatefulWidget {
  final int initialIndex;
  final bool openCreateFolderOnStart;
  const MainTabPage({
    super.key,
    this.initialIndex = 0,
    this.openCreateFolderOnStart = false,
  });

  @override
  ConsumerState<MainTabPage> createState() => _MainTabPageState();
}

class _MainTabPageState extends ConsumerState<MainTabPage> {
  late int _currentIndex;
  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    // 只初始化一次，避免每次 build 都创建新实例
    _pages = [
      const CommunityPage(),
      const MessageListPage(),
      FileManagementPage(
        showCreateFolderOnLoad: widget.openCreateFolderOnStart,
      ),
      const UserCenterPage(),
    ];
  }

  /// 处理 Tab 点击
  void _onTabTap(int index) {
    // 如果点击的是当前已选中的社区 Tab，触发刷新动画
    if (index == 0 && _currentIndex == 0) {
      // 更新触发器，触发刷新动画
      ref.read(communityRefreshTriggerProvider.notifier).state++;
    }
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      extendBody: true,
      body: Stack(
        children: [
          IndexedStack(index: _currentIndex, children: _pages),
          // 将 fileSelectionProvider 的监听移到 _BottomBarWrapper 中
          // 避免整个 MainTabPage 因为选择模式变化而重建
          _BottomBarWrapper(
            currentIndex: _currentIndex,
            onTapIndex: _onTabTap,
            onPublish: () {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(const SnackBar(content: Text('发布入口待接入')));
            },
          ),
        ],
      ),
    );
  }
}

/// 底部导航栏包装器，独立监听 fileSelectionProvider
/// 避免选择模式变化时触发整个 MainTabPage 重建
class _BottomBarWrapper extends ConsumerWidget {
  final int currentIndex;
  final ValueChanged<int> onTapIndex;
  final VoidCallback onPublish;

  const _BottomBarWrapper({
    required this.currentIndex,
    required this.onTapIndex,
    required this.onPublish,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 只在这里监听文件选择模式
    final isFileSelectionMode = ref.watch(fileSelectionProvider);
    // 只有在文件页(index=2)且处于选择模式时，才隐藏底部导航
    final bool hideBottomBar = (currentIndex == 2 && isFileSelectionMode);

    return Positioned(
      left: 20.w,
      right: 20.w,
      bottom: 40.h,
      child: IgnorePointer(
        ignoring: hideBottomBar,
        child: AnimatedOpacity(
          duration: hideBottomBar
              ? const Duration(milliseconds: 0)
              : const Duration(milliseconds: 200),
          curve: hideBottomBar
              ? Curves.easeOut
              : const Interval(0.6, 1, curve: Curves.easeIn),
          opacity: hideBottomBar ? 0.0 : 1.0,
          child: SafeArea(
            bottom: false,
            minimum: EdgeInsets.only(bottom: 8.h),
            child: _FloatingBottomBar(
              currentIndex: currentIndex,
              onTapIndex: onTapIndex,
              onPublish: onPublish,
            ),
          ),
        ),
      ),
    );
  }
}

class _FloatingBottomBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTapIndex;
  final VoidCallback onPublish;

  const _FloatingBottomBar({
    required this.currentIndex,
    required this.onTapIndex,
    required this.onPublish,
  });

  /// 计算指示器的水平位置
  double _getIndicatorLeft(int index, double barWidth, double indicatorWidth) {
    // 内边距（与 tabbar padding 保持一致）
    final horizontalPadding = 42.w;
    // 可用宽度（去掉左右内边距）
    final availableWidth = barWidth - horizontalPadding * 2;
    // 图标宽度
    final iconWidth = 90.h;
    // 发布按钮宽度
    final publishWidth = 180.w;

    // 计算各元素之间的间距
    // 总宽度 = 4个图标 + 1个发布按钮 + 间距
    // spaceBetween 布局：间距 = (可用宽度 - 元素总宽度) / (元素数 - 1)
    final totalItemsWidth = iconWidth * 4 + publishWidth;
    final spacing = (availableWidth - totalItemsWidth) / 4;

    // 映射 index 到实际位置（跳过中间的发布按钮）
    // index 0 -> 位置 0
    // index 1 -> 位置 1
    // index 2 -> 位置 3（跳过位置 2 的发布按钮）
    // index 3 -> 位置 4
    final actualPosition = index < 2 ? index : index + 1;

    // 计算图标中心的 x 坐标
    double iconCenterX = horizontalPadding;
    for (int i = 0; i < actualPosition; i++) {
      if (i == 2) {
        // 发布按钮
        iconCenterX += publishWidth + spacing;
      } else {
        iconCenterX += iconWidth + spacing;
      }
    }
    // 加上当前图标的一半宽度
    iconCenterX += iconWidth / 2;

    // 指示器居中于图标下方
    return iconCenterX - indicatorWidth / 2;
  }

  @override
  Widget build(BuildContext context) {
    // 毛玻璃背景色：#B1BECF 30% 透明度
    const Color barColor = Color(0x4DB1BECF);
    // 指示器颜色
    const Color indicatorColor = Color(0xFF317EF9);
    // 指示器尺寸
    final indicatorWidth = 100.w;
    final indicatorHeight = 14.h;
    // tabbar 高度
    final barHeight = 110.h;

    return LayoutBuilder(
      builder: (context, constraints) {
        final barWidth = constraints.maxWidth;

        // 外层 Stack，让指示器可以超出 tabbar 范围
        return SizedBox(
          height: barHeight + indicatorHeight / 2, // 预留指示器露出的空间
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // 底部滑动指示器胶囊（放在 tabbar 下层）
              AnimatedPositioned(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOutCubic,
                bottom: 0,
                left: _getIndicatorLeft(currentIndex, barWidth, indicatorWidth),
                child: Container(
                  width: indicatorWidth,
                  height: indicatorHeight,
                  decoration: BoxDecoration(
                    color: indicatorColor,
                    borderRadius: BorderRadius.circular(indicatorHeight / 2),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x60317EF9),
                        blurRadius: 12,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ),
              // Tabbar 主体（放在指示器上层）
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(barHeight / 2),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                    child: Container(
                      height: barHeight,
                      decoration: BoxDecoration(
                        color: barColor,
                        borderRadius: BorderRadius.circular(barHeight / 2),
                        border: Border.all(
                          color: const Color.fromARGB(222, 255, 255, 255),
                          width: 1,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x15000000),
                            blurRadius: 12,
                            offset: Offset(0, 4),
                            spreadRadius: -2,
                          ),
                        ],
                      ),
                      child: Stack(
                        children: [
                          // 内阴影效果层 - 使用 CustomPainter 绘制跟随边缘的内阴影
                          Positioned.fill(
                            child: CustomPaint(
                              painter: _InnerShadowPainter(
                                borderRadius: barHeight / 2,
                                shadowColor: Colors.white,
                                shadowBlur: 2,
                              ),
                            ),
                          ),
                          // 图标行
                          Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 42.w,
                              vertical: 12.h,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _TabIcon(
                                  assetName: 'assets/icons/tabbar_home.svg',
                                  selectedAssetName:
                                      'assets/icons/tabbar_home_selected.svg',
                                  selected: currentIndex == 0,
                                  onTap: () => onTapIndex(0),
                                ),
                                _TabIcon(
                                  assetName: 'assets/icons/tabbar_message.svg',
                                  selectedAssetName:
                                      'assets/icons/tabbar_message_selected.svg',
                                  selected: currentIndex == 1,
                                  onTap: () => onTapIndex(1),
                                ),
                                _PublishButton(onTap: onPublish),
                                _TabIcon(
                                  assetName: 'assets/icons/tabbar_file.svg',
                                  selectedAssetName:
                                      'assets/icons/tabbar_file_selected.svg',
                                  selected: currentIndex == 2,
                                  onTap: () => onTapIndex(2),
                                ),
                                _TabIcon(
                                  assetName:
                                      'assets/icons/tabbar_usercenter.svg',
                                  selectedAssetName:
                                      'assets/icons/tabbar_usercenter_selected.svg',
                                  selected: currentIndex == 3,
                                  onTap: () => onTapIndex(3),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _TabIcon extends StatelessWidget {
  final String assetName;
  final String? selectedAssetName;
  final bool selected;
  final VoidCallback onTap;

  const _TabIcon({
    required this.assetName,
    this.selectedAssetName,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // 如果有选中版本图标，根据状态切换；否则只用普通图标
    final iconPath = selected && selectedAssetName != null
        ? selectedAssetName!
        : assetName;

    return InkWell(
      borderRadius: BorderRadius.circular(64),
      onTap: onTap,
      child: SizedBox(
        height: 90.h,
        width: 90.h,
        child: Center(
          child: SvgPicture.asset(iconPath, height: 56.h, width: 56.w),
        ),
      ),
    );
  }
}

class _PublishButton extends StatelessWidget {
  final VoidCallback onTap;
  const _PublishButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final AppColors? appColors = AppColors.of(context);
    final Color buttonBackground =
        appColors?.deviceIconBackground ?? const Color(0xFF1F2329);

    return SizedBox(
      width: 180.w,
      height: 90.h,
      child: Material(
        color: buttonBackground,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(64)),
        elevation: 0,
        child: InkWell(
          customBorder: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(64),
          ),
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
          onTap: onTap,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(64),
              boxShadow: [
                BoxShadow(
                  color: const Color(0x40000000),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                  spreadRadius: -4,
                ),
              ],
            ),
            child: Center(
              child: Text(
                '发布',
                style: TextStyle(
                  color: Colors.white, // 保持白色以确保在深色按钮上的对比度
                  fontSize: 32.sp,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
// 消息列表页面（占位符）

// 文件管理页面（占位符）

// 设备管理页面（占位符）
class DeviceManagementPage extends StatelessWidget {
  const DeviceManagementPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppColors? appColors = AppColors.of(context);
    final Color hintColor = appColors?.secondaryIconColor ?? Colors.grey;

    return Scaffold(
      appBar: AppBar(title: const Text('设备管理'), elevation: 0),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.devices_outlined, size: 64, color: hintColor),
            const SizedBox(height: 16),
            Text('设备管理页面', style: TextStyle(fontSize: 18, color: hintColor)),
            const SizedBox(height: 8),
            Text('这里将显示连接的设备和系统状态', style: TextStyle(color: hintColor)),
          ],
        ),
      ),
    );
  }
}

/// 内阴影绘制器 - 只在左侧、底部、右侧绘制内阴影，从下往上渐变淡出
class _InnerShadowPainter extends CustomPainter {
  final double borderRadius;
  final Color shadowColor;
  final double shadowBlur;

  _InnerShadowPainter({
    required this.borderRadius,
    required this.shadowColor,
    required this.shadowBlur,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(borderRadius));

    // 裁剪到圆角矩形内部
    canvas.save();
    canvas.clipRRect(rrect);

    // 绘制单一的底部+左下+右下弧形路径的描边，避免重叠
    final path = Path();

    // 从左侧中点开始，画到左下角圆弧，再到右下角圆弧，再到右侧中点
    final halfHeight = size.height / 2;

    // 左侧中点
    path.moveTo(0, halfHeight);
    // 左侧直线到左下角圆弧起点
    path.lineTo(0, size.height - borderRadius);
    // 左下角圆弧
    path.arcToPoint(
      Offset(borderRadius, size.height),
      radius: Radius.circular(borderRadius),
      clockwise: false,
    );
    // 底部直线
    path.lineTo(size.width - borderRadius, size.height);
    // 右下角圆弧
    path.arcToPoint(
      Offset(size.width, size.height - borderRadius),
      radius: Radius.circular(borderRadius),
      clockwise: false,
    );
    // 右侧直线到中点
    path.lineTo(size.width, halfHeight);

    // 简单的两色渐变 + 更大的模糊，让过渡更自然
    final strokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = shadowBlur * 1
      ..shader = LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [shadowColor.withOpacity(0.8), shadowColor.withOpacity(0)],
      ).createShader(rect)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, shadowBlur * 1);

    canvas.drawPath(path, strokePaint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _InnerShadowPainter oldDelegate) {
    return oldDelegate.borderRadius != borderRadius ||
        oldDelegate.shadowColor != shadowColor ||
        oldDelegate.shadowBlur != shadowBlur;
  }
}
