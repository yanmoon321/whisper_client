import 'package:flutter/material.dart';

/// 功能项数据模型
///
/// 用于全部功能页面展示功能项，支持快捷功能配置
class FunctionItem {
  /// 唯一标识符
  final String id;

  /// SVG 图标资源路径
  final String svgPath;

  /// 功能显示标签
  final String label;

  /// 点击功能项时的回调函数（可选）
  final VoidCallback? onTap;

  const FunctionItem({
    required this.id,
    required this.svgPath,
    required this.label,
    this.onTap,
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is FunctionItem &&
        other.id == id &&
        other.svgPath == svgPath &&
        other.label == label;
  }

  @override
  int get hashCode => Object.hash(id, svgPath, label);

  /// 创建一个带有新 onTap 回调的副本
  FunctionItem copyWith({
    String? id,
    String? svgPath,
    String? label,
    VoidCallback? onTap,
  }) {
    return FunctionItem(
      id: id ?? this.id,
      svgPath: svgPath ?? this.svgPath,
      label: label ?? this.label,
      onTap: onTap ?? this.onTap,
    );
  }

  @override
  String toString() => 'FunctionItem(id: $id, label: $label)';
}
