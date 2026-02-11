import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:whisper_client/features/backup/models/backup_folder.dart';
import 'package:whisper_client/features/backup/providers/backup_coordinator.dart';
import 'package:whisper_client/features/backup/providers/backup_state.dart';
import 'package:whisper_client/features/backup/widgets/folder_list_section.dart';

/// FolderListSection Widget 测试
///
/// 测试备份目录列表组件的各种状态渲染
/// 满足需求 3.2
void main() {
  /// 创建测试用的 Widget 包装器
  Widget createTestWidget({
    required BackupState state,
    void Function(int)? onFolderTap,
    VoidCallback? onAddFolderTap,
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
              child: FolderListSection(
                onFolderTap: onFolderTap,
                onAddFolderTap: onAddFolderTap,
              ),
            ),
          ),
        ),
      ),
    );
  }

  group('FolderListSection', () {
    testWidgets('加载中状态显示 CircularProgressIndicator', (tester) async {
      // 准备：创建加载中状态
      const state = BackupState(isLoadingFolders: true);

      // 执行：渲染组件
      await tester.pumpWidget(createTestWidget(state: state));
      await tester.pump();

      // 验证：显示加载指示器
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      // 验证：显示 Section 标题
      expect(find.text('备份目录'), findsOneWidget);
    });

    testWidgets('空状态显示空提示', (tester) async {
      // 准备：创建空列表状态
      const state = BackupState(folders: [], isLoadingFolders: false);

      // 执行：渲染组件
      await tester.pumpWidget(createTestWidget(state: state));
      await tester.pump();

      // 验证：显示空状态提示
      expect(find.text('暂无备份目录'), findsOneWidget);
      expect(find.text('点击上方"添加"按钮创建备份目录'), findsOneWidget);
      expect(find.byIcon(Icons.folder_off_outlined), findsOneWidget);
    });

    testWidgets('错误状态显示错误信息和重试按钮', (tester) async {
      // 准备：创建错误状态
      const state = BackupState(
        folders: [],
        isLoadingFolders: false,
        foldersError: '加载目录失败',
      );

      // 执行：渲染组件
      await tester.pumpWidget(createTestWidget(state: state));
      await tester.pump();

      // 验证：显示错误信息
      expect(find.text('加载目录失败'), findsOneWidget);
      // 验证：显示重试按钮
      expect(find.text('重试'), findsOneWidget);
      // 验证：显示错误图标
      expect(find.byIcon(Icons.error_outline), findsOneWidget);
    });

    testWidgets('正常状态显示目录列表', (tester) async {
      // 准备：创建包含目录的状态
      final folders = [
        BackupFolder(
          folderId: 1,
          path: '/storage/backup/photos',
          createTime: DateTime(2025, 1, 15, 10, 30),
        ),
        BackupFolder(
          folderId: 2,
          path: '/storage/backup/documents',
          createTime: DateTime(2025, 1, 16, 14, 45),
        ),
      ];
      final state = BackupState(folders: folders, isLoadingFolders: false);

      // 执行：渲染组件
      await tester.pumpWidget(createTestWidget(state: state));
      await tester.pump();

      // 验证：显示所有目录的 path 信息
      expect(find.text('/storage/backup/photos'), findsOneWidget);
      expect(find.text('/storage/backup/documents'), findsOneWidget);

      // 验证：显示所有目录的 folder_id
      expect(find.text('ID: 1'), findsOneWidget);
      expect(find.text('ID: 2'), findsOneWidget);

      // 验证：显示创建时间
      expect(find.text('2025-01-15 10:30'), findsOneWidget);
      expect(find.text('2025-01-16 14:45'), findsOneWidget);
    });

    testWidgets('添加按钮正确显示和响应点击', (tester) async {
      // 准备：创建空状态和点击回调
      const state = BackupState(folders: [], isLoadingFolders: false);
      bool addTapped = false;

      // 执行：渲染组件
      await tester.pumpWidget(
        createTestWidget(state: state, onAddFolderTap: () => addTapped = true),
      );
      await tester.pump();

      // 验证：显示添加按钮
      expect(find.text('添加'), findsOneWidget);
      expect(find.byIcon(Icons.add), findsOneWidget);

      // 执行：点击添加按钮
      await tester.tap(find.text('添加'));
      await tester.pump();

      // 验证：回调被触发
      expect(addTapped, isTrue);
    });

    testWidgets('目录项点击触发回调', (tester) async {
      // 准备：创建包含目录的状态和点击回调
      final folders = [
        BackupFolder(
          folderId: 123,
          path: '/test/path',
          createTime: DateTime.now(),
        ),
      ];
      final state = BackupState(folders: folders, isLoadingFolders: false);
      int? tappedFolderId;

      // 执行：渲染组件
      await tester.pumpWidget(
        createTestWidget(
          state: state,
          onFolderTap: (id) => tappedFolderId = id,
        ),
      );
      await tester.pump();

      // 执行：点击目录项
      await tester.tap(find.text('/test/path'));
      await tester.pump();

      // 验证：回调被触发，传入正确的 folderId
      expect(tappedFolderId, equals(123));
    });

    testWidgets('目录项显示箭头图标', (tester) async {
      // 准备：创建包含目录的状态
      final folders = [
        BackupFolder(folderId: 1, path: '/test', createTime: DateTime.now()),
      ];
      final state = BackupState(folders: folders, isLoadingFolders: false);

      // 执行：渲染组件
      await tester.pumpWidget(createTestWidget(state: state));
      await tester.pump();

      // 验证：显示箭头图标
      expect(find.byIcon(Icons.arrow_forward_ios), findsOneWidget);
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
  Future<void> loadFolders() async {
    // 测试用空实现
  }
}
