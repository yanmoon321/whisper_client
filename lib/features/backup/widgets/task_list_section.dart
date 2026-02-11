import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/theme/app_colors.dart';
import '../models/backup_task.dart';
import '../providers/backup_coordinator.dart';

/// 备份任务列表 Section 组件
///
/// 显示备份任务的 status, create_time, start_time, end_time
/// 实现状态图标和颜色区分
/// 满足需求 6.1, 6.2
class TaskListSection extends ConsumerWidget {
  /// 目录 ID
  final int folderId;

  const TaskListSection({super.key, required this.folderId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appColors = AppColors.of(context);
    final state = ref.watch(backupCoordinatorProvider);
    final folderDetail = state.getFolderDetail(folderId);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section 标题
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 32.w),
          child: Row(
            children: [
              Text(
                '备份任务',
                style: TextStyle(
                  fontSize: 28.sp,
                  fontWeight: FontWeight.w500,
                  color: appColors?.explainTextColor ?? const Color(0xFF6C737E),
                ),
              ),
              // 轮询状态指示器
              if (folderDetail.isPollingTasks) ...[
                SizedBox(width: 12.w),
                SizedBox(
                  width: 24.r,
                  height: 24.r,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      appColors?.primaryBlue ?? Colors.blue,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        SizedBox(height: 16.h),
        // 内容区域
        _buildContent(context, ref, appColors, folderDetail),
      ],
    );
  }

  /// 构建内容区域
  Widget _buildContent(
    BuildContext context,
    WidgetRef ref,
    AppColors? appColors,
    folderDetail,
  ) {
    // 加载中状态
    if (folderDetail.isLoadingTasks && folderDetail.tasks.isEmpty) {
      return _buildLoadingState(appColors);
    }

    // 错误状态
    if (folderDetail.tasksError != null && folderDetail.tasks.isEmpty) {
      return _buildErrorState(
        context,
        ref,
        appColors,
        folderDetail.tasksError!,
      );
    }

    // 空状态
    if (folderDetail.tasks.isEmpty) {
      return _buildEmptyState(appColors);
    }

    // 正常列表
    return _buildTaskList(appColors, folderDetail.tasks);
  }

  /// 构建加载中状态
  Widget _buildLoadingState(AppColors? appColors) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 32.w),
      padding: EdgeInsets.symmetric(vertical: 48.h),
      decoration: BoxDecoration(
        color: appColors?.cardBackground ?? Colors.white,
        borderRadius: BorderRadius.circular(24.r),
      ),
      child: const Center(child: CircularProgressIndicator()),
    );
  }

  /// 构建错误状态
  Widget _buildErrorState(
    BuildContext context,
    WidgetRef ref,
    AppColors? appColors,
    String error,
  ) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 32.w),
      padding: EdgeInsets.symmetric(vertical: 32.h, horizontal: 24.w),
      decoration: BoxDecoration(
        color: appColors?.cardBackground ?? Colors.white,
        borderRadius: BorderRadius.circular(24.r),
      ),
      child: Column(
        children: [
          Icon(Icons.error_outline, size: 64.r, color: Colors.red.shade400),
          SizedBox(height: 16.h),
          Text(
            error,
            style: TextStyle(
              fontSize: 28.sp,
              color: appColors?.explainTextColor ?? const Color(0xFF6C737E),
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 24.h),
          TextButton(
            onPressed: () {
              ref
                  .read(backupCoordinatorProvider.notifier)
                  .loadBackupTasks(folderId);
            },
            child: Text('重试', style: TextStyle(fontSize: 28.sp)),
          ),
        ],
      ),
    );
  }

  /// 构建空状态
  Widget _buildEmptyState(AppColors? appColors) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 32.w),
      padding: EdgeInsets.symmetric(vertical: 48.h),
      decoration: BoxDecoration(
        color: appColors?.cardBackground ?? Colors.white,
        borderRadius: BorderRadius.circular(24.r),
      ),
      child: Center(
        child: Column(
          children: [
            Icon(
              Icons.history_outlined,
              size: 64.r,
              color: appColors?.hintText ?? const Color(0xFFBBBFC4),
            ),
            SizedBox(height: 16.h),
            Text(
              '暂无备份任务',
              style: TextStyle(
                fontSize: 28.sp,
                color: appColors?.hintText ?? const Color(0xFFBBBFC4),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 构建任务列表
  ///
  /// 显示任务的 status, create_time, start_time, end_time
  /// 满足需求 6.2
  Widget _buildTaskList(AppColors? appColors, List<BackupTask> tasks) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 32.w),
      decoration: BoxDecoration(
        color: appColors?.cardBackground ?? Colors.white,
        borderRadius: BorderRadius.circular(24.r),
      ),
      child: Column(
        children: tasks.asMap().entries.map((entry) {
          final index = entry.key;
          final task = entry.value;
          final isLast = index == tasks.length - 1;
          return _TaskListItem(task: task, showDivider: !isLast);
        }).toList(),
      ),
    );
  }
}

/// 任务列表项
class _TaskListItem extends StatelessWidget {
  final BackupTask task;
  final bool showDivider;

  const _TaskListItem({required this.task, this.showDivider = true});

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 24.h),
      child: Column(
        children: [
          Row(
            children: [
              // 状态图标
              _buildStatusIcon(appColors),
              SizedBox(width: 24.w),
              // 任务信息
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 状态和时间
                    Row(
                      children: [
                        // 状态标签
                        _buildStatusTag(appColors),
                        const Spacer(),
                        // 创建时间
                        Text(
                          _formatDateTime(task.createTime),
                          style: TextStyle(
                            fontSize: 24.sp,
                            color:
                                appColors?.explainTextColor ??
                                const Color(0xFF6C737E),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 12.h),
                    // 时间详情
                    _buildTimeDetails(appColors),
                  ],
                ),
              ),
            ],
          ),
          // 分隔线
          if (showDivider) ...[
            SizedBox(height: 24.h),
            Container(
              height: 1,
              color: appColors?.dividerColor ?? const Color(0xFFE5E6EB),
            ),
          ],
        ],
      ),
    );
  }

  /// 构建状态图标
  ///
  /// 实现状态图标和颜色区分
  Widget _buildStatusIcon(AppColors? appColors) {
    IconData iconData;
    Color iconColor;

    switch (task.status) {
      case BackupTaskStatus.waiting:
        iconData = Icons.schedule_outlined;
        iconColor = Colors.orange;
        break;
      case BackupTaskStatus.working:
        iconData = Icons.sync;
        iconColor = Colors.blue;
        break;
      case BackupTaskStatus.completed:
        iconData = Icons.check_circle_outline;
        iconColor = Colors.green;
        break;
      case BackupTaskStatus.failed:
        iconData = Icons.error_outline;
        iconColor = Colors.red;
        break;
      case BackupTaskStatus.notUpdate:
        iconData = Icons.info_outline;
        iconColor = Colors.grey;
        break;
      case BackupTaskStatus.unknown:
        iconData = Icons.help_outline;
        iconColor = Colors.grey;
        break;
    }

    return Container(
      width: 64.r,
      height: 64.r,
      decoration: BoxDecoration(
        color: iconColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Icon(iconData, size: 36.r, color: iconColor),
    );
  }

  /// 构建状态标签
  Widget _buildStatusTag(AppColors? appColors) {
    Color tagColor;
    switch (task.status) {
      case BackupTaskStatus.waiting:
        tagColor = Colors.orange;
        break;
      case BackupTaskStatus.working:
        tagColor = Colors.blue;
        break;
      case BackupTaskStatus.completed:
        tagColor = Colors.green;
        break;
      case BackupTaskStatus.failed:
        tagColor = Colors.red;
        break;
      case BackupTaskStatus.notUpdate:
      case BackupTaskStatus.unknown:
        tagColor = Colors.grey;
        break;
    }

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: tagColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8.r),
      ),
      child: Text(
        task.status.displayName,
        style: TextStyle(
          fontSize: 24.sp,
          fontWeight: FontWeight.w500,
          color: tagColor,
        ),
      ),
    );
  }

  /// 构建时间详情
  Widget _buildTimeDetails(AppColors? appColors) {
    final textStyle = TextStyle(
      fontSize: 22.sp,
      color: appColors?.explainTextColor ?? const Color(0xFF6C737E),
    );

    final items = <Widget>[];

    // 开始时间
    if (task.startTime != null) {
      items.add(Text('开始: ${_formatTime(task.startTime!)}', style: textStyle));
    }

    // 结束时间
    if (task.endTime != null) {
      items.add(Text('结束: ${_formatTime(task.endTime!)}', style: textStyle));
    }

    // 错误信息
    if (task.errorMessage != null && task.errorMessage!.isNotEmpty) {
      items.add(
        Text(
          '错误: ${task.errorMessage}',
          style: textStyle.copyWith(color: Colors.red.shade400),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      );
    }

    if (items.isEmpty) {
      return const SizedBox.shrink();
    }

    return Wrap(spacing: 24.w, runSpacing: 8.h, children: items);
  }

  /// 格式化日期时间
  String _formatDateTime(DateTime dateTime) {
    final month = dateTime.month.toString().padLeft(2, '0');
    final day = dateTime.day.toString().padLeft(2, '0');
    final hour = dateTime.hour.toString().padLeft(2, '0');
    final minute = dateTime.minute.toString().padLeft(2, '0');
    return '$month-$day $hour:$minute';
  }

  /// 格式化时间
  String _formatTime(DateTime dateTime) {
    final hour = dateTime.hour.toString().padLeft(2, '0');
    final minute = dateTime.minute.toString().padLeft(2, '0');
    final second = dateTime.second.toString().padLeft(2, '0');
    return '$hour:$minute:$second';
  }
}
