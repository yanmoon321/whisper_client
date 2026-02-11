/// 错误防抖工具类
///
/// 用于防止短时间内重复显示相同的错误消息
/// 满足需求 12.3
class ErrorDebouncer {
  /// 防抖间隔（毫秒）
  final int debounceIntervalMs;

  /// 上次错误消息
  String? _lastErrorMessage;

  /// 上次错误时间
  DateTime? _lastErrorTime;

  /// 创建错误防抖器
  ///
  /// [debounceIntervalMs] 防抖间隔，默认 2000 毫秒
  ErrorDebouncer({this.debounceIntervalMs = 2000});

  /// 检查是否应该显示错误
  ///
  /// 如果与上次错误相同且间隔小于防抖间隔，返回 false
  /// 否则返回 true 并记录本次错误
  bool shouldShowError(String message) {
    final now = DateTime.now();

    // 检查是否与上次错误相同且在防抖间隔内
    if (message == _lastErrorMessage &&
        _lastErrorTime != null &&
        now.difference(_lastErrorTime!).inMilliseconds < debounceIntervalMs) {
      return false;
    }

    // 记录本次错误
    _lastErrorMessage = message;
    _lastErrorTime = now;
    return true;
  }

  /// 重置防抖状态
  void reset() {
    _lastErrorMessage = null;
    _lastErrorTime = null;
  }

  /// 获取上次错误消息（用于测试）
  String? get lastErrorMessage => _lastErrorMessage;

  /// 获取上次错误时间（用于测试）
  DateTime? get lastErrorTime => _lastErrorTime;
}
