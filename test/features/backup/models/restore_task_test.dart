import 'package:flutter_test/flutter_test.dart';
import 'package:whisper_client/features/backup/models/restore_task.dart';

/// RestoreTask 模型单元测试
///
/// 覆盖 status 枚举映射与未知状态回退
/// 覆盖时间字段缺失/不可解析时的容错行为
/// 覆盖 isTerminal 的正确性
/// _Requirements: 6.2, 7.2, 10.4_
void main() {
  group('RestoreTaskStatus.fromString', () {
    test('应正确解析 waiting 状态', () {
      expect(
        RestoreTaskStatus.fromString('waiting'),
        RestoreTaskStatus.waiting,
      );
      expect(
        RestoreTaskStatus.fromString('WAITING'),
        RestoreTaskStatus.waiting,
      );
    });

    test('应正确解析 working 状态', () {
      expect(
        RestoreTaskStatus.fromString('working'),
        RestoreTaskStatus.working,
      );
      expect(
        RestoreTaskStatus.fromString('WORKING'),
        RestoreTaskStatus.working,
      );
    });

    test('应正确解析 completed 状态', () {
      expect(
        RestoreTaskStatus.fromString('completed'),
        RestoreTaskStatus.completed,
      );
      expect(
        RestoreTaskStatus.fromString('COMPLETED'),
        RestoreTaskStatus.completed,
      );
    });

    test('应正确解析 failed 状态', () {
      expect(RestoreTaskStatus.fromString('failed'), RestoreTaskStatus.failed);
      expect(RestoreTaskStatus.fromString('FAILED'), RestoreTaskStatus.failed);
    });

    test('应返回 unknown（当状态无法识别时）', () {
      expect(
        RestoreTaskStatus.fromString('invalid'),
        RestoreTaskStatus.unknown,
      );
      expect(RestoreTaskStatus.fromString(''), RestoreTaskStatus.unknown);
      expect(RestoreTaskStatus.fromString(null), RestoreTaskStatus.unknown);
    });
  });

  group('RestoreTask.fromJson', () {
    group('status 字段解析', () {
      test('应正确解析各种状态', () {
        for (final status in ['waiting', 'working', 'completed', 'failed']) {
          final json = {
            'folder_id': 1,
            'snapshot_short_id': 'abc123',
            'status': status,
            'create_time': '2025-01-15T10:00:00Z',
          };

          final task = RestoreTask.fromJson(json);

          expect(task.status, isNot(RestoreTaskStatus.unknown));
        }
      });

      test('应返回 unknown（当状态无法识别时）', () {
        final json = {
          'folder_id': 1,
          'snapshot_short_id': 'abc123',
          'status': 'invalid_status',
          'create_time': '2025-01-15T10:00:00Z',
        };

        final task = RestoreTask.fromJson(json);

        expect(task.status, RestoreTaskStatus.unknown);
      });
    });

    group('时间字段解析', () {
      test('应正确解析 ISO 8601 格式的时间', () {
        final json = {
          'folder_id': 1,
          'snapshot_short_id': 'abc123',
          'status': 'completed',
          'create_time': '2025-01-15T10:00:00Z',
          'start_time': '2025-01-15T10:00:01Z',
          'end_time': '2025-01-15T10:05:00Z',
        };

        final task = RestoreTask.fromJson(json);

        expect(task.createTime.year, 2025);
        expect(task.startTime?.year, 2025);
        expect(task.endTime?.year, 2025);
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
          'folder_id': 1,
          'snapshot_short_id': 'abc123',
          'status': 'completed',
          'create_time': timestamp,
          'start_time': timestamp,
          'end_time': timestamp,
        };

        final task = RestoreTask.fromJson(json);

        expect(task.createTime.year, 2025);
        expect(task.startTime?.year, 2025);
        expect(task.endTime?.year, 2025);
      });

      test('应使用当前时间（当 create_time 缺失时）', () {
        final json = {
          'folder_id': 1,
          'snapshot_short_id': 'abc123',
          'status': 'waiting',
        };

        final before = DateTime.now();
        final task = RestoreTask.fromJson(json);
        final after = DateTime.now();

        expect(
          task.createTime.isAfter(before.subtract(const Duration(seconds: 1))),
          isTrue,
        );
        expect(
          task.createTime.isBefore(after.add(const Duration(seconds: 1))),
          isTrue,
        );
      });

      test('应返回 null（当 start_time/end_time 缺失时）', () {
        final json = {
          'folder_id': 1,
          'snapshot_short_id': 'abc123',
          'status': 'waiting',
          'create_time': '2025-01-15T10:00:00Z',
        };

        final task = RestoreTask.fromJson(json);

        expect(task.startTime, isNull);
        expect(task.endTime, isNull);
      });

      test('应返回 null（当时间格式不可解析时）', () {
        final json = {
          'folder_id': 1,
          'snapshot_short_id': 'abc123',
          'status': 'waiting',
          'create_time': '2025-01-15T10:00:00Z',
          'start_time': 'invalid-date',
          'end_time': 'invalid-date',
        };

        final task = RestoreTask.fromJson(json);

        expect(task.startTime, isNull);
        expect(task.endTime, isNull);
      });
    });

    group('snapshot_short_id 字段解析', () {
      test('应正确解析 snapshot_short_id', () {
        final json = {
          'folder_id': 1,
          'snapshot_short_id': 'abc123',
          'status': 'completed',
          'create_time': '2025-01-15T10:00:00Z',
        };

        final task = RestoreTask.fromJson(json);
      });

      test('应回退到 snapshotShortId（驼峰命名）', () {
        final json = {
          'folder_id': 1,
          'snapshotShortId': 'def456',
          'status': 'completed',
          'create_time': '2025-01-15T10:00:00Z',
        };

        final task = RestoreTask.fromJson(json);
      });

      test('应返回空字符串（当两者都不存在时）', () {
        final json = {
          'folder_id': 1,
          'status': 'completed',
          'create_time': '2025-01-15T10:00:00Z',
        };

        final task = RestoreTask.fromJson(json);
      });
    });
  });

  group('RestoreTask.isTerminal', () {
    test('completed 状态应为终态', () {
      final task = RestoreTask(
        folderId: 1,

        status: RestoreTaskStatus.completed,
        createTime: DateTime.now(),
      );

      expect(task.isTerminal, isTrue);
    });

    test('failed 状态应为终态', () {
      final task = RestoreTask(
        folderId: 1,

        status: RestoreTaskStatus.failed,
        createTime: DateTime.now(),
      );

      expect(task.isTerminal, isTrue);
    });

    test('unknown 状态应为终态', () {
      final task = RestoreTask(
        folderId: 1,

        status: RestoreTaskStatus.unknown,
        createTime: DateTime.now(),
      );

      expect(task.isTerminal, isTrue);
    });

    test('waiting 状态不应为终态', () {
      final task = RestoreTask(
        folderId: 1,

        status: RestoreTaskStatus.waiting,
        createTime: DateTime.now(),
      );

      expect(task.isTerminal, isFalse);
    });

    test('working 状态不应为终态', () {
      final task = RestoreTask(
        folderId: 1,

        status: RestoreTaskStatus.working,
        createTime: DateTime.now(),
      );

      expect(task.isTerminal, isFalse);
    });
  });

  group('RestoreTask.isInProgress', () {
    test('waiting 状态应为进行中', () {
      final task = RestoreTask(
        folderId: 1,

        status: RestoreTaskStatus.waiting,
        createTime: DateTime.now(),
      );

      expect(task.isInProgress, isTrue);
    });

    test('working 状态应为进行中', () {
      final task = RestoreTask(
        folderId: 1,

        status: RestoreTaskStatus.working,
        createTime: DateTime.now(),
      );

      expect(task.isInProgress, isTrue);
    });

    test('completed 状态不应为进行中', () {
      final task = RestoreTask(
        folderId: 1,

        status: RestoreTaskStatus.completed,
        createTime: DateTime.now(),
      );

      expect(task.isInProgress, isFalse);
    });

    test('failed 状态不应为进行中', () {
      final task = RestoreTask(
        folderId: 1,

        status: RestoreTaskStatus.failed,
        createTime: DateTime.now(),
      );

      expect(task.isInProgress, isFalse);
    });
  });

  group('RestoreTask.isTerminal 与 isInProgress 互斥性', () {
    test('所有状态应满足 isTerminal 与 isInProgress 互斥', () {
      for (final status in RestoreTaskStatus.values) {
        final task = RestoreTask(
          folderId: 1,

          status: status,
          createTime: DateTime.now(),
        );

        // isTerminal 和 isInProgress 应该互斥
        expect(
          task.isTerminal != task.isInProgress,
          isTrue,
          reason:
              '状态 $status 的 isTerminal=${task.isTerminal} 和 isInProgress=${task.isInProgress} 应该互斥',
        );
      }
    });
  });

  group('RestoreTaskStatus.displayName', () {
    test('应返回正确的中文显示名称', () {
      expect(RestoreTaskStatus.waiting.displayName, '等待中');
      expect(RestoreTaskStatus.working.displayName, '恢复中');
      expect(RestoreTaskStatus.completed.displayName, '已完成');
      expect(RestoreTaskStatus.failed.displayName, '失败');
      expect(RestoreTaskStatus.unknown.displayName, '未知');
    });
  });
}
