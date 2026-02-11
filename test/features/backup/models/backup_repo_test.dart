import 'package:flutter_test/flutter_test.dart';
import 'package:whisper_client/features/backup/models/backup_repo.dart';

/// BackupRepo 模型单元测试
///
/// 覆盖 repo_id/id 与 category/catogory 的解析回退
/// 覆盖 created_at 缺失/不可解析时的容错行为
/// _Requirements: 2.2, 13.1_
void main() {
  group('BackupRepo.fromJson', () {
    group('repo_id 字段解析', () {
      test('应正确解析 repo_id 字段', () {
        final json = {
          'repo_id': 123,
          'repository': 'b2:wxbnas:folder',
          'category': 'b2',
        };

        final repo = BackupRepo.fromJson(json);

        expect(repo.repoId, 123);
      });

      test('应回退到 id 字段（当 repo_id 不存在时）', () {
        final json = {
          'id': 456,
          'repository': 'b2:wxbnas:folder',
          'category': 'b2',
        };

        final repo = BackupRepo.fromJson(json);

        expect(repo.repoId, 456);
      });

      test('应优先使用 repo_id（当两者都存在时）', () {
        final json = {
          'repo_id': 123,
          'id': 456,
          'repository': 'b2:wxbnas:folder',
          'category': 'b2',
        };

        final repo = BackupRepo.fromJson(json);

        expect(repo.repoId, 123);
      });

      test('应返回 0（当两者都不存在时）', () {
        final json = {'repository': 'b2:wxbnas:folder', 'category': 'b2'};

        final repo = BackupRepo.fromJson(json);

        expect(repo.repoId, 0);
      });
    });

    group('category 字段解析', () {
      test('应正确解析 category 字段', () {
        final json = {
          'repo_id': 1,
          'repository': 'b2:wxbnas:folder',
          'category': 'b2',
        };

        final repo = BackupRepo.fromJson(json);

        expect(repo.category, 'b2');
      });

      test('应回退到 catogory 字段（拼写错误兼容）', () {
        final json = {
          'repo_id': 1,
          'repository': 'sftp:server:path',
          'catogory': 'sftp', // 拼写错误
        };

        final repo = BackupRepo.fromJson(json);

        expect(repo.category, 'sftp');
      });

      test('应优先使用 category（当两者都存在时）', () {
        final json = {
          'repo_id': 1,
          'repository': 'b2:wxbnas:folder',
          'category': 'b2',
          'catogory': 'sftp',
        };

        final repo = BackupRepo.fromJson(json);

        expect(repo.category, 'b2');
      });

      test('应返回空字符串（当两者都不存在时）', () {
        final json = {'repo_id': 1, 'repository': 'b2:wxbnas:folder'};

        final repo = BackupRepo.fromJson(json);

        expect(repo.category, '');
      });
    });

    group('created_at 字段解析', () {
      test('应正确解析 ISO 8601 格式的时间字符串', () {
        final json = {
          'repo_id': 1,
          'repository': 'b2:wxbnas:folder',
          'category': 'b2',
          'created_at': '2025-01-15T10:00:00Z',
        };

        final repo = BackupRepo.fromJson(json);

        expect(repo.createdAt, isNotNull);
        expect(repo.createdAt!.year, 2025);
        expect(repo.createdAt!.month, 1);
        expect(repo.createdAt!.day, 15);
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
          'repo_id': 1,
          'repository': 'b2:wxbnas:folder',
          'category': 'b2',
          'created_at': timestamp,
        };

        final repo = BackupRepo.fromJson(json);

        expect(repo.createdAt, isNotNull);
        expect(repo.createdAt!.year, 2025);
        expect(repo.createdAt!.month, 1);
        expect(repo.createdAt!.day, 15);
      });

      test('应返回 null（当 created_at 缺失时）', () {
        final json = {
          'repo_id': 1,
          'repository': 'b2:wxbnas:folder',
          'category': 'b2',
        };

        final repo = BackupRepo.fromJson(json);

        expect(repo.createdAt, isNull);
      });

      test('应返回 null（当 created_at 为空字符串时）', () {
        final json = {
          'repo_id': 1,
          'repository': 'b2:wxbnas:folder',
          'category': 'b2',
          'created_at': '',
        };

        final repo = BackupRepo.fromJson(json);

        expect(repo.createdAt, isNull);
      });

      test('应返回 null（当 created_at 格式不可解析时）', () {
        final json = {
          'repo_id': 1,
          'repository': 'b2:wxbnas:folder',
          'category': 'b2',
          'created_at': 'invalid-date-format',
        };

        final repo = BackupRepo.fromJson(json);

        expect(repo.createdAt, isNull);
      });

      test('应返回 null（当 created_at 为 null 时）', () {
        final json = {
          'repo_id': 1,
          'repository': 'b2:wxbnas:folder',
          'category': 'b2',
          'created_at': null,
        };

        final repo = BackupRepo.fromJson(json);

        expect(repo.createdAt, isNull);
      });
    });

    group('repository 字段解析', () {
      test('应正确解析 repository 字段', () {
        final json = {
          'repo_id': 1,
          'repository': 'b2:wxbnas:folder',
          'category': 'b2',
        };

        final repo = BackupRepo.fromJson(json);

        expect(repo.repository, 'b2:wxbnas:folder');
      });

      test('应返回空字符串（当 repository 缺失时）', () {
        final json = {'repo_id': 1, 'category': 'b2'};

        final repo = BackupRepo.fromJson(json);

        expect(repo.repository, '');
      });
    });
  });

  group('BackupRepo.toString', () {
    test('不应包含敏感信息（details 字段）', () {
      final repo = BackupRepo(
        repoId: 1,
        repository: 'b2:wxbnas:folder',
        category: 'b2',
        createdAt: DateTime(2025, 1, 15),
      );

      final str = repo.toString();

      // 验证 toString 不包含 details 相关信息
      expect(str.contains('details'), isFalse);
      expect(str.contains('password'), isFalse);
      expect(str.contains('key'), isFalse);
      expect(str.contains('secret'), isFalse);

      // 验证包含基本信息
      expect(str.contains('repoId: 1'), isTrue);
      expect(str.contains('repository: b2:wxbnas:folder'), isTrue);
      expect(str.contains('category: b2'), isTrue);
    });
  });

  /// 敏感信息保护测试
  ///
  /// 覆盖：BackupRepo 不包含/不解析 details 字段
  /// 覆盖：字符串化输出（toString/调试输出）不包含凭证字段
  /// 满足需求 13.1, 13.2
  group('敏感信息保护', () {
    test('fromJson 不应解析 details 字段', () {
      // 模拟后端返回包含敏感信息的 JSON
      final json = {
        'repo_id': 1,
        'repository': 'b2:wxbnas:folder',
        'category': 'b2',
        'created_at': '2025-01-15T10:00:00Z',
        // 敏感信息字段
        'details': {
          'account_id': 'sensitive_account_id',
          'account_key': 'sensitive_account_key',
          'bucket': 'my-bucket',
          'password': 'super_secret_password',
        },
      };

      final repo = BackupRepo.fromJson(json);

      // 验证模型不包含 details 字段
      // BackupRepo 类没有 details 属性，所以这里验证 toJson 不会输出 details
      final outputJson = repo.toJson();
      expect(outputJson.containsKey('details'), isFalse);
      expect(outputJson.containsKey('account_id'), isFalse);
      expect(outputJson.containsKey('account_key'), isFalse);
      expect(outputJson.containsKey('password'), isFalse);
    });

    test('toString 不应包含任何凭证相关字段', () {
      final repo = BackupRepo(
        repoId: 1,
        repository: 'b2:wxbnas:folder',
        category: 'b2',
        createdAt: DateTime(2025, 1, 15),
      );

      final str = repo.toString();

      // 验证不包含常见的敏感字段名
      final sensitiveKeywords = [
        'details',
        'password',
        'secret',
        'key',
        'token',
        'credential',
        'account_id',
        'account_key',
        'access_key',
        'private',
      ];

      for (final keyword in sensitiveKeywords) {
        expect(
          str.toLowerCase().contains(keyword),
          isFalse,
          reason: 'toString 不应包含敏感关键字: $keyword',
        );
      }
    });

    test('即使 JSON 包含敏感字段，模型也不应存储', () {
      // 模拟各种类型的敏感信息
      final json = {
        'repo_id': 1,
        'repository': 'sftp:server:path',
        'category': 'sftp',
        // SFTP 敏感信息
        'host': 'sftp.example.com',
        'port': 22,
        'username': 'admin',
        'password': 'secret123',
        'private_key': '-----BEGIN RSA PRIVATE KEY-----...',
        // B2 敏感信息
        'account_id': 'b2_account_id',
        'account_key': 'b2_account_key',
        // REST 敏感信息
        'url': 'https://rest.example.com',
        'auth_token': 'bearer_token_123',
      };

      final repo = BackupRepo.fromJson(json);

      // 验证只有预期的字段被解析
      expect(repo.repoId, 1);
      expect(repo.repository, 'sftp:server:path');
      expect(repo.category, 'sftp');

      // 验证 toJson 只输出安全字段
      final outputJson = repo.toJson();
      expect(
        outputJson.keys.toSet(),
        containsAll(['repo_id', 'repository', 'category']),
      );
      expect(outputJson.containsKey('password'), isFalse);
      expect(outputJson.containsKey('private_key'), isFalse);
      expect(outputJson.containsKey('account_key'), isFalse);
      expect(outputJson.containsKey('auth_token'), isFalse);
    });

    test('模型字段列表应该是安全的', () {
      // 验证 BackupRepo 只有安全的公开字段
      final repo = BackupRepo(
        repoId: 1,
        repository: 'b2:wxbnas:folder',
        category: 'b2',
        createdAt: DateTime.now(),
      );

      // 通过 toJson 验证模型只暴露安全字段
      final json = repo.toJson();
      final allowedKeys = {'repo_id', 'repository', 'category', 'created_at'};

      for (final key in json.keys) {
        expect(allowedKeys.contains(key), isTrue, reason: '模型不应包含非预期字段: $key');
      }
    });
  });

  group('BackupRepo.toJson', () {
    test('应正确序列化所有字段', () {
      final repo = BackupRepo(
        repoId: 1,
        repository: 'b2:wxbnas:folder',
        category: 'b2',
        createdAt: DateTime.utc(2025, 1, 15, 10, 0, 0),
      );

      final json = repo.toJson();

      expect(json['repo_id'], 1);
      expect(json['repository'], 'b2:wxbnas:folder');
      expect(json['category'], 'b2');
      expect(json['created_at'], '2025-01-15T10:00:00.000Z');
    });

    test('应省略 null 的 created_at', () {
      final repo = BackupRepo(
        repoId: 1,
        repository: 'b2:wxbnas:folder',
        category: 'b2',
      );

      final json = repo.toJson();

      expect(json.containsKey('created_at'), isFalse);
    });
  });

  group('BackupRepo equality', () {
    test('相同 repoId 的实例应相等', () {
      final repo1 = BackupRepo(
        repoId: 1,
        repository: 'b2:wxbnas:folder',
        category: 'b2',
      );
      final repo2 = BackupRepo(
        repoId: 1,
        repository: 'different:repo',
        category: 'sftp',
      );

      expect(repo1, equals(repo2));
      expect(repo1.hashCode, equals(repo2.hashCode));
    });

    test('不同 repoId 的实例应不相等', () {
      final repo1 = BackupRepo(
        repoId: 1,
        repository: 'b2:wxbnas:folder',
        category: 'b2',
      );
      final repo2 = BackupRepo(
        repoId: 2,
        repository: 'b2:wxbnas:folder',
        category: 'b2',
      );

      expect(repo1, isNot(equals(repo2)));
    });
  });

  group('BackupRepo.copyWith', () {
    test('应正确复制并修改指定字段', () {
      final original = BackupRepo(
        repoId: 1,
        repository: 'b2:wxbnas:folder',
        category: 'b2',
        createdAt: DateTime(2025, 1, 15),
      );

      final copied = original.copyWith(category: 'sftp');

      expect(copied.repoId, 1);
      expect(copied.repository, 'b2:wxbnas:folder');
      expect(copied.category, 'sftp');
      expect(copied.createdAt, DateTime(2025, 1, 15));
    });
  });
}
