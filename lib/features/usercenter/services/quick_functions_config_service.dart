import 'package:shared_preferences/shared_preferences.dart';
import '../data/all_functions.dart';

/// 快捷功能配置服务
///
/// 负责快捷功能配置的持久化存储，使用 SharedPreferences 进行本地存储
class QuickFunctionsConfigService {
  static const String _storageKey = 'quick_functions_config';

  final SharedPreferences _prefs;

  QuickFunctionsConfigService(this._prefs);

  /// 获取保存的配置
  ///
  /// 如果没有保存的配置，返回 null
  List<String>? getSavedConfig() {
    final savedConfig = _prefs.getStringList(_storageKey);
    if (savedConfig == null || savedConfig.isEmpty) {
      return null;
    }
    // 过滤掉无效的功能 ID
    return savedConfig
        .where((id) => allAvailableFunctions.any((f) => f.id == id))
        .toList();
  }

  /// 保存配置
  ///
  /// [functionIds] 要保存的功能 ID 列表
  Future<bool> saveConfig(List<String> functionIds) async {
    return await _prefs.setStringList(_storageKey, functionIds);
  }

  /// 获取默认配置
  List<String> getDefaultConfig() {
    return List.from(defaultQuickFunctionIds);
  }

  /// 重置为默认配置
  ///
  /// 将配置重置为系统预设的默认快捷功能
  Future<bool> resetToDefault() async {
    return await saveConfig(getDefaultConfig());
  }

  /// 获取当前有效配置
  ///
  /// 如果有保存的配置则返回保存的配置，否则返回默认配置
  List<String> getEffectiveConfig() {
    return getSavedConfig() ?? getDefaultConfig();
  }
}
