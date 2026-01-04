import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../../core/theme/app_colors.dart';
import '../../models/group_card.dart' as model;

/// 群聊卡片组件
/// 用于社区主页展示群聊信息
/// 显示群名、描述、头像、点赞、成员数
class GroupCardWidget extends StatelessWidget {
  /// 群聊数据
  final model.GroupCard group;

  /// 点击卡片回调
  final VoidCallback? onTap;

  const GroupCardWidget({super.key, required this.group, this.onTap});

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
            borderRadius: BorderRadius.circular(24.r),
            boxShadow: [
              BoxShadow(
                color: isDark
                    ? Colors.black.withValues(alpha: 0.2)
                    : Colors.black.withValues(alpha: 0.05),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
            border: Border.all(
              color: appColors?.dividerColor ?? const Color(0xFFF0F0F0),
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 封面图区域
              _buildCoverImage(context, appColors),
              // 内容区域
              Padding(
                padding: EdgeInsets.all(20.w),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 群名
                    _buildGroupName(appColors),
                    SizedBox(height: 8.h),
                    // 描述
                    _buildDescription(appColors),
                    SizedBox(height: 24.h),
                    // 创建者信息和统计
                    _buildFooter(appColors),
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
    if (group.coverImage.isEmpty) {
      // 无封面时显示默认背景
      return Container(
        height: 200.h,
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              appColors?.primaryBlue?.withValues(alpha: 0.3) ??
                  Colors.blue.withValues(alpha: 0.3),
              appColors?.primaryBlue?.withValues(alpha: 0.1) ??
                  Colors.blue.withValues(alpha: 0.1),
            ],
          ),
        ),
        child: Center(
          child: Icon(
            Icons.group,
            size: 80.r,
            color: appColors?.primaryBlue?.withValues(alpha: 0.5),
          ),
        ),
      );
    }

    return AspectRatio(
      aspectRatio: 16 / 9,
      child: CachedNetworkImage(
        imageUrl: group.coverImage,
        fit: BoxFit.cover,
        width: double.infinity,
        // 设置内存缓存尺寸限制，优化内存占用
        memCacheWidth: 400,
        memCacheHeight: 225,
        placeholder: (context, url) => Container(
          color: appColors?.cardBackground ?? Colors.grey[200],
          child: Center(
            child: SizedBox(
              width: 48.r,
              height: 48.r,
              child: CircularProgressIndicator(
                strokeWidth: 4,
                color: appColors?.primaryBlue,
              ),
            ),
          ),
        ),
        errorWidget: (context, url, error) => Container(
          color: appColors?.cardBackground ?? Colors.grey[200],
          child: Icon(
            Icons.group,
            size: 80.r,
            color: appColors?.secondaryIconColor,
          ),
        ),
      ),
    );
  }

  /// 构建群名
  Widget _buildGroupName(AppColors? appColors) {
    return Row(
      children: [
        // 群聊图标
        Container(
          padding: EdgeInsets.all(8.r),
          decoration: BoxDecoration(
            color: appColors?.primaryBlue?.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8.r),
          ),
          child: Icon(Icons.group, size: 24.r, color: appColors?.primaryBlue),
        ),
        SizedBox(width: 12.w),
        // 群名
        Expanded(
          child: Text(
            group.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 28.sp,
              fontWeight: FontWeight.w600,
              color: appColors?.defaultTextColor,
            ),
          ),
        ),
      ],
    );
  }

  /// 构建描述
  Widget _buildDescription(AppColors? appColors) {
    if (group.description.isEmpty) {
      return const SizedBox.shrink();
    }

    return Text(
      group.description,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 24.sp,
        color: appColors?.explainTextColor ?? const Color(0xFF6C737E),
        height: 1.4,
      ),
    );
  }

  /// 构建底部信息（创建者头像、地区、点赞、成员数）
  Widget _buildFooter(AppColors? appColors) {
    final statsColor = appColors?.hintText ?? const Color(0xFF86909C);

    return Row(
      children: [
        // 创建者头像 - 使用 CachedNetworkImage 优化
        ClipOval(
          child: SizedBox(
            width: 40.r,
            height: 40.r,
            child: group.creatorAvatar.isNotEmpty
                ? CachedNetworkImage(
                    imageUrl: group.creatorAvatar,
                    fit: BoxFit.cover,
                    memCacheWidth: 80,
                    memCacheHeight: 80,
                    placeholder: (context, url) => Container(
                      color: appColors?.cardBackground,
                      child: Icon(
                        Icons.person,
                        size: 24.r,
                        color: appColors?.secondaryIconColor,
                      ),
                    ),
                    errorWidget: (context, url, error) => Container(
                      color: appColors?.cardBackground,
                      child: Icon(
                        Icons.person,
                        size: 24.r,
                        color: appColors?.secondaryIconColor,
                      ),
                    ),
                  )
                : Container(
                    color: appColors?.cardBackground,
                    child: Icon(
                      Icons.person,
                      size: 24.r,
                      color: appColors?.secondaryIconColor,
                    ),
                  ),
          ),
        ),
        SizedBox(width: 12.w),
        // 地区
        if (group.region.isNotEmpty) ...[
          Text(
            group.region,
            style: TextStyle(fontSize: 20.sp, color: statsColor),
          ),
          SizedBox(width: 16.w),
        ],
        const Spacer(),
        // 成员数
        Icon(Icons.people_outline, size: 28.sp, color: statsColor),
        SizedBox(width: 4.w),
        Text(
          _formatCount(group.memberCount),
          style: TextStyle(fontSize: 24.sp, color: statsColor),
        ),
        SizedBox(width: 24.w),
        // 点赞数
        Icon(Icons.thumb_up_off_alt, size: 28.sp, color: statsColor),
        SizedBox(width: 4.w),
        Text(
          _formatCount(group.likes),
          style: TextStyle(fontSize: 24.sp, color: statsColor),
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
