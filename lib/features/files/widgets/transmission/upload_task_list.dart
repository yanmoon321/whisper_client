import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/theme/app_colors.dart';
import '../../models/transfer_task.dart';
import '../../services/transfer_manager.dart';
import 'upload_task_item.dart';

class UploadTaskList extends ConsumerWidget {
  const UploadTaskList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appColors = AppColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tasks = ref
        .watch(transferManagerProvider)
        .where((t) => t.type == TransferType.upload)
        .toList();

    debugPrint('[UploadTaskList] Rebuild with ${tasks.length} tasks');

    // 按创建时间降序排序
    tasks.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    if (tasks.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.cloud_upload_outlined,
              size: 128.r,
              color: isDark ? const Color(0xFF3B4046) : const Color(0xFFE8E8E8),
            ),
            SizedBox(height: 32.h),
            Text(
              '暂无上传任务',
              style: TextStyle(fontSize: 28.sp, color: appColors?.hintText),
            ),
          ],
        ),
      );
    }

    // 分组任务：
    // 1. 正在上传区域：包含 uploading、pending、failed 状态
    // 2. 上传成功区域：只包含 completed 状态
    final activeList = tasks
        .where(
          (t) =>
              t.status == TransferStatus.uploading ||
              t.status == TransferStatus.pending ||
              t.status == TransferStatus.failed,
        )
        .toList();
    final completedList = tasks
        .where((t) => t.status == TransferStatus.completed)
        .toList();

    return ListView(
      padding: EdgeInsets.only(bottom: 40.h),
      children: [
        // 正在上传区域（包含失败的任务）
        if (activeList.isNotEmpty) ...[
          _buildActiveHeader(context, ref, activeList),
          ...activeList.map((task) => _buildItem(ref, task)),
        ],

        // 上传成功区域
        if (completedList.isNotEmpty) ...[
          _buildCompletedHeader(context, ref, completedList.length),
          ...completedList.map((task) => _buildItem(ref, task)),
        ],
      ],
    );
  }

  /// 正在上传分组标题
  Widget _buildActiveHeader(
    BuildContext context,
    WidgetRef ref,
    List<TransferTask> activeTasks,
  ) {
    final appColors = AppColors.of(context);
    // 统计各状态数量
    final uploadingCount = activeTasks
        .where(
          (t) =>
              t.status == TransferStatus.uploading ||
              t.status == TransferStatus.pending,
        )
        .length;
    final failedCount = activeTasks
        .where((t) => t.status == TransferStatus.failed)
        .length;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 24.h),
      color: appColors?.scaffoldBackground,
      child: Row(
        children: [
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '正在上传（$uploadingCount）',
                    style: TextStyle(
                      fontSize: 28.sp,
                      fontWeight: FontWeight.w500,
                      color: appColors?.defaultTextColor,
                    ),
                  ),
                  if (failedCount > 0) ...[
                    TextSpan(
                      text: ' · ',
                      style: TextStyle(
                        fontSize: 28.sp,
                        color: appColors?.hintText,
                      ),
                    ),
                    TextSpan(
                      text: '失败（$failedCount）',
                      style: TextStyle(
                        fontSize: 28.sp,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFFFF4D4F),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          // 全部暂停按钮
          if (uploadingCount > 0)
            GestureDetector(
              onTap: () {
                // TODO: 全部暂停
              },
              child: Text(
                '全部暂停',
                style: TextStyle(
                  fontSize: 24.sp,
                  color: appColors?.primaryBlue,
                ),
              ),
            ),
          // 全部重试按钮（当有失败任务时显示）
          if (failedCount > 0) ...[
            if (uploadingCount > 0) SizedBox(width: 24.w),
            GestureDetector(
              onTap: () {
                // TODO: 全部重试
              },
              child: Text(
                '全部重试',
                style: TextStyle(
                  fontSize: 24.sp,
                  color: appColors?.primaryBlue,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// 上传成功分组标题
  Widget _buildCompletedHeader(BuildContext context, WidgetRef ref, int count) {
    final appColors = AppColors.of(context);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 24.h),
      color: appColors?.scaffoldBackground,
      child: Row(
        children: [
          Text(
            '上传成功（$count）',
            style: TextStyle(
              fontSize: 28.sp,
              fontWeight: FontWeight.w500,
              color: appColors?.defaultTextColor,
            ),
          ),
          const Spacer(),
          // 清空按钮
          GestureDetector(
            onTap: () {
              // TODO: 清空已完成任务
            },
            child: Row(
              children: [
                Icon(
                  Icons.delete_outline,
                  size: 36.r,
                  color: appColors?.hintText,
                ),
                SizedBox(width: 8.w),
                Text(
                  '清空',
                  style: TextStyle(fontSize: 24.sp, color: appColors?.hintText),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 构建任务项
  Widget _buildItem(WidgetRef ref, TransferTask task) {
    return UploadTaskItem(
      task: task,
      onCancel: () {
        ref.read(transferManagerProvider.notifier).cancelTask(task.id);
      },
      onPause: () {
        // TODO: 暂停任务
        ref.read(transferManagerProvider.notifier).cancelTask(task.id);
      },
      onResume: () {
        // TODO: 恢复任务
      },
      onRetry: () {
        // TODO: 重试任务
        // ref.read(transferManagerProvider.notifier).retryTask(task.id);
      },
    );
  }
}
