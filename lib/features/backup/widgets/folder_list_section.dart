import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/theme/app_colors.dart';
import '../models/backup_folder.dart';
import '../providers/backup_coordinator.dart';
import 'error_state_widget.dart';

/// 目录列表 Section 组件
///
/// 显示备份目录列表，支持点击跳转和添加新目录
/// 满足需求 3.1, 3.2, 3.3, 3.4, 4.1
class FolderListSection extends ConsumerWidget {
  /// 目录点击回调
  final void Function(int folderId)? onFolderTap;

  /// 添加目录按钮点击回调
  final VoidCallback? onAddFolderTap;

  const FolderListSection({super.key, this.onFolderTap, this.onAddFolderTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appColors = AppColors.of(context);
    final state = ref.watch(backupCoordinatorProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section 标题和添加按钮
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 32.w),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '备份目录',
                style: TextStyle(
                  fontSize: 28.sp,
                  fontWeight: FontWeight.w500,
                  color: appColors?.explainTextColor ?? const Color(0xFF6C737E),
                ),
              ),
              // 添加备份目录按钮
              // 满足需求 4.1
              if (onAddFolderTap != null)
                GestureDetector(
                  onTap: onAddFolderTap,
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 20.w,
                      vertical: 8.h,
                    ),
                    decoration: BoxDecoration(
                      color: (appColors?.primaryBlue ?? Colors.blue).withValues(
                        alpha: 0.1,
                      ),
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.add,
                          size: 32.r,
                          color: appColors?.primaryBlue ?? Colors.blue,
                        ),
                        SizedBox(width: 8.w),
                        Text(
                          '添加',
                          style: TextStyle(
                            fontSize: 26.sp,
                            fontWeight: FontWeight.w500,
                            color: appColors?.primaryBlue ?? Colors.blue,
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
        _buildContent(context, ref, appColors, state),
      ],
    );
  }

  /// 构建内容区域
  Widget _buildContent(
    BuildContext context,
    WidgetRef ref,
    AppColors? appColors,
    state,
  ) {
    // 加载中状态
    if (state.isLoadingFolders) {
      return const LoadingStateWidget();
    }

    // 错误状态
    // 满足需求 3.4
    if (state.foldersError != null) {
      return ErrorStateWidget(
        message: state.foldersError!,
        onRetry: () {
          ref.read(backupCoordinatorProvider.notifier).loadFolders();
        },
      );
    }

    // 空状态
    if (state.folders.isEmpty) {
      return const EmptyStateWidget(
        message: '暂无备份目录',
        subMessage: '点击上方"添加"按钮创建备份目录',
        icon: Icons.folder_off_outlined,
      );
    }

    // 正常列表
    return _buildFolderList(appColors, state.folders);
  }

  /// 构建目录列表
  ///
  /// 显示目录的 folder_id, path, create_time
  /// 满足需求 3.2
  Widget _buildFolderList(AppColors? appColors, List<BackupFolder> folders) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 32.w),
      decoration: BoxDecoration(
        color: appColors?.cardBackground ?? Colors.white,
        borderRadius: BorderRadius.circular(24.r),
      ),
      child: Column(
        children: folders.asMap().entries.map((entry) {
          final index = entry.key;
          final folder = entry.value;
          final isLast = index == folders.length - 1;
          return _FolderListItem(
            folder: folder,
            showDivider: !isLast,
            onTap: onFolderTap != null
                ? () => onFolderTap!(folder.folderId)
                : null,
          );
        }).toList(),
      ),
    );
  }
}

/// 目录列表项
class _FolderListItem extends StatelessWidget {
  final BackupFolder folder;
  final bool showDivider;
  final VoidCallback? onTap;

  const _FolderListItem({
    required this.folder,
    this.showDivider = true,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    return InkWell(
      onTap: onTap,
      borderRadius: showDivider ? null : BorderRadius.circular(24.r),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 24.h),
        child: Column(
          children: [
            Row(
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
                              appColors?.defaultTextColor ??
                              const Color(0xFF1F2329),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      SizedBox(height: 8.h),
                      // 创建时间和 ID
                      Row(
                        children: [
                          Text(
                            'ID: ${folder.folderId}',
                            style: TextStyle(
                              fontSize: 24.sp,
                              color:
                                  appColors?.explainTextColor ??
                                  const Color(0xFF6C737E),
                            ),
                          ),
                          SizedBox(width: 24.w),
                          Text(
                            _formatDateTime(folder.createTime),
                            style: TextStyle(
                              fontSize: 24.sp,
                              color:
                                  appColors?.explainTextColor ??
                                  const Color(0xFF6C737E),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // 箭头
                Icon(
                  Icons.arrow_forward_ios,
                  size: 32.r,
                  color: appColors?.explainTextColor ?? const Color(0xFF6C737E),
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
