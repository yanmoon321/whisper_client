import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class WelcomePage extends StatefulWidget {
  const WelcomePage({super.key});

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage> {
  // 1. 抽离常量
  // static const Duration _splashDuration = Duration(seconds: 2);

  @override
  void initState() {
    super.initState();
    // 移除手动跳转，完全由 Router 的 redirect 接管
    // 动画播放完毕后，Router 会根据 AuthNotifier 的状态自动跳转
  }

  @override
  Widget build(BuildContext context) {
    // 3. 在build方法顶部只获取一次屏幕尺寸
    final Size screenSize = MediaQuery.of(context).size;
    final double screenWidth = screenSize.width;
    final double screenHeight = screenSize.height;
    double statusBarHeight = MediaQuery.of(context).viewPadding.top; //状态栏高度

    return Stack(
      // fit: StackFit.expand, // 确保 Stack 自身填满整个屏幕
      children: [
        Container(color: Colors.white),

        // 顶部的背景图
        Positioned(
          top: statusBarHeight,
          left: 0,
          right: 0, // 使用 left 和 right 同时为 0 来拉伸
          child: Image.asset(
            'assets/images/welcome/Group1285.png',
            fit: BoxFit.cover,
          ),
        ),

        // 底部的SVG图
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: SvgPicture.asset(
            'assets/images/welcome/group_1868.svg',
            width: screenWidth, // 明确宽度；高度按比例自动计算
          ),
        ),

        Scaffold(
          backgroundColor:
              Colors.transparent, // 关键：把 Scaffold 的背景设为透明，才能看到下面的背景
          body: Padding(
            // 使用 Padding 来手动控制内容与屏幕边缘的距离
            padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.1),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(height: screenHeight * 0.2), // 使用 SizedBox 来控制垂直位置
                const Text(
                  'Whisper',
                  style: TextStyle(fontSize: 60, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  '守护你的数据安全',
                  style: TextStyle(fontSize: 20, color: Colors.black54),
                ),
              ],
            ),
          ),
        ),
        // 背景和文字部分
      ],
    );
  }
}
