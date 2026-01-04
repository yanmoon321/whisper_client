/// 全部功能页面状态模型
///
/// 管理全部功能页面的编辑状态和功能配置
/// 满足需求 2.1, 7.1
library;

import '../models/function_item.dart';
import 'package:flutter/foundation.dart';

/// 全部功能页面状态
///
/// 包含页面所需的所有状态：
/// - isEditMode: 是否处于编辑模式
/// - quickFunctions: 当前快捷功能列表（最多4个）
/// - otherFunctions: 其他功能列表
/// - originalQuickFunctions: 原始快捷功能列表（用于检测未保存更改）
///
/// 满足需求 2.1, 7.1
@immutable
class AllFunctionsPageState {
  /// 是否处于编辑模式
  final bool isEditMode;

  /// 当前快捷功能列表（最多4个）
  final List<FunctionItem> quickFunctions;

  /// 其他功能列表
  final List<FunctionItem> otherFunctions;

  /// 原始快捷功能列表（用于检测未保存更改）
  final List<FunctionItem> originalQuickFunctions;

  /// 快捷功能最大数量
  static const int maxQuickFunctions = 4;

  const AllFunctionsPageState({
    this.isEditMode = false,
    required this.quickFunctions,
    required this.otherFunctions,
    required this.originalQuickFunctions,
  });

  /// 创建初始状态
  factory AllFunctionsPageState.initial({
    required List<FunctionItem> quickFunctions,
    required List<FunctionItem> otherFunctions,
  }) {
    return AllFunctionsPageState(
      isEditMode: false,
      quickFunctions: quickFunctions,
      otherFunctions: otherFunctions,
      originalQuickFunctions: List.from(quickFunctions),
    );
  }

  /// 创建状态副本
  AllFunctionsPageState copyWith({
    bool? isEditMode,
    List<FunctionItem>? quickFunctions,
    List<FunctionItem>? otherFunctions,
    List<FunctionItem>? originalQuickFunctions,
  }) {
    return AllFunctionsPageState(
      isEditMode: isEditMode ?? this.isEditMode,
      quickFunctions: quickFunctions ?? this.quickFunctions,
      otherFunctions: otherFunctions ?? this.otherFunctions,
      originalQuickFunctions:
          originalQuickFunctions ?? this.originalQuickFunctions,
    );
  }

  /// 检查是否有未保存的更改
  ///
  /// 比较当前快捷功能列表与原始列表是否相同
  /// 满足需求 7.1
  bool get hasUnsavedChanges {
    if (quickFunctions.length != originalQuickFunctions.length) {
      return true;
    }
    for (int i = 0; i < quickFunctions.length; i++) {
      if (quickFunctions[i].id != originalQuickFunctions[i].id) {
        return true;
      }
    }
    return false;
  }

  /// 检查是否可以添加更多快捷功能
  ///
  /// 当快捷功能数量小于4时返回 true
  /// 满足需求 2.5, 3.3
  bool get canAddMoreQuickFunctions =>
      quickFunctions.length < maxQuickFunctions;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AllFunctionsPageState &&
        other.isEditMode == isEditMode &&
        listEquals(other.quickFunctions, quickFunctions) &&
        listEquals(other.otherFunctions, otherFunctions) &&
        listEquals(other.originalQuickFunctions, originalQuickFunctions);
  }

  @override
  int get hashCode => Object.hash(
    isEditMode,
    Object.hashAll(quickFunctions),
    Object.hashAll(otherFunctions),
    Object.hashAll(originalQuickFunctions),
  );

  @override
  String toString() =>
      'AllFunctionsPageState(isEditMode: $isEditMode, quickFunctions: ${quickFunctions.length}, otherFunctions: ${otherFunctions.length}, hasUnsavedChanges: $hasUnsavedChanges)';
}
