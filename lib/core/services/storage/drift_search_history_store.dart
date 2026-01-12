// Drift 实现的搜索历史存储
//
// 使用 SQLite 持久化搜索历史数据

import 'app_database.dart';
import 'search_history_store.dart';

/// Drift 实现的搜索历史存储
class DriftSearchHistoryStore implements SearchHistoryStore {
  late final AppDatabase _db;
  bool _initialized = false;

  @override
  Future<void> initialize() async {
    if (_initialized) return;
    _db = AppDatabase.instance;
    _initialized = true;
  }

  @override
  Future<void> close() async {
    // AppDatabase 是单例，不在这里关闭
    _initialized = false;
  }

  @override
  Future<List<String>> getHistory({int? limit}) async {
    return _db.getSearchHistory(limit: limit);
  }

  @override
  Future<void> addKeyword(String keyword) async {
    final trimmed = keyword.trim();
    if (trimmed.isEmpty) return;
    await _db.addSearchKeyword(trimmed);
  }

  @override
  Future<void> removeKeyword(String keyword) async {
    await _db.removeSearchKeyword(keyword);
  }

  @override
  Future<void> clear() async {
    await _db.clearSearchHistory();
  }

  @override
  Future<void> truncate(int maxItems) async {
    await _db.truncateSearchHistory(maxItems);
  }
}
