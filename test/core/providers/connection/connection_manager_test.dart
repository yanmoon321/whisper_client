// ConnectionManager 失败原因单元测试
//
// 测试 ConnectionManager 在各种失败场景下返回正确的 ConnectionFailureReason
// Requirements: 5.2, 5.3

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:whisper_client/core/providers/connection/connection_manager.dart';
import 'package:whisper_client/core/providers/connection/connection_strategy.dart';
import 'package:whisper_client/core/providers/connection/lan_strategy.dart';
import 'package:whisper_client/core/providers/connection/relay_strategy.dart';
import 'package:whisper_client/core/providers/connection/network_context.dart';

// Mock LanStrategy
class MockLanStrategy extends Mock implements LanStrategy {}

// Mock RelayStrategy
class MockRelayStrategy extends Mock implements RelayStrategy {}

void main() {
  late MockLanStrategy mockLanStrategy;
  late MockRelayStrategy mockRelayStrategy;
  late ConnectionManager connectionManager;

  setUp(() {
    mockLanStrategy = MockLanStrategy();
    mockRelayStrategy = MockRelayStrategy();

    // 设置默认的策略属性
    when(() => mockLanStrategy.name).thenReturn('LAN');
    when(() => mockLanStrategy.priority).thenReturn(1);
    when(() => mockRelayStrategy.name).thenReturn('Relay');
    when(() => mockRelayStrategy.priority).thenReturn(2);
    when(() => mockRelayStrategy.nasPeerId).thenReturn(null);

    connectionManager = ConnectionManager(
      lanStrategy: mockLanStrategy,
      relayStrategy: mockRelayStrategy,
    );
  });

  // ==========================================================================
  // 无网络时直接返回 noNetwork (Requirements 5.2)
  // ==========================================================================
  group('ConnectionManager 无网络场景 (Requirements 5.2)', () {
    test('NetworkContext.isNone 为 true 时应直接返回 noNetwork', () async {
      // 创建无网络的 NetworkContext
      final context = NetworkContext(connectivity: [ConnectivityResult.none]);

      // 执行连接
      final result = await connectionManager.connect(context: context);

      // 验证结果
      expect(result.success, isFalse);
      expect(result.failureReason, equals(ConnectionFailureReason.noNetwork));
      expect(result.failureDetail, equals('network_none'));
      expect(result.error, equals('当前无网络连接'));
      expect(result.status, equals(ConnectionManagerStatus.disconnected));

      // 验证没有调用任何策略的 tryConnect
      verifyNever(
        () => mockLanStrategy.tryConnect(
          forceReconnect: any(named: 'forceReconnect'),
        ),
      );
      verifyNever(
        () => mockRelayStrategy.tryConnect(
          forceReconnect: any(named: 'forceReconnect'),
        ),
      );
    });

    test('多个 none 结果时应直接返回 noNetwork', () async {
      // 创建多个 none 的 NetworkContext
      final context = NetworkContext(
        connectivity: [ConnectivityResult.none, ConnectivityResult.none],
      );

      final result = await connectionManager.connect(context: context);

      expect(result.success, isFalse);
      expect(result.failureReason, equals(ConnectionFailureReason.noNetwork));
      expect(result.failureDetail, equals('network_none'));
    });

    test('forceReconnect 为 true 时无网络仍应返回 noNetwork', () async {
      final context = NetworkContext(connectivity: [ConnectivityResult.none]);

      final result = await connectionManager.connect(
        context: context,
        forceReconnect: true,
      );

      expect(result.success, isFalse);
      expect(result.failureReason, equals(ConnectionFailureReason.noNetwork));
    });
  });

  // ==========================================================================
  // 多策略失败时返回最后一个 reason (Requirements 5.3)
  // ==========================================================================
  group('ConnectionManager 多策略失败场景 (Requirements 5.3)', () {
    test('WiFi 环境下 LAN 和 Relay 都失败时应返回 Relay 的失败原因', () async {
      // WiFi 环境
      final context = NetworkContext(connectivity: [ConnectivityResult.wifi]);

      // 设置 LAN 策略可用但失败
      when(() => mockLanStrategy.canUse(context)).thenReturn(true);
      when(
        () => mockLanStrategy.tryConnect(
          forceReconnect: any(named: 'forceReconnect'),
        ),
      ).thenAnswer(
        (_) async => StrategyResult.failure(
          error: 'LAN 不可达',
          reason: ConnectionFailureReason.lanUnreachable,
          detail: 'ping_failed',
        ),
      );

      // 设置 Relay 策略可用但失败
      when(() => mockRelayStrategy.canUse(context)).thenReturn(true);
      when(
        () => mockRelayStrategy.tryConnect(
          forceReconnect: any(named: 'forceReconnect'),
        ),
      ).thenAnswer(
        (_) async => StrategyResult.failure(
          error: '中继连接失败',
          reason: ConnectionFailureReason.relayConnectFailed,
          detail: 'connect_failed',
        ),
      );

      final result = await connectionManager.connect(context: context);

      // 验证返回最后一个策略（Relay）的失败原因
      expect(result.success, isFalse);
      expect(
        result.failureReason,
        equals(ConnectionFailureReason.relayConnectFailed),
      );
      expect(result.failureDetail, equals('connect_failed'));
      expect(result.error, equals('中继连接失败'));
    });

    test('移动网络环境下只有 Relay 失败时应返回 Relay 的失败原因', () async {
      // 移动网络环境
      final context = NetworkContext(connectivity: [ConnectivityResult.mobile]);

      // LAN 策略在移动网络下不可用
      when(() => mockLanStrategy.canUse(context)).thenReturn(false);

      // Relay 策略可用但失败
      when(() => mockRelayStrategy.canUse(context)).thenReturn(true);
      when(
        () => mockRelayStrategy.tryConnect(
          forceReconnect: any(named: 'forceReconnect'),
        ),
      ).thenAnswer(
        (_) async => StrategyResult.failure(
          error: 'NAS 离线',
          reason: ConnectionFailureReason.nasOffline,
          detail: 'peer_unreachable',
        ),
      );

      final result = await connectionManager.connect(context: context);

      expect(result.success, isFalse);
      expect(result.failureReason, equals(ConnectionFailureReason.nasOffline));
      expect(result.failureDetail, equals('peer_unreachable'));
    });

    test('LAN 失败但 Relay 成功时不应返回失败原因', () async {
      // WiFi 环境
      final context = NetworkContext(connectivity: [ConnectivityResult.wifi]);

      // LAN 策略失败
      when(() => mockLanStrategy.canUse(context)).thenReturn(true);
      when(
        () => mockLanStrategy.tryConnect(
          forceReconnect: any(named: 'forceReconnect'),
        ),
      ).thenAnswer(
        (_) async => StrategyResult.failure(
          error: 'LAN 不可达',
          reason: ConnectionFailureReason.lanUnreachable,
          detail: 'mdns_timeout',
        ),
      );

      // Relay 策略成功
      when(() => mockRelayStrategy.canUse(context)).thenReturn(true);
      when(
        () => mockRelayStrategy.tryConnect(
          forceReconnect: any(named: 'forceReconnect'),
        ),
      ).thenAnswer(
        (_) async => StrategyResult.success(
          baseUrl: 'http://127.0.0.1:12231',
          hostHeader: 'nas.local',
        ),
      );

      final result = await connectionManager.connect(context: context);

      // 验证成功，没有失败原因
      expect(result.success, isTrue);
      expect(result.failureReason, isNull);
      expect(result.status, equals(ConnectionManagerStatus.connectedRelay));
    });

    test('Relay 返回 proxyNotRunning 时应正确传递', () async {
      final context = NetworkContext(connectivity: [ConnectivityResult.mobile]);

      when(() => mockLanStrategy.canUse(context)).thenReturn(false);
      when(() => mockRelayStrategy.canUse(context)).thenReturn(true);
      when(
        () => mockRelayStrategy.tryConnect(
          forceReconnect: any(named: 'forceReconnect'),
        ),
      ).thenAnswer(
        (_) async => StrategyResult.failure(
          error: '代理启动失败',
          reason: ConnectionFailureReason.proxyNotRunning,
          detail: 'start_failed',
        ),
      );

      final result = await connectionManager.connect(context: context);

      expect(result.success, isFalse);
      expect(
        result.failureReason,
        equals(ConnectionFailureReason.proxyNotRunning),
      );
      expect(result.failureDetail, equals('start_failed'));
    });

    test('Relay 返回 relayVerifyFailed 时应正确传递', () async {
      final context = NetworkContext(connectivity: [ConnectivityResult.mobile]);

      when(() => mockLanStrategy.canUse(context)).thenReturn(false);
      when(() => mockRelayStrategy.canUse(context)).thenReturn(true);
      when(
        () => mockRelayStrategy.tryConnect(
          forceReconnect: any(named: 'forceReconnect'),
        ),
      ).thenAnswer(
        (_) async => StrategyResult.failure(
          error: '验证失败',
          reason: ConnectionFailureReason.relayVerifyFailed,
          detail: 'verify_failed',
        ),
      );

      final result = await connectionManager.connect(context: context);

      expect(result.success, isFalse);
      expect(
        result.failureReason,
        equals(ConnectionFailureReason.relayVerifyFailed),
      );
      expect(result.failureDetail, equals('verify_failed'));
    });

    test('策略返回 unknown 原因时应正确传递', () async {
      final context = NetworkContext(connectivity: [ConnectivityResult.mobile]);

      when(() => mockLanStrategy.canUse(context)).thenReturn(false);
      when(() => mockRelayStrategy.canUse(context)).thenReturn(true);
      when(
        () => mockRelayStrategy.tryConnect(
          forceReconnect: any(named: 'forceReconnect'),
        ),
      ).thenAnswer(
        (_) async => StrategyResult.failure(
          error: '未知错误',
          reason: ConnectionFailureReason.unknown,
          detail: null,
        ),
      );

      final result = await connectionManager.connect(context: context);

      expect(result.success, isFalse);
      expect(result.failureReason, equals(ConnectionFailureReason.unknown));
    });

    test('策略返回 null reason 时应默认为 unknown', () async {
      final context = NetworkContext(connectivity: [ConnectivityResult.mobile]);

      when(() => mockLanStrategy.canUse(context)).thenReturn(false);
      when(() => mockRelayStrategy.canUse(context)).thenReturn(true);
      when(
        () => mockRelayStrategy.tryConnect(
          forceReconnect: any(named: 'forceReconnect'),
        ),
      ).thenAnswer(
        (_) async => const StrategyResult(
          success: false,
          error: '错误',
          reason: null, // 显式设置为 null
        ),
      );

      final result = await connectionManager.connect(context: context);

      expect(result.success, isFalse);
      expect(result.failureReason, equals(ConnectionFailureReason.unknown));
    });
  });

  // ==========================================================================
  // ConnectionManagerResult 工厂方法测试
  // ==========================================================================
  group('ConnectionManagerResult 工厂方法', () {
    test('failure() 应正确设置所有字段', () {
      final result = ConnectionManagerResult.failure(
        error: '测试错误',
        reason: ConnectionFailureReason.relayConnectFailed,
        detail: 'test_detail',
      );

      expect(result.success, isFalse);
      expect(result.error, equals('测试错误'));
      expect(
        result.failureReason,
        equals(ConnectionFailureReason.relayConnectFailed),
      );
      expect(result.failureDetail, equals('test_detail'));
      expect(result.status, equals(ConnectionManagerStatus.disconnected));
    });

    test('success() 应不设置失败原因', () {
      final result = ConnectionManagerResult.success(
        ConnectionManagerStatus.connectedLan,
        baseUrl: 'http://192.168.1.100:8080',
        hostHeader: 'nas.local',
      );

      expect(result.success, isTrue);
      expect(result.failureReason, isNull);
      expect(result.failureDetail, isNull);
      expect(result.status, equals(ConnectionManagerStatus.connectedLan));
    });
  });

  // ==========================================================================
  // connectExplicit 失败原因测试
  // ==========================================================================
  group('ConnectionManager.connectExplicit() 失败原因', () {
    test('显式连接失败时应返回 lanUnreachable', () async {
      // Mock LanStrategy.tryConnectTo 失败
      when(() => mockLanStrategy.tryConnectTo(any(), any())).thenAnswer(
        (_) async => StrategyResult.failure(
          error: '指定地址不可达',
          reason: ConnectionFailureReason.lanUnreachable,
          detail: 'ping_failed',
        ),
      );

      final result = await connectionManager.connectExplicit(
        ip: '192.168.1.100',
        port: 8080,
      );

      expect(result.success, isFalse);
      expect(
        result.failureReason,
        equals(ConnectionFailureReason.lanUnreachable),
      );
      expect(result.failureDetail, equals('explicit_connect_failed'));
    });
  });
}
