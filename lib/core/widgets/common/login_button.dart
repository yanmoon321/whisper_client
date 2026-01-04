import 'package:flutter/material.dart';

class LoginButton extends StatelessWidget {
  final String text; // 1. 定义一个变量来接收按钮文字
  final VoidCallback? onPressed; // 2. 定义一个可空回调，支持禁用态

  const LoginButton({
    super.key,
    this.text = '登录', // 1. 去掉 required，并提供默认值
    this.onPressed, // 2. onPressed 可选，置空将禁用按钮
  });

  @override
  Widget build(BuildContext context) {
    // 5. 将你原来的按钮UI代码几乎原封不动地搬过来
    return SizedBox(
      width: double.infinity, // 保持宽度拉伸
      child: ElevatedButton(
        onPressed: onPressed, // 使用传入的回调
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 30),
          backgroundColor: Colors.black,
          surfaceTintColor: Colors.transparent, // 移除Material3表面着色，避免点击时出现遮罩
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(30.0),
          ),
        ).copyWith(
          overlayColor: WidgetStateProperty.all(Colors.transparent),
          splashFactory: NoSplash.splashFactory,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              text, // 使用传入的文字
              style: const TextStyle(
                fontSize: 22,
                color: Colors.white,
                letterSpacing: 8.0,
                fontWeight: FontWeight.w300,
              ),
            ),
            const Icon(
              Icons.arrow_forward_sharp,
              color: Colors.white,
              size: 28,
            ),
          ],
        ),
      ),
    );
  }
}
