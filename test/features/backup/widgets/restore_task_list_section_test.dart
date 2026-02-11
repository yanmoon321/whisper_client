import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:whisper_client/features/backup/models/restore_task.dart';
import 'package:whisper_client/features/backup/providers/backup_coordinator.dart';
import 'package:whisper_client/features/backup/providers/backup_state.dart';
import 'package:whisper_client/features/backup/widgets/restore_task_list_section.dart';

/// RestoreTaskListSection Widget 测试
///
/// 测试恢复任务列表组件的各种状态渲染
/// 满足需求 10.3
void main() {
  const testFolderId = 1;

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
            body: SingleChildScrollView(
              child: const RestoreTaskListSection(folderId: testFolderId),
            ),
          ),
        ),
      ),
    );
  }

  group('RestoreTaskListSection', () {
    testWidgets('加载中状态显示 CircularProgressIndicator', (tester) async {
      // 准备：创建加载中状态
      final state = BackupState(
        folderDetails: {
          testFolderId: const FolderDetailState(isLoadingRestoreTasks: true),
        },
      );

      // 执行：渲染组件
      await tester.pumpWidget(createTestWidget(state: state));
      await tester.pump();

      // 验证：显示加载指示器
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      // 验证：显示 Section 标题
      expect(find.text('恢复任务'), findsOneWidget);
    });

    testWidgets('空状态显示空提示', (tester) async {
      // 准备：创建空列表状态
      final state = BackupState(
        folderDetails: {
          testFolderId: const FolderDetailState(
            restoreTasks: [],
            isLoadingRestoreTasks: false,
          ),
        },
      );

      // 执行：渲染组件
      await tester.pumpWidget(createTestWidget(state: state));
      await tester.pump();

      // 验证：显示空状态提示
      expect(find.text('暂无恢复任务'), findsOneWidget);
      expect(find.byIcon(Icons.restore_outlined), findsOneWidget);
    });

    testWidgets('正常状态显示恢复任务列表', (tester) async {
      // 准备：创建包含恢复任务的状态
      final restoreTasks = [
        RestoreTask(
          taskId: 1,
          folderId: testFolderId,

          status: RestoreTaskStatus.completed,
          createTime: DateTime(2025, 1, 15, 10, 30),
          startTime: DateTime(2025, 1, 15, 10, 30, 5),
          endTime: DateTime(2025, 1, 15, 10, 35, 0),
        ),
        RestoreTask(
          taskId: 2,
          folderId: testFolderId,

          status: RestoreTaskStatus.working,
          createTime: DateTime(2025, 1, 16, 14, 0),
          startTime: DateTime(2025, 1, 16, 14, 0, 10),
        ),
      ];
      final state = BackupState(
        folderDetails: {
          testFolderId: FolderDetailState(
            restoreTasks: restoreTasks,
            isLoadingRestoreTasks: false,
          ),
        },
      );

      // 执行：渲染组件
      await tester.pumpWidget(createTestWidget(state: state));
      await tester.pump();

      // 验证：显示任务状态标签
      expect(find.text('已完成'), findsOneWidget);
      expect(find.text('恢复中'), findsOneWidget);

      // 验证：显示快照 ID
      expect(find.text('abc123'), findsOneWidget);
      expect(find.text('def456'), findsOneWidget);

      // 验证：显示创建时间
      expect(find.text('01-15 10:30'), findsOneWidget);
      expect(find.text('01-16 14:00'), findsOneWidget);
    });

    testWidgets('不同状态显示不同图标', (tester) async {
      // 准备：创建包含不同状态任务的状态
      final restoreTasks = [
        RestoreTask(
          taskId: 1,
          folderId: testFolderId,

          status: RestoreTaskStatus.waiting,
          createTime: DateTime.now(),
        ),
        RestoreTask(
          taskId: 2,
          folderId: testFolderId,

          status: RestoreTaskStatus.completed,
          createTime: DateTime.now(),
        ),
        RestoreTask(
          taskId: 3,
          folderId: testFolderId,

          status: RestoreTaskStatus.failed,
          createTime: DateTime.now(),
        ),
      ];
      final state = BackupState(
        folderDetails: {
          testFolderId: FolderDetailState(
            restoreTasks: restoreTasks,
            isLoadingRestoreTasks: false,
          ),
        },
      );

      // 执行：渲染组件
      await tester.pumpWidget(createTestWidget(state: state));
      await tester.pump();

      // 验证：显示对应状态的图标
      expect(find.byIcon(Icons.schedule_outlined), findsOneWidget); // waiting
      expect(
        find.byIcon(Icons.check_circle_outline),
        findsOneWidget,
      ); // completed
      expect(find.byIcon(Icons.error_outline), findsOneWidget); // failed
    });

    testWidgets('轮询状态显示轮询指示器', (tester) async {
      // 准备：创建轮询中状态
      final restoreTasks = [
        RestoreTask(
          taskId: 1,
          folderId: testFolderId,

          status: RestoreTaskStatus.working,
          createTime: DateTime.now(),
        ),
      ];
      final state = BackupState(
        folderDetails: {
          testFolderId: FolderDetailState(
            restoreTasks: restoreTasks,
            isLoadingRestoreTasks: false,
            isPollingRestoreTasks: true,
          ),
        },
      );

      // 执行：渲染组件
      await tester.pumpWidget(createTestWidget(state: state));
      await tester.pump();

      // 验证：显示轮询指示器
      expect(find.byType(CircularProgressIndicator), findsWidgets);
    });

    testWidgets('失败任务显示错误信息', (tester) async {
      // 准备：创建包含失败任务的状态
      final restoreTasks = [
        RestoreTask(
          taskId: 1,
          folderId: testFolderId,

          status: RestoreTaskStatus.failed,
          createTime: DateTime.now(),
          errorMessage: '恢复目标目录不存在',
        ),
      ];
      final state = BackupState(
        folderDetails: {
          testFolderId: FolderDetailState(
            restoreTasks: restoreTasks,
            isLoadingRestoreTasks: false,
          ),
        },
      );

      // 执行：渲染组件
      await tester.pumpWidget(createTestWidget(state: state));
      await tester.pump();

      // 验证：显示错误信息
      expect(find.textContaining('恢复目标目录不存在'), findsOneWidget);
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
  Future<void> loadRestoreTasks(int folderId) async {
    // 测试用空实现
  }
}
