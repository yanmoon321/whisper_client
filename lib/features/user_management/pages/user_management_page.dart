/// 用户管理主页面
///
/// 显示用户列表和用户组列表（超级管理员可见）
/// 支持搜索、新增用户/用户组功能
///
/// Requirements: 1.1, 1.2, 1.3
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/common/add_card.dart';
import '../models/user_group_model.dart';
import '../models/user_model.dart';
import '../providers/user_management_provider.dart';
import '../providers/user_management_state.dart';
import '../widgets/user_group_list_item.dart';
import '../widgets/user_list_item.dart';

/// 用户管理主页面
///
/// 满足需求 1.1:
/// - 显示导航栏（返回、标题、搜索、加号按钮）
/// - 根据 isSuperuser 显示/隐藏加号按钮
///
/// 满足需求 1.2, 1.3:
/// - 超级管理员显示"用户"和"用户组"两个 Tab
/// - 普通用户只显示"用户" Tab
class UserManagementPage extends ConsumerStatefulWidget {
  const UserManagementPage({super.key});

  @override
  ConsumerState<UserManagementPage> createState() => _UserManagementPageState();
}

class _UserManagementPageState extends ConsumerState<UserManagementPage>
    with SingleTickerProviderStateMixin {
  /// Tab 控制器
  TabController? _tabController;

  @override
  void initState() {
    super.initState();
    // 延迟加载数据，避免在 build 过程中修改 provider
    Future.microtask(() => _loadData());
  }

  @override
  void dispose() {
    _tabController?.dispose();
    super.dispose();
  }

  /// 初始化 Tab 控制器
  ///
  /// 根据用户角色决定 Tab 数量：
  /// - 超级管理员：2 个 Tab（用户、用户组）
  /// - 普通用户：1 个 Tab（用户）
  ///
  /// 满足需求 1.2, 1.3
  void _initTabController(bool isSuperuser) {
    final tabCount = isSuperuser ? 2 : 1;

    // 如果 Tab 数量没变，不需要重新创建
    if (_tabController != null && _tabController!.length == tabCount) {
      return;
    }

    // 释放旧的控制器
    _tabController?.dispose();

    // 创建新的控制器
    _tabController = TabController(length: tabCount, vsync: this);

    // 监听 Tab 切换
    _tabController!.addListener(_onTabChanged);
  }

  /// Tab 切换回调
  ///
  /// 满足需求 1.2, 1.3
  void _onTabChanged() {
    if (!_tabController!.indexIsChanging) {
      ref
          .read(userManagementProvider.notifier)
          .setTabIndex(_tabController!.index);
    }
  }

  /// 加载用户和用户组数据
  Future<void> _loadData() async {
    await ref.read(userManagementProvider.notifier).loadAll();
  }

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final authState = ref.watch(authProvider);
    final userManagementState = ref.watch(userManagementProvider);
    final isSuperuser = authState.isSuperuser;

    // 初始化 Tab 控制器
    _initTabController(isSuperuser);

    return Scaffold(
      backgroundColor: appColors?.scaffoldBackground,
      appBar: AppBar(
        backgroundColor: appColors?.scaffoldBackground,
        elevation: 0,
        leading: IconButton(
          padding: EdgeInsets.zero,
          iconSize: 46.r,
          icon: Icon(
            Icons.arrow_back_ios_new,
            size: 46.r,
            color: appColors?.defaultTextColor,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          '用户管理',
          style: TextStyle(
            fontSize: 36.sp,
            fontWeight: FontWeight.w600,
            color: appColors?.defaultTextColor,
          ),
        ),
        centerTitle: true,
        actions: [
          // 搜索按钮
          IconButton(
            icon: SvgPicture.asset(
              'assets/icons/search_icon.svg',
              width: 44.r,
              height: 44.r,
              colorFilter: ColorFilter.mode(
                appColors?.defaultTextColor ?? Colors.black,
                BlendMode.srcIn,
              ),
            ),
            onPressed: _onSearchTap,
          ),
          // 加号按钮（仅超级管理员可见）
          // 满足需求 1.1: 根据 isSuperuser 显示/隐藏加号按钮
          if (isSuperuser)
            IconButton(
              icon: SvgPicture.asset(
                'assets/icons/add_circle_icon.svg',
                width: 48.r,
                height: 48.r,
                colorFilter: ColorFilter.mode(
                  appColors?.defaultTextColor ?? Colors.black,
                  BlendMode.srcIn,
                ),
              ),
              onPressed: _onAddTap,
            ),
          SizedBox(width: 8.w),
        ],
        // Tab 栏
        // 满足需求 1.2, 1.3
        bottom: _tabController != null
            ? PreferredSize(
                preferredSize: Size.fromHeight(80.h),
                child: _buildTabBar(context, appColors, isSuperuser),
              )
            : null,
      ),
      body: _buildBody(context, appColors, userManagementState, isSuperuser),
    );
  }

  /// 构建 Tab 栏
  ///
  /// 满足需求 1.2: 超级管理员显示"用户"和"用户组"两个 Tab
  /// 满足需求 1.3: 普通用户只显示"用户" Tab
  Widget _buildTabBar(
    BuildContext context,
    AppColors? appColors,
    bool isSuperuser,
  ) {
    final tabs = <Widget>[
      Tab(
        child: Text('用户', style: TextStyle(fontSize: 28.sp)),
      ),
    ];

    // 超级管理员显示用户组 Tab
    // 满足需求 1.2
    if (isSuperuser) {
      tabs.add(
        Tab(
          child: Text('用户组', style: TextStyle(fontSize: 28.sp)),
        ),
      );
    }

    return TabBar(
      controller: _tabController,
      isScrollable: true,
      tabAlignment: TabAlignment.center,
      labelColor: appColors?.defaultTextColor,
      unselectedLabelColor: appColors?.explainTextColor,
      indicator: UnderlineTabIndicator(
        borderSide: BorderSide(
          width: 6.h,
          color: appColors?.defaultTextColor ?? Colors.black,
        ),
        borderRadius: BorderRadius.circular(3.r),
        insets: EdgeInsets.only(left: -3.w, right: -3.w, bottom: 12.h),
      ),
      indicatorSize: TabBarIndicatorSize.label,
      labelPadding: EdgeInsets.symmetric(horizontal: 60.w),
      dividerColor: Colors.transparent,
      tabs: tabs,
    );
  }

  /// 构建页面主体
  Widget _buildBody(
    BuildContext context,
    AppColors? appColors,
    UserManagementState state,
    bool isSuperuser,
  ) {
    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.hasError) {
      return _buildErrorState(context, appColors, state.error!);
    }

    // 使用 TabBarView 显示不同 Tab 的内容
    // 满足需求 1.2, 1.3
    if (_tabController == null) {
      return const SizedBox.shrink();
    }

    final tabViews = <Widget>[
      // 用户列表 Tab
      _buildUserListTab(context, appColors, state),
    ];

    // 超级管理员显示用户组 Tab
    if (isSuperuser) {
      tabViews.add(_buildGroupListTab(context, appColors, state));
    }

    return TabBarView(controller: _tabController, children: tabViews);
  }

  /// 构建用户列表 Tab 内容
  Widget _buildUserListTab(
    BuildContext context,
    AppColors? appColors,
    UserManagementState state,
  ) {
    if (state.users.isEmpty) {
      return _buildEmptyState(context, appColors, '暂无用户', Icons.people_outline);
    }

    return _buildUserList(context, appColors, state);
  }

  /// 构建用户组列表 Tab 内容
  ///
  /// 满足需求 1.2: 超级管理员可见用户组 Tab
  Widget _buildGroupListTab(
    BuildContext context,
    AppColors? appColors,
    UserManagementState state,
  ) {
    if (state.groups.isEmpty) {
      return _buildEmptyState(
        context,
        appColors,
        '暂无用户组',
        Icons.group_outlined,
      );
    }

    return _buildGroupList(context, appColors, state);
  }

  /// 构建用户组列表
  Widget _buildGroupList(
    BuildContext context,
    AppColors? appColors,
    UserManagementState state,
  ) {
    return RefreshIndicator(
      onRefresh: () => ref.read(userManagementProvider.notifier).loadGroups(),
      child: ListView.builder(
        padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 16.h),
        itemCount: state.groups.length,
        itemBuilder: (context, index) {
          final group = state.groups[index];
          return UserGroupListItem(
            group: group,
            isSuperuser: ref.read(authProvider).isSuperuser,
            onTap: () => _onGroupTap(group),
          );
        },
      ),
    );
  }

  /// 用户组点击回调
  ///
  /// 满足需求 5.4: 超级管理员点击用户组可进入详情
  void _onGroupTap(UserGroupModel group) {
    // TODO: 导航到用户组详情页
    debugPrint('[UserManagementPage] 点击用户组: ${group.name}');
  }

  /// 构建用户列表
  ///
  /// 满足需求 1.4: 显示用户数量、头像、用户名、角色标签、权限标签、状态
  /// 满足需求 1.5: 超级管理员点击可进入详情
  /// 满足需求 1.6: 普通用户点击无响应
  Widget _buildUserList(
    BuildContext context,
    AppColors? appColors,
    UserManagementState state,
  ) {
    final isSuperuser = ref.read(authProvider).isSuperuser;

    return RefreshIndicator(
      onRefresh: _loadData,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 用户数量显示
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 16.h),
            child: Text(
              '用户（${state.users.length}）',
              style: TextStyle(
                fontSize: 24.sp,
                color: appColors?.explainTextColor,
              ),
            ),
          ),
          // 用户列表
          Expanded(
            child: ListView.builder(
              padding: EdgeInsets.symmetric(horizontal: 32.w),
              itemCount: state.users.length,
              itemBuilder: (context, index) {
                final user = state.users[index];
                return UserListItem(
                  user: user,
                  isSuperuser: isSuperuser,
                  onTap: () => _onUserTap(user),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// 用户点击回调
  ///
  /// 满足需求 1.5: 超级管理员点击可进入详情
  void _onUserTap(UserModel user) {
    final isSuperuser = ref.read(authProvider).isSuperuser;
    if (isSuperuser) {
      context.push('/user_management/detail/${user.id}').then((result) {
        // 如果用户被删除或更新，刷新列表
        if (result == true) {
          _loadData();
        }
      });
    }
  }

  /// 构建空状态
  Widget _buildEmptyState(
    BuildContext context,
    AppColors? appColors,
    String message,
    IconData icon,
  ) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 128.r, color: appColors?.hintText),
          SizedBox(height: 32.h),
          Text(
            message,
            style: TextStyle(fontSize: 28.sp, color: appColors?.hintText),
          ),
        ],
      ),
    );
  }

  /// 构建错误状态
  Widget _buildErrorState(
    BuildContext context,
    AppColors? appColors,
    String error,
  ) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 128.r, color: Colors.red),
          SizedBox(height: 32.h),
          Text(
            error,
            style: TextStyle(
              fontSize: 28.sp,
              color: appColors?.explainTextColor,
            ),
          ),
          SizedBox(height: 32.h),
          ElevatedButton(onPressed: _loadData, child: const Text('重试')),
        ],
      ),
    );
  }

  /// 搜索按钮点击事件
  void _onSearchTap() {
    // TODO: 实现搜索功能
    debugPrint('[UserManagementPage] 搜索按钮点击');
  }

  /// 加号按钮点击事件
  ///
  /// 满足需求 2.1: 超级管理员点击加号按钮显示"新增用户"选项
  /// 满足需求 5.2: 超级管理员点击加号按钮显示"新增分组"选项
  void _onAddTap() {
    // 使用通用的 showAddActionMenu 组件
    showAddActionMenu(
      context,
      items: [
        AddMenuItem(
          icon: Icons.person_add_outlined,
          label: '新增用户',
          onTap: _onAddUser,
        ),
        AddMenuItem(
          icon: Icons.group_add_outlined,
          label: '新增分组',
          onTap: _onAddGroup,
        ),
      ],
    );
  }

  /// 新增用户回调
  ///
  /// 满足需求 2.1: 导航到新增用户页面
  void _onAddUser() async {
    debugPrint('[UserManagementPage] 新增用户');
    final result = await context.push<bool>('/user_management/create');
    // 如果创建成功，刷新用户列表
    if (result == true) {
      await _loadData();
    }
  }

  /// 新增分组回调
  ///
  /// 满足需求 5.2: 导航到新增分组页面
  void _onAddGroup() async {
    debugPrint('[UserManagementPage] 新增分组');
    final result = await context.push<bool>('/user_management/create_group');
    // 如果创建成功，刷新用户组列表
    if (result == true) {
      await ref.read(userManagementProvider.notifier).loadGroups();
    }
  }
}
