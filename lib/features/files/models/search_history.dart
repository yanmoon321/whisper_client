import 'package:hive_flutter/hive_flutter.dart';

/// SearchHistory manages the user's file search history.
///
/// It provides methods to add, remove, and clear search keywords,
/// with automatic persistence using Hive.
///
/// Requirements: 7.5 - persist recent search records and allow clearing
class SearchHistory {
  /// The list of search keywords, most recent first
  final List<String> keywords;

  /// Maximum number of keywords to store
  final int maxItems;

  /// Hive box name for persistence
  static const String _boxName = 'search_history';
  static const String _keywordsKey = 'keywords';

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
    final box = await _openBox();
    await box.put(_keywordsKey, keywords);
  }

  /// Loads the search history from persistent storage.
  ///
  /// Returns a new SearchHistory instance with the loaded keywords.
  /// If no history exists, returns an empty SearchHistory.
  static Future<SearchHistory> load({int maxItems = 20}) async {
    final box = await _openBox();
    final storedKeywords = box.get(_keywordsKey);

    if (storedKeywords == null) {
      return SearchHistory(maxItems: maxItems);
    }

    // Convert to List<String> safely
    final keywords = (storedKeywords as List).cast<String>().toList();

    // Ensure we don't exceed maxItems
    if (keywords.length > maxItems) {
      keywords.removeRange(maxItems, keywords.length);
    }

    return SearchHistory(keywords: keywords, maxItems: maxItems);
  }

  /// Opens the Hive box for search history
  static Future<Box<dynamic>> _openBox() async {
    if (Hive.isBoxOpen(_boxName)) {
      return Hive.box(_boxName);
    }
    return await Hive.openBox(_boxName);
  }

  /// Closes the Hive box (useful for testing)
  static Future<void> closeBox() async {
    if (Hive.isBoxOpen(_boxName)) {
      await Hive.box(_boxName).close();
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
