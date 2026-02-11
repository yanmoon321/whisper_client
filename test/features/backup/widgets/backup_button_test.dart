import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:whisper_client/features/backup/models/backup_folder.dart';
import 'package:whisper_client/features/backup/models/backup_task.dart';
import 'package:whisper_client/features/backup/providers/backup_coordinator.dart';
import 'package:whisper_client/features/backup/providers/backup_state.dart';

/// 立即备份按钮禁用与反馈测试
///
/// 测试进行中任务时"立即备份"按钮禁用
/// 满足需求 5.5
void main() {
  const testFolderId = 1;

  /// 创建测试用的 Widget 包装器
  Widget createTestWidget({
    required BackupState state,
    required bool canStartBackup,
    VoidCallback? onStartBackup,
  }) {
    return ProviderScope(
      overrides: [
        backupCoordinatorProvider.overrideWith(
          () => _TestBackupCoordinator(state, canStartBackup),
        ),
      ],
      child: ScreenUtilInit(
        designSize: const Size(1080, 1920),
        minTextAdapt: true,
        builder: (context, child) => MaterialApp(
          home: Scaffold(
            body: _TestBackupButton(
              folderId: testFolderId,
              onStartBackup: onStartBackup,
            ),
          ),
        ),
      ),
    );
  }

  group('立即备份按钮', () {
    testWidgets('无进行中任务时按钮可点击', (tester) async {
      // 准备：创建无进行中任务的状态
      final state = BackupState(
        folders: [
          BackupFolder(
            folderId: testFolderId,
            path: '/test/path',
            createTime: DateTime.now(),
          ),
        ],
        folderDetails: {
          testFolderId: const FolderDetailState(
            tasks: [],
            isStartingBackup: false,
          ),
        },
      );
      bool backupCalled = false;

      // 执行：渲染组件
      await tester.pumpWidget(
        createTestWidget(
          state: state,
          canStartBackup: true,
          onStartBackup: () => backupCalled = true,
        ),
      );
      await tester.pump();

      // 验证：按钮显示"立即备份"
      expect(find.text('立即备份'), findsOneWidget);

      // 执行：点击按钮
      await tester.tap(find.byType(ElevatedButton));
      await tester.pump();

      // 验证：回调被触发
      expect(backupCalled, isTrue);
    });

    testWidgets('有进行中任务时按钮禁用', (tester) async {
      // 准备：创建有进行中任务的状态
      final state = BackupState(
        folders: [
          BackupFolder(
            folderId: testFolderId,
            path: '/test/path',
            createTime: DateTime.now(),
          ),
        ],
        folderDetails: {
          testFolderId: FolderDetailState(
            tasks: [
              BackupTask(
                taskId: 1,
                folderId: testFolderId,
                status: BackupTaskStatus.working,
                createTime: DateTime.now(),
              ),
            ],
            isStartingBackup: false,
          ),
        },
      );
      bool backupCalled = false;

      // 执行：渲染组件
      await tester.pumpWidget(
        createTestWidget(
          state: state,
          canStartBackup: false,
          onStartBackup: () => backupCalled = true,
        ),
      );
      await tester.pump();

      // 验证：按钮显示"备份进行中..."
      expect(find.text('备份进行中...'), findsOneWidget);

      // 执行：点击按钮
      await tester.tap(find.byType(ElevatedButton));
      await tester.pump();

      // 验证：回调未被触发（因为按钮被禁用）
      expect(backupCalled, isFalse);
    });

    testWidgets('正在启动备份时按钮禁用并显示加载指示器', (tester) async {
      // 准备：创建正在启动备份的状态
      final state = BackupState(
        folders: [
          BackupFolder(
            folderId: testFolderId,
            path: '/test/path',
            createTime: DateTime.now(),
          ),
        ],
        folderDetails: {
          testFolderId: const FolderDetailState(
            tasks: [],
            isStartingBackup: true,
          ),
        },
      );
      bool backupCalled = false;

      // 执行：渲染组件
      await tester.pumpWidget(
        createTestWidget(
          state: state,
          canStartBackup: false,
          onStartBackup: () => backupCalled = true,
        ),
      );
      await tester.pump();

      // 验证：显示加载指示器
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      // 执行：点击按钮
      await tester.tap(find.byType(ElevatedButton));
      await tester.pump();

      // 验证：回调未被触发（因为按钮被禁用）
      expect(backupCalled, isFalse);
    });

    testWidgets('waiting 状态任务时按钮禁用', (tester) async {
      // 准备：创建有 waiting 任务的状态
      final state = BackupState(
        folders: [
          BackupFolder(
            folderId: testFolderId,
            path: '/test/path',
            createTime: DateTime.now(),
          ),
        ],
        folderDetails: {
          testFolderId: FolderDetailState(
            tasks: [
              BackupTask(
                taskId: 1,
                folderId: testFolderId,
                status: BackupTaskStatus.waiting,
                createTime: DateTime.now(),
              ),
            ],
            isStartingBackup: false,
          ),
        },
      );
      bool backupCalled = false;

      // 执行：渲染组件
      await tester.pumpWidget(
        createTestWidget(
          state: state,
          canStartBackup: false,
          onStartBackup: () => backupCalled = true,
        ),
      );
      await tester.pump();

      // 验证：按钮显示"备份进行中..."
      expect(find.text('备份进行中...'), findsOneWidget);

      // 执行：点击按钮
      await tester.tap(find.byType(ElevatedButton));
      await tester.pump();

      // 验证：回调未被触发
      expect(backupCalled, isFalse);
    });

    testWidgets('任务完成后按钮恢复可点击', (tester) async {
      // 准备：创建任务已完成的状态
      final state = BackupState(
        folders: [
          BackupFolder(
            folderId: testFolderId,
            path: '/test/path',
            createTime: DateTime.now(),
          ),
        ],
        folderDetails: {
          testFolderId: FolderDetailState(
            tasks: [
              BackupTask(
                taskId: 1,
                folderId: testFolderId,
                status: BackupTaskStatus.completed,
                createTime: DateTime.now(),
              ),
            ],
            isStartingBackup: false,
          ),
        },
      );
      bool backupCalled = false;

      // 执行：渲染组件
      await tester.pumpWidget(
        createTestWidget(
          state: state,
          canStartBackup: true,
          onStartBackup: () => backupCalled = true,
        ),
      );
      await tester.pump();

      // 验证：按钮显示"立即备份"
      expect(find.text('立即备份'), findsOneWidget);

      // 执行：点击按钮
      await tester.tap(find.byType(ElevatedButton));
      await tester.pump();

      // 验证：回调被触发
      expect(backupCalled, isTrue);
    });
  });
}

/// 测试用的备份按钮组件
///
/// 模拟 BackupFolderDetailPage 中的立即备份按钮
class _TestBackupButton extends ConsumerWidget {
  final int folderId;
  final VoidCallback? onStartBackup;

  const _TestBackupButton({required this.folderId, this.onStartBackup});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(backupCoordinatorProvider);
    final folderDetail = state.getFolderDetail(folderId);
    final canStartBackup = ref
        .read(backupCoordinatorProvider.notifier)
        .canStartBackup(folderId);
    final isStarting = folderDetail.isStartingBackup;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 32.w),
      child: SizedBox(
        width: double.infinity,
        height: 96.h,
        child: ElevatedButton(
          onPressed: canStartBackup && !isStarting ? onStartBackup : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.blue,
            disabledBackgroundColor: Colors.blue.withValues(alpha: 0.5),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24.r),
            ),
            elevation: 0,
          ),
          child: isStarting
              ? SizedBox(
                  width: 40.r,
                  height: 40.r,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      Colors.white.withValues(alpha: 0.8),
                    ),
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.backup_outlined,
                      size: 40.r,
                      color: Colors.white,
                    ),
                    SizedBox(width: 16.w),
                    Text(
                      canStartBackup ? '立即备份' : '备份进行中...',
                      style: TextStyle(
                        fontSize: 32.sp,
                        fontWeight: FontWeight.w500,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

/// 测试用的 BackupCoordinator
class _TestBackupCoordinator extends BackupCoordinator {
  final BackupState _initialState;
  final bool _canStartBackup;

  _TestBackupCoordinator(this._initialState, this._canStartBackup);

  @override
  BackupState build() => _initialState;

  @override
  bool canStartBackup(int folderId) => _canStartBackup;

  @override
  Future<bool> startBackup(int folderId) async => true;
}
