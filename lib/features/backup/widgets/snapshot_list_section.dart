import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/theme/app_colors.dart';
import '../models/snapshot.dart';
import '../providers/backup_coordinator.dart';
import 'error_state_widget.dart';

/// 快照列表 Section 组件
///
/// 显示快照的 time, path, short_id, bytes_size
/// 每个快照提供"删除"和"恢复"操作按钮
/// 满足需求 7.1, 7.2, 7.3, 8.1, 10.1
class SnapshotListSection extends ConsumerWidget {
  /// 目录 ID
  final int folderId;

  /// 删除快照回调
  final Future<void> Function(String shortId)? onRemove;

  /// 恢复快照回调
  final Future<void> Function(String shortId)? onRestore;

  /// 保留策略回调
  final VoidCallback? onKeepPolicy;

  const SnapshotListSection({
    super.key,
    required this.folderId,
    this.onRemove,
    this.onRestore,
    this.onKeepPolicy,
  });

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
                '快照列表',
                style: TextStyle(
                  fontSize: 28.sp,
                  fontWeight: FontWeight.w500,
                  color: appColors?.explainTextColor ?? const Color(0xFF6C737E),
                ),
              ),
              SizedBox(width: 12.w),
              // 快照数量
              if (folderDetail.snapshots.isNotEmpty)
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.w,
                    vertical: 4.h,
                  ),
                  decoration: BoxDecoration(
                    color: (appColors?.primaryBlue ?? Colors.blue).withValues(
                      alpha: 0.1,
                    ),
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                  child: Text(
                    '${folderDetail.snapshots.length}',
                    style: TextStyle(
                      fontSize: 22.sp,
                      fontWeight: FontWeight.w500,
                      color: appColors?.primaryBlue ?? Colors.blue,
                    ),
                  ),
                ),
              const Spacer(),
              // 保留策略按钮
              // 满足需求 9.1
              if (folderDetail.snapshots.isNotEmpty && onKeepPolicy != null)
                GestureDetector(
                  onTap: folderDetail.isApplyingKeepPolicy
                      ? null
                      : onKeepPolicy,
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 16.w,
                      vertical: 8.h,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.orange.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.auto_delete_outlined,
                          size: 28.r,
                          color: folderDetail.isApplyingKeepPolicy
                              ? Colors.grey
                              : Colors.orange,
                        ),
                        SizedBox(width: 8.w),
                        Text(
                          '保留策略',
                          style: TextStyle(
                            fontSize: 24.sp,
                            fontWeight: FontWeight.w500,
                            color: folderDetail.isApplyingKeepPolicy
                                ? Colors.grey
                                : Colors.orange,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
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
    if (folderDetail.isLoadingSnapshots && folderDetail.snapshots.isEmpty) {
      return const LoadingStateWidget();
    }

    // 错误状态
    // 满足需求 7.4
    if (folderDetail.snapshotsError != null && folderDetail.snapshots.isEmpty) {
      return ErrorStateWidget(
        message: folderDetail.snapshotsError!,
        onRetry: () {
          ref.read(backupCoordinatorProvider.notifier).loadSnapshots(folderId);
        },
      );
    }

    // 空状态
    if (folderDetail.snapshots.isEmpty) {
      return const EmptyStateWidget(
        message: '暂无快照',
        subMessage: '执行备份后将生成快照',
        icon: Icons.photo_library_outlined,
      );
    }

    // 正常列表
    return _buildSnapshotList(context, appColors, folderDetail);
  }

  /// 构建快照列表
  ///
  /// 显示快照的 time, path, short_id, bytes_size
  /// 满足需求 7.2
  Widget _buildSnapshotList(
    BuildContext context,
    AppColors? appColors,
    folderDetail,
  ) {
    final snapshots = folderDetail.snapshots as List<Snapshot>;
    final isOperating =
        folderDetail.isRemovingSnapshot || folderDetail.isRestoring;

    return Container(
      margin: EdgeInsets.symmetric(horizontal: 32.w),
      decoration: BoxDecoration(
        color: appColors?.cardBackground ?? Colors.white,
        borderRadius: BorderRadius.circular(24.r),
      ),
      child: Column(
        children: snapshots.asMap().entries.map((entry) {
          final index = entry.key;
          final snapshot = entry.value;
          final isLast = index == snapshots.length - 1;
          return _SnapshotListItem(
            snapshot: snapshot,
            showDivider: !isLast,
            isOperating: isOperating,
            onRemove: onRemove != null
                ? () => _showRemoveConfirmDialog(context, snapshot)
                : null,
            onRestore: onRestore != null
                ? () => _showRestoreConfirmDialog(context, snapshot)
                : null,
          );
        }).toList(),
      ),
    );
  }

  /// 显示删除确认对话框
  ///
  /// 满足需求 8.1
  void _showRemoveConfirmDialog(BuildContext context, Snapshot snapshot) {
    final appColors = AppColors.of(context);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          '删除快照',
          style: TextStyle(
            fontSize: 32.sp,
            fontWeight: FontWeight.w600,
            color: appColors?.defaultTextColor ?? const Color(0xFF1F2329),
          ),
        ),
        content: Text(
          '确定要删除快照 ${snapshot.shortId} 吗？\n此操作不可撤销。',
          style: TextStyle(
            fontSize: 28.sp,
            color: appColors?.explainTextColor ?? const Color(0xFF6C737E),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              '取消',
              style: TextStyle(
                fontSize: 28.sp,
                color: appColors?.explainTextColor ?? const Color(0xFF6C737E),
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              onRemove?.call(snapshot.shortId);
            },
            child: Text(
              '删除',
              style: TextStyle(fontSize: 28.sp, color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }

  /// 显示恢复确认对话框
  ///
  /// 满足需求 10.1
  void _showRestoreConfirmDialog(BuildContext context, Snapshot snapshot) {
    final appColors = AppColors.of(context);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          '恢复快照',
          style: TextStyle(
            fontSize: 32.sp,
            fontWeight: FontWeight.w600,
            color: appColors?.defaultTextColor ?? const Color(0xFF1F2329),
          ),
        ),
        content: Text(
          '确定要从快照 ${snapshot.shortId} 恢复吗？\n'
          '快照时间: ${_formatDateTime(snapshot.time)}',
          style: TextStyle(
            fontSize: 28.sp,
            color: appColors?.explainTextColor ?? const Color(0xFF6C737E),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              '取消',
              style: TextStyle(
                fontSize: 28.sp,
                color: appColors?.explainTextColor ?? const Color(0xFF6C737E),
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              onRestore?.call(snapshot.shortId);
            },
            child: Text(
              '恢复',
              style: TextStyle(
                fontSize: 28.sp,
                color: appColors?.primaryBlue ?? Colors.blue,
              ),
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

/// 快照列表项
class _SnapshotListItem extends StatelessWidget {
  final Snapshot snapshot;
  final bool showDivider;
  final bool isOperating;
  final VoidCallback? onRemove;
  final VoidCallback? onRestore;

  const _SnapshotListItem({
    required this.snapshot,
    this.showDivider = true,
    this.isOperating = false,
    this.onRemove,
    this.onRestore,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 24.h),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 快照图标
              Container(
                width: 64.r,
                height: 64.r,
                decoration: BoxDecoration(
                  color: Colors.purple.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Icon(
                  Icons.camera_alt_outlined,
                  size: 36.r,
                  color: Colors.purple,
                ),
              ),
              SizedBox(width: 24.w),
              // 快照信息
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 快照 ID 和时间
                    Row(
                      children: [
                        // 快照 ID
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 12.w,
                            vertical: 4.h,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.purple.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8.r),
                          ),
                          child: Text(
                            snapshot.shortId,
                            style: TextStyle(
                              fontSize: 22.sp,
                              fontWeight: FontWeight.w500,
                              color: Colors.purple,
                              fontFamily: 'monospace',
                            ),
                          ),
                        ),
                        const Spacer(),
                        // 快照大小
                        Text(
                          snapshot.formattedSize,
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
                    // 快照时间
                    Row(
                      children: [
                        Icon(
                          Icons.access_time,
                          size: 28.r,
                          color:
                              appColors?.explainTextColor ??
                              const Color(0xFF6C737E),
                        ),
                        SizedBox(width: 8.w),
                        Text(
                          _formatDateTime(snapshot.time),
                          style: TextStyle(
                            fontSize: 24.sp,
                            color:
                                appColors?.explainTextColor ??
                                const Color(0xFF6C737E),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 8.h),
                    // 快照路径
                    Text(
                      snapshot.path,
                      style: TextStyle(
                        fontSize: 22.sp,
                        color: appColors?.hintText ?? const Color(0xFFBBBFC4),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: 16.h),
                    // 操作按钮
                    // 满足需求 8.1, 10.1
                    Row(
                      children: [
                        // 恢复按钮
                        if (onRestore != null)
                          _buildActionButton(
                            context,
                            icon: Icons.restore,
                            label: '恢复',
                            color: appColors?.primaryBlue ?? Colors.blue,
                            onTap: isOperating ? null : onRestore,
                          ),
                        if (onRestore != null && onRemove != null)
                          SizedBox(width: 24.w),
                        // 删除按钮
                        if (onRemove != null)
                          _buildActionButton(
                            context,
                            icon: Icons.delete_outline,
                            label: '删除',
                            color: Colors.red,
                            onTap: isOperating ? null : onRemove,
                          ),
                      ],
                    ),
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

  /// 构建操作按钮
  Widget _buildActionButton(
    BuildContext context, {
    required IconData icon,
    required String label,
    required Color color,
    VoidCallback? onTap,
  }) {
    final isDisabled = onTap == null;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 10.h),
        decoration: BoxDecoration(
          color: isDisabled
              ? Colors.grey.withValues(alpha: 0.1)
              : color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12.r),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 28.r, color: isDisabled ? Colors.grey : color),
            SizedBox(width: 8.w),
            Text(
              label,
              style: TextStyle(
                fontSize: 24.sp,
                fontWeight: FontWeight.w500,
                color: isDisabled ? Colors.grey : color,
              ),
            ),
          ],
        ),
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
