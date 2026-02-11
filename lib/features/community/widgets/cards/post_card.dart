import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/providers/connection_provider.dart';
import '../../../../core/services/image/image_cache_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/nas_path_utils.dart';
import '../../../../core/widgets/common/app_avatar.dart';
import '../../../../core/widgets/common/nas_cached_image.dart';
import '../../../files/utils/file_format_utils.dart';
import '../../models/post.dart';
import '../../models/post_card_data.dart';

/// 帖子卡片组件
/// 用于社区主页、个人主页、搜索结果等场景
/// 显示封面图、标题、作者头像+用户名、点赞、积分/价格
///
/// 支持两种数据源：
/// - Post（本地帖子）
/// - PublicPost（公共帖子，来自 P2P 网络）
///
/// 预取优化：
/// - 加载封面缩略图时，后台预取同路径的原图
/// - 使用 ImageCacheService.prefetch 不阻塞 UI
/// - 预取优先级低于当前显示的图片
class PostCard extends ConsumerStatefulWidget {
  /// 帖子数据（实现 PostCardData 接口）
  final PostCardData data;

  /// 点击卡片回调
  final VoidCallback? onTap;

  /// 点击点赞回调
  final VoidCallback? onLikeTap;

  /// 点击作者头像回调
  final VoidCallback? onAuthorTap;

  /// 是否启用原图预取（默认启用）
  final bool enableOriginalPrefetch;

  const PostCard({
    super.key,
    required this.data,
    this.onTap,
    this.onLikeTap,
    this.onAuthorTap,
    this.enableOriginalPrefetch = true,
  });

  /// 从 Post 创建卡片（便捷构造函数）
  factory PostCard.fromPost({
    Key? key,
    required Post post,
    VoidCallback? onTap,
    VoidCallback? onLikeTap,
    VoidCallback? onAuthorTap,
    bool enableOriginalPrefetch = true,
  }) {
    return PostCard(
      key: key,
      data: post,
      onTap: onTap,
      onLikeTap: onLikeTap,
      onAuthorTap: onAuthorTap,
      enableOriginalPrefetch: enableOriginalPrefetch,
    );
  }

  @override
  ConsumerState<PostCard> createState() => _PostCardState();
}

class _PostCardState extends ConsumerState<PostCard> {
  /// 是否已触发预取（避免重复预取）
  bool _hasPrefetched = false;

  @override
  void initState() {
    super.initState();
    // 在 initState 中触发预取，确保只执行一次
    _schedulePrefetch();
  }

  @override
  void didUpdateWidget(PostCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 如果帖子数据变化，重置预取状态
    if (oldWidget.data.postId != widget.data.postId ||
        oldWidget.data.postCoverImagePath != widget.data.postCoverImagePath) {
      _hasPrefetched = false;
      _schedulePrefetch();
    }
  }

  /// 调度原图预取
  ///
  /// 在封面缩略图加载时，后台预取同路径的原图
  /// 使用 addPostFrameCallback 确保不阻塞当前帧渲染
  void _schedulePrefetch() {
    if (!widget.enableOriginalPrefetch || _hasPrefetched) return;

    // 公共帖子暂不支持预取（路径格式不同）
    if (widget.data.isPublicPost) return;

    final uuid = widget.data.postStorageUuid;
    if (!widget.data.hasCoverImage || uuid == null || uuid.isEmpty) {
      return;
    }

    _hasPrefetched = true;

    // 使用 addPostFrameCallback 延迟执行，确保不阻塞 UI
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _prefetchOriginalImage();
    });
  }

  /// 执行原图预取
  ///
  /// 使用 ImageCacheService.prefetch 后台下载原图
  /// 不阻塞 UI，预取失败也不影响用户体验
  void _prefetchOriginalImage() {
    final uuid = widget.data.postStorageUuid;
    final coverPath = widget.data.postCoverImagePath;
    final username = widget.data.postAuthorUsername;
    if (uuid == null || uuid.isEmpty || coverPath == null) return;
    if (username == null || username.isEmpty) return;

    // 构建缓存 key（与 NasCachedImage 保持一致）
    final cacheKey = NasPathUtils.buildKey(
      storageUuid: uuid,
      username: username,
      path: coverPath,
    );

    // 检查 ImageCacheService 是否已初始化
    if (!ImageCacheService.isInitialized) {
      debugPrint('[PostCard] ImageCacheService 未初始化，跳过预取');
      return;
    }

    // 获取 API 实例
    final api = ref.read(connectionProvider.notifier).api;

    // 后台预取原图（thumbnail: false）
    ImageCacheService.instance.prefetch(
      [cacheKey],
      thumbnail: false, // 预取原图
      downloader: (key) => api.downloadByKey(key, thumbnail: false),
    );

    if (kDebugMode) {
      debugPrint('[PostCard] 触发原图预取: $cacheKey');
    }
  }

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // 使用 RepaintBoundary 隔离重绘，优化列表滚动性能
    final cardBackground = appColors?.elevatedCardBackground ?? Colors.white;
    final shadowColor = isDark
        ? Colors.black.withValues(alpha: 0.2)
        : Colors.black.withValues(alpha: 0.04);

    return GestureDetector(
      onTap: widget.onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: cardBackground,
          borderRadius: BorderRadius.circular(16.r),
          boxShadow: [
            BoxShadow(
              color: shadowColor,
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16.r),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildCoverImage(context, appColors),
              Padding(
                padding: EdgeInsets.only(
                  left: 20.w,
                  top: 20.h,
                  right: 20.w,
                  bottom: 26.h,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildTitle(appColors),
                    // 附件列表预览（如果有附件，公共帖子无附件）
                    if (widget.data.postAttachments.isNotEmpty) ...[
                      SizedBox(height: 12.h),
                      _buildAttachmentPreview(appColors),
                    ],
                    SizedBox(height: 10.h),
                    _buildMetaInfo(appColors),
                    SizedBox(height: 14.h),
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
    // 检查是否有封面图
    if (!widget.data.hasCoverImage) {
      return const SizedBox.shrink();
    }

    final placeholderColor = (appColors?.hintText ?? const Color(0xFF86909C))
        .withValues(alpha: 0.10);

    return Stack(
      children: [
        // 封面图 - 根据帖子类型使用不同的加载方式
        AspectRatio(
          aspectRatio: 1 / widget.data.postCoverAspectRatio,
          child: widget.data.isPublicPost
              ? _buildPublicPostCover(placeholderColor, appColors)
              : _buildLocalPostCover(placeholderColor, appColors),
        ),
        // 视频时长指示器
        if (widget.data.postDuration != null &&
            widget.data.postDuration!.isNotEmpty)
          Positioned(
            bottom: 16.h,
            left: 16.w,
            child: _buildDurationBadge(widget.data.postDuration!),
          ),
      ],
    );
  }

  /// 构建本地帖子封面图（使用 NasCachedImage）
  Widget _buildLocalPostCover(Color placeholderColor, AppColors? appColors) {
    final uuid = widget.data.postStorageUuid;
    final coverPath = widget.data.postCoverImagePath;
    final username = widget.data.postAuthorUsername;
    if (uuid == null || coverPath == null) {
      return Container(color: placeholderColor);
    }
    if (username == null || username.isEmpty) {
      return Container(color: placeholderColor);
    }

    return NasCachedImage(
      storageUuid: uuid,
      postUsername: username,
      path: coverPath,
      thumbnail: true,
      fit: BoxFit.cover,
      width: double.infinity,
      memCacheWidth: 400,
      placeholder: (context) => Container(color: placeholderColor),
      errorWidget: (context, error) => Container(
        color: placeholderColor,
        child: Icon(
          Icons.image_not_supported_outlined,
          size: 56.r,
          color: (appColors?.hintText ?? const Color(0xFF86909C)).withValues(
            alpha: 0.45,
          ),
        ),
      ),
    );
  }

  /// 构建公共帖子封面图（使用绝对路径下载）
  Widget _buildPublicPostCover(Color placeholderColor, AppColors? appColors) {
    final coverPath = widget.data.postCoverImagePath;
    if (coverPath == null) {
      return Container(color: placeholderColor);
    }

    // 公共帖子使用绝对路径下载，通过 NasCachedImage 的 absolutePath 模式
    // 公共帖子没有缩略图，使用原图
    return NasCachedImage.absolutePath(
      path: coverPath,
      thumbnail: false,
      fit: BoxFit.cover,
      width: double.infinity,
      memCacheWidth: 400,
      placeholder: (context) => Container(color: placeholderColor),
      errorWidget: (context, error) => Container(
        color: placeholderColor,
        child: Icon(
          Icons.image_not_supported_outlined,
          size: 56.r,
          color: (appColors?.hintText ?? const Color(0xFF86909C)).withValues(
            alpha: 0.45,
          ),
        ),
      ),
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
      widget.data.postTitle,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 32.sp,
        fontWeight: FontWeight.w400,
        color: appColors?.defaultTextColor,
        height: 1.3,
      ),
    );
  }

  /// 构建附件列表预览
  /// 最多显示 3 个附件，超出显示 "..."
  Widget _buildAttachmentPreview(AppColors? appColors) {
    final attachments = widget.data.postAttachments;
    final displayCount = attachments.length > 3 ? 3 : attachments.length;
    final hasMore = attachments.length > 3;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (int i = 0; i < displayCount; i++)
          Padding(
            padding: EdgeInsets.only(bottom: i < displayCount - 1 ? 6.h : 0),
            child: _buildAttachmentItem(attachments[i], appColors),
          ),
        if (hasMore)
          Padding(
            padding: EdgeInsets.only(top: 4.h),
            child: Text(
              '...',
              style: TextStyle(fontSize: 22.sp, color: appColors?.hintText),
            ),
          ),
      ],
    );
  }

  /// 构建单个附件项
  Widget _buildAttachmentItem(
    PostAttachmentBrief attachment,
    AppColors? appColors,
  ) {
    final (iconData, iconColor) = FileFormatUtils.getFileIcon(attachment.name);

    return Row(
      children: [
        // 文件图标
        Icon(iconData, size: 24.r, color: iconColor),
        SizedBox(width: 8.w),
        // 文件名
        Expanded(
          child: Text(
            attachment.name,
            style: TextStyle(fontSize: 20.sp, color: appColors?.hintText),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  /// 构建元信息（积分/价格）
  /// 不显示标签
  Widget _buildMetaInfo(AppColors? appColors) {
    // 优先显示积分
    if (widget.data.postAttachmentCost > 0) {
      return Row(
        children: [
          Icon(Icons.diamond_outlined, color: Colors.amber, size: 30.sp),
          SizedBox(width: 8.w),
          Text(
            '${widget.data.postAttachmentCost}',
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
    final price = widget.data.postPrice;
    if (price != null && price > 0) {
      return Text(
        '¥ $price',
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

  /// 构建统计信息（作者头像 + 用户名 + 浏览量）
  Widget _buildStats(AppColors? appColors) {
    final statsColor =
        appColors?.hintText ?? const Color.fromARGB(255, 169, 200, 237);

    // 公共帖子不需要检查是否是当前用户
    String resolvedName = widget.data.postAuthorName;
    String? resolvedAvatar = widget.data.postAuthorAvatar;

    // 本地帖子检查是否是当前用户，显示最新的昵称和头像
    if (!widget.data.isPublicPost) {
      final authUsername = ref.watch(authProvider.select((s) => s.username));
      final authNickname = ref.watch(authProvider.select((s) => s.nickname));
      final authAvatarPath = ref.watch(
        authProvider.select((s) => s.avatarPath),
      );
      final identityUsername = widget.data.postAuthorUsername;
      final isMe =
          authUsername != null &&
          identityUsername != null &&
          authUsername == identityUsername;
      if (isMe) {
        resolvedAvatar = authAvatarPath;
        resolvedName = (authNickname?.trim().isNotEmpty == true)
            ? authNickname!.trim()
            : widget.data.postAuthorName;
      }
    }

    return Row(
      children: [
        // 作者头像
        GestureDetector(
          onTap: widget.onAuthorTap,
          child: AppAvatar(avatar: resolvedAvatar, size: 34.r),
        ),
        SizedBox(width: 12.w),
        // 用户名
        Expanded(
          child: Text(
            resolvedName,
            style: TextStyle(fontSize: 24.sp, color: statsColor),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        // 浏览量（眼睛图标）
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.visibility_outlined, size: 34.sp, color: statsColor),
            SizedBox(width: 6.w),
            Text(
              _formatCount(widget.data.postViews),
              style: TextStyle(fontSize: 24.sp, color: statsColor),
            ),
          ],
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
