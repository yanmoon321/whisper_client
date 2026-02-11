import 'package:flutter_test/flutter_test.dart';
import 'package:whisper_client/features/backup/utils/error_debouncer.dart';

/// 错误防抖工具类测试
///
/// 覆盖：2 秒内相同错误不重复提示
/// 满足需求 12.3
void main() {
  group('ErrorDebouncer', () {
    late ErrorDebouncer debouncer;

    setUp(() {
      debouncer = ErrorDebouncer(debounceIntervalMs: 2000);
    });

    test('首次错误应该显示', () {
      // 首次错误应该返回 true
      expect(debouncer.shouldShowError('错误消息'), isTrue);
    });

    test('不同错误消息应该显示', () {
      // 第一个错误
      expect(debouncer.shouldShowError('错误消息1'), isTrue);
      // 不同的错误消息应该显示
      expect(debouncer.shouldShowError('错误消息2'), isTrue);
    });

    test('相同错误在防抖间隔内不应该显示', () {
      // 第一次显示
      expect(debouncer.shouldShowError('相同错误'), isTrue);
      // 立即再次调用，应该被防抖
      expect(debouncer.shouldShowError('相同错误'), isFalse);
    });

    test('相同错误在防抖间隔后应该显示', () async {
      // 使用较短的防抖间隔进行测试
      final shortDebouncer = ErrorDebouncer(debounceIntervalMs: 100);

      // 第一次显示
      expect(shortDebouncer.shouldShowError('相同错误'), isTrue);

      // 等待超过防抖间隔
      await Future.delayed(const Duration(milliseconds: 150));

      // 应该可以再次显示
      expect(shortDebouncer.shouldShowError('相同错误'), isTrue);
    });

    test('reset 应该清除防抖状态', () {
      // 第一次显示
      expect(debouncer.shouldShowError('错误消息'), isTrue);
      // 被防抖
      expect(debouncer.shouldShowError('错误消息'), isFalse);

      // 重置
      debouncer.reset();

      // 重置后应该可以显示
      expect(debouncer.shouldShowError('错误消息'), isTrue);
    });

    test('lastErrorMessage 应该记录最后的错误消息', () {
      expect(debouncer.lastErrorMessage, isNull);

      debouncer.shouldShowError('测试错误');
      expect(debouncer.lastErrorMessage, equals('测试错误'));

      debouncer.shouldShowError('新错误');
      expect(debouncer.lastErrorMessage, equals('新错误'));
    });

    test('lastErrorTime 应该记录最后的错误时间', () {
      expect(debouncer.lastErrorTime, isNull);

      final beforeTime = DateTime.now();
      debouncer.shouldShowError('测试错误');
      final afterTime = DateTime.now();

      expect(debouncer.lastErrorTime, isNotNull);
      expect(
        debouncer.lastErrorTime!.isAfter(beforeTime) ||
            debouncer.lastErrorTime!.isAtSameMomentAs(beforeTime),
        isTrue,
      );
      expect(
        debouncer.lastErrorTime!.isBefore(afterTime) ||
            debouncer.lastErrorTime!.isAtSameMomentAs(afterTime),
        isTrue,
      );
    });

    test('自定义防抖间隔应该生效', () async {
      // 使用 50ms 的防抖间隔
      final customDebouncer = ErrorDebouncer(debounceIntervalMs: 50);

      // 第一次显示
      expect(customDebouncer.shouldShowError('错误'), isTrue);

      // 30ms 后仍在防抖间隔内
      await Future.delayed(const Duration(milliseconds: 30));
      expect(customDebouncer.shouldShowError('错误'), isFalse);

      // 再等 30ms，超过防抖间隔
      await Future.delayed(const Duration(milliseconds: 30));
      expect(customDebouncer.shouldShowError('错误'), isTrue);
    });
  });
}
