import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:whisper_client/features/backup/models/backup_repo.dart';
import 'package:whisper_client/features/backup/providers/backup_coordinator.dart';
import 'package:whisper_client/features/backup/providers/backup_state.dart';
import 'package:whisper_client/features/backup/widgets/repo_list_section.dart';

/// RepoListSection Widget 测试
///
/// 测试仓库列表组件的各种状态渲染
/// 满足需求 2.2
void main() {
  /// 创建测试用的 Widget 包装器
  Widget createTestWidget({required BackupState state}) {
    return ProviderScope(
      overrides: [
        backupCoordinatorProvider.overrideWith(
          () => _TestBackupCoordinator(state),
        ),
      ],
      child: ScreenUtilInit(
        designSize: const Size(1080, 1920),
        minTextAdapt: true,
        builder: (context, child) => MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(child: const RepoListSection()),
          ),
        ),
      ),
    );
  }

  group('RepoListSection', () {
    testWidgets('加载中状态显示 CircularProgressIndicator', (tester) async {
      // 准备：创建加载中状态
      const state = BackupState(isLoadingRepos: true);

      // 执行：渲染组件
      await tester.pumpWidget(createTestWidget(state: state));
      await tester.pump();

      // 验证：显示加载指示器
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      // 验证：显示 Section 标题
      expect(find.text('远程仓库'), findsOneWidget);
    });

    testWidgets('空状态显示空提示', (tester) async {
      // 准备：创建空列表状态
      const state = BackupState(repos: [], isLoadingRepos: false);

      // 执行：渲染组件
      await tester.pumpWidget(createTestWidget(state: state));
      await tester.pump();

      // 验证：显示空状态提示
      expect(find.text('暂无远程仓库'), findsOneWidget);
      expect(find.byIcon(Icons.cloud_off_outlined), findsOneWidget);
    });

    testWidgets('错误状态显示错误信息和重试按钮', (tester) async {
      // 准备：创建错误状态
      const state = BackupState(
        repos: [],
        isLoadingRepos: false,
        reposError: '网络连接失败',
      );

      // 执行：渲染组件
      await tester.pumpWidget(createTestWidget(state: state));
      await tester.pump();

      // 验证：显示错误信息
      expect(find.text('网络连接失败'), findsOneWidget);
      // 验证：显示重试按钮
      expect(find.text('重试'), findsOneWidget);
      // 验证：显示错误图标
      expect(find.byIcon(Icons.error_outline), findsOneWidget);
    });

    testWidgets('正常状态显示仓库列表', (tester) async {
      // 准备：创建包含仓库的状态
      final repos = [
        const BackupRepo(
          repoId: 1,
          repository: 'b2:wxbnas:backup',
          category: 'b2',
        ),
        const BackupRepo(
          repoId: 2,
          repository: 'sftp:server:folder',
          category: 'sftp',
        ),
        const BackupRepo(
          repoId: 3,
          repository: 'rest:api:endpoint',
          category: 'rest',
        ),
      ];
      final state = BackupState(repos: repos, isLoadingRepos: false);

      // 执行：渲染组件
      await tester.pumpWidget(createTestWidget(state: state));
      await tester.pump();

      // 验证：显示所有仓库的 repository 信息
      expect(find.text('b2:wxbnas:backup'), findsOneWidget);
      expect(find.text('sftp:server:folder'), findsOneWidget);
      expect(find.text('rest:api:endpoint'), findsOneWidget);

      // 验证：显示所有仓库的 category 标签
      expect(find.text('B2'), findsOneWidget);
      expect(find.text('SFTP'), findsOneWidget);
      expect(find.text('REST'), findsOneWidget);
    });

    testWidgets('仓库类型图标正确显示', (tester) async {
      // 准备：创建包含不同类型仓库的状态
      final repos = [
        const BackupRepo(repoId: 1, repository: 'b2:test', category: 'b2'),
        const BackupRepo(repoId: 2, repository: 'sftp:test', category: 'sftp'),
        const BackupRepo(repoId: 3, repository: 'rest:test', category: 'rest'),
      ];
      final state = BackupState(repos: repos, isLoadingRepos: false);

      // 执行：渲染组件
      await tester.pumpWidget(createTestWidget(state: state));
      await tester.pump();

      // 验证：显示对应类型的图标
      expect(find.byIcon(Icons.cloud_outlined), findsOneWidget); // b2
      expect(find.byIcon(Icons.folder_shared_outlined), findsOneWidget); // sftp
      expect(find.byIcon(Icons.api_outlined), findsOneWidget); // rest
    });
  });
}

/// 测试用的 BackupCoordinator
class _TestBackupCoordinator extends BackupCoordinator {
  final BackupState _initialState;

  _TestBackupCoordinator(this._initialState);

  @override
  BackupState build() => _initialState;

  @override
  Future<void> loadRepos() async {
    // 测试用空实现
  }
}
