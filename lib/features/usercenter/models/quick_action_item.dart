import 'package:flutter/material.dart';

/// 快捷操作项数据模型
///
/// 用于 QuickActions 组件渲染带有 SVG 图标和标签的操作按钮
class QuickActionItem {
  /// SVG 图标资源路径
  final String svgPath;

  /// 操作项显示标签
  final String label;

  /// 点击操作项时的回调函数
  final VoidCallback onTap;

  const QuickActionItem({
    required this.svgPath,
    required this.label,
    required this.onTap,
  });
}
