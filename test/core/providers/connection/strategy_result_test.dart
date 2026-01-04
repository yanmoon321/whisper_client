// StrategyResult 单元测试
//
// 测试 StrategyResult 类的工厂方法和字段设置
// Requirements: 2.1, 2.3

import 'package:flutter_test/flutter_test.dart';
import 'package:whisper_client/core/providers/connection/connection_strategy.dart';

void main() {
  // ==========================================================================
  // ConnectionFailureReason 枚举测试
  // ==========================================================================
  group('ConnectionFailureReason', () {
    test('应包含所有预期的枚举值', () {
      expect(ConnectionFailureReason.values, hasLength(7));
      expect(
        ConnectionFailureReason.values,
        contains(ConnectionFailureReason.noNetwork),
      );
      expect(
        ConnectionFailureReason.values,
        contains(ConnectionFailureReason.lanUnreachable),
      );
      expect(
        ConnectionFailureReason.values,
        contains(ConnectionFailureReason.relayConnectFailed),
      );
      expect(
        ConnectionFailureReason.values,
        contains(ConnectionFailureReason.relayVerifyFailed),
      );
      expect(
        ConnectionFailureReason.values,
        contains(ConnectionFailureReason.proxyNotRunning),
      );
      expect(
        ConnectionFailureReason.values,
        contains(ConnectionFailureReason.nasOffline),
      );
      expect(
        ConnectionFailureReason.values,
        contains(ConnectionFailureReason.unknown),
      );
    });
  });

  // ==========================================================================
  // StrategyResult.failure() 工厂方法测试 (Requirements 2.1, 2.3)
  // ==========================================================================
  group('StrategyResult.failure()', () {
    test('应正确设置 success 为 false', () {
      final result = StrategyResult.failure();
      expect(result.success, isFalse);
    });

    test('应正确设置 reason 参数', () {
      final result = StrategyResult.failure(
        reason: ConnectionFailureReason.noNetwork,
      );
      expect(result.reason, equals(ConnectionFailureReason.noNetwork));
    });

    test('reason 默认值应为 unknown', () {
      final result = StrategyResult.failure();
      expect(result.reason, equals(ConnectionFailureReason.unknown));
    });

    test('应正确设置 error 参数', () {
      final result = StrategyResult.failure(error: '连接超时');
      expect(result.error, equals('连接超时'));
    });

    test('应正确设置 detail 参数', () {
      final result = StrategyResult.failure(
        reason: ConnectionFailureReason.lanUnreachable,
        detail: 'no_cached_ip',
      );
      expect(result.detail, equals('no_cached_ip'));
    });

    test('应同时设置 reason、error 和 detail', () {
      final result = StrategyResult.failure(
        reason: ConnectionFailureReason.relayConnectFailed,
        error: '中继连接失败',
        detail: 'connect_failed',
      );

      expect(result.success, isFalse);
      expect(result.reason, equals(ConnectionFailureReason.relayConnectFailed));
      expect(result.error, equals('中继连接失败'));
      expect(result.detail, equals('connect_failed'));
    });

    test('失败结果的 baseUrl 应为 null', () {
      final result = StrategyResult.failure(
        reason: ConnectionFailureReason.nasOffline,
      );
      expect(result.baseUrl, isNull);
    });

    test('失败结果的 hostHeader 应为 null', () {
      final result = StrategyResult.failure(
        reason: ConnectionFailureReason.proxyNotRunning,
      );
      expect(result.hostHeader, isNull);
    });

    // 测试所有失败原因枚举值
    test('应支持所有 ConnectionFailureReason 枚举值', () {
      for (final reason in ConnectionFailureReason.values) {
        final result = StrategyResult.failure(reason: reason);
        expect(result.success, isFalse);
        expect(result.reason, equals(reason));
      }
    });
  });

  // ==========================================================================
  // StrategyResult.success() 工厂方法测试 (Requirements 2.3)
  // ==========================================================================
  group('StrategyResult.success()', () {
    test('应正确设置 success 为 true', () {
      final result = StrategyResult.success(
        baseUrl: 'http://192.168.1.100:8080',
        hostHeader: '192.168.1.100:8080',
      );
      expect(result.success, isTrue);
    });

    test('应正确设置 baseUrl', () {
      final result = StrategyResult.success(
        baseUrl: 'http://192.168.1.100:8080',
        hostHeader: '192.168.1.100:8080',
      );
      expect(result.baseUrl, equals('http://192.168.1.100:8080'));
    });

    test('应正确设置 hostHeader', () {
      final result = StrategyResult.success(
        baseUrl: 'http://192.168.1.100:8080',
        hostHeader: '192.168.1.100:8080',
      );
      expect(result.hostHeader, equals('192.168.1.100:8080'));
    });

    test('成功结果不应设置 reason', () {
      final result = StrategyResult.success(
        baseUrl: 'http://192.168.1.100:8080',
        hostHeader: '192.168.1.100:8080',
      );
      expect(result.reason, isNull);
    });

    test('成功结果不应设置 error', () {
      final result = StrategyResult.success(
        baseUrl: 'http://192.168.1.100:8080',
        hostHeader: '192.168.1.100:8080',
      );
      expect(result.error, isNull);
    });

    test('成功结果不应设置 detail', () {
      final result = StrategyResult.success(
        baseUrl: 'http://192.168.1.100:8080',
        hostHeader: '192.168.1.100:8080',
      );
      expect(result.detail, isNull);
    });

    test('应支持 Relay 模式的 baseUrl', () {
      final result = StrategyResult.success(
        baseUrl: 'http://127.0.0.1:12231',
        hostHeader: 'nas.local:8080',
      );
      expect(result.success, isTrue);
      expect(result.baseUrl, equals('http://127.0.0.1:12231'));
      expect(result.hostHeader, equals('nas.local:8080'));
    });
  });

  // ==========================================================================
  // StrategyResult 构造函数测试
  // ==========================================================================
  group('StrategyResult 构造函数', () {
    test('应支持直接使用构造函数创建实例', () {
      const result = StrategyResult(
        success: true,
        baseUrl: 'http://192.168.1.100:8080',
        hostHeader: '192.168.1.100:8080',
      );

      expect(result.success, isTrue);
      expect(result.baseUrl, equals('http://192.168.1.100:8080'));
      expect(result.hostHeader, equals('192.168.1.100:8080'));
      expect(result.reason, isNull);
      expect(result.error, isNull);
      expect(result.detail, isNull);
    });

    test('应支持 const 构造', () {
      const result = StrategyResult(success: false);
      expect(result.success, isFalse);
    });
  });
}
