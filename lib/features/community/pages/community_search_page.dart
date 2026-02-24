import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart' show SvgPicture;
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers/auth_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/services/toast/app_toast.dart';
import '../models/post_card_data.dart';
import '../providers/community_search_provider.dart';
import '../widgets/cards/post_card.dart';

/// 社区搜索页面
class CommunitySearchPage extends ConsumerStatefulWidget {
  const CommunitySearchPage({super.key});

  @override
  ConsumerState<CommunitySearchPage> createState() =>
      _CommunitySearchPageState();
}

class _CommunitySearchPageState extends ConsumerState<CommunitySearchPage> {
  final TextEditingController _searchCtrl = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    // 自动弹出键盘
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _focusNode.dispose();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  /// 滚动到底部时加载更多
  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      ref.read(communitySearchProvider.notifier).loadMore();
    }
  }

  /// 执行搜索
  void _performSearch() {
    final text = _searchCtrl.text.trim();
    if (text.isEmpty) return;
    _focusNode.unfocus();
    ref.read(communitySearchProvider.notifier).search(text);
  }

  @override
  Widget build(BuildContext context) {
    final searchState = ref.watch(communitySearchProvider);
    final colors = Theme.of(context).extension<AppColors>()!;

    return Scaffold(
      backgroundColor: colors.scaffoldBackground,
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _buildSearchBar(colors),
            Expanded(child: _buildBody(searchState, colors)),
          ],
        ),
      ),
    );
  }

  /// 搜索栏
  Widget _buildSearchBar(AppColors colors) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 30.w, vertical: 16.h),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 80.h,
              decoration: BoxDecoration(
                color: colors.searchBoxBackground,
                borderRadius: BorderRadius.circular(40.r),
                border: Border.all(
                  color: colors.searchBoxBorder ?? Colors.transparent,
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  SizedBox(width: 28.w),
                  SvgPicture.asset(
                    'assets/icons/search_icon.svg',
                    width: 40.r,
                    height: 40.r,
                    colorFilter: ColorFilter.mode(
                      colors.searchIconColor ?? colors.hintText ?? Colors.grey,
                      BlendMode.srcIn,
                    ),
                  ),
                  SizedBox(width: 16.w),
                  Expanded(
                    child: TextField(
                      controller: _searchCtrl,
                      focusNode: _focusNode,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) => _performSearch(),
                      style: TextStyle(
                        fontSize: 28.sp,
                        color: colors.defaultTextColor,
                      ),
                      textAlignVertical: TextAlignVertical.center,
                      decoration: InputDecoration(
                        hintText: '搜索帖子',
                        hintStyle: TextStyle(
                          fontSize: 28.sp,
                          color: colors.hintText,
                        ),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  if (_searchCtrl.text.isNotEmpty)
                    GestureDetector(
                      onTap: () {
                        _searchCtrl.clear();
                        ref.read(communitySearchProvider.notifier).clear();
                        setState(() {});
                      },
                      child: Container(
                        width: 40.r,
                        height: 40.r,
                        margin: EdgeInsets.only(right: 24.w),
                        decoration: const BoxDecoration(
                          color: Color(0xFFD8D8D8),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.close,
                          size: 24.r,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  if (_searchCtrl.text.isEmpty) SizedBox(width: 24.w),
                ],
              ),
            ),
          ),
          SizedBox(width: 24.w),
          GestureDetector(
            onTap: () {
              ref.read(communitySearchProvider.notifier).clear();
              context.pop();
            },
            child: Text(
              '取消',
              style: TextStyle(fontSize: 30.sp, color: colors.explainTextColor),
            ),
          ),
        ],
      ),
    );
  }

  /// 搜索结果主体
  Widget _buildBody(CommunitySearchState searchState, AppColors colors) {
    if (searchState.isSearching) {
      return const Center(child: CircularProgressIndicator());
    }

    if (searchState.error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 96.r, color: colors.hintText),
            SizedBox(height: 24.h),
            Text(
              searchState.error!,
              style: TextStyle(fontSize: 28.sp, color: colors.hintText),
            ),
            SizedBox(height: 32.h),
            TextButton(onPressed: _performSearch, child: const Text('重试')),
          ],
        ),
      );
    }

    // 搜索过但无结果
    if (!searchState.isEmptySearch && !searchState.hasResults) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.search_off, size: 96.r, color: colors.hintText),
            SizedBox(height: 24.h),
            Text(
              '没有找到相关帖子',
              style: TextStyle(fontSize: 28.sp, color: colors.hintText),
            ),
          ],
        ),
      );
    }

    // 未搜索
    if (searchState.isEmptySearch) {
      return Center(
        child: Text(
          '输入关键词搜索帖子',
          style: TextStyle(fontSize: 28.sp, color: colors.hintText),
        ),
      );
    }

    return _buildSearchResults(searchState);
  }

  /// 搜索结果瀑布流
  Widget _buildSearchResults(CommunitySearchState searchState) {
    final bottomPadding = MediaQuery.of(context).padding.bottom + 40.h;

    return MasonryGridView.builder(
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
      itemCount:
          searchState.results.length + (searchState.isLoadingMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (index >= searchState.results.length) {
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

        final post = searchState.results[index];
        return PostCard(
          key: ValueKey<String>('search_post_${post.id}'),
          data: post,
          onTap: () =>
              context.push('/post_detail', extra: post as PostCardData),
          // 与社区首页/详情页保持一致：仅用稳定 username 跳转作者主页。
          onAuthorTap: () => _navigateToUserProfile(post.postAuthorUsername),
        );
      },
    );
  }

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
}
