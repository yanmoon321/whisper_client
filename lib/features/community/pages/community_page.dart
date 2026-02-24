import 'package:flutter/material.dart' hide ConnectionState;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:go_router/go_router.dart';
import 'package:easy_refresh/easy_refresh.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/connection_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/services/toast/app_toast.dart';
import '../models/post.dart';
import '../models/post_card_data.dart';
import '../models/group_card.dart';
import '../providers/community_provider.dart';
import '../providers/community_state.dart';
import '../providers/user_profile_provider.dart';
import '../utils/post_prefetch_manager.dart';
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

  /// 帖子图片预取管理器
  PostPrefetchManager? _prefetchManager;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _refreshController.dispose();
    _prefetchManager?.dispose();
    super.dispose();
  }

  /// 初始化预取管理器
  void _initPrefetchManager() {
    if (_prefetchManager != null) return;

    final api = ref.read(connectionProvider.notifier).api;
    _prefetchManager = PostPrefetchManager(
      api: api,
      prefetchAhead: 3, // 预取视口下方 3 个帖子
    );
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
      // 初始化预取管理器
      _initPrefetchManager();
      ref.read(communityProvider.notifier).loadPosts();
    }
  }

  /// 滚动监听，滚动到底部时加载更多，同时触发预取
  /// 满足需求 3.1
  void _onScroll() {
    // 滚动到底的提前 200 像素触发加载
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      ref.read(communityProvider.notifier).loadMorePosts();
    }

    // 触发预取
    final state = ref.read(communityProvider);
    _prefetchManager?.onScroll(
      _scrollController,
      itemCount: state.items.length,
      crossAxisCount: 2, // 瀑布流列数
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // Required for AutomaticKeepAliveClientMixin
    final appColors = AppColors.of(context);
    final username = ref.watch(authProvider.select((s) => s.username));
    final nickname = ref.watch(authProvider.select((s) => s.nickname));
    final avatarPath = ref.watch(authProvider.select((s) => s.avatarPath));
    final selectedSort = ref.watch(communityProvider.select((s) => s.sortBy));
    final selectedRegion = ref.watch(communityProvider.select((s) => s.region));

    // 监听刷新触发器（点击当前 Tab 刷新）
    ref.listen<int>(communityRefreshTriggerProvider, (previous, next) {
      _refreshController.callRefresh();
    });

    // 监听连接状态变化，在连接就绪且尚未加载过帖子时触发加载
    ref.listen<ConnectionState>(connectionProvider, (previous, next) {
      if (_isConnected(next) && !_hasLoadedPosts) {
        _loadPostsWhenConnected();
      }
    });

    // 监听帖子列表变化，更新预取管理器
    ref.listen<CommunityState>(communityProvider, (previous, next) {
      final posts = next.items.whereType<Post>().toList();
      _prefetchManager?.updatePosts(posts);
      if (previous?.items.isEmpty == true && next.items.isNotEmpty) {
        _prefetchManager?.reset();
      }
    });

    // 首次 build 时检查连接状态
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadPostsWhenConnected();
    });

    return Scaffold(
      backgroundColor: appColors?.scaffoldBackground,
      appBar: CommunityAppBar(
        userName: (nickname ?? username) ?? '用户',
        userAvatar: avatarPath ?? '',
        onAvatarTap: () => _navigateToUserProfile(username),
        onSearchTap: _onSearchTap,
        onAddTap: () => _showAddMenu(context),
        onNotificationTap: _onNotificationTap,
      ),
      body: Column(
        children: [
          // 社区筛选栏（综合 / 新发 / 区域 / 筛选），当前按产品要求暂时隐藏
          // 如需恢复筛选功能，可以取消注释下方 FilterBar 调用
          // FilterBar(
          //   selectedSort: selectedSort,
          //   selectedRegion: selectedRegion,
          //   onSortTap: () => _showSortOptions(context),
          //   onRegionTap: () => _showRegionOptions(context),
          //   onFilterTap: () => _showAdvancedFilter(context),
          // ),
          Expanded(child: _buildContent(context, appColors)),
        ],
      ),
    );
  }

  /// 构建内容区域
  Widget _buildContent(BuildContext context, AppColors? appColors) {
    // 使用 select 精确监听需要的字段，避免不必要的重建
    final isConnected = ref.watch(
      connectionProvider.select(
        (s) =>
            s.status == ConnectionStatus.connectedLan ||
            s.status == ConnectionStatus.connectedRelay,
      ),
    );
    final isLoading = ref.watch(communityProvider.select((s) => s.isLoading));
    final hasError = ref.watch(communityProvider.select((s) => s.hasError));
    final error = ref.watch(communityProvider.select((s) => s.error));
    final isEmpty = ref.watch(communityProvider.select((s) => s.isEmpty));
    final items = ref.watch(communityProvider.select((s) => s.items));
    final isLoadingMore = ref.watch(
      communityProvider.select((s) => s.isLoadingMore),
    );

    if (!isConnected) {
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
    if (isLoading && items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    // 加载出错且无数据
    if (hasError && items.isEmpty) {
      return _buildErrorView(error!, appColors);
    }

    // 空数据
    if (isEmpty && !isLoading) {
      return _buildEmptyView(appColors);
    }

    // 瀑布流列表
    // 底部添加额外 padding 防止被 MainTabBar 遮挡
    final bottomPadding = MediaQuery.of(context).padding.bottom + 160.h;
    return EasyRefresh(
      controller: _refreshController,
      header: MaterialHeader(color: const Color(0xFF3374F4)),
      onRefresh: () async {
        await ref.read(communityProvider.notifier).refreshPosts();
        _refreshController.finishRefresh();
      },
      child: MasonryGridView.builder(
        key: const PageStorageKey<String>('community_masonry_grid'),
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.only(
          left: 16.w,
          right: 16.w,
          top: 20.h,
          bottom: bottomPadding,
        ),
        gridDelegate: SliverSimpleGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
        ),
        mainAxisSpacing: 12.h,
        crossAxisSpacing: 12.w,
        itemCount: items.length + (isLoadingMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index >= items.length) {
            return _buildLoadingMoreIndicator();
          }

          final item = items[index];
          // 支持 Post 和 PublicPost 两种类型
          if (item is PostCardData) {
            return PostCard(
              key: ValueKey<String>('post_${item.postId}'),
              data: item,
              onTap: () => _navigateToPostDetail(item),
              onLikeTap: () =>
                  ref.read(communityProvider.notifier).toggleLike(item.postId),
              // 仅用稳定 username 跳转主页，避免公共帖子按展示名跳错。
              onAuthorTap: () => _navigateToUserProfile(item.postAuthorUsername),
            );
          }
          if (item is GroupCard) {
            return card_widget.GroupCardWidget(
              key: ValueKey<String>('group_${item.id}'),
              group: item,
              onTap: () => _navigateToGroupChat(item),
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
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
    context.push('/community_search');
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
    if (username == null || username.trim().isEmpty) {
      AppToast.info('暂不支持查看其他用户主页');
      return;
    }
    final currentUsername = ref.read(authProvider).username;
    if (currentUsername == null || currentUsername.trim().isEmpty) {
      AppToast.info('暂不支持查看其他用户主页');
      return;
    }
    if (username != currentUsername) {
      AppToast.info('暂不支持查看其他用户主页');
      return;
    }
    context.push('/user_profile/$username');
  }

  /// 导航到帖子详情页
  /// 满足需求 3.8
  void _navigateToPostDetail(PostCardData post) {
    context.push('/post_detail', extra: post);
  }

  /// 导航到群聊
  /// 满足需求 3.9
  void _navigateToGroupChat(GroupCard group) {
    // TODO: 导航到群聊页面（群聊功能待实现）
    debugPrint('Navigate to group chat: ${group.id}');
    AppToast.info('群聊功能开发中: ${group.name}');
  }

  /// 导航到发布帖子页面
  /// 满足需求 4.4
  void _navigateToPostEditor() {
    context.push('/post_editor').then((result) {
      // 如果发布成功，刷新帖子列表
      if (result == true) {
        ref.read(communityProvider.notifier).refreshPosts();
        // 同时刷新个人主页（如果已加载过当前用户的主页）
        final currentUsername = ref.read(authProvider).username;
        final profileUserId = ref
            .read(userProfileProvider.notifier)
            .currentUserId;
        if (currentUsername != null && profileUserId == currentUsername) {
          ref.read(userProfileProvider.notifier).refresh();
        }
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

