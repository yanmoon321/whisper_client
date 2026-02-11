/// 轮询退避策略工具类
///
/// 实现指数退避重试策略
/// 满足需求 12.4
class PollingBackoff {
  /// 基础间隔（秒）
  final int baseIntervalSeconds;

  /// 最大重试次数
  final int maxRetries;

  /// 当前重试计数
  int _retryCount = 0;

  /// 创建轮询退避策略
  ///
  /// [baseIntervalSeconds] 基础间隔，默认 3 秒
  /// [maxRetries] 最大重试次数，默认 3 次
  PollingBackoff({this.baseIntervalSeconds = 3, this.maxRetries = 3});

  /// 获取下一次轮询间隔（秒）
  ///
  /// 使用指数退避：baseInterval * 2^retryCount
  /// 例如：3s, 6s, 12s
  ///
  /// 如果已达到最大重试次数，返回 0 表示应停止轮询
  int get nextIntervalSeconds {
    if (_retryCount >= maxRetries) {
      return 0; // 停止轮询
    }
    // 指数退避：3s, 6s, 12s
    return baseIntervalSeconds * (1 << _retryCount);
  }

  /// 获取下一次轮询间隔（Duration）
  Duration get nextInterval => Duration(seconds: nextIntervalSeconds);

  /// 成功时调用，重置重试计数
  void onSuccess() {
    _retryCount = 0;
  }

  /// 错误时调用，增加重试计数
  void onError() {
    _retryCount++;
  }

  /// 是否应该停止轮询
  bool get shouldStop => _retryCount >= maxRetries;

  /// 获取当前重试计数（用于测试）
  int get retryCount => _retryCount;

  /// 重置状态
  void reset() {
    _retryCount = 0;
  }

  /// 计算指定重试次数的间隔（静态方法，用于测试）
  static int calculateInterval(int baseInterval, int retryCount) {
    return baseInterval * (1 << retryCount);
  }
}
