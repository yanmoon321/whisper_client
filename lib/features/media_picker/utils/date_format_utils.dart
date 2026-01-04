/// Date formatting utilities for media picker
///
/// Provides date formatting functions for displaying media asset dates
/// in the media picker UI.

/// Formats a date for display in the media picker.
///
/// - Current year dates: "M月D日" format (e.g., "12月18日")
/// - Other year dates: "YYYY年M月D日" format (e.g., "2023年12月18日")
///
/// [date] The date to format
/// [now] Optional current date for testing purposes (defaults to DateTime.now())
///
/// Returns the formatted date string
String formatMediaDate(DateTime date, {DateTime? now}) {
  final currentDate = now ?? DateTime.now();
  final isCurrentYear = date.year == currentDate.year;

  if (isCurrentYear) {
    return '${date.month}月${date.day}日';
  } else {
    return '${date.year}年${date.month}月${date.day}日';
  }
}
