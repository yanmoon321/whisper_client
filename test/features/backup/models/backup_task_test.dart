import 'package:flutter_test/flutter_test.dart';
import 'package:whisper_client/features/backup/models/backup_task.dart';

/// BackupTask 模型单元测试
///
/// 覆盖 status 枚举映射与未知状态回退
/// 覆盖时间字段缺失/不可解析时的容错行为
/// 覆盖 isTerminal/isInProgress 的正确性
/// _Requirements: 6.2, 7.2, 10.4_
void main() {
  group('BackupTaskStatus.fromString', () {
    test('应正确解析 waiting 状态', () {
      expect(BackupTaskStatus.fromString('waiting'), BackupTaskStatus.waiting);
      expect(BackupTaskStatus.fromString('WAITING'), BackupTaskStatus.waiting);
      expect(BackupTaskStatus.fromString('Waiting'), BackupTaskStatus.waiting);
    });

    test('应正确解析 working 状态', () {
      expect(BackupTaskStatus.fromString('working'), BackupTaskStatus.working);
      expect(BackupTaskStatus.fromString('WORKING'), BackupTaskStatus.working);
    });

    test('应正确解析 completed 状态', () {
      expect(
        BackupTaskStatus.fromString('completed'),
        BackupTaskStatus.completed,
      );
      expect(
        BackupTaskStatus.fromString('COMPLETED'),
        BackupTaskStatus.completed,
      );
    });

    test('应正确解析 failed 状态', () {
      expect(BackupTaskStatus.fromString('failed'), BackupTaskStatus.failed);
      expect(BackupTaskStatus.fromString('FAILED'), BackupTaskStatus.failed);
    });

    test('应正确解析 notUpdate 状态（多种格式）', () {
      expect(
        BackupTaskStatus.fromString('notupdate'),
        BackupTaskStatus.notUpdate,
      );
      expect(
        BackupTaskStatus.fromString('notUpdate'),
        BackupTaskStatus.notUpdate,
      );
      expect(
        BackupTaskStatus.fromString('NOTUPDATE'),
        BackupTaskStatus.notUpdate,
      );
      expect(
        BackupTaskStatus.fromString('not_update'),
        BackupTaskStatus.notUpdate,
      );
    });

    test('应返回 unknown（当状态无法识别时）', () {
      expect(BackupTaskStatus.fromString('invalid'), BackupTaskStatus.unknown);
      expect(BackupTaskStatus.fromString(''), BackupTaskStatus.unknown);
      expect(BackupTaskStatus.fromString(null), BackupTaskStatus.unknown);
    });
  });

  group('BackupTask.fromJson', () {
    group('status 字段解析', () {
      test('应正确解析各种状态', () {
        for (final status in [
          'waiting',
          'working',
          'completed',
          'failed',
          'notupdate',
        ]) {
          final json = {
            'folder_id': 1,
            'status': status,
            'create_time': '2025-01-15T10:00:00Z',
          };

          final task = BackupTask.fromJson(json);

          expect(task.status, isNot(BackupTaskStatus.unknown));
        }
      });

      test('应返回 unknown（当状态无法识别时）', () {
        final json = {
          'folder_id': 1,
          'status': 'invalid_status',
          'create_time': '2025-01-15T10:00:00Z',
        };

        final task = BackupTask.fromJson(json);

        expect(task.status, BackupTaskStatus.unknown);
      });
    });

    group('时间字段解析', () {
      test('应正确解析 ISO 8601 格式的时间', () {
        final json = {
          'folder_id': 1,
          'status': 'completed',
          'create_time': '2025-01-15T10:00:00Z',
          'start_time': '2025-01-15T10:00:01Z',
          'end_time': '2025-01-15T10:05:00Z',
        };

        final task = BackupTask.fromJson(json);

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
          'status': 'completed',
          'create_time': timestamp,
          'start_time': timestamp,
          'end_time': timestamp,
        };

        final task = BackupTask.fromJson(json);

        expect(task.createTime.year, 2025);
        expect(task.startTime?.year, 2025);
        expect(task.endTime?.year, 2025);
      });

      test('应使用当前时间（当 create_time 缺失时）', () {
        final json = {'folder_id': 1, 'status': 'waiting'};

        final before = DateTime.now();
        final task = BackupTask.fromJson(json);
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
          'status': 'waiting',
          'create_time': '2025-01-15T10:00:00Z',
        };

        final task = BackupTask.fromJson(json);

        expect(task.startTime, isNull);
        expect(task.endTime, isNull);
      });

      test('应返回 null（当时间格式不可解析时）', () {
        final json = {
          'folder_id': 1,
          'status': 'waiting',
          'create_time': '2025-01-15T10:00:00Z',
          'start_time': 'invalid-date',
          'end_time': 'invalid-date',
        };

        final task = BackupTask.fromJson(json);

        expect(task.startTime, isNull);
        expect(task.endTime, isNull);
      });

      test('应返回 null（当时间为空字符串时）', () {
        final json = {
          'folder_id': 1,
          'status': 'waiting',
          'create_time': '2025-01-15T10:00:00Z',
          'start_time': '',
          'end_time': '',
        };

        final task = BackupTask.fromJson(json);

        expect(task.startTime, isNull);
        expect(task.endTime, isNull);
      });
    });

    group('task_id 字段解析', () {
      test('应正确解析 task_id', () {
        final json = {
          'task_id': 123,
          'folder_id': 1,
          'status': 'completed',
          'create_time': '2025-01-15T10:00:00Z',
        };

        final task = BackupTask.fromJson(json);

        expect(task.taskId, 123);
      });

      test('应回退到 id 字段', () {
        final json = {
          'id': 456,
          'folder_id': 1,
          'status': 'completed',
          'create_time': '2025-01-15T10:00:00Z',
        };

        final task = BackupTask.fromJson(json);

        expect(task.taskId, 456);
      });

      test('应返回 null（当两者都不存在时）', () {
        final json = {
          'folder_id': 1,
          'status': 'completed',
          'create_time': '2025-01-15T10:00:00Z',
        };

        final task = BackupTask.fromJson(json);

        expect(task.taskId, isNull);
      });
    });

    group('error_message 字段解析', () {
      test('应正确解析 error_message', () {
        final json = {
          'folder_id': 1,
          'status': 'failed',
          'create_time': '2025-01-15T10:00:00Z',
          'error_message': '备份失败：磁盘空间不足',
        };

        final task = BackupTask.fromJson(json);

        expect(task.errorMessage, '备份失败：磁盘空间不足');
      });

      test('应回退到 error 字段', () {
        final json = {
          'folder_id': 1,
          'status': 'failed',
          'create_time': '2025-01-15T10:00:00Z',
          'error': '网络错误',
        };

        final task = BackupTask.fromJson(json);

        expect(task.errorMessage, '网络错误');
      });
    });

    group('folderId 参数', () {
      test('应使用传入的 folderId 参数', () {
        final json = {
          'status': 'completed',
          'create_time': '2025-01-15T10:00:00Z',
        };

        final task = BackupTask.fromJson(json, folderId: 999);

        expect(task.folderId, 999);
      });

      test('应回退到 JSON 中的 folder_id', () {
        final json = {
          'folder_id': 888,
          'status': 'completed',
          'create_time': '2025-01-15T10:00:00Z',
        };

        final task = BackupTask.fromJson(json);

        expect(task.folderId, 888);
      });
    });
  });

  group('BackupTask.isTerminal', () {
    test('completed 状态应为终态', () {
      final task = BackupTask(
        folderId: 1,
        status: BackupTaskStatus.completed,
        createTime: DateTime.now(),
      );

      expect(task.isTerminal, isTrue);
    });

    test('failed 状态应为终态', () {
      final task = BackupTask(
        folderId: 1,
        status: BackupTaskStatus.failed,
        createTime: DateTime.now(),
      );

      expect(task.isTerminal, isTrue);
    });

    test('notUpdate 状态应为终态', () {
      final task = BackupTask(
        folderId: 1,
        status: BackupTaskStatus.notUpdate,
        createTime: DateTime.now(),
      );

      expect(task.isTerminal, isTrue);
    });

    test('unknown 状态应为终态', () {
      final task = BackupTask(
        folderId: 1,
        status: BackupTaskStatus.unknown,
        createTime: DateTime.now(),
      );

      expect(task.isTerminal, isTrue);
    });

    test('waiting 状态不应为终态', () {
      final task = BackupTask(
        folderId: 1,
        status: BackupTaskStatus.waiting,
        createTime: DateTime.now(),
      );

      expect(task.isTerminal, isFalse);
    });

    test('working 状态不应为终态', () {
      final task = BackupTask(
        folderId: 1,
        status: BackupTaskStatus.working,
        createTime: DateTime.now(),
      );

      expect(task.isTerminal, isFalse);
    });
  });

  group('BackupTask.isInProgress', () {
    test('waiting 状态应为进行中', () {
      final task = BackupTask(
        folderId: 1,
        status: BackupTaskStatus.waiting,
        createTime: DateTime.now(),
      );

      expect(task.isInProgress, isTrue);
    });

    test('working 状态应为进行中', () {
      final task = BackupTask(
        folderId: 1,
        status: BackupTaskStatus.working,
        createTime: DateTime.now(),
      );

      expect(task.isInProgress, isTrue);
    });

    test('completed 状态不应为进行中', () {
      final task = BackupTask(
        folderId: 1,
        status: BackupTaskStatus.completed,
        createTime: DateTime.now(),
      );

      expect(task.isInProgress, isFalse);
    });

    test('failed 状态不应为进行中', () {
      final task = BackupTask(
        folderId: 1,
        status: BackupTaskStatus.failed,
        createTime: DateTime.now(),
      );

      expect(task.isInProgress, isFalse);
    });

    test('notUpdate 状态不应为进行中', () {
      final task = BackupTask(
        folderId: 1,
        status: BackupTaskStatus.notUpdate,
        createTime: DateTime.now(),
      );

      expect(task.isInProgress, isFalse);
    });

    test('unknown 状态不应为进行中', () {
      final task = BackupTask(
        folderId: 1,
        status: BackupTaskStatus.unknown,
        createTime: DateTime.now(),
      );

      expect(task.isInProgress, isFalse);
    });
  });

  group('BackupTask.isTerminal 与 isInProgress 互斥性', () {
    test('所有状态应满足 isTerminal 与 isInProgress 互斥', () {
      for (final status in BackupTaskStatus.values) {
        final task = BackupTask(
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

  group('BackupTaskStatus.displayName', () {
    test('应返回正确的中文显示名称', () {
      expect(BackupTaskStatus.waiting.displayName, '等待中');
      expect(BackupTaskStatus.working.displayName, '执行中');
      expect(BackupTaskStatus.completed.displayName, '已完成');
      expect(BackupTaskStatus.failed.displayName, '失败');
      expect(BackupTaskStatus.notUpdate.displayName, '无更新');
      expect(BackupTaskStatus.unknown.displayName, '未知');
    });
  });
}
