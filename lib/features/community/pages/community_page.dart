import 'package:flutter/material.dart' hide ConnectionState;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:go_router/go_router.dart';
import 'package:easy_refresh/easy_refresh.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/connection_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../models/post.dart';
import '../models/group_card.dart';
import '../providers/community_provider.dart';
import '../providers/community_state.dart';
import '../widgets/navigation/community_app_bar.dart';
import '../widgets/navigation/filter_bar.dart';
import '../widgets/cards/post_card.dart';
import '../widgets/cards/group_card.dart' as card_widget;
import '../widgets/dialogs/add_menu_dialog.dart';

/// 社区主页
///
/// 满足需求:
/// - 1.1: 顶部导航显示用户头像和用户名
/// - 2.1: 筛选栏显示综合/新发/区域下拉
/// - 3.1: 瀑布流展示帖子和群聊卡片
/// - 3.8: 点击帖子卡片进入详情页
/// - 3.9: 点击群聊卡片进入群聊
class CommunityPage extends ConsumerStatefulWidget {
  const CommunityPage({super.key});

  @override
  ConsumerState<CommunityPage> createState() => _CommunityPageState();
}

class _CommunityPageState extends ConsumerState<CommunityPage>
    with AutomaticKeepAliveClientMixin {
  final ScrollController _scrollController = ScrollController();
  final EasyRefreshController _refreshController = EasyRefreshController(
    controlFinishRefresh: true,
    controlFinishLoad: true,
  );
  bool _hasLoadedPosts = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    // 监听滚动事件，实现分页加载
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _refreshController.dispose();
    super.dispose();
  }

  /// 判断是否已连接（LAN 或 Relay）
  bool _isConnected(ConnectionState connectionState) {
    return connectionState.status == ConnectionStatus.connectedLan ||
        connectionState.status == ConnectionStatus.connectedRelay;
  }

  /// 当连接就绪时加载帖子
  void _loadPostsWhenConnected() {
    if (_hasLoadedPosts) return;

    final connectionState = ref.read(connectionProvider);
    if (_isConnected(connectionState)) {
      _hasLoadedPosts = true;
      ref.read(communityProvider.notifier).loadPosts();
    }
  }

  /// 滚动监听，滚动到底部时加载更多
  /// 满足需求 3.1
  void _onScroll() {
    //滚动到底的提前 200 像素触发加载
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      ref.read(communityProvider.notifier).loadMorePosts();
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // Required for AutomaticKeepAliveClientMixin
    final appColors = AppColors.of(context);
    final communityState = ref.watch(communityProvider);
    final authState = ref.watch(authProvider);
    final connectionState = ref.watch(connectionProvider);

    // 监听刷新触发器，点击 Tab 时触发刷新动画
    ref.listen<int>(communityRefreshTriggerProvider, (previous, next) {
      _refreshController.callRefresh();
    });

    // 监听连接状态变化，连接成功后加载帖子
    ref.listen<ConnectionState>(connectionProvider, (previous, next) {
      if (_isConnected(next) && !_hasLoadedPosts) {
        _loadPostsWhenConnected();
      }
    });

    // 首次 build 时检查连接状态
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadPostsWhenConnected();
    });

    return Scaffold(
      backgroundColor: appColors?.scaffoldBackground,
      appBar: CommunityAppBar(
        userName: authState.username ?? '用户',
        userAvatar: '', // TODO: 从用户信息获取头像
        onAvatarTap: () => _navigateToUserProfile(authState.username),
        onSearchTap: _onSearchTap,
        onAddTap: () => _showAddMenu(context),
        onNotificationTap: _onNotificationTap,
      ),
      body: Column(
        children: [
          // 筛选栏
          FilterBar(
            selectedSort: communityState.sortBy,
            selectedRegion: communityState.region,
            onSortTap: () => _showSortOptions(context),
            onRegionTap: () => _showRegionOptions(context),
            onFilterTap: () => _showAdvancedFilter(context),
          ),
          // 内容区域
          Expanded(
            child: _buildContent(
              context,
              communityState,
              connectionState,
              appColors,
            ),
          ),
        ],
      ),
    );
  }

  /// 构建内容区域
  Widget _buildContent(
    BuildContext context,
    CommunityState state,
    ConnectionState connectionState,
    AppColors? appColors,
  ) {
    // 连接中，显示加载状态
    if (!_isConnected(connectionState)) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(),
            SizedBox(height: 24.h),
            Text(
              '正在连接...',
              style: TextStyle(fontSize: 28.sp, color: appColors?.hintText),
            ),
          ],
        ),
      );
    }

    // 初始加载中
    if (state.isLoading && state.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    // 加载出错且无数据
    if (state.hasError && state.items.isEmpty) {
      return _buildErrorView(state.error!, appColors);
    }

    // 空数据
    if (state.isEmpty && !state.isLoading) {
      return _buildEmptyView(appColors);
    }

    // 瀑布流列表
    return EasyRefresh(
      controller: _refreshController,
      header: MaterialHeader(color: const Color(0xFF3374F4)),
      onRefresh: () async {
        await ref.read(communityProvider.notifier).refreshPosts();
        _refreshController.finishRefresh();
      },
      child: MasonryGridView.builder(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 24.h),
        gridDelegate: SliverSimpleGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
        ),
        mainAxisSpacing: 24.h,
        crossAxisSpacing: 24.w,
        itemCount: state.items.length + (state.isLoadingMore ? 1 : 0),
        itemBuilder: (context, index) {
          // 加载更多指示器
          if (index >= state.items.length) {
            return _buildLoadingMoreIndicator();
          }

          final item = state.items[index];
          return _buildCard(item);
        },
      ),
    );
  }

  /// 构建卡片
  /// 满足需求 3.2: 支持 Post 和 GroupCard 两种卡片类型
  Widget _buildCard(dynamic item) {
    if (item is Post) {
      return PostCard(
        post: item,
        onTap: () => _navigateToPostDetail(item),
        onLikeTap: () =>
            ref.read(communityProvider.notifier).toggleLike(item.id),
        onAuthorTap: () => _navigateToUserProfile(item.postUsername),
      );
    } else if (item is GroupCard) {
      return card_widget.GroupCardWidget(
        group: item,
        onTap: () => _navigateToGroupChat(item),
      );
    }
    return const SizedBox.shrink();
  }

  /// 构建加载更多指示器
  Widget _buildLoadingMoreIndicator() {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 32.h),
      child: const Center(
        child: SizedBox(
          width: 48,
          height: 48,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
    );
  }

  /// 构建错误视图
  Widget _buildErrorView(String error, AppColors? appColors) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 96.r, color: appColors?.hintText),
          SizedBox(height: 32.h),
          Text(
            error,
            style: TextStyle(fontSize: 28.sp, color: appColors?.hintText),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 32.h),
          ElevatedButton(
            onPressed: () =>
                ref.read(communityProvider.notifier).refreshPosts(),
            child: const Text('重试'),
          ),
        ],
      ),
    );
  }

  /// 构建空数据视图
  Widget _buildEmptyView(AppColors? appColors) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.inbox_outlined, size: 96.r, color: appColors?.hintText),
          SizedBox(height: 32.h),
          Text(
            '暂无内容',
            style: TextStyle(fontSize: 28.sp, color: appColors?.hintText),
          ),
        ],
      ),
    );
  }

  /// 显示排序选项
  /// 满足需求 2.5
  Future<void> _showSortOptions(BuildContext context) async {
    final result = await FilterBar.showSortOptions(
      context,
      currentSort: ref.read(communityProvider).sortBy,
    );
    if (result != null) {
      ref.read(communityProvider.notifier).setSortBy(result);
    }
  }

  /// 显示区域选项
  /// 满足需求 2.6
  Future<void> _showRegionOptions(BuildContext context) async {
    final result = await FilterBar.showRegionOptions(
      context,
      currentRegion: ref.read(communityProvider).region,
    );
    if (result != null) {
      ref
          .read(communityProvider.notifier)
          .setRegion(result == '全部' ? null : result);
    }
  }

  /// 显示高级筛选
  /// 满足需求 2.7
  Future<void> _showAdvancedFilter(BuildContext context) async {
    final result = await FilterBar.showAdvancedFilter(context);
    if (result != null) {
      // TODO: 应用高级筛选条件
      debugPrint('Advanced filter: $result');
    }
  }

  /// 显示加号菜单
  /// 满足需求 4.1, 4.2, 4.3
  void _showAddMenu(BuildContext context) {
    AddMenuDialog.show(
      context,
      onPublishPostTap: _navigateToPostEditor,
      onCreateGroupTap: _navigateToCreateGroup,
    );
  }

  /// 搜索按钮点击
  /// 满足需求 1.5
  void _onSearchTap() {
    // TODO: 导航到搜索页面
    debugPrint('Navigate to search page');
  }

  /// 通知按钮点击
  /// 满足需求 1.6
  void _onNotificationTap() {
    // TODO: 导航到通知页面
    debugPrint('Navigate to notifications page');
  }

  /// 导航到用户个人主页
  /// 满足需求 1.3
  void _navigateToUserProfile(String? username) {
    if (username == null || username.isEmpty) return;
    context.push('/user_profile/$username');
  }

  /// 导航到帖子详情页
  /// 满足需求 3.8
  void _navigateToPostDetail(Post post) {
    context.push('/post_detail', extra: post);
  }

  /// 导航到群聊
  /// 满足需求 3.9
  void _navigateToGroupChat(GroupCard group) {
    // TODO: 导航到群聊页面（群聊功能待实现）
    debugPrint('Navigate to group chat: ${group.id}');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('群聊功能开发中: ${group.name}'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  /// 导航到发布帖子页面
  /// 满足需求 4.4
  void _navigateToPostEditor() {
    context.push('/post_editor').then((result) {
      // 如果发布成功，刷新帖子列表
      if (result == true) {
        ref.read(communityProvider.notifier).refreshPosts();
      }
    });
  }

  /// 导航到创建群聊页面
  /// 满足需求 4.5
  void _navigateToCreateGroup() {
    // TODO: 导航到创建群聊页面
    debugPrint('Navigate to create group');
  }
}
