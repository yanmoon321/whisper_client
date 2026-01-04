// Unit tests for ConnectionState
//
// Tests for ConnectionState class (Requirements 6.1, 6.2, 6.3, 7.1, 7.2):
// - copyWith returns new instance
// - Default values are correct
// - toString output is meaningful
// - failureReason and failureDetail fields

import 'package:flutter_test/flutter_test.dart';
import 'package:whisper_client/core/providers/connection_provider.dart';
import 'package:whisper_client/core/providers/connection/connection_strategy.dart';

void main() {
  group('ConnectionState', () {
    // ========================================================================
    // Default Values Tests (Requirements 6.1)
    // ========================================================================
    group('Default Values', () {
      test('should have disconnected status by default', () {
        const state = ConnectionState();
        expect(state.status, equals(ConnectionStatus.disconnected));
      });

      test('should have null currentBaseUrl by default', () {
        const state = ConnectionState();
        expect(state.currentBaseUrl, isNull);
      });

      test('should have null currentHostHeader by default', () {
        const state = ConnectionState();
        expect(state.currentHostHeader, isNull);
      });

      test('should have null nasPeerId by default', () {
        const state = ConnectionState();
        expect(state.nasPeerId, isNull);
      });

      test('should have null error by default', () {
        const state = ConnectionState();
        expect(state.error, isNull);
      });

      test('should have isInitialized as false by default', () {
        const state = ConnectionState();
        expect(state.isInitialized, isFalse);
      });

      test(
        'should have all default values when created with const constructor',
        () {
          const state = ConnectionState();

          expect(state.status, equals(ConnectionStatus.disconnected));
          expect(state.currentBaseUrl, isNull);
          expect(state.currentHostHeader, isNull);
          expect(state.nasPeerId, isNull);
          expect(state.error, isNull);
          expect(state.isInitialized, isFalse);
        },
      );
    });

    // ========================================================================
    // copyWith Tests (Requirements 6.2)
    // ========================================================================
    group('copyWith', () {
      test('should return a new instance', () {
        const original = ConnectionState();
        final copied = original.copyWith();

        expect(identical(copied, original), isFalse);
      });

      test('should preserve all values when no arguments provided', () {
        const original = ConnectionState(
          status: ConnectionStatus.connectedLan,
          currentBaseUrl: 'http://192.168.1.100:8080',
          currentHostHeader: '192.168.1.100:8080',
          nasPeerId: 'peer-123',
          error: 'some error',
          isInitialized: true,
        );

        final copied = original.copyWith();

        expect(copied.status, equals(original.status));
        expect(copied.currentBaseUrl, equals(original.currentBaseUrl));
        expect(copied.currentHostHeader, equals(original.currentHostHeader));
        expect(copied.nasPeerId, equals(original.nasPeerId));
        expect(copied.error, equals(original.error));
        expect(copied.isInitialized, equals(original.isInitialized));
      });

      test('should update only status when status is provided', () {
        const original = ConnectionState(
          status: ConnectionStatus.disconnected,
          currentBaseUrl: 'http://192.168.1.100:8080',
          nasPeerId: 'peer-123',
        );

        final copied = original.copyWith(status: ConnectionStatus.connecting);

        expect(copied.status, equals(ConnectionStatus.connecting));
        expect(copied.currentBaseUrl, equals(original.currentBaseUrl));
        expect(copied.nasPeerId, equals(original.nasPeerId));
      });

      test('should update only currentBaseUrl when provided', () {
        const original = ConnectionState(
          status: ConnectionStatus.connectedLan,
          currentBaseUrl: 'http://192.168.1.100:8080',
        );

        final copied = original.copyWith(
          currentBaseUrl: 'http://10.0.0.1:3000',
        );

        expect(copied.status, equals(original.status));
        expect(copied.currentBaseUrl, equals('http://10.0.0.1:3000'));
      });

      test('should update only currentHostHeader when provided', () {
        const original = ConnectionState(
          currentHostHeader: '192.168.1.100:8080',
        );

        final copied = original.copyWith(currentHostHeader: '10.0.0.1:3000');

        expect(copied.currentHostHeader, equals('10.0.0.1:3000'));
      });

      test('should update only nasPeerId when provided', () {
        const original = ConnectionState(nasPeerId: 'peer-123');

        final copied = original.copyWith(nasPeerId: 'peer-456');

        expect(copied.nasPeerId, equals('peer-456'));
      });

      test('should update only error when provided', () {
        const original = ConnectionState(error: 'old error');

        final copied = original.copyWith(error: 'new error');

        expect(copied.error, equals('new error'));
      });

      test('should update only isInitialized when provided', () {
        const original = ConnectionState(isInitialized: false);

        final copied = original.copyWith(isInitialized: true);

        expect(copied.isInitialized, isTrue);
      });

      test('should update multiple fields at once', () {
        const original = ConnectionState();

        final copied = original.copyWith(
          status: ConnectionStatus.connectedRelay,
          currentBaseUrl: 'http://127.0.0.1:8888',
          nasPeerId: 'relay-peer',
          isInitialized: true,
        );

        expect(copied.status, equals(ConnectionStatus.connectedRelay));
        expect(copied.currentBaseUrl, equals('http://127.0.0.1:8888'));
        expect(copied.nasPeerId, equals('relay-peer'));
        expect(copied.isInitialized, isTrue);
        // Unchanged fields
        expect(copied.currentHostHeader, isNull);
        expect(copied.error, isNull);
      });

      test('should not mutate original instance', () {
        const original = ConnectionState(
          status: ConnectionStatus.disconnected,
          currentBaseUrl: 'http://192.168.1.100:8080',
          nasPeerId: 'peer-123',
          isInitialized: false,
        );

        // Capture original values
        final originalStatus = original.status;
        final originalBaseUrl = original.currentBaseUrl;
        final originalPeerId = original.nasPeerId;
        final originalIsInitialized = original.isInitialized;

        // Create new instance with different values
        original.copyWith(
          status: ConnectionStatus.connectedLan,
          currentBaseUrl: 'http://10.0.0.1:3000',
          nasPeerId: 'peer-456',
          isInitialized: true,
        );

        // Verify original is unchanged
        expect(original.status, equals(originalStatus));
        expect(original.currentBaseUrl, equals(originalBaseUrl));
        expect(original.nasPeerId, equals(originalPeerId));
        expect(original.isInitialized, equals(originalIsInitialized));
      });
    });

    // ========================================================================
    // toString Tests (Requirements 6.3)
    // ========================================================================
    group('toString', () {
      test('should include status in output', () {
        const state = ConnectionState(status: ConnectionStatus.connectedLan);
        final str = state.toString();

        expect(str, contains('status'));
        expect(str, contains('connectedLan'));
      });

      test('should include baseUrl in output', () {
        const state = ConnectionState(
          currentBaseUrl: 'http://192.168.1.100:8080',
        );
        final str = state.toString();

        expect(str, contains('baseUrl'));
        expect(str, contains('192.168.1.100:8080'));
      });

      test('should include peerId in output', () {
        const state = ConnectionState(nasPeerId: 'peer-123');
        final str = state.toString();

        expect(str, contains('peerId'));
        expect(str, contains('peer-123'));
      });

      test('should include initialized in output', () {
        const state = ConnectionState(isInitialized: true);
        final str = state.toString();

        expect(str, contains('initialized'));
        expect(str, contains('true'));
      });

      test('should handle null values gracefully', () {
        const state = ConnectionState();
        final str = state.toString();

        // Should not throw and should contain key information
        expect(str, contains('ConnectionState'));
        expect(str, contains('status'));
        expect(str, contains('disconnected'));
      });

      test('should produce meaningful debug output', () {
        const state = ConnectionState(
          status: ConnectionStatus.connectedRelay,
          currentBaseUrl: 'http://127.0.0.1:8888',
          nasPeerId: 'relay-peer-id',
          isInitialized: true,
        );
        final str = state.toString();

        // Verify the format matches expected pattern (包含 failureReason 字段)
        expect(
          str,
          equals(
            'ConnectionState(status: ConnectionStatus.connectedRelay, '
            'baseUrl: http://127.0.0.1:8888, peerId: relay-peer-id, initialized: true, failureReason: null)',
          ),
        );
      });
    });

    // ========================================================================
    // Equality Tests
    // ========================================================================
    group('equality', () {
      test('should be equal when all fields match', () {
        const state1 = ConnectionState(
          status: ConnectionStatus.connectedLan,
          currentBaseUrl: 'http://192.168.1.100:8080',
          currentHostHeader: '192.168.1.100:8080',
          nasPeerId: 'peer-123',
          error: null,
          isInitialized: true,
        );
        const state2 = ConnectionState(
          status: ConnectionStatus.connectedLan,
          currentBaseUrl: 'http://192.168.1.100:8080',
          currentHostHeader: '192.168.1.100:8080',
          nasPeerId: 'peer-123',
          error: null,
          isInitialized: true,
        );

        expect(state1, equals(state2));
        expect(state1.hashCode, equals(state2.hashCode));
      });

      test('should not be equal when status differs', () {
        const state1 = ConnectionState(status: ConnectionStatus.disconnected);
        const state2 = ConnectionState(status: ConnectionStatus.connecting);

        expect(state1, isNot(equals(state2)));
      });

      test('should not be equal when currentBaseUrl differs', () {
        const state1 = ConnectionState(
          currentBaseUrl: 'http://192.168.1.100:8080',
        );
        const state2 = ConnectionState(currentBaseUrl: 'http://10.0.0.1:3000');

        expect(state1, isNot(equals(state2)));
      });

      test('should not be equal when nasPeerId differs', () {
        const state1 = ConnectionState(nasPeerId: 'peer-123');
        const state2 = ConnectionState(nasPeerId: 'peer-456');

        expect(state1, isNot(equals(state2)));
      });

      test('should not be equal when isInitialized differs', () {
        const state1 = ConnectionState(isInitialized: true);
        const state2 = ConnectionState(isInitialized: false);

        expect(state1, isNot(equals(state2)));
      });
    });
  });

  // ==========================================================================
  // ConnectionStatus Enum Tests
  // ==========================================================================
  group('ConnectionStatus', () {
    test('should have all expected values', () {
      expect(ConnectionStatus.values, hasLength(4));
      expect(ConnectionStatus.values, contains(ConnectionStatus.disconnected));
      expect(ConnectionStatus.values, contains(ConnectionStatus.connecting));
      expect(ConnectionStatus.values, contains(ConnectionStatus.connectedLan));
      expect(
        ConnectionStatus.values,
        contains(ConnectionStatus.connectedRelay),
      );
    });
  });

  // ==========================================================================
  // ConnectionResult Tests
  // ==========================================================================
  group('ConnectionResult', () {
    test('success factory should create successful result', () {
      final result = ConnectionResult.success(ConnectionStatus.connectedLan);

      expect(result.success, isTrue);
      expect(result.error, isNull);
      expect(result.status, equals(ConnectionStatus.connectedLan));
    });

    test('failure factory should create failed result', () {
      final result = ConnectionResult.failure('Connection timeout');

      expect(result.success, isFalse);
      expect(result.error, equals('Connection timeout'));
      expect(result.status, equals(ConnectionStatus.disconnected));
    });
  });

  // ==========================================================================
  // ConnectionState failureReason Tests (Requirements 7.1, 7.2)
  // ==========================================================================
  group('ConnectionState failureReason', () {
    test('should have null failureReason by default', () {
      const state = ConnectionState();
      expect(state.failureReason, isNull);
    });

    test('should have null failureDetail by default', () {
      const state = ConnectionState();
      expect(state.failureDetail, isNull);
    });

    test('should update failureReason with copyWith', () {
      const original = ConnectionState();
      final copied = original.copyWith(
        failureReason: ConnectionFailureReason.noNetwork,
      );

      expect(copied.failureReason, equals(ConnectionFailureReason.noNetwork));
    });

    test('should update failureDetail with copyWith', () {
      const original = ConnectionState();
      final copied = original.copyWith(failureDetail: 'network_none');

      expect(copied.failureDetail, equals('network_none'));
    });

    test('should clear failureReason with clearFailureReason flag', () {
      const original = ConnectionState(
        failureReason: ConnectionFailureReason.relayConnectFailed,
        failureDetail: 'connect_failed',
      );
      final copied = original.copyWith(clearFailureReason: true);

      expect(copied.failureReason, isNull);
      expect(copied.failureDetail, isNull);
    });

    test('should preserve failureReason when not clearing', () {
      const original = ConnectionState(
        failureReason: ConnectionFailureReason.nasOffline,
        failureDetail: 'peer_unreachable',
      );
      final copied = original.copyWith(status: ConnectionStatus.connecting);

      expect(copied.failureReason, equals(ConnectionFailureReason.nasOffline));
      expect(copied.failureDetail, equals('peer_unreachable'));
    });

    test('should include failureReason in toString', () {
      const state = ConnectionState(
        failureReason: ConnectionFailureReason.proxyNotRunning,
      );
      final str = state.toString();

      expect(str, contains('failureReason'));
      expect(str, contains('proxyNotRunning'));
    });

    test('should not be equal when failureReason differs', () {
      const state1 = ConnectionState(
        failureReason: ConnectionFailureReason.noNetwork,
      );
      const state2 = ConnectionState(
        failureReason: ConnectionFailureReason.nasOffline,
      );

      expect(state1, isNot(equals(state2)));
    });

    test('should not be equal when failureDetail differs', () {
      const state1 = ConnectionState(
        failureReason: ConnectionFailureReason.lanUnreachable,
        failureDetail: 'no_cached_ip',
      );
      const state2 = ConnectionState(
        failureReason: ConnectionFailureReason.lanUnreachable,
        failureDetail: 'ping_failed',
      );

      expect(state1, isNot(equals(state2)));
    });
  });
}
