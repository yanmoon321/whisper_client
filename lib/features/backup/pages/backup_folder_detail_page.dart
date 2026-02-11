import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../../core/services/toast/app_toast.dart';
import '../../../core/theme/app_colors.dart';
import '../models/backup_folder.dart';
import '../providers/backup_coordinator.dart';
import '../widgets/keep_policy_sheet.dart';
import '../widgets/restore_task_list_section.dart';
import '../widgets/snapshot_list_section.dart';
import '../widgets/task_list_section.dart';

/// 备份目录详情页面
///
/// 显示备份任务列表、快照列表、恢复任务列表
/// 提供立即备份功能
/// 满足需求 5.1, 6.1, 7.1, 10.1
class BackupFolderDetailPage extends HookConsumerWidget {
  /// 目录 ID
  final int folderId;

  const BackupFolderDetailPage({super.key, required this.folderId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appColors = AppColors.of(context);
    final state = ref.watch(backupCoordinatorProvider);
    final folderDetail = state.getFolderDetail(folderId);

    // 获取当前目录信息
    final folder = useMemoized(() {
      try {
        return state.folders.firstWhere((f) => f.folderId == folderId);
      } catch (_) {
        return null;
      }
    }, [state.folders, folderId]);

    // 使用 useEffect 管理生命周期
    useEffect(() {
      final coordinator = ref.read(backupCoordinatorProvider.notifier);

      // 延迟加载数据，避免在 build 期间修改 provider 状态
      Future.microtask(() {
        coordinator.loadBackupTasks(folderId);
        coordinator.loadSnapshots(folderId);
        coordinator.loadRestoreTasks(folderId);
      });

      // 返回清理函数，在 dispose 时调用
      return () => coordinator.stopPollingForFolder(folderId);
    }, [folderId]);

    // 加载数据的回调（用于下拉刷新）
    Future<void> loadData() async {
      final coordinator = ref.read(backupCoordinatorProvider.notifier);
      await Future.wait([
        coordinator.loadBackupTasks(folderId),
        coordinator.loadSnapshots(folderId),
        coordinator.loadRestoreTasks(folderId),
      ]);
    }

    return Scaffold(
      backgroundColor: appColors?.scaffoldBackground ?? Colors.white,
      appBar: AppBar(
        backgroundColor: appColors?.scaffoldBackground ?? Colors.white,
        elevation: 0,
        leading: IconButton(
          padding: EdgeInsets.zero,
          iconSize: 46.r,
          icon: Icon(
            Icons.arrow_back_ios_new,
            color: appColors?.defaultTextColor ?? const Color(0xFF1F2329),
            size: 46.r,
          ),
          onPressed: () => context.pop(),
        ),
        centerTitle: true,
        title: Text(
          '目录详情',
          style: TextStyle(
            fontSize: 36.sp,
            fontWeight: FontWeight.w600,
            color: appColors?.defaultTextColor ?? const Color(0xFF1F2329),
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(
              Icons.more_horiz,
              color: appColors?.defaultTextColor ?? const Color(0xFF1F2329),
              size: 46.r,
            ),
            onPressed: () => _showMoreOptionsSheet(
              context,
              ref,
              folderId,
              folder?.path ?? '',
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: loadData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: 20.h),
              // 目录信息卡片
              if (folder != null)
                _FolderInfoCard(appColors: appColors, folder: folder),
              SizedBox(height: 24.h),
              // 立即备份按钮
              // 满足需求 5.1
              _BackupButton(
                appColors: appColors,
                folderId: folderId,
                folderDetail: folderDetail,
              ),
              SizedBox(height: 32.h),
              // 备份任务列表
              // 满足需求 6.1
              TaskListSection(folderId: folderId),
              SizedBox(height: 32.h),
              // 快照列表
              // 满足需求 7.1
              SnapshotListSection(
                folderId: folderId,
                onRemove: (shortId) =>
                    _onRemoveSnapshot(ref, folderId, shortId),
                onRestore: (shortId) =>
                    _onRestoreSnapshot(ref, folderId, shortId),
                onKeepPolicy: () => _onShowKeepPolicySheet(context, folderId),
              ),
              SizedBox(height: 32.h),
              // 恢复任务列表
              // 满足需求 10.1
              RestoreTaskListSection(folderId: folderId),
              SizedBox(height: 40.h),
            ],
          ),
        ),
      ),
    );
  }

  /// 删除快照回调
  ///
  /// 成功后显示成功反馈
  /// 满足需求 8.1, 8.3
  Future<void> _onRemoveSnapshot(
    WidgetRef ref,
    int folderId,
    String shortId,
  ) async {
    final coordinator = ref.read(backupCoordinatorProvider.notifier);
    final success = await coordinator.removeSnapshot(folderId, shortId);
    if (success) {
      AppToast.success('快照删除成功');
    }
  }

  /// 恢复快照回调
  ///
  /// 成功后开始轮询恢复任务状态
  /// 满足需求 10.1, 10.2
  Future<void> _onRestoreSnapshot(
    WidgetRef ref,
    int folderId,
    String shortId,
  ) async {
    final coordinator = ref.read(backupCoordinatorProvider.notifier);
    final success = await coordinator.restoreSnapshot(folderId, shortId);
    if (success) {
      AppToast.success('恢复任务已启动');
    }
  }

  /// 显示保留策略底部弹窗
  ///
  /// 满足需求 9.1
  void _onShowKeepPolicySheet(BuildContext context, int folderId) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => KeepPolicySheet(folderId: folderId),
    );
  }

  /// 显示更多操作底部弹窗
  void _showMoreOptionsSheet(
    BuildContext context,
    WidgetRef ref,
    int folderId,
    String folderPath,
  ) {
    final appColors = AppColors.of(context);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Container(
        decoration: BoxDecoration(
          color: appColors?.scaffoldBackground ?? Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 拖动指示器
              Container(
                margin: EdgeInsets.only(top: 12.h),
                width: 80.w,
                height: 8.h,
                decoration: BoxDecoration(
                  color: appColors?.dividerColor ?? const Color(0xFFE5E6EB),
                  borderRadius: BorderRadius.circular(4.r),
                ),
              ),
              SizedBox(height: 16.h),
              // 删除目录选项
              ListTile(
                leading: Icon(
                  Icons.delete_outline,
                  size: 48.r,
                  color: Colors.red,
                ),
                title: Text(
                  '删除目录',
                  style: TextStyle(fontSize: 30.sp, color: Colors.red),
                ),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _onDeleteFolder(context, ref, folderId, folderPath);
                },
              ),
              SizedBox(height: 16.h),
            ],
          ),
        ),
      ),
    );
  }

  /// 删除目录回调
  ///
  /// 显示确认底部弹窗，确认后删除并返回上一页
  Future<void> _onDeleteFolder(
    BuildContext context,
    WidgetRef ref,
    int folderId,
    String folderPath,
  ) async {
    final appColors = AppColors.of(context);

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Container(
        decoration: BoxDecoration(
          color: appColors?.scaffoldBackground ?? Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
        ),
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.all(32.r),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // 拖动指示器
                Container(
                  width: 80.w,
                  height: 8.h,
                  decoration: BoxDecoration(
                    color: appColors?.dividerColor ?? const Color(0xFFE5E6EB),
                    borderRadius: BorderRadius.circular(4.r),
                  ),
                ),
                SizedBox(height: 32.h),
                // 标题
                Text(
                  '删除备份目录',
                  style: TextStyle(
                    fontSize: 36.sp,
                    fontWeight: FontWeight.w600,
                    color:
                        appColors?.defaultTextColor ?? const Color(0xFF1F2329),
                  ),
                ),
                SizedBox(height: 16.h),
                // 提示内容
                Text(
                  '确定要删除备份目录 "$folderPath" 吗？\n此操作不会删除远程仓库中的快照数据。',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 28.sp,
                    color:
                        appColors?.explainTextColor ?? const Color(0xFF6C737E),
                  ),
                ),
                SizedBox(height: 32.h),
                // 按钮
                Row(
                  children: [
                    // 取消按钮
                    Expanded(
                      child: SizedBox(
                        height: 96.h,
                        child: OutlinedButton(
                          onPressed: () =>
                              Navigator.of(sheetContext).pop(false),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(
                              color:
                                  appColors?.dividerColor ??
                                  const Color(0xFFE5E6EB),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24.r),
                            ),
                          ),
                          child: Text(
                            '取消',
                            style: TextStyle(
                              fontSize: 30.sp,
                              fontWeight: FontWeight.w500,
                              color:
                                  appColors?.explainTextColor ??
                                  const Color(0xFF6C737E),
                            ),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 24.w),
                    // 删除按钮
                    Expanded(
                      child: SizedBox(
                        height: 96.h,
                        child: ElevatedButton(
                          onPressed: () => Navigator.of(sheetContext).pop(true),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24.r),
                            ),
                            elevation: 0,
                          ),
                          child: Text(
                            '删除',
                            style: TextStyle(
                              fontSize: 30.sp,
                              fontWeight: FontWeight.w500,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (confirmed == true) {
      final coordinator = ref.read(backupCoordinatorProvider.notifier);
      final success = await coordinator.removeFolder(folderId);
      if (success && context.mounted) {
        AppToast.success('删除成功');
        context.pop();
      }
    }
  }
}

/// 目录信息卡片组件
class _FolderInfoCard extends StatelessWidget {
  final AppColors? appColors;
  final BackupFolder folder;

  const _FolderInfoCard({required this.appColors, required this.folder});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 32.w),
      padding: EdgeInsets.all(24.r),
      decoration: BoxDecoration(
        color: appColors?.cardBackground ?? Colors.white,
        borderRadius: BorderRadius.circular(24.r),
      ),
      child: Row(
        children: [
          // 文件夹图标
          Container(
            width: 80.r,
            height: 80.r,
            decoration: BoxDecoration(
              color: Colors.amber.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16.r),
            ),
            child: Icon(
              Icons.folder_outlined,
              size: 44.r,
              color: Colors.amber.shade700,
            ),
          ),
          SizedBox(width: 24.w),
          // 目录信息
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 目录路径
                Text(
                  folder.path,
                  style: TextStyle(
                    fontSize: 30.sp,
                    fontWeight: FontWeight.w500,
                    color:
                        appColors?.defaultTextColor ?? const Color(0xFF1F2329),
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                SizedBox(height: 8.h),
                // 创建时间
                Text(
                  '创建于 ${_formatDateTime(folder.createTime)}',
                  style: TextStyle(
                    fontSize: 24.sp,
                    color:
                        appColors?.explainTextColor ?? const Color(0xFF6C737E),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 格式化日期时间
  String _formatDateTime(DateTime dateTime) {
    final year = dateTime.year;
    final month = dateTime.month.toString().padLeft(2, '0');
    final day = dateTime.day.toString().padLeft(2, '0');
    final hour = dateTime.hour.toString().padLeft(2, '0');
    final minute = dateTime.minute.toString().padLeft(2, '0');
    return '$year-$month-$day $hour:$minute';
  }
}

/// 立即备份按钮组件
class _BackupButton extends ConsumerWidget {
  final AppColors? appColors;
  final int folderId;
  final dynamic folderDetail;

  const _BackupButton({
    required this.appColors,
    required this.folderId,
    required this.folderDetail,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
          onPressed: canStartBackup && !isStarting
              ? () => _onStartBackup(ref)
              : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: appColors?.primaryBlue ?? Colors.blue,
            disabledBackgroundColor: (appColors?.primaryBlue ?? Colors.blue)
                .withValues(alpha: 0.5),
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

  /// 立即备份按钮点击回调
  ///
  /// 满足需求 5.2, 5.3, 5.4
  Future<void> _onStartBackup(WidgetRef ref) async {
    final coordinator = ref.read(backupCoordinatorProvider.notifier);
    await coordinator.startBackup(folderId);
  }
}
