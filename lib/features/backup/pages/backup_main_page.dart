import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../providers/backup_coordinator.dart';
import '../widgets/folder_list_section.dart';
import '../widgets/repo_list_section.dart';

/// 备份模块主页面
///
/// 显示仓库列表和备份目录列表
/// 满足需求 1.1, 1.2, 1.3
class BackupMainPage extends HookConsumerWidget {
  const BackupMainPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appColors = AppColors.of(context);

    // 加载数据的回调
    Future<void> loadData() async {
      final coordinator = ref.read(backupCoordinatorProvider.notifier);
      await Future.wait([coordinator.loadRepos(), coordinator.loadFolders()]);
    }

    // 使用 useEffect 在页面初始化时加载数据
    useEffect(() {
      // 延迟加载数据，避免在 build 期间修改 provider 状态
      Future.microtask(() {
        final coordinator = ref.read(backupCoordinatorProvider.notifier);
        coordinator.loadRepos();
        coordinator.loadFolders();
      });
      return null;
    }, const []);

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
          '备份和还原',
          style: TextStyle(
            fontSize: 36.sp,
            fontWeight: FontWeight.w600,
            color: appColors?.defaultTextColor ?? const Color(0xFF1F2329),
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: loadData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: 20.h),
              // 仓库列表 Section
              const RepoListSection(),
              SizedBox(height: 32.h),
              // 目录列表 Section
              FolderListSection(
                onFolderTap: (folderId) =>
                    context.push('/backup/folder/$folderId'),
                onAddFolderTap: () => context.push('/backup/add-folder'),
              ),
              SizedBox(height: 40.h),
            ],
          ),
        ),
      ),
    );
  }
}
