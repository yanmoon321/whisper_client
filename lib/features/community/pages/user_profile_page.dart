import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:easy_refresh/easy_refresh.dart';
import 'package:go_router/go_router.dart';
import '../../../core/providers/connection_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../models/post.dart';
import '../providers/user_profile_provider.dart';
import '../providers/user_profile_state.dart';
import '../utils/post_prefetch_manager.dart';
import '../widgets/cards/post_card.dart';
import '../widgets/profile/profile_header.dart';
import '../widgets/profile/profile_tab_bar.dart';

/// 用户个人主页
///
/// 满足需求:
/// - 10.1: 深色头部区域（支持滚动渐变）
/// - 10.2: 返回按钮、分享按钮、更多选项按钮
/// - 10.3: 大头像
/// - 10.4: 用户名和可复制用户ID
/// - 10.5: 个人标签/简介
/// - 10.6: 关注按钮
/// - 10.7: 关注状态切换
/// - 10.8: 聊天按钮导航
/// - 11.1: 发布的/收藏/喜欢标签页
/// - 11.2-11.6: 内容列表瀑布流
class UserProfilePage extends ConsumerStatefulWidget {
  /// 用户名
  final String username;

  const UserProfilePage({super.key, required this.username});

  @override
  ConsumerState<UserProfilePage> createState() => _UserProfilePageState();
}

class _UserProfilePageState extends ConsumerState<UserProfilePage>
    with AutomaticKeepAliveClientMixin {
  /// 深色背景颜色（头部区域背景）
  static const Color _headerBackground = Color.fromARGB(255, 236, 209, 235);

  /// AppBar 折叠后的背景色
  static const Color _appBarCollapsedColor = Color(0xFF2B2F33);

  /// 使用 ValueNotifier 优化性能，只重建 AppBar
  final ValueNotifier<double> _appBarOpacity = ValueNotifier(0.0);

  /// 头部区域高度（用于计算滚动渐变）
  double get _headerHeight => 360.h;

  double get _tabBarHeight => ProfileTabBar.height;

  /// 帖子图片预取管理器
  PostPrefetchManager? _prefetchManager;

  /// 上次处理的滚动位置（用于预取节流）
  double _lastScrollOffset = 0;

  /// 上次用于计算 AppBar 透明度的滚动位置（用于折叠动画节流）
  double _lastOpacityScrollOffset = 0;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(userProfileProvider.notifier).setUserId(widget.username);
      _initPrefetchManager();

      // ref.listen 放在 initState 中，只注册一次，避免 build 中重复注册
      ref.listen<UserProfileState>(userProfileProvider, (previous, next) {
        _prefetchManager?.updatePosts(next.posts);
        if (previous?.currentTab != next.currentTab) {
          _prefetchManager?.reset();
          _lastScrollOffset = 0;
        }
      });
    });
  }

  @override
  void dispose() {
    _appBarOpacity.dispose();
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

  /// 处理滚动通知
  bool _handleScrollNotification(ScrollNotification notification) {
    if (notification is ScrollUpdateNotification) {
      // 只处理外层滚动（depth == 0 是 NestedScrollView 的外层）
      if (notification.depth == 0) {
        final metrics = notification.metrics;
        if ((metrics.pixels - _lastOpacityScrollOffset).abs() < 8) {
          return false;
        }
        _lastOpacityScrollOffset = metrics.pixels;

        final maxExtent = _headerHeight;
        final pixels = metrics.pixels.clamp(0.0, maxExtent);
        final newOpacity = (pixels / maxExtent).clamp(0.0, 1.0);
        if ((newOpacity - _appBarOpacity.value).abs() > 0.01) {
          _appBarOpacity.value = newOpacity;
        }
      }

      // 处理内层滚动（depth == 1 是帖子列表）用于预取
      if (notification.depth == 1) {
        _handlePrefetchOnScroll(notification.metrics);
      }
    }
    return false;
  }

  /// 处理滚动时的预取逻辑
  void _handlePrefetchOnScroll(ScrollMetrics metrics) {
    // 节流：滚动距离小于 100 像素时不处理
    if ((metrics.pixels - _lastScrollOffset).abs() < 100) return;
    _lastScrollOffset = metrics.pixels;

    final state = ref.read(userProfileProvider);
    if (state.posts.isEmpty) return;

    // 更新预取管理器的帖子列表
    _prefetchManager?.updatePosts(state.posts);

    // 计算当前可见的最后一个索引（估算）
    final viewportHeight = metrics.viewportDimension;
    final scrollOffset = metrics.pixels;

    // 估算每行高度（假设平均高度为 300）
    const estimatedRowHeight = 300.0;
    const crossAxisCount = 2;
    final visibleRows = (viewportHeight / estimatedRowHeight).ceil();
    final scrolledRows = (scrollOffset / estimatedRowHeight).floor();

    // 计算当前可见的最后一个索引
    final lastVisibleIndex = ((scrolledRows + visibleRows) * crossAxisCount)
        .clamp(0, state.posts.length - 1);

    // 触发预取
    _prefetchManager?.onScrollWithIndex(
      lastVisibleIndex: lastVisibleIndex,
      itemCount: state.posts.length,
      crossAxisCount: crossAxisCount,
    );
  }

  /// 执行刷新
  Future<void> _onRefresh() async {
    // 重置预取状态
    _prefetchManager?.reset();
    _lastScrollOffset = 0;
    await ref.read(userProfileProvider.notifier).refresh();
  }

  /// 构建加载更多回调
  Future<IndicatorResult> Function()? _buildOnLoad() {
    final posts = ref.read(userProfileProvider).posts;
    final hasMore = ref.read(userProfileProvider).hasMorePosts;
    if (posts.isNotEmpty && hasMore) {
      return () async {
        await _onLoadMore();
        return IndicatorResult.success;
      };
    }
    return null;
  }

  /// 加载更多
  Future<void> _onLoadMore() async {
    await ref.read(userProfileProvider.notifier).loadMorePosts();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final appColors = AppColors.of(context);

    // 使用 select 精确监听需要的字段
    final hasProfile = ref.watch(
      userProfileProvider.select((s) => s.hasProfile),
    );
    final profile = ref.watch(userProfileProvider.select((s) => s.profile));
    final isFollowing = ref.watch(
      userProfileProvider.select((s) => s.isFollowing),
    );
    final currentTab = ref.watch(
      userProfileProvider.select((s) => s.currentTab),
    );
    final statusBarHeight = MediaQuery.of(context).padding.top;
    final bottomPadding = MediaQuery.of(context).padding.bottom + 20.h;

    return Scaffold(
      backgroundColor: appColors?.scaffoldBackground,
      body: NotificationListener<ScrollNotification>(
        onNotification: _handleScrollNotification,
        child: EasyRefresh.builder(
          header: MaterialHeader(
            color: const Color(0xFF3374F4),
            clamping: true,
          ),
          onRefresh: () async {
            await _onRefresh();
            return IndicatorResult.success;
          },
          onLoad: _buildOnLoad(),
          childBuilder: (context, physics) {
            return NestedScrollView(
              physics: physics,
              headerSliverBuilder: (context, innerBoxIsScrolled) {
                return [
                  SliverOverlapAbsorber(
                    handle: NestedScrollView.sliverOverlapAbsorberHandleFor(
                      context,
                    ),
                    sliver: SliverAppBar(
                      expandedHeight:
                          _headerHeight + statusBarHeight + _tabBarHeight,
                      floating: false,
                      pinned: true,
                      systemOverlayStyle: const SystemUiOverlayStyle(
                        statusBarIconBrightness: Brightness.light,
                        statusBarBrightness: Brightness.dark,
                      ),
                      backgroundColor: _appBarCollapsedColor,
                      surfaceTintColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      elevation: 0,
                      leading: IconButton(
                        icon: Icon(
                          Icons.chevron_left,
                          color: Colors.white,
                          size: 56.r,
                        ),
                        onPressed: () => Navigator.pop(context),
                      ),
                      actions: [
                        IconButton(
                          icon: Icon(
                            Icons.share_outlined,
                            color: Colors.white,
                            size: 48.r,
                          ),
                          onPressed: _onShareTap,
                        ),
                        IconButton(
                          icon: Icon(
                            Icons.more_horiz,
                            color: Colors.white,
                            size: 52.r,
                          ),
                          onPressed: () => _showMoreOptions(context),
                        ),
                        SizedBox(width: 8.w),
                      ],
                      flexibleSpace: FlexibleSpaceBar(
                        collapseMode: CollapseMode.pin,
                        background: Stack(
                          fit: StackFit.expand,
                          children: [
                            Container(color: _headerBackground),
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 0,
                              height: 120.h,
                              child: Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      _headerBackground.withValues(alpha: 0),
                                      _headerBackground,
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            ValueListenableBuilder<double>(
                              valueListenable: _appBarOpacity,
                              builder: (context, opacity, _) {
                                return Container(
                                  color: _appBarCollapsedColor.withValues(
                                    alpha: opacity,
                                  ),
                                );
                              },
                            ),
                            SafeArea(
                              bottom: false,
                              child: Padding(
                                padding: EdgeInsets.only(
                                  top: kToolbarHeight,
                                  bottom: _tabBarHeight,
                                ),
                                child: hasProfile
                                    ? ProfileHeader(
                                        profile: profile!,
                                        isFollowing: isFollowing,
                                        onFollowTap: _onFollowTap,
                                        onChatTap: _onChatTap,
                                      )
                                    : _buildHeaderSkeleton(context, appColors),
                              ),
                            ),
                          ],
                        ),
                      ),
                      bottom: PreferredSize(
                        preferredSize: Size.fromHeight(_tabBarHeight),
                        child: ValueListenableBuilder<double>(
                          valueListenable: _appBarOpacity,
                          builder: (context, opacity, _) {
                            return ProfileTabBar(
                              currentTab: currentTab,
                              onTabChanged: _onTabChanged,
                              backgroundColor: _headerBackground,
                              cornerRadiusFactor: 1 - opacity,
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ];
              },
              body: _ProfileContent(
                username: widget.username,
                physics: physics,
                bottomPadding: bottomPadding,
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeaderSkeleton(BuildContext context, AppColors? appColors) {
    final skeleton = (appColors?.hintText ?? const Color(0xFF86909C))
        .withValues(alpha: 0.18);

    // 移除背景色，让父组件控制背景
    return Padding(
      padding: EdgeInsets.fromLTRB(24.w, 20.h, 24.w, 24.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ClipOval(
                child: Container(width: 120.r, height: 120.r, color: skeleton),
              ),
              SizedBox(width: 16.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 200.w,
                      height: 34.h,
                      decoration: BoxDecoration(
                        color: skeleton,
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                    ),
                    SizedBox(height: 10.h),
                    Container(
                      width: 220.w,
                      height: 22.h,
                      decoration: BoxDecoration(
                        color: skeleton,
                        borderRadius: BorderRadius.circular(6.r),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 18.h),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  children: List.generate(3, (index) {
                    return Padding(
                      padding: EdgeInsets.only(bottom: 10.h),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          width: (240 - index * 20).w,
                          height: 20.h,
                          decoration: BoxDecoration(
                            color: skeleton,
                            borderRadius: BorderRadius.circular(6.r),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
              SizedBox(width: 12.w),
              Row(
                children: [
                  Container(
                    width: 120.w,
                    height: 64.h,
                    decoration: BoxDecoration(
                      color: skeleton,
                      borderRadius: BorderRadius.circular(32.r),
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Container(
                    width: 100.w,
                    height: 64.h,
                    decoration: BoxDecoration(
                      color: skeleton,
                      borderRadius: BorderRadius.circular(32.r),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _onFollowTap() {
    ref.read(userProfileProvider.notifier).toggleFollow();
  }

  void _onChatTap() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('聊天功能开发中'), duration: Duration(seconds: 2)),
    );
  }

  void _onShareTap() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('分享功能开发中'), duration: Duration(seconds: 2)),
    );
  }

  void _showMoreOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => _buildMoreOptionsSheet(context),
    );
  }

  Widget _buildMoreOptionsSheet(BuildContext context) {
    final appColors = AppColors.of(context);

    return Container(
      decoration: BoxDecoration(
        color: appColors?.scaffoldBackground ?? Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32.r)),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              margin: EdgeInsets.symmetric(vertical: 24.h),
              width: 80.w,
              height: 8.h,
              decoration: BoxDecoration(
                color: appColors?.dividerColor ?? Colors.grey[300],
                borderRadius: BorderRadius.circular(4.r),
              ),
            ),
            _buildOptionItem(
              context,
              icon: Icons.report_outlined,
              label: '举报',
              onTap: () => Navigator.pop(context),
            ),
            _buildOptionItem(
              context,
              icon: Icons.block_outlined,
              label: '拉黑',
              onTap: () => Navigator.pop(context),
            ),
            _buildOptionItem(
              context,
              icon: Icons.link,
              label: '复制链接',
              onTap: () => Navigator.pop(context),
            ),
            SizedBox(height: 16.h),
            _buildOptionItem(
              context,
              icon: Icons.close,
              label: '取消',
              onTap: () => Navigator.pop(context),
              isCancel: true,
            ),
            SizedBox(height: 16.h),
          ],
        ),
      ),
    );
  }

  Widget _buildOptionItem(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool isCancel = false,
  }) {
    final appColors = AppColors.of(context);

    return InkWell(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 40.w, vertical: 32.h),
        child: Row(
          children: [
            Icon(
              icon,
              size: 44.r,
              color: isCancel
                  ? appColors?.hintText
                  : appColors?.defaultTextColor,
            ),
            SizedBox(width: 32.w),
            Text(
              label,
              style: TextStyle(
                fontSize: 32.sp,
                color: isCancel
                    ? appColors?.hintText
                    : appColors?.defaultTextColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _onTabChanged(ProfileTab tab) {
    ref.read(userProfileProvider.notifier).switchTab(tab);
  }
}

/// 个人主页内容区域（独立组件，精确监听 Provider）
///
/// 将内容区域抽取为独立的 ConsumerWidget，实现：
/// - 精确的 Provider 监听，减少不必要的重建
/// - 正确传递 EasyRefresh 的 physics 参数，保证刷新手势正常工作
class _ProfileContent extends ConsumerWidget {
  final String username;
  final ScrollPhysics physics;
  final double bottomPadding;

  const _ProfileContent({
    required this.username,
    required this.physics,
    required this.bottomPadding,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appColors = AppColors.of(context);

    // 使用 select 精确监听需要的字段
    final isLoading = ref.watch(userProfileProvider.select((s) => s.isLoading));
    final hasProfile = ref.watch(
      userProfileProvider.select((s) => s.hasProfile),
    );
    final hasError = ref.watch(userProfileProvider.select((s) => s.hasError));
    final error = ref.watch(userProfileProvider.select((s) => s.error));
    final isLoadingPosts = ref.watch(
      userProfileProvider.select((s) => s.isLoadingPosts),
    );
    final posts = ref.watch(userProfileProvider.select((s) => s.posts));
    final currentTab = ref.watch(
      userProfileProvider.select((s) => s.currentTab),
    );

    // 加载中状态（首次加载）
    if (isLoading && !hasProfile) {
      return _buildPostGridSkeleton(context, appColors);
    }

    // 错误状态（首次加载失败）
    if (hasError && !hasProfile) {
      return _buildErrorView(context, ref, error!, appColors);
    }

    // 帖子加载中状态
    if (isLoadingPosts && posts.isEmpty) {
      return _buildPostGridSkeleton(context, appColors);
    }

    // 空状态
    if (posts.isEmpty && !isLoadingPosts) {
      return _buildEmptyView(context, currentTab, appColors);
    }

    // 帖子列表
    return _buildPostGrid(context, posts);
  }

  /// 构建帖子网格
  Widget _buildPostGrid(BuildContext context, List<Post> posts) {
    return CustomScrollView(
      key: const PageStorageKey<String>('user_profile_post_scroll'),
      physics: AlwaysScrollableScrollPhysics(parent: physics),
      slivers: [
        SliverOverlapInjector(
          handle: NestedScrollView.sliverOverlapAbsorberHandleFor(context),
        ),
        SliverPadding(
          padding: EdgeInsets.only(
            left: 24.w,
            right: 24.w,
            top: 20.h,
            bottom: 20.h + bottomPadding,
          ),
          sliver: SliverMasonryGrid.count(
            crossAxisCount: 2,
            mainAxisSpacing: 16.h,
            crossAxisSpacing: 16.w,
            childCount: posts.length,
            itemBuilder: (context, index) {
              final post = posts[index];
              return PostCard(
                key: ValueKey<String>('user_profile_post_${post.id}'),
                post: post,
                onTap: () => context.push('/post_detail', extra: post),
                onLikeTap: () {},
                onAuthorTap: () {
                  if (post.postUsername == username) return;
                  context.push('/user_profile/${post.postUsername}');
                },
              );
            },
          ),
        ),
      ],
    );
  }

  /// 构建错误视图
  Widget _buildErrorView(
    BuildContext context,
    WidgetRef ref,
    String error,
    AppColors? appColors,
  ) {
    return CustomScrollView(
      physics: AlwaysScrollableScrollPhysics(parent: physics),
      slivers: [
        SliverOverlapInjector(
          handle: NestedScrollView.sliverOverlapAbsorberHandleFor(context),
        ),
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.error_outline,
                  size: 96.r,
                  color: appColors?.hintText,
                ),
                SizedBox(height: 32.h),
                Text(
                  error,
                  style: TextStyle(fontSize: 28.sp, color: appColors?.hintText),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 32.h),
                ElevatedButton(
                  onPressed: () =>
                      ref.read(userProfileProvider.notifier).refresh(),
                  child: const Text('重试'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// 构建空状态视图
  Widget _buildEmptyView(
    BuildContext context,
    ProfileTab tab,
    AppColors? appColors,
  ) {
    String message;
    IconData icon;

    switch (tab) {
      case ProfileTab.published:
        message = '暂无发布的内容';
        icon = Icons.article_outlined;
        break;
      case ProfileTab.saved:
        message = '暂无收藏的内容';
        icon = Icons.bookmark_outline;
        break;
      case ProfileTab.liked:
        message = '暂无喜欢的内容';
        icon = Icons.favorite_outline;
        break;
    }

    return CustomScrollView(
      physics: AlwaysScrollableScrollPhysics(parent: physics),
      slivers: [
        SliverOverlapInjector(
          handle: NestedScrollView.sliverOverlapAbsorberHandleFor(context),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.only(top: 160.h),
            child: Center(
              child: Column(
                children: [
                  Icon(icon, size: 80.r, color: appColors?.hintText),
                  SizedBox(height: 24.h),
                  Text(
                    message,
                    style: TextStyle(
                      fontSize: 26.sp,
                      color: appColors?.hintText,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// 构建骨架屏
  Widget _buildPostGridSkeleton(BuildContext context, AppColors? appColors) {
    final skeleton = (appColors?.hintText ?? const Color(0xFF86909C))
        .withValues(alpha: 0.12);
    final heights = <double>[260.h, 220.h, 300.h, 240.h, 280.h, 210.h, 320.h];

    return CustomScrollView(
      physics: AlwaysScrollableScrollPhysics(parent: physics),
      slivers: [
        SliverOverlapInjector(
          handle: NestedScrollView.sliverOverlapAbsorberHandleFor(context),
        ),
        SliverPadding(
          padding: EdgeInsets.only(
            left: 24.w,
            right: 24.w,
            top: 20.h,
            bottom: 20.h + bottomPadding,
          ),
          sliver: SliverMasonryGrid.count(
            crossAxisCount: 2,
            mainAxisSpacing: 16.h,
            crossAxisSpacing: 16.w,
            childCount: 8,
            itemBuilder: (context, index) {
              final coverHeight = heights[index % heights.length];
              return Container(
                decoration: BoxDecoration(
                  color: appColors?.elevatedCardBackground ?? Colors.white,
                  borderRadius: BorderRadius.circular(16.r),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(height: coverHeight, color: skeleton),
                    Padding(
                      padding: EdgeInsets.all(16.w),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            height: 20.h,
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: skeleton,
                              borderRadius: BorderRadius.circular(6.r),
                            ),
                          ),
                          SizedBox(height: 10.h),
                          Container(
                            height: 18.h,
                            width: 160.w,
                            decoration: BoxDecoration(
                              color: skeleton,
                              borderRadius: BorderRadius.circular(6.r),
                            ),
                          ),
                          SizedBox(height: 14.h),
                          Row(
                            children: [
                              ClipOval(
                                child: Container(
                                  width: 34.r,
                                  height: 34.r,
                                  color: skeleton,
                                ),
                              ),
                              SizedBox(width: 10.w),
                              Expanded(
                                child: Container(
                                  height: 16.h,
                                  decoration: BoxDecoration(
                                    color: skeleton,
                                    borderRadius: BorderRadius.circular(6.r),
                                  ),
                                ),
                              ),
                              SizedBox(width: 10.w),
                              Container(
                                width: 52.w,
                                height: 16.h,
                                decoration: BoxDecoration(
                                  color: skeleton,
                                  borderRadius: BorderRadius.circular(6.r),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
