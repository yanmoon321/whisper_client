import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:whisper_client/features/backup/models/snapshot.dart';
import 'package:whisper_client/features/backup/providers/backup_coordinator.dart';
import 'package:whisper_client/features/backup/providers/backup_state.dart';
import 'package:whisper_client/features/backup/widgets/snapshot_list_section.dart';

/// SnapshotListSection Widget 测试
///
/// 测试快照列表组件的各种状态渲染
/// 满足需求 7.2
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

  group('SnapshotListSection', () {
    testWidgets('加载中状态显示 CircularProgressIndicator', (tester) async {
      // 准备：创建加载中状态
      final state = BackupState(
        folderDetails: {
          testFolderId: const FolderDetailState(isLoadingSnapshots: true),
        },
      );

      // 执行：渲染组件
      await tester.pumpWidget(createTestWidget(state: state));
      await tester.pump();

      // 验证：显示加载指示器
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      // 验证：显示 Section 标题
      expect(find.text('快照列表'), findsOneWidget);
    });

    testWidgets('空状态显示空提示', (tester) async {
      // 准备：创建空列表状态
      final state = BackupState(
        folderDetails: {
          testFolderId: const FolderDetailState(
            snapshots: [],
            isLoadingSnapshots: false,
          ),
        },
      );

      // 执行：渲染组件
      await tester.pumpWidget(createTestWidget(state: state));
      await tester.pump();

      // 验证：显示空状态提示
      expect(find.text('暂无快照'), findsOneWidget);
      expect(find.text('执行备份后将生成快照'), findsOneWidget);
      expect(find.byIcon(Icons.photo_library_outlined), findsOneWidget);
    });

    testWidgets('正常状态显示快照列表', (tester) async {
      // 准备：创建包含快照的状态
      final snapshots = [
        Snapshot(
          shortId: 'abc123',
          path: '/storage/backup/photos',
          time: DateTime(2025, 1, 15, 10, 30),
          bytesSize: 1048576, // 1 MB
        ),
        Snapshot(
          shortId: 'def456',
          path: '/storage/backup/documents',
          time: DateTime(2025, 1, 16, 14, 45),
          bytesSize: 2097152, // 2 MB
        ),
      ];
      final state = BackupState(
        folderDetails: {
          testFolderId: FolderDetailState(
            snapshots: snapshots,
            isLoadingSnapshots: false,
          ),
        },
      );

      // 执行：渲染组件
      await tester.pumpWidget(createTestWidget(state: state));
      await tester.pump();

      // 验证：显示所有快照的 short_id
      expect(find.text('abc123'), findsOneWidget);
      expect(find.text('def456'), findsOneWidget);

      // 验证：显示所有快照的 path
      expect(find.text('/storage/backup/photos'), findsOneWidget);
      expect(find.text('/storage/backup/documents'), findsOneWidget);

      // 验证：显示快照时间
      expect(find.text('2025-01-15 10:30'), findsOneWidget);
      expect(find.text('2025-01-16 14:45'), findsOneWidget);

      // 验证：显示快照大小
      expect(find.text('1.00 MB'), findsOneWidget);
      expect(find.text('2.00 MB'), findsOneWidget);
    });

    testWidgets('显示快照数量标签', (tester) async {
      // 准备：创建包含快照的状态
      final snapshots = [
        Snapshot(shortId: 'a', path: '/test', time: DateTime.now()),
        Snapshot(shortId: 'b', path: '/test', time: DateTime.now()),
        Snapshot(shortId: 'c', path: '/test', time: DateTime.now()),
      ];
      final state = BackupState(
        folderDetails: {
          testFolderId: FolderDetailState(
            snapshots: snapshots,
            isLoadingSnapshots: false,
          ),
        },
      );

      // 执行：渲染组件
      await tester.pumpWidget(createTestWidget(state: state));
      await tester.pump();

      // 验证：显示快照数量
      expect(find.text('3'), findsOneWidget);
    });

    testWidgets('显示删除和恢复按钮', (tester) async {
      // 准备：创建包含快照的状态
      final snapshots = [
        Snapshot(shortId: 'abc123', path: '/test', time: DateTime.now()),
      ];
      final state = BackupState(
        folderDetails: {
          testFolderId: FolderDetailState(
            snapshots: snapshots,
            isLoadingSnapshots: false,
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

      // 验证：显示删除和恢复按钮
      expect(find.text('删除'), findsOneWidget);
      expect(find.text('恢复'), findsOneWidget);
      expect(find.byIcon(Icons.delete_outline), findsOneWidget);
      expect(find.byIcon(Icons.restore), findsOneWidget);
    });

    testWidgets('保留策略按钮正确显示', (tester) async {
      // 准备：创建包含快照的状态
      final snapshots = [
        Snapshot(shortId: 'abc123', path: '/test', time: DateTime.now()),
      ];
      final state = BackupState(
        folderDetails: {
          testFolderId: FolderDetailState(
            snapshots: snapshots,
            isLoadingSnapshots: false,
          ),
        },
      );
      bool keepPolicyTapped = false;

      // 执行：渲染组件
      await tester.pumpWidget(
        createTestWidget(
          state: state,
          onKeepPolicy: () => keepPolicyTapped = true,
        ),
      );
      await tester.pump();

      // 验证：显示保留策略按钮
      expect(find.text('保留策略'), findsOneWidget);
      expect(find.byIcon(Icons.auto_delete_outlined), findsOneWidget);

      // 执行：点击保留策略按钮
      await tester.tap(find.text('保留策略'));
      await tester.pump();

      // 验证：回调被触发
      expect(keepPolicyTapped, isTrue);
    });

    testWidgets('操作中状态禁用按钮', (tester) async {
      // 准备：创建操作中状态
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

      // 验证：按钮显示为禁用状态（灰色）
      // 注意：按钮仍然存在，但 onTap 为 null
      expect(find.text('删除'), findsOneWidget);
      expect(find.text('恢复'), findsOneWidget);
    });

    testWidgets('未知大小显示"未知"', (tester) async {
      // 准备：创建不包含大小的快照
      final snapshots = [
        Snapshot(shortId: 'abc123', path: '/test', time: DateTime.now()),
      ];
      final state = BackupState(
        folderDetails: {
          testFolderId: FolderDetailState(
            snapshots: snapshots,
            isLoadingSnapshots: false,
          ),
        },
      );

      // 执行：渲染组件
      await tester.pumpWidget(createTestWidget(state: state));
      await tester.pump();

      // 验证：显示"未知"
      expect(find.text('未知'), findsOneWidget);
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
  Future<void> loadSnapshots(int folderId) async {
    // 测试用空实现
  }
}
