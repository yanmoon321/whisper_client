import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/common/nas_cached_image.dart';
import '../../models/post.dart';

/// 帖子卡片组件
/// 用于社区主页、个人主页、搜索结果等场景
/// 显示封面图、标题、作者头像+用户名、点赞、积分/价格
class PostCard extends StatelessWidget {
  /// 帖子数据
  final Post post;

  /// 点击卡片回调
  final VoidCallback? onTap;

  /// 点击点赞回调
  final VoidCallback? onLikeTap;

  /// 点击作者头像回调
  final VoidCallback? onAuthorTap;

  const PostCard({
    super.key,
    required this.post,
    this.onTap,
    this.onLikeTap,
    this.onAuthorTap,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // 使用 RepaintBoundary 隔离重绘，优化列表滚动性能
    return RepaintBoundary(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: appColors?.elevatedCardBackground ?? Colors.white,
            borderRadius: BorderRadius.circular(16.r),
            boxShadow: [
              BoxShadow(
                color: isDark
                    ? Colors.black.withValues(alpha: 0.2)
                    : Colors.black.withValues(alpha: 0.04),
                blurRadius: 12,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 封面图区域
              _buildCoverImage(context, appColors),
              // 内容区域
              Padding(
                padding: EdgeInsets.all(16.w),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 标题
                    _buildTitle(appColors),
                    SizedBox(height: 10.h),
                    // 积分/价格/标签
                    _buildMetaInfo(appColors),
                    SizedBox(height: 14.h),
                    // 统计信息（作者头像 + 地区 + 点赞数）
                    _buildStats(appColors),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 构建封面图
  Widget _buildCoverImage(BuildContext context, AppColors? appColors) {
    // 检查必要参数
    final uuid = post.storageUuid;
    if (post.coverImage.isEmpty ||
        uuid == null ||
        uuid.isEmpty ||
        post.postUsername.isEmpty) {
      return const SizedBox.shrink();
    }

    final placeholderColor = (appColors?.hintText ?? const Color(0xFF86909C))
        .withValues(alpha: 0.10);

    return Stack(
      children: [
        // 封面图 - 使用 NasCachedImage 通过 Dio 下载（支持 Relay 模式）
        // 使用 AspectRatio 根据封面图实际比例动态计算高度（瀑布流效果）
        AspectRatio(
          aspectRatio: 1 / post.coverAspectRatio,
          child: NasCachedImage(
            storageUuid: uuid,
            postUsername: post.postUsername,
            path: post.coverImage,
            thumbnail: true,
            fit: BoxFit.cover,
            width: double.infinity,
            memCacheWidth: 600,
            placeholder: (context) => Container(color: placeholderColor),
            errorWidget: (context, error) => Container(
              color: placeholderColor,
              child: Icon(
                Icons.image_not_supported_outlined,
                size: 56.r,
                color: (appColors?.hintText ?? const Color(0xFF86909C))
                    .withValues(alpha: 0.45),
              ),
            ),
          ),
        ),
        // 视频时长指示器
        if (post.duration != null && post.duration!.isNotEmpty)
          Positioned(
            bottom: 16.h,
            left: 16.w,
            child: _buildDurationBadge(post.duration!),
          ),
      ],
    );
  }

  /// 构建视频时长标签
  Widget _buildDurationBadge(String duration) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(24.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.play_circle_outline, color: Colors.white, size: 28.sp),
          SizedBox(width: 8.w),
          Text(
            duration,
            style: TextStyle(color: Colors.white, fontSize: 20.sp),
          ),
        ],
      ),
    );
  }

  /// 构建标题
  Widget _buildTitle(AppColors? appColors) {
    return Text(
      post.title,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 26.sp,
        fontWeight: FontWeight.w600,
        color: appColors?.defaultTextColor,
        height: 1.3,
      ),
    );
  }

  /// 构建元信息（积分/价格）
  /// 不显示标签
  Widget _buildMetaInfo(AppColors? appColors) {
    // 优先显示积分
    if (post.attachmentCost > 0) {
      return Row(
        children: [
          Icon(Icons.diamond_outlined, color: Colors.amber, size: 30.sp),
          SizedBox(width: 8.w),
          Text(
            '${post.attachmentCost}',
            style: TextStyle(
              color: Colors.amber,
              fontSize: 26.sp,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      );
    }

    // 其次显示价格
    if (post.price != null && post.price! > 0) {
      return Text(
        '¥ ${post.price}',
        style: TextStyle(
          color: const Color(0xFFFF7D00),
          fontSize: 26.sp,
          fontWeight: FontWeight.bold,
        ),
      );
    }

    // 不显示标签，返回空
    return const SizedBox.shrink();
  }

  /// 构建统计信息（作者头像 + 用户名 + 点赞数）
  Widget _buildStats(AppColors? appColors) {
    final statsColor = appColors?.hintText ?? const Color(0xFF86909C);

    return Row(
      children: [
        // 作者头像
        GestureDetector(
          onTap: onAuthorTap,
          child: ClipOval(
            child: SizedBox(
              width: 34.r,
              height: 34.r,
              child: post.authorAvatar != null && post.authorAvatar!.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: post.authorAvatar!,
                      fit: BoxFit.cover,
                      memCacheWidth: 72,
                      memCacheHeight: 72,
                      placeholder: (context, url) => Container(
                        color: appColors?.cardBackground,
                        child: Icon(
                          Icons.person,
                          size: 20.r,
                          color: appColors?.secondaryIconColor,
                        ),
                      ),
                      errorWidget: (context, url, error) => Container(
                        color: appColors?.cardBackground,
                        child: Icon(
                          Icons.person,
                          size: 20.r,
                          color: appColors?.secondaryIconColor,
                        ),
                      ),
                    )
                  : Container(
                      color: appColors?.cardBackground,
                      child: Icon(
                        Icons.person,
                        size: 18.r,
                        color: appColors?.secondaryIconColor,
                      ),
                    ),
            ),
          ),
        ),
        SizedBox(width: 12.w),
        // 用户名
        Expanded(
          child: Text(
            post.postUsername,
            style: TextStyle(fontSize: 20.sp, color: statsColor),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        // 点赞数（爱心图标）
        GestureDetector(
          onTap: onLikeTap,
          behavior: HitTestBehavior.opaque,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.favorite_border, size: 26.sp, color: statsColor),
              SizedBox(width: 6.w),
              Text(
                _formatCount(post.likes),
                style: TextStyle(fontSize: 20.sp, color: statsColor),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// 格式化数量显示
  String _formatCount(int count) {
    if (count >= 10000) {
      return '${(count / 10000).toStringAsFixed(1)}万';
    } else if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}k';
    }
    return count.toString();
  }
}
