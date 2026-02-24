import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:easy_refresh/easy_refresh.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../core/providers/connection_provider.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/services/toast/app_toast.dart';
import '../../../core/theme/app_colors.dart';
import '../models/post.dart';
import '../providers/user_profile_provider.dart';
import '../providers/user_profile_state.dart';
import '../utils/post_prefetch_manager.dart';
import '../widgets/cards/post_card.dart';
import '../../../core/widgets/common/app_bar_icon_button.dart';
import '../widgets/profile/profile_header.dart';
import '../widgets/profile/profile_tab_bar.dart';

class _NoBottomOverscrollPhysics extends ScrollPhysics {
  const _NoBottomOverscrollPhysics({super.parent});

  @override
  _NoBottomOverscrollPhysics applyTo(ScrollPhysics? ancestor) {
    return _NoBottomOverscrollPhysics(parent: buildParent(ancestor));
  }

  @override
  double applyBoundaryConditions(ScrollMetrics position, double value) {
    if (value > position.maxScrollExtent) {
      return value - position.maxScrollExtent;
    }
    return parent?.applyBoundaryConditions(position, value) ?? 0.0;
  }
}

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
class UserProfilePage extends HookConsumerWidget {
  /// 用户名
  final String username;

  const UserProfilePage({super.key, required this.username});

  /// 深色背景颜色（头部区域背景）
  static const Color _headerBackground = Color(0xFF2B2F33);

  /// AppBar 折叠后的背景色
  static const Color _appBarCollapsedColor = Color(0xFF2B2F33);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appColors = AppColors.of(context);
    final currentUsername = ref.watch(authProvider.select((s) => s.username));

    final scrollController = useScrollController();
    final appBarOpacity = useValueNotifier<double>(0.0);
    final tabController = useTabController(
      initialLength: ProfileTab.values.length,
    );
    final lastScrollOffset = useRef<double>(0);

    final api = ref.read(connectionProvider.notifier).api;
    final prefetchManager = useMemoized(
      () => PostPrefetchManager(api: api, prefetchAhead: 3),
      [api],
    );

    useEffect(() {
      return prefetchManager.dispose;
    }, [prefetchManager]);

    useEffect(() {
      void onScroll() {
        final offset = scrollController.offset;
        const fadeDistance = 180.0;
        final newOpacity = (offset / fadeDistance).clamp(0.0, 1.0);
        if ((newOpacity - appBarOpacity.value).abs() > 0.01) {
          appBarOpacity.value = newOpacity;
        }
      }

      scrollController.addListener(onScroll);
      return () => scrollController.removeListener(onScroll);
    }, [scrollController]);

    useEffect(() {
      void onTabControllerChanged() {
        final tab = ProfileTab.values[tabController.index];
        final current = ref.read(userProfileProvider).currentTab;
        if (tab != current) {
          ref.read(userProfileProvider.notifier).switchTab(tab);
        }
      }

      tabController.addListener(onTabControllerChanged);
      return () => tabController.removeListener(onTabControllerChanged);
    }, [tabController]);

    useEffect(() {
      final sub = ref.listenManual<UserProfileState>(userProfileProvider, (
        previous,
        next,
      ) {
        prefetchManager.updatePosts(next.posts);
        if (previous?.currentTab != next.currentTab) {
          prefetchManager.reset();
          lastScrollOffset.value = 0;
          if (tabController.index != next.currentTab.index) {
            tabController.animateTo(next.currentTab.index);
          }
        }
      });
      return sub.close;
    }, [prefetchManager, tabController]);

    useEffect(() {
      Future(() {
        ref.read(userProfileProvider.notifier).setUserId(username);
      });
      return null;
    }, [username]);

    bool handleScrollNotification(ScrollNotification notification) {
      if (notification is ScrollUpdateNotification) {
        if (notification.depth == 1) {
          final metrics = notification.metrics;

          // 滚动到底部时加载更多（提前 200 像素触发）
          if (metrics.pixels >= metrics.maxScrollExtent - 200) {
            final state = ref.read(userProfileProvider);
            if (state.currentTab == ProfileTab.published &&
                state.hasMorePosts &&
                !state.isLoadingMorePosts) {
              ref.read(userProfileProvider.notifier).loadMorePosts();
            }
          }

          if ((metrics.pixels - lastScrollOffset.value).abs() < 100) {
            return false;
          }
          lastScrollOffset.value = metrics.pixels;

          final state = ref.read(userProfileProvider);
          if (state.posts.isEmpty) return false;

          prefetchManager.updatePosts(state.posts);

          final viewportHeight = metrics.viewportDimension;
          final scrollOffset = metrics.pixels;

          const estimatedRowHeight = 300.0;
          const crossAxisCount = 2;
          final visibleRows = (viewportHeight / estimatedRowHeight).ceil();
          final scrolledRows = (scrollOffset / estimatedRowHeight).floor();

          final lastVisibleIndex =
              ((scrolledRows + visibleRows) * crossAxisCount).clamp(
                0,
                state.posts.length - 1,
              );

          prefetchManager.onScrollWithIndex(
            lastVisibleIndex: lastVisibleIndex,
            itemCount: state.posts.length,
            crossAxisCount: crossAxisCount,
          );
        }
      }
      return false;
    }

    Future<void> onRefresh() async {
      prefetchManager.reset();
      lastScrollOffset.value = 0;
      await ref.read(userProfileProvider.notifier).refresh();
    }

    void onTabChanged(ProfileTab tab) {
      if (tabController.index != tab.index) {
        tabController.animateTo(tab.index);
      }
      ref.read(userProfileProvider.notifier).switchTab(tab);
    }

    void onFollowTap() {
      ref.read(userProfileProvider.notifier).toggleFollow();
    }

    void onChatTap() {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('聊天功能开发中'),
          duration: Duration(seconds: 2),
        ),
      );
    }

    void onShareTap() {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('分享功能开发中'),
          duration: Duration(seconds: 2),
        ),
      );
    }

    void onEditProfileTap() async {
      final result = await context.push('/edit_profile');
      if (result is Map && result['updated'] == true) {
        ref
            .read(userProfileProvider.notifier)
            .applyLocalProfileUpdate(
              nickname: result['nickname']?.toString(),
              avatarPath: result['avatarPath']?.toString(),
              intro: result['intro']?.toString(),
            );
        Future.delayed(const Duration(milliseconds: 400), () {
          ref.read(userProfileProvider.notifier).refresh();
        });
        return;
      }
      if (result == true) {
        ref.read(userProfileProvider.notifier).refresh();
      }
    }

    void onSettingsTap() {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('设置功能开发中'),
          duration: Duration(seconds: 2),
        ),
      );
    }

    void showMoreOptions() {
      showModalBottomSheet(
        context: context,
        backgroundColor: Colors.transparent,
        builder: (context) => _buildMoreOptionsSheet(context),
      );
    }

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

    // 获取当前登录用户，判断是否是自己
    final currentUser = ref.watch(authProvider.select((s) => s.username));
    final isMe = currentUser != null && currentUser == username;

    // debugPrint(
    //   '[UserProfilePage] currentUser: $currentUser, target: ${widget.username}, isMe: $isMe',
    // );
    final bottomPadding = MediaQuery.of(context).padding.bottom + 20.h;

    return Scaffold(
      backgroundColor: _headerBackground,
      body: NotificationListener<ScrollNotification>(
        onNotification: handleScrollNotification,
        child: EasyRefresh.builder(
          header: MaterialHeader(
            color: const Color(0xFF3374F4),
            clamping: true,
          ),
          // 不使用 footer，改用滚动监听实现懒加载（和社区首页一致）
          onRefresh: () async {
            await onRefresh();
            return IndicatorResult.success;
          },
          childBuilder: (context, physics) {
            return NestedScrollView(
              controller: scrollController,
              physics: physics,
              headerSliverBuilder: (context, innerBoxIsScrolled) {
                return [
                  ValueListenableBuilder<double>(
                    valueListenable: appBarOpacity,
                    builder: (context, opacity, child) {
                      return SliverAppBar(
                        pinned: true,
                        floating: false,
                        toolbarHeight: kToolbarHeight,
                        systemOverlayStyle: const SystemUiOverlayStyle(
                          statusBarIconBrightness: Brightness.light,
                          statusBarBrightness: Brightness.dark,
                        ),
                        backgroundColor: _appBarCollapsedColor.withValues(
                          alpha: opacity,
                        ),
                        surfaceTintColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        elevation: 0,
                        leadingWidth: 72.w,
                        leading: Padding(
                          padding: EdgeInsets.only(left: 20.w),
                          child: CommonBackButton(
                            onPressed: () => Navigator.pop(context),
                            color: Colors.white,
                            size: 46.r,
                            padding: EdgeInsets.zero,
                          ),
                        ),
                        actions: [
                          if (!isMe)
                            IconButton(
                              icon: Icon(
                                Icons.more_horiz,
                                color: Colors.white,
                                size: 52.r,
                              ),
                              onPressed: showMoreOptions,
                            ),
                          IconButton(
                            icon: Icon(
                              Icons.share_outlined,
                              color: Colors.white,
                              size: 48.r,
                            ),
                            onPressed: onShareTap,
                          ),
                          SizedBox(width: 8.w),
                        ],
                      );
                    },
                  ),
                  SliverToBoxAdapter(
                    child: ColoredBox(
                      color: _headerBackground,
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(34.w, 10.h, 24.w, 12.h),
                        child: hasProfile
                            ? ProfileHeader(
                                profile: profile!,
                                isFollowing: isFollowing,
                                isMe: isMe,
                                onFollowTap: onFollowTap,
                                onChatTap: onChatTap,
                                onEditProfileTap: onEditProfileTap,
                                onSettingsTap: onSettingsTap,
                              )
                            : _buildHeaderSkeleton(context, appColors),
                      ),
                    ),
                  ),
                  // 将 TabBar 放在 SliverAppBar 之后，作为内容卡片的头部
                  SliverPersistentHeader(
                    pinned: true,
                    delegate: ProfileTabBarDelegate(
                      controller: tabController,
                      currentTab: currentTab,
                      onTabChanged: onTabChanged,
                      backgroundColor: _headerBackground,
                      cornerRadiusNotifier: appBarOpacity,
                    ),
                  ),
                ];
              },
              body: TabBarView(
                controller: tabController,
                children: ProfileTab.values.map((tab) {
                  return MediaQuery.removePadding(
                    context: context,
                    removeTop: true,
                    removeBottom: true,
                    child: ColoredBox(
                      color: appColors?.scaffoldBackground ?? Colors.white,
                      child: _ProfileContent(
                        tab: tab,
                        username: username,
                        physics: physics,
                        bottomPadding: bottomPadding,
                      ),
                    ),
                  );
                }).toList(),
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            ClipOval(
              child: Container(width: 144.r, height: 144.r, color: skeleton),
            ),
            SizedBox(width: 24.w),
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
                  SizedBox(height: 12.h),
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
        SizedBox(height: 12.h),
        Column(
          children: List.generate(3, (index) {
            return Padding(
              padding: EdgeInsets.only(bottom: 10.h),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  width: (520 - index * 60).w,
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
        SizedBox(height: 12.h),
        Align(
          alignment: Alignment.centerRight,
          child: Row(
            mainAxisSize: MainAxisSize.max,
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
        ),
      ],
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
}

/// 个人主页内容区域（独立组件，精确监听 Provider）
///
/// 将内容区域抽取为独立的 ConsumerWidget，实现：
/// - 精确的 Provider 监听，减少不必要的重建
/// - 正确传递 EasyRefresh 的 physics 参数，保证刷新手势正常工作
class _ProfileContent extends ConsumerWidget {
  final ProfileTab tab;
  final String username;
  final ScrollPhysics physics;
  final double bottomPadding;

  const _ProfileContent({
    required this.tab,
    required this.username,
    required this.physics,
    required this.bottomPadding,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appColors = AppColors.of(context);

    if (tab != ProfileTab.published) {
      return _buildEmptyView(context, tab, appColors);
    }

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
    final currentUsername = ref.watch(authProvider.select((s) => s.username));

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
      return _buildEmptyView(context, tab, appColors);
    }

    // 帖子列表
    return _buildPostGrid(
      context,
      posts,
      tab: tab,
      currentUsername: currentUsername,
    );
  }

  /// 构建帖子网格
  Widget _buildPostGrid(
    BuildContext context,
    List<Post> posts, {
    required ProfileTab tab,
    required String? currentUsername,
  }) {
    final appColors = AppColors.of(context);

    return CustomScrollView(
      key: PageStorageKey<String>('user_profile_post_scroll_${tab.index}'),
      physics: physics,
      slivers: [
        SliverToBoxAdapter(
          child: Container(
            color: appColors?.scaffoldBackground,
            child: Padding(
              padding: EdgeInsets.all(24.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  MasonryGridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    mainAxisSpacing: 16.h,
                    crossAxisSpacing: 16.w,
                    itemCount: posts.length,
                    itemBuilder: (context, index) {
                      final post = posts[index];
                      return PostCard(
                        key: ValueKey<String>('user_profile_post_${post.id}'),
                        data: post,
                        onTap: () => context.push(
                          '/post_detail',
                          // 个人主页进入详情时注入 ownerUsername，
                          // 让详情页明确知道当前是“从谁的主页进入”，用于隐藏自己的关注按钮。
                          extra: {'post': post, 'ownerUsername': username},
                        ),
                        onLikeTap: () {},
                        onAuthorTap: () {
                          final targetUser =
                              post.postAuthorUsername ?? username;
                          if (currentUsername == null ||
                              currentUsername.trim().isEmpty) {
                            AppToast.info('暂不支持查看其他用户主页');
                            return;
                          }
                          if (targetUser != currentUsername) {
                            AppToast.info('暂不支持查看其他用户主页');
                            return;
                          }
                          context.push('/user_profile/$targetUser');
                        },
                      );
                    },
                  ),
                  SizedBox(height: bottomPadding),
                ],
              ),
            ),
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
    final background = appColors?.scaffoldBackground;

    return CustomScrollView(
      physics: _NoBottomOverscrollPhysics(parent: physics),
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          // fillOverscroll: true,
          child: ColoredBox(
            color: background ?? Colors.transparent,
            child: Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: EdgeInsets.only(top: 360.h),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.error_outline,
                      size: 96.r,
                      color: appColors?.hintText,
                    ),
                    SizedBox(height: 32.h),
                    Text(
                      error,
                      style: TextStyle(
                        fontSize: 28.sp,
                        color: appColors?.hintText,
                      ),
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
    final background = appColors?.scaffoldBackground;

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
      physics: _NoBottomOverscrollPhysics(parent: physics),
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          // fillOverscroll: false,
          child: ColoredBox(
            color: background ?? Colors.transparent,
            child: Align(
              alignment: AlignmentGeometry.topCenter,
              child: Padding(
                padding: EdgeInsets.only(top: 360.h),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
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
      key: PageStorageKey<String>('user_profile_post_skeleton_${tab.index}'),
      physics: _NoBottomOverscrollPhysics(parent: physics),
      slivers: [
        SliverToBoxAdapter(
          child: Container(
            color: appColors?.scaffoldBackground,
            child: Padding(
              padding: EdgeInsets.all(24.w),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  MasonryGridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    mainAxisSpacing: 16.h,
                    crossAxisSpacing: 16.w,
                    itemCount: 8,
                    itemBuilder: (context, index) {
                      final coverHeight = heights[index % heights.length];
                      return Container(
                        decoration: BoxDecoration(
                          color:
                              appColors?.elevatedCardBackground ?? Colors.white,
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
                                            borderRadius: BorderRadius.circular(
                                              6.r,
                                            ),
                                          ),
                                        ),
                                      ),
                                      SizedBox(width: 10.w),
                                      Container(
                                        width: 52.w,
                                        height: 16.h,
                                        decoration: BoxDecoration(
                                          color: skeleton,
                                          borderRadius: BorderRadius.circular(
                                            6.r,
                                          ),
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
                  SizedBox(height: bottomPadding),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

