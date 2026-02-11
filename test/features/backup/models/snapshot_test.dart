import 'package:flutter_test/flutter_test.dart';
import 'package:whisper_client/features/backup/models/snapshot.dart';

/// Snapshot 模型单元测试
///
/// 覆盖字段解析与容错行为
/// 覆盖 formattedSize 的正确性
/// _Requirements: 7.2_
void main() {
  group('Snapshot.fromJson', () {
    group('short_id 字段解析', () {
      test('应正确解析 short_id', () {
        final json = {
          'short_id': 'abc123',
          'path': '/backup/folder',
          'time': '2025-01-15T10:00:00Z',
        };

        final snapshot = Snapshot.fromJson(json);

        expect(snapshot.shortId, 'abc123');
      });

      test('应回退到 shortId（驼峰命名）', () {
        final json = {
          'shortId': 'def456',
          'path': '/backup/folder',
          'time': '2025-01-15T10:00:00Z',
        };

        final snapshot = Snapshot.fromJson(json);

        expect(snapshot.shortId, 'def456');
      });

      test('应返回空字符串（当两者都不存在时）', () {
        final json = {'path': '/backup/folder', 'time': '2025-01-15T10:00:00Z'};

        final snapshot = Snapshot.fromJson(json);

        expect(snapshot.shortId, '');
      });
    });

    group('time 字段解析', () {
      test('应正确解析 ISO 8601 格式的时间', () {
        final json = {
          'short_id': 'abc123',
          'path': '/backup/folder',
          'time': '2025-01-15T10:00:00Z',
        };

        final snapshot = Snapshot.fromJson(json);

        expect(snapshot.time.year, 2025);
        expect(snapshot.time.month, 1);
        expect(snapshot.time.day, 15);
      });

      test('应正确解析时间戳格式', () {
        final timestamp = DateTime(
          2025,
          1,
          15,
          10,
          0,
          0,
        ).millisecondsSinceEpoch;
        final json = {
          'short_id': 'abc123',
          'path': '/backup/folder',
          'time': timestamp,
        };

        final snapshot = Snapshot.fromJson(json);

        expect(snapshot.time.year, 2025);
        expect(snapshot.time.month, 1);
        expect(snapshot.time.day, 15);
      });

      test('应使用当前时间（当 time 缺失时）', () {
        final json = {'short_id': 'abc123', 'path': '/backup/folder'};

        final before = DateTime.now();
        final snapshot = Snapshot.fromJson(json);
        final after = DateTime.now();

        expect(
          snapshot.time.isAfter(before.subtract(const Duration(seconds: 1))),
          isTrue,
        );
        expect(
          snapshot.time.isBefore(after.add(const Duration(seconds: 1))),
          isTrue,
        );
      });

      test('应使用当前时间（当 time 格式不可解析时）', () {
        final json = {
          'short_id': 'abc123',
          'path': '/backup/folder',
          'time': 'invalid-date',
        };

        final before = DateTime.now();
        final snapshot = Snapshot.fromJson(json);
        final after = DateTime.now();

        expect(
          snapshot.time.isAfter(before.subtract(const Duration(seconds: 1))),
          isTrue,
        );
        expect(
          snapshot.time.isBefore(after.add(const Duration(seconds: 1))),
          isTrue,
        );
      });
    });

    group('bytes_size 字段解析', () {
      test('应正确解析整数格式的 bytes_size', () {
        final json = {
          'short_id': 'abc123',
          'path': '/backup/folder',
          'time': '2025-01-15T10:00:00Z',
          'bytes_size': 1048576,
        };

        final snapshot = Snapshot.fromJson(json);

        expect(snapshot.bytesSize, 1048576);
      });

      test('应回退到 bytesSize（驼峰命名）', () {
        final json = {
          'short_id': 'abc123',
          'path': '/backup/folder',
          'time': '2025-01-15T10:00:00Z',
          'bytesSize': 2097152,
        };

        final snapshot = Snapshot.fromJson(json);

        expect(snapshot.bytesSize, 2097152);
      });

      test('应正确解析字符串格式的 bytes_size', () {
        final json = {
          'short_id': 'abc123',
          'path': '/backup/folder',
          'time': '2025-01-15T10:00:00Z',
          'bytes_size': '1048576',
        };

        final snapshot = Snapshot.fromJson(json);

        expect(snapshot.bytesSize, 1048576);
      });

      test('应返回 null（当 bytes_size 缺失时）', () {
        final json = {
          'short_id': 'abc123',
          'path': '/backup/folder',
          'time': '2025-01-15T10:00:00Z',
        };

        final snapshot = Snapshot.fromJson(json);

        expect(snapshot.bytesSize, isNull);
      });

      test('应返回 null（当 bytes_size 格式不可解析时）', () {
        final json = {
          'short_id': 'abc123',
          'path': '/backup/folder',
          'time': '2025-01-15T10:00:00Z',
          'bytes_size': 'invalid',
        };

        final snapshot = Snapshot.fromJson(json);

        expect(snapshot.bytesSize, isNull);
      });
    });

    group('path 字段解析', () {
      test('应正确解析 path', () {
        final json = {
          'short_id': 'abc123',
          'path': '/backup/folder',
          'time': '2025-01-15T10:00:00Z',
        };

        final snapshot = Snapshot.fromJson(json);

        expect(snapshot.path, '/backup/folder');
      });

      test('应返回空字符串（当 path 缺失时）', () {
        final json = {'short_id': 'abc123', 'time': '2025-01-15T10:00:00Z'};

        final snapshot = Snapshot.fromJson(json);

        expect(snapshot.path, '');
      });
    });
  });

  group('Snapshot.formattedSize', () {
    test('应返回 "未知"（当 bytesSize 为 null 时）', () {
      final snapshot = Snapshot(
        shortId: 'abc123',
        path: '/backup/folder',
        time: DateTime.now(),
        bytesSize: null,
      );

      expect(snapshot.formattedSize, '未知');
    });

    test('应返回 "0 B"（当 bytesSize 为 0 时）', () {
      final snapshot = Snapshot(
        shortId: 'abc123',
        path: '/backup/folder',
        time: DateTime.now(),
        bytesSize: 0,
      );

      expect(snapshot.formattedSize, '0 B');
    });

    test('应正确格式化字节（B）', () {
      final snapshot = Snapshot(
        shortId: 'abc123',
        path: '/backup/folder',
        time: DateTime.now(),
        bytesSize: 512,
      );

      expect(snapshot.formattedSize, '512 B');
    });

    test('应正确格式化千字节（KB）', () {
      final snapshot = Snapshot(
        shortId: 'abc123',
        path: '/backup/folder',
        time: DateTime.now(),
        bytesSize: 1024,
      );

      expect(snapshot.formattedSize, '1.00 KB');
    });

    test('应正确格式化兆字节（MB）', () {
      final snapshot = Snapshot(
        shortId: 'abc123',
        path: '/backup/folder',
        time: DateTime.now(),
        bytesSize: 1048576, // 1 MB
      );

      expect(snapshot.formattedSize, '1.00 MB');
    });

    test('应正确格式化吉字节（GB）', () {
      final snapshot = Snapshot(
        shortId: 'abc123',
        path: '/backup/folder',
        time: DateTime.now(),
        bytesSize: 1073741824, // 1 GB
      );

      expect(snapshot.formattedSize, '1.00 GB');
    });

    test('应正确格式化大于 10 的值（1 位小数）', () {
      final snapshot = Snapshot(
        shortId: 'abc123',
        path: '/backup/folder',
        time: DateTime.now(),
        bytesSize: 15728640, // 15 MB
      );

      expect(snapshot.formattedSize, '15.0 MB');
    });

    test('应正确格式化大于 100 的值（无小数）', () {
      final snapshot = Snapshot(
        shortId: 'abc123',
        path: '/backup/folder',
        time: DateTime.now(),
        bytesSize: 157286400, // 150 MB
      );

      expect(snapshot.formattedSize, '150 MB');
    });

    test('应返回 "未知"（当 bytesSize 为负数时）', () {
      final snapshot = Snapshot(
        shortId: 'abc123',
        path: '/backup/folder',
        time: DateTime.now(),
        bytesSize: -1,
      );

      expect(snapshot.formattedSize, '未知');
    });
  });

  group('Snapshot equality', () {
    test('相同 shortId 的实例应相等', () {
      final snapshot1 = Snapshot(
        shortId: 'abc123',
        path: '/backup/folder1',
        time: DateTime(2025, 1, 15),
        bytesSize: 1000,
      );
      final snapshot2 = Snapshot(
        shortId: 'abc123',
        path: '/backup/folder2',
        time: DateTime(2025, 1, 16),
        bytesSize: 2000,
      );

      expect(snapshot1, equals(snapshot2));
      expect(snapshot1.hashCode, equals(snapshot2.hashCode));
    });

    test('不同 shortId 的实例应不相等', () {
      final snapshot1 = Snapshot(
        shortId: 'abc123',
        path: '/backup/folder',
        time: DateTime(2025, 1, 15),
      );
      final snapshot2 = Snapshot(
        shortId: 'def456',
        path: '/backup/folder',
        time: DateTime(2025, 1, 15),
      );

      expect(snapshot1, isNot(equals(snapshot2)));
    });
  });
}
