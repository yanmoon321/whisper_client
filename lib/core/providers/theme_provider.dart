import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 主题模式状态
/// 包含当前主题模式和加载状态
class ThemeModeState {
  final ThemeMode themeMode;
  final bool isLoading;

  const ThemeModeState({
    this.themeMode = ThemeMode.system,
    this.isLoading = true,
  });

  ThemeModeState copyWith({ThemeMode? themeMode, bool? isLoading}) {
    return ThemeModeState(
      themeMode: themeMode ?? this.themeMode,
      isLoading: isLoading ?? this.isLoading,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ThemeModeState &&
        other.themeMode == themeMode &&
        other.isLoading == isLoading;
  }

  @override
  int get hashCode => Object.hash(themeMode, isLoading);
}

/// 主题模式 Provider
/// 满足需求 4.1: 作为 Riverpod NotifierProvider 可在整个应用中访问
final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeModeState>(
  () {
    return ThemeModeNotifier();
  },
);

/// 主题模式状态管理器
/// 满足需求 2.1, 2.2, 2.3, 4.4
class ThemeModeNotifier extends Notifier<ThemeModeState> {
  static const String _storageKey = 'theme_mode';

  @override
  ThemeModeState build() {
    // 启动异步加载
    _loadThemeMode();
    // 返回初始状态（加载中）
    return const ThemeModeState();
  }

  /// 加载保存的主题模式
  /// 满足需求 2.2: 应用启动时从 SharedPreferences 恢复之前保存的主题模式
  /// 满足需求 2.3: 如果没有保存的偏好，默认使用 ThemeMode.system
  Future<void> _loadThemeMode() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedMode = prefs.getString(_storageKey);

      ThemeMode mode = ThemeMode.system;
      if (savedMode != null) {
        switch (savedMode) {
          case 'light':
            mode = ThemeMode.light;
          case 'dark':
            mode = ThemeMode.dark;
          case 'system':
            mode = ThemeMode.system;
        }
      }

      state = ThemeModeState(themeMode: mode, isLoading: false);
    } catch (e) {
      // 读取失败时使用默认值
      debugPrint('[ThemeModeProvider] Failed to load theme mode: $e');
      state = const ThemeModeState(
        themeMode: ThemeMode.system,
        isLoading: false,
      );
    }
  }

  /// 设置主题模式
  /// 满足需求 2.1: 将选择持久化到 SharedPreferences，key 为 "theme_mode"
  /// 满足需求 2.4: 持久化操作不阻塞 UI（先更新状态，再异步保存）
  Future<void> setThemeMode(ThemeMode mode) async {
    // 立即更新 UI
    state = state.copyWith(themeMode: mode);

    // 异步保存到 SharedPreferences
    try {
      final prefs = await SharedPreferences.getInstance();
      String modeString;
      switch (mode) {
        case ThemeMode.light:
          modeString = 'light';
        case ThemeMode.dark:
          modeString = 'dark';
        case ThemeMode.system:
          modeString = 'system';
      }
      await prefs.setString(_storageKey, modeString);
    } catch (e) {
      // 保存失败不影响 UI 状态
      debugPrint('[ThemeModeProvider] Failed to save theme mode: $e');
    }
  }

  /// 获取当前主题模式
  /// 满足需求 4.4: 暴露 getCurrentThemeMode() 方法
  ThemeMode get currentThemeMode => state.themeMode;
}
