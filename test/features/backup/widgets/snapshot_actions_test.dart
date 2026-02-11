import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:whisper_client/features/backup/models/snapshot.dart';
import 'package:whisper_client/features/backup/providers/backup_coordinator.dart';
import 'package:whisper_client/features/backup/providers/backup_state.dart';
import 'package:whisper_client/features/backup/widgets/snapshot_list_section.dart';

/// 快照操作按钮禁用与反馈测试
///
/// 测试删除/恢复/保留策略在 loading 时禁用重复点击
/// 满足需求 8.1, 9.1, 10.1
void main() {
  const testFolderId = 1;

  /// 创建测试用的 Widget 包装器
  Widget createTestWidget({
    required BackupState state,
    Future<void> Function(String)? onRemove,
    Future<void> Function(String)? onRestore,
    VoidCallback? onKeepPolicy,
  }) {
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
              child: SnapshotListSection(
                folderId: testFolderId,
                onRemove: onRemove,
                onRestore: onRestore,
                onKeepPolicy: onKeepPolicy,
              ),
            ),
          ),
        ),
      ),
    );
  }

  group('快照删除按钮', () {
    testWidgets('正常状态下删除按钮可点击', (tester) async {
      // 准备：创建正常状态
      final snapshots = [
        Snapshot(shortId: 'abc123', path: '/test', time: DateTime.now()),
      ];
      final state = BackupState(
        folderDetails: {
          testFolderId: FolderDetailState(
            snapshots: snapshots,
            isLoadingSnapshots: false,
            isRemovingSnapshot: false,
          ),
        },
      );

      // 执行：渲染组件
      await tester.pumpWidget(
        createTestWidget(
          state: state,
          onRemove: (_) async {},
          onRestore: (_) async {},
        ),
      );
      await tester.pump();

      // 验证：删除按钮存在
      expect(find.text('删除'), findsOneWidget);

      // 执行：点击删除按钮
      await tester.tap(find.text('删除'));
      await tester.pump();

      // 验证：显示确认对话框
      expect(find.text('删除快照'), findsOneWidget);
      expect(find.text('确定要删除快照 abc123 吗？\n此操作不可撤销。'), findsOneWidget);
    });

    testWidgets('删除中状态下按钮禁用', (tester) async {
      // 准备：创建删除中状态
      final snapshots = [
        Snapshot(shortId: 'abc123', path: '/test', time: DateTime.now()),
      ];
      final state = BackupState(
        folderDetails: {
          testFolderId: FolderDetailState(
            snapshots: snapshots,
            isLoadingSnapshots: false,
            isRemovingSnapshot: true,
          ),
        },
      );

      // 执行：渲染组件
      await tester.pumpWidget(
        createTestWidget(
          state: state,
          onRemove: (_) async {},
          onRestore: (_) async {},
        ),
      );
      await tester.pump();

      // 验证：删除按钮存在但显示为禁用状态（灰色）
      expect(find.text('删除'), findsOneWidget);

      // 执行：点击删除按钮
      await tester.tap(find.text('删除'));
      await tester.pump();

      // 验证：不显示确认对话框（因为按钮被禁用）
      expect(find.text('删除快照'), findsNothing);
    });
  });

  group('快照恢复按钮', () {
    testWidgets('正常状态下恢复按钮可点击', (tester) async {
      // 准备：创建正常状态
      final snapshots = [
        Snapshot(
          shortId: 'abc123',
          path: '/test',
          time: DateTime(2025, 1, 15, 10, 30),
        ),
      ];
      final state = BackupState(
        folderDetails: {
          testFolderId: FolderDetailState(
            snapshots: snapshots,
            isLoadingSnapshots: false,
            isRestoring: false,
          ),
        },
      );

      // 执行：渲染组件
      await tester.pumpWidget(
        createTestWidget(
          state: state,
          onRemove: (_) async {},
          onRestore: (_) async {},
        ),
      );
      await tester.pump();

      // 验证：恢复按钮存在
      expect(find.text('恢复'), findsOneWidget);

      // 执行：点击恢复按钮
      await tester.tap(find.text('恢复'));
      await tester.pump();

      // 验证：显示确认对话框
      expect(find.text('恢复快照'), findsOneWidget);
      expect(find.textContaining('确定要从快照 abc123 恢复吗？'), findsOneWidget);
    });

    testWidgets('恢复中状态下按钮禁用', (tester) async {
      // 准备：创建恢复中状态
      final snapshots = [
        Snapshot(shortId: 'abc123', path: '/test', time: DateTime.now()),
      ];
      final state = BackupState(
        folderDetails: {
          testFolderId: FolderDetailState(
            snapshots: snapshots,
            isLoadingSnapshots: false,
            isRestoring: true,
          ),
        },
      );

      // 执行：渲染组件
      await tester.pumpWidget(
        createTestWidget(
          state: state,
          onRemove: (_) async {},
          onRestore: (_) async {},
        ),
      );
      await tester.pump();

      // 验证：恢复按钮存在但显示为禁用状态
      expect(find.text('恢复'), findsOneWidget);

      // 执行：点击恢复按钮
      await tester.tap(find.text('恢复'));
      await tester.pump();

      // 验证：不显示确认对话框（因为按钮被禁用）
      expect(find.text('恢复快照'), findsNothing);
    });
  });

  group('保留策略按钮', () {
    testWidgets('正常状态下保留策略按钮可点击', (tester) async {
      // 准备：创建正常状态
      final snapshots = [
        Snapshot(shortId: 'abc123', path: '/test', time: DateTime.now()),
      ];
      final state = BackupState(
        folderDetails: {
          testFolderId: FolderDetailState(
            snapshots: snapshots,
            isLoadingSnapshots: false,
            isApplyingKeepPolicy: false,
          ),
        },
      );
      bool keepPolicyCalled = false;

      // 执行：渲染组件
      await tester.pumpWidget(
        createTestWidget(
          state: state,
          onKeepPolicy: () => keepPolicyCalled = true,
        ),
      );
      await tester.pump();

      // 验证：保留策略按钮存在
      expect(find.text('保留策略'), findsOneWidget);

      // 执行：点击保留策略按钮
      await tester.tap(find.text('保留策略'));
      await tester.pump();

      // 验证：回调被触发
      expect(keepPolicyCalled, isTrue);
    });

    testWidgets('应用策略中状态下按钮禁用', (tester) async {
      // 准备：创建应用策略中状态
      final snapshots = [
        Snapshot(shortId: 'abc123', path: '/test', time: DateTime.now()),
      ];
      final state = BackupState(
        folderDetails: {
          testFolderId: FolderDetailState(
            snapshots: snapshots,
            isLoadingSnapshots: false,
            isApplyingKeepPolicy: true,
          ),
        },
      );
      bool keepPolicyCalled = false;

      // 执行：渲染组件
      await tester.pumpWidget(
        createTestWidget(
          state: state,
          onKeepPolicy: () => keepPolicyCalled = true,
        ),
      );
      await tester.pump();

      // 验证：保留策略按钮存在
      expect(find.text('保留策略'), findsOneWidget);

      // 执行：点击保留策略按钮
      await tester.tap(find.text('保留策略'));
      await tester.pump();

      // 验证：回调未被触发（因为按钮被禁用）
      expect(keepPolicyCalled, isFalse);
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
  Future<void> loadSnapshots(int folderId) async {}
}
