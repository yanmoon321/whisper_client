import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/theme/app_colors.dart';
import '../models/backup_repo.dart';
import '../providers/backup_coordinator.dart';
import 'error_state_widget.dart';

/// 仓库列表 Section 组件
///
/// 显示远程备份仓库列表（只读）
/// 满足需求 2.1, 2.2, 2.3, 2.4
class RepoListSection extends ConsumerWidget {
  const RepoListSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appColors = AppColors.of(context);
    final state = ref.watch(backupCoordinatorProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section 标题
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 32.w),
          child: Text(
            '远程仓库',
            style: TextStyle(
              fontSize: 28.sp,
              fontWeight: FontWeight.w500,
              color: appColors?.explainTextColor ?? const Color(0xFF6C737E),
            ),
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
    if (state.isLoadingRepos) {
      return const LoadingStateWidget();
    }

    // 错误状态
    // 满足需求 2.3
    if (state.reposError != null) {
      return ErrorStateWidget(
        message: state.reposError!,
        onRetry: () {
          ref.read(backupCoordinatorProvider.notifier).loadRepos();
        },
      );
    }

    // 空状态
    if (state.repos.isEmpty) {
      return const EmptyStateWidget(
        message: '暂无远程仓库',
        icon: Icons.cloud_off_outlined,
      );
    }

    // 正常列表
    return _buildRepoList(appColors, state.repos);
  }

  /// 构建仓库列表
  ///
  /// 显示仓库的 repository 和 category
  /// 满足需求 2.2
  Widget _buildRepoList(AppColors? appColors, List<BackupRepo> repos) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 32.w),
      decoration: BoxDecoration(
        color: appColors?.cardBackground ?? Colors.white,
        borderRadius: BorderRadius.circular(24.r),
      ),
      child: Column(
        children: repos.asMap().entries.map((entry) {
          final index = entry.key;
          final repo = entry.value;
          final isLast = index == repos.length - 1;
          return _RepoListItem(repo: repo, showDivider: !isLast);
        }).toList(),
      ),
    );
  }
}

/// 仓库列表项
class _RepoListItem extends StatelessWidget {
  final BackupRepo repo;
  final bool showDivider;

  const _RepoListItem({required this.repo, this.showDivider = true});

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 24.h),
      child: Column(
        children: [
          Row(
            children: [
              // 仓库类型图标
              _buildCategoryIcon(appColors),
              SizedBox(width: 24.w),
              // 仓库信息
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 仓库标识
                    Text(
                      repo.repository,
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
                    // 仓库类型标签
                    _buildCategoryTag(appColors),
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

  /// 构建仓库类型图标
  Widget _buildCategoryIcon(AppColors? appColors) {
    IconData iconData;
    Color iconColor;

    switch (repo.category.toLowerCase()) {
      case 'b2':
        iconData = Icons.cloud_outlined;
        iconColor = Colors.blue;
        break;
      case 'sftp':
        iconData = Icons.folder_shared_outlined;
        iconColor = Colors.orange;
        break;
      case 'rest':
        iconData = Icons.api_outlined;
        iconColor = Colors.green;
        break;
      default:
        iconData = Icons.storage_outlined;
        iconColor = appColors?.explainTextColor ?? const Color(0xFF6C737E);
    }

    return Container(
      width: 80.r,
      height: 80.r,
      decoration: BoxDecoration(
        color: iconColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16.r),
      ),
      child: Icon(iconData, size: 44.r, color: iconColor),
    );
  }

  /// 构建仓库类型标签
  Widget _buildCategoryTag(AppColors? appColors) {
    Color tagColor;
    switch (repo.category.toLowerCase()) {
      case 'b2':
        tagColor = Colors.blue;
        break;
      case 'sftp':
        tagColor = Colors.orange;
        break;
      case 'rest':
        tagColor = Colors.green;
        break;
      default:
        tagColor = appColors?.explainTextColor ?? const Color(0xFF6C737E);
    }

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: tagColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8.r),
      ),
      child: Text(
        repo.category.toUpperCase(),
        style: TextStyle(
          fontSize: 22.sp,
          fontWeight: FontWeight.w500,
          color: tagColor,
        ),
      ),
    );
  }
}
