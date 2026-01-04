/// 全部功能页面状态管理器
///
/// 管理全部功能页面的编辑状态和功能配置
/// 满足需求 2.1, 3.1, 4.1, 5.1, 6.1
library;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/all_functions.dart';
import '../models/function_item.dart';
import '../services/quick_functions_config_service.dart';
import 'all_functions_page_state.dart';

export 'all_functions_page_state.dart';

/// SharedPreferences FutureProvider
///
/// 异步获取 SharedPreferences 实例
final sharedPreferencesProvider = FutureProvider<SharedPreferences>((
  ref,
) async {
  return await SharedPreferences.getInstance();
});

/// QuickFunctionsConfigService Provider
///
/// 依赖 SharedPreferences，返回 AsyncValue
final quickFunctionsConfigServiceProvider =
    FutureProvider<QuickFunctionsConfigService>((ref) async {
      final prefs = await ref.watch(sharedPreferencesProvider.future);
      return QuickFunctionsConfigService(prefs);
    });

/// QuickFunctionsConfigProvider
///
/// 提供用户中心页面使用的快捷功能配置
/// 加载保存的配置，如果没有则使用默认配置
/// 满足需求 8.1, 8.2
final quickFunctionsConfigProvider =
    AsyncNotifierProvider<QuickFunctionsConfigNotifier, List<FunctionItem>>(() {
      return QuickFunctionsConfigNotifier();
    });

/// 快捷功能配置状态管理器
///
/// 用于用户中心页面获取和刷新快捷功能配置
class QuickFunctionsConfigNotifier extends AsyncNotifier<List<FunctionItem>> {
  @override
  Future<List<FunctionItem>> build() async {
    // 等待 SharedPreferences 初始化
    final configService = await ref.watch(
      quickFunctionsConfigServiceProvider.future,
    );

    // 加载保存的配置或使用默认配置
    final savedIds = configService.getEffectiveConfig();
    final quickFunctions = getFunctionsByIds(savedIds);
    debugPrint(
      '[QuickFunctionsConfigNotifier] build: loaded ${quickFunctions.length} quick functions',
    );
    return quickFunctions;
  }

  /// 刷新配置
  ///
  /// 从存储重新加载快捷功能配置
  /// 满足需求 8.3
  Future<void> refresh() async {
    final configService = await ref.read(
      quickFunctionsConfigServiceProvider.future,
    );
    final savedIds = configService.getEffectiveConfig();
    state = AsyncData(getFunctionsByIds(savedIds));
    debugPrint(
      '[QuickFunctionsConfigNotifier] refresh: reloaded ${state.value?.length ?? 0} quick functions',
    );
  }
}

/// AllFunctionsPageProvider
///
/// 提供 AllFunctionsPageNotifier 实例，用于管理全部功能页面状态
/// 使用 autoDispose 确保页面离开时自动销毁状态，下次进入时重新创建
/// 满足需求 2.1
final allFunctionsPageProvider =
    AsyncNotifierProvider.autoDispose<
      AllFunctionsPageNotifier,
      AllFunctionsPageState
    >(AllFunctionsPageNotifier.new);

/// 全部功能页面状态管理器
///
/// 实现以下功能：
/// - enterEditMode: 进入编辑模式
/// - exitEditMode: 退出编辑模式
/// - addQuickFunction: 添加快捷功能
/// - removeQuickFunction: 移除快捷功能
/// - saveConfiguration: 保存配置
/// - resetToDefault: 重置为默认配置
///
/// 使用 AsyncNotifier 配合 autoDispose Provider
/// 满足需求 2.1, 3.1, 4.1, 5.1, 6.1
class AllFunctionsPageNotifier extends AsyncNotifier<AllFunctionsPageState> {
  QuickFunctionsConfigService? _configService;

  Future<QuickFunctionsConfigService> _getConfigService() async {
    _configService ??= await ref.read(
      quickFunctionsConfigServiceProvider.future,
    );
    return _configService!;
  }

  @override
  Future<AllFunctionsPageState> build() async {
    // 等待配置服务初始化
    // 使用 ref.watch 监听服务变化
    final configService = await ref.watch(
      quickFunctionsConfigServiceProvider.future,
    );
    _configService = configService;

    // 加载保存的配置或使用默认配置
    final savedIds = configService.getEffectiveConfig();
    final quickFunctions = getFunctionsByIds(savedIds);

    // 计算其他功能（不在快捷功能中的功能）
    final quickIds = quickFunctions.map((f) => f.id).toSet();
    final otherFunctions = allAvailableFunctions
        .where((f) => !quickIds.contains(f.id))
        .toList();

    debugPrint(
      '[AllFunctionsPageNotifier] build: quickFunctions=${quickFunctions.length}, otherFunctions=${otherFunctions.length}',
    );

    return AllFunctionsPageState.initial(
      quickFunctions: quickFunctions,
      otherFunctions: otherFunctions,
    );
  }

  /// 进入编辑模式
  ///
  /// 满足需求 2.1
  void enterEditMode() {
    final currentState = state.value;
    if (currentState == null) return;

    state = AsyncData(
      currentState.copyWith(
        isEditMode: true,
        // 保存当前快捷功能作为原始状态，用于检测未保存更改
        originalQuickFunctions: List.from(currentState.quickFunctions),
      ),
    );
    debugPrint('[AllFunctionsPageNotifier] enterEditMode');
  }

  /// 退出编辑模式
  ///
  /// 不保存更改，恢复到原始状态
  void exitEditMode() {
    final currentState = state.value;
    if (currentState == null) return;

    // 恢复到原始快捷功能
    final originalQuickIds = currentState.originalQuickFunctions
        .map((f) => f.id)
        .toSet();
    final otherFunctions = allAvailableFunctions
        .where((f) => !originalQuickIds.contains(f.id))
        .toList();

    state = AsyncData(
      currentState.copyWith(
        isEditMode: false,
        quickFunctions: List.from(currentState.originalQuickFunctions),
        otherFunctions: otherFunctions,
      ),
    );
    debugPrint('[AllFunctionsPageNotifier] exitEditMode (discarded changes)');
  }

  /// 添加快捷功能
  ///
  /// 将功能从其他功能移动到快捷功能
  /// 满足需求 3.1, 3.2
  void addQuickFunction(FunctionItem item) {
    final currentState = state.value;
    if (currentState == null) return;

    // 检查是否已达到最大数量
    if (!currentState.canAddMoreQuickFunctions) {
      debugPrint(
        '[AllFunctionsPageNotifier] addQuickFunction: max capacity reached',
      );
      return;
    }

    // 检查功能是否在其他功能列表中
    if (!currentState.otherFunctions.any((f) => f.id == item.id)) {
      debugPrint(
        '[AllFunctionsPageNotifier] addQuickFunction: item not in otherFunctions',
      );
      return;
    }

    // 从其他功能移除，添加到快捷功能
    final newQuickFunctions = List<FunctionItem>.from(
      currentState.quickFunctions,
    )..add(item);
    final newOtherFunctions = List<FunctionItem>.from(
      currentState.otherFunctions,
    )..removeWhere((f) => f.id == item.id);

    state = AsyncData(
      currentState.copyWith(
        quickFunctions: newQuickFunctions,
        otherFunctions: newOtherFunctions,
      ),
    );

    debugPrint(
      '[AllFunctionsPageNotifier] addQuickFunction: ${item.label}, quickCount=${newQuickFunctions.length}',
    );
  }

  /// 移除快捷功能
  ///
  /// 将功能从快捷功能移动到其他功能
  /// 满足需求 4.1, 4.2
  void removeQuickFunction(FunctionItem item) {
    final currentState = state.value;
    if (currentState == null) return;

    // 检查功能是否在快捷功能列表中
    if (!currentState.quickFunctions.any((f) => f.id == item.id)) {
      debugPrint(
        '[AllFunctionsPageNotifier] removeQuickFunction: item not in quickFunctions',
      );
      return;
    }

    // 从快捷功能移除，添加到其他功能
    final newQuickFunctions = List<FunctionItem>.from(
      currentState.quickFunctions,
    )..removeWhere((f) => f.id == item.id);
    final newOtherFunctions = List<FunctionItem>.from(
      currentState.otherFunctions,
    )..add(item);

    state = AsyncData(
      currentState.copyWith(
        quickFunctions: newQuickFunctions,
        otherFunctions: newOtherFunctions,
      ),
    );

    debugPrint(
      '[AllFunctionsPageNotifier] removeQuickFunction: ${item.label}, quickCount=${newQuickFunctions.length}',
    );
  }

  /// 保存配置
  ///
  /// 将当前快捷功能配置保存到本地存储
  /// 满足需求 5.1, 5.2, 5.3, 5.4
  Future<void> saveConfiguration() async {
    final currentState = state.value;
    if (currentState == null) return;

    final configService = await _getConfigService();
    final functionIds = currentState.quickFunctions.map((f) => f.id).toList();
    final success = await configService.saveConfig(functionIds);

    if (success) {
      // 刷新快捷功能配置 Provider，确保其他页面（如用户中心）即时更新
      ref.invalidate(quickFunctionsConfigProvider);

      // 更新原始快捷功能为当前状态
      state = AsyncData(
        currentState.copyWith(
          isEditMode: false,
          originalQuickFunctions: List.from(currentState.quickFunctions),
        ),
      );
      debugPrint(
        '[AllFunctionsPageNotifier] saveConfiguration: success, ids=$functionIds',
      );
    } else {
      debugPrint('[AllFunctionsPageNotifier] saveConfiguration: failed');
    }
  }

  /// 重置为默认配置
  ///
  /// 将快捷功能恢复为系统预设的默认配置
  /// 满足需求 6.1, 6.2, 6.3, 6.4
  Future<void> resetToDefault() async {
    final configService = await _getConfigService();
    final success = await configService.resetToDefault();

    if (success) {
      // 刷新快捷功能配置 Provider
      ref.invalidate(quickFunctionsConfigProvider);

      // 获取默认快捷功能
      final defaultIds = configService.getDefaultConfig();
      final quickFunctions = getFunctionsByIds(defaultIds);

      // 计算其他功能
      final quickIds = quickFunctions.map((f) => f.id).toSet();
      final otherFunctions = allAvailableFunctions
          .where((f) => !quickIds.contains(f.id))
          .toList();

      state = AsyncData(
        AllFunctionsPageState(
          isEditMode: false,
          quickFunctions: quickFunctions,
          otherFunctions: otherFunctions,
          originalQuickFunctions: quickFunctions,
        ),
      );

      debugPrint(
        '[AllFunctionsPageNotifier] resetToDefault: success, ids=$defaultIds',
      );
    } else {
      debugPrint('[AllFunctionsPageNotifier] resetToDefault: failed');
    }
  }

  /// 检查是否有未保存的更改
  ///
  /// 满足需求 7.1
  bool hasUnsavedChanges() {
    return state.value?.hasUnsavedChanges ?? false;
  }

  /// 刷新状态（从存储重新加载）
  Future<void> refresh() async {
    final configService = await _getConfigService();
    final savedIds = configService.getEffectiveConfig();
    final quickFunctions = getFunctionsByIds(savedIds);

    final quickIds = quickFunctions.map((f) => f.id).toSet();
    final otherFunctions = allAvailableFunctions
        .where((f) => !quickIds.contains(f.id))
        .toList();

    state = AsyncData(
      AllFunctionsPageState.initial(
        quickFunctions: quickFunctions,
        otherFunctions: otherFunctions,
      ),
    );

    debugPrint('[AllFunctionsPageNotifier] refresh: reloaded from storage');
  }
}
