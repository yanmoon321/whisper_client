import '../../../core/services/storage/search_history_store.dart';
import '../../../core/services/storage/drift_search_history_store.dart';

/// SearchHistory manages the user's file search history.
///
/// It provides methods to add, remove, and clear search keywords,
/// with automatic persistence using SQLite (Drift).
///
/// Requirements: 7.5 - persist recent search records and allow clearing
class SearchHistory {
  /// The list of search keywords, most recent first
  final List<String> keywords;

  /// Maximum number of keywords to store
  final int maxItems;

  /// Store 实例（用于持久化）
  static SearchHistoryStore? _store;

  /// 获取或创建 Store 实例
  static SearchHistoryStore get _storeInstance {
    _store ??= DriftSearchHistoryStore();
    return _store!;
  }

  /// Creates a SearchHistory instance
  SearchHistory({List<String>? keywords, this.maxItems = 20})
    : keywords = keywords ?? [];

  /// Creates a copy of this SearchHistory with updated keywords
  SearchHistory copyWith({List<String>? keywords, int? maxItems}) {
    return SearchHistory(
      keywords: keywords ?? List.from(this.keywords),
      maxItems: maxItems ?? this.maxItems,
    );
  }

  /// Adds a keyword to the search history.
  ///
  /// - If the keyword already exists, it's moved to the front
  /// - If the list exceeds maxItems, the oldest item is removed
  /// - Empty or whitespace-only keywords are ignored
  ///
  /// Returns a new SearchHistory instance with the updated keywords.
  SearchHistory add(String keyword) {
    final trimmed = keyword.trim();
    if (trimmed.isEmpty) {
      return this;
    }

    final newKeywords = List<String>.from(keywords);

    // Remove if already exists (will be re-added at front)
    newKeywords.remove(trimmed);

    // Add to front
    newKeywords.insert(0, trimmed);

    // Trim to maxItems
    if (newKeywords.length > maxItems) {
      newKeywords.removeRange(maxItems, newKeywords.length);
    }

    return copyWith(keywords: newKeywords);
  }

  /// Removes a specific keyword from the history.
  ///
  /// Returns a new SearchHistory instance with the keyword removed.
  SearchHistory remove(String keyword) {
    final newKeywords = List<String>.from(keywords);
    newKeywords.remove(keyword);
    return copyWith(keywords: newKeywords);
  }

  /// Clears all keywords from the history.
  ///
  /// Returns a new SearchHistory instance with an empty keywords list.
  SearchHistory clear() {
    return copyWith(keywords: []);
  }

  /// Saves the search history to persistent storage.
  Future<void> save() async {
    final store = _storeInstance;
    await store.initialize();

    // 清空现有数据并重新添加
    await store.clear();
    for (final keyword in keywords.reversed) {
      // 反向添加，确保最新的在前
      await store.addKeyword(keyword);
    }

    // 截断到 maxItems
    await store.truncate(maxItems);
  }

  /// Loads the search history from persistent storage.
  ///
  /// Returns a new SearchHistory instance with the loaded keywords.
  /// If no history exists, returns an empty SearchHistory.
  static Future<SearchHistory> load({int maxItems = 20}) async {
    final store = _storeInstance;
    await store.initialize();

    final keywords = await store.getHistory(limit: maxItems);
    return SearchHistory(keywords: keywords, maxItems: maxItems);
  }

  /// Closes the store (useful for testing)
  static Future<void> closeStore() async {
    if (_store != null) {
      await _store!.close();
      _store = null;
    }
  }

  /// Checks if the history is empty
  bool get isEmpty => keywords.isEmpty;

  /// Checks if the history is not empty
  bool get isNotEmpty => keywords.isNotEmpty;

  /// Returns the number of keywords in the history
  int get length => keywords.length;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! SearchHistory) return false;
    if (keywords.length != other.keywords.length) return false;
    for (int i = 0; i < keywords.length; i++) {
      if (keywords[i] != other.keywords[i]) return false;
    }
    return maxItems == other.maxItems;
  }

  @override
  int get hashCode => Object.hash(Object.hashAll(keywords), maxItems);

  @override
  String toString() =>
      'SearchHistory(keywords: $keywords, maxItems: $maxItems)';
}
