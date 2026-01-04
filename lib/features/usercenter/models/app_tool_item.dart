import 'package:flutter/material.dart';

/// 应用工具项数据模型
///
/// 用于 AppToolsGrid 组件在网格布局中渲染带有 SVG 图标和标签的应用入口
class AppToolItem {
  /// SVG 图标资源路径
  final String svgPath;

  /// 应用显示标签
  final String label;

  /// 点击应用项时的回调函数
  final VoidCallback onTap;

  const AppToolItem({
    required this.svgPath,
    required this.label,
    required this.onTap,
  });
}
