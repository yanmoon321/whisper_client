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

  @override
  Widget build(BuildContext context) {
    final AppColors? appColors = AppColors.of(context);
    final Color barColor = appColors?.surfaceBackground ?? Colors.white;
    final Color selectedIconColor =
        appColors?.primaryBlue ?? const Color(0xFF317EF9);
    final Color unselectedIconColor =
        appColors?.explainTextColor ?? const Color(0xFFD0D5DD);

    return Container(
      height: 110.h,
      decoration: BoxDecoration(
        color: barColor,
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
      padding: EdgeInsets.symmetric(horizontal: 31.w, vertical: 12.h),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // 社区探索
          _TabIcon(
            assetName: 'assets/icons/community_icon.svg',
            selected: currentIndex == 0,
            selectedColor: selectedIconColor,
            unselectedColor: unselectedIconColor,
            onTap: () => onTapIndex(0),
          ),
          _TabIcon(
            assetName: 'assets/icons/message_icon.svg',
            selected: currentIndex == 1,
            selectedColor: selectedIconColor,
            unselectedColor: unselectedIconColor,
            onTap: () => onTapIndex(1),
          ),
          _PublishButton(onTap: onPublish),
          _TabIcon(
            assetName: 'assets/icons/file_icon.svg',
            selected: currentIndex == 2,
            selectedColor: selectedIconColor,
            unselectedColor: unselectedIconColor,
            onTap: () => onTapIndex(2),
          ),
          _TabIcon(
            assetName: 'assets/icons/my_icon.svg',
            selected: currentIndex == 3,
            selectedColor: selectedIconColor,
            unselectedColor: unselectedIconColor,
            onTap: () => onTapIndex(3),
          ),
        ],
      ),
    );
  }
}

class _TabIcon extends StatelessWidget {
  final String assetName;
  final bool selected;
  final Color selectedColor;
  final Color unselectedColor;
  final VoidCallback onTap;

  const _TabIcon({
    required this.assetName,
    required this.selected,
    required this.selectedColor,
    required this.unselectedColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(64),
      onTap: onTap,
      child: SizedBox(
        height: 90.h,
        width: 90.h,
        child: Center(
          child: SvgPicture.asset(
            assetName,
            height: 56.h,
            width: 56.w,
            colorFilter: ColorFilter.mode(
              selected ? selectedColor : unselectedColor,
              BlendMode.srcIn,
            ),
          ),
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
