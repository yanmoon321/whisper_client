import 'package:flutter_test/flutter_test.dart';
import 'package:whisper_client/features/backup/utils/polling_backoff.dart';

/// 轮询退避策略测试
///
/// 覆盖：退避序列 3s→6s→12s；最多重试 3 次
/// 满足需求 12.4
void main() {
  group('PollingBackoff', () {
    late PollingBackoff backoff;

    setUp(() {
      backoff = PollingBackoff(baseIntervalSeconds: 3, maxRetries: 3);
    });

    test('初始状态应该返回基础间隔', () {
      expect(backoff.nextIntervalSeconds, equals(3));
      expect(backoff.retryCount, equals(0));
      expect(backoff.shouldStop, isFalse);
    });

    test('指数退避序列应该正确：3s→6s→12s', () {
      // 初始：3s
      expect(backoff.nextIntervalSeconds, equals(3));

      // 第一次错误后：6s
      backoff.onError();
      expect(backoff.nextIntervalSeconds, equals(6));
      expect(backoff.retryCount, equals(1));

      // 第二次错误后：12s
      backoff.onError();
      expect(backoff.nextIntervalSeconds, equals(12));
      expect(backoff.retryCount, equals(2));
    });

    test('达到最大重试次数后应该停止', () {
      // 触发 3 次错误
      backoff.onError(); // retryCount = 1
      backoff.onError(); // retryCount = 2
      backoff.onError(); // retryCount = 3

      // 应该停止
      expect(backoff.shouldStop, isTrue);
      expect(backoff.nextIntervalSeconds, equals(0));
      expect(backoff.retryCount, equals(3));
    });

    test('成功后应该重置重试计数', () {
      // 触发一些错误
      backoff.onError();
      backoff.onError();
      expect(backoff.retryCount, equals(2));

      // 成功
      backoff.onSuccess();

      // 应该重置
      expect(backoff.retryCount, equals(0));
      expect(backoff.nextIntervalSeconds, equals(3));
      expect(backoff.shouldStop, isFalse);
    });

    test('reset 应该重置状态', () {
      backoff.onError();
      backoff.onError();
      expect(backoff.retryCount, equals(2));

      backoff.reset();

      expect(backoff.retryCount, equals(0));
      expect(backoff.nextIntervalSeconds, equals(3));
    });

    test('nextInterval 应该返回正确的 Duration', () {
      expect(backoff.nextInterval, equals(const Duration(seconds: 3)));

      backoff.onError();
      expect(backoff.nextInterval, equals(const Duration(seconds: 6)));

      backoff.onError();
      expect(backoff.nextInterval, equals(const Duration(seconds: 12)));
    });

    test('自定义基础间隔应该生效', () {
      final customBackoff = PollingBackoff(
        baseIntervalSeconds: 5,
        maxRetries: 3,
      );

      // 5s, 10s, 20s
      expect(customBackoff.nextIntervalSeconds, equals(5));

      customBackoff.onError();
      expect(customBackoff.nextIntervalSeconds, equals(10));

      customBackoff.onError();
      expect(customBackoff.nextIntervalSeconds, equals(20));
    });

    test('自定义最大重试次数应该生效', () {
      final customBackoff = PollingBackoff(
        baseIntervalSeconds: 3,
        maxRetries: 2,
      );

      // 只允许 2 次重试
      customBackoff.onError(); // retryCount = 1
      expect(customBackoff.shouldStop, isFalse);

      customBackoff.onError(); // retryCount = 2
      expect(customBackoff.shouldStop, isTrue);
    });

    test('calculateInterval 静态方法应该正确计算', () {
      // 3 * 2^0 = 3
      expect(PollingBackoff.calculateInterval(3, 0), equals(3));
      // 3 * 2^1 = 6
      expect(PollingBackoff.calculateInterval(3, 1), equals(6));
      // 3 * 2^2 = 12
      expect(PollingBackoff.calculateInterval(3, 2), equals(12));
      // 3 * 2^3 = 24
      expect(PollingBackoff.calculateInterval(3, 3), equals(24));

      // 5 * 2^0 = 5
      expect(PollingBackoff.calculateInterval(5, 0), equals(5));
      // 5 * 2^1 = 10
      expect(PollingBackoff.calculateInterval(5, 1), equals(10));
    });

    test('连续成功不应该影响状态', () {
      backoff.onSuccess();
      backoff.onSuccess();
      backoff.onSuccess();

      expect(backoff.retryCount, equals(0));
      expect(backoff.nextIntervalSeconds, equals(3));
    });

    test('错误-成功-错误序列应该正确处理', () {
      // 错误
      backoff.onError();
      expect(backoff.retryCount, equals(1));
      expect(backoff.nextIntervalSeconds, equals(6));

      // 成功，重置
      backoff.onSuccess();
      expect(backoff.retryCount, equals(0));
      expect(backoff.nextIntervalSeconds, equals(3));

      // 再次错误
      backoff.onError();
      expect(backoff.retryCount, equals(1));
      expect(backoff.nextIntervalSeconds, equals(6));
    });
  });
}
