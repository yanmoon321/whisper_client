import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// 系统 UI 样式常量
///
/// 用于替代 SystemUiOverlayStyle.light/dark，保持导航栏透明
class SystemUiStyles {
  SystemUiStyles._();

  /// 浅色状态栏图标（用于深色背景页面）
  /// 导航栏保持透明
  static const light = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark, // iOS
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarIconBrightness: Brightness.dark,
    systemNavigationBarContrastEnforced: false,
  );

  /// 深色状态栏图标（用于浅色背景页面）
  /// 导航栏保持透明
  static const dark = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light, // iOS
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarIconBrightness: Brightness.dark,
    systemNavigationBarContrastEnforced: false,
  );
}
