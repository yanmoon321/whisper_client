import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../providers/user_profile_state.dart';

/// 个人主页头部组件
///
/// 按照设计图布局：
/// - 头像在左侧，用户名和ID在右侧（横向排列）
/// - 个人标签/简介在下方（左对齐，每行一个）
/// - 关注和聊天按钮在底部横向排列
class ProfileHeader extends StatelessWidget {
  /// 用户资料
  final UserProfile profile;

  /// 是否已关注
  final bool isFollowing;

  /// 关注按钮点击回调
  final VoidCallback? onFollowTap;

  /// 聊天按钮点击回调
  final VoidCallback? onChatTap;

  const ProfileHeader({
    super.key,
    required this.profile,
    this.isFollowing = false,
    this.onFollowTap,
    this.onChatTap,
  });

  @override
  Widget build(BuildContext context) {
    // 移除背景色，让父组件控制背景
    return Padding(
      padding: EdgeInsets.fromLTRB(32.w, 24.h, 32.w, 32.h),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 头像 + 用户名/ID 横向排列
          _buildUserInfoRow(context),
          SizedBox(height: 24.h),
          // 个人标签 + 关注/聊天按钮（左右布局）
          _buildBioAndButtons(context),
        ],
      ),
    );
  }

  /// 构建用户信息行（头像 + 用户名/ID）
  Widget _buildUserInfoRow(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // 用户头像
        _buildAvatar(),
        SizedBox(width: 24.w),
        // 用户名和ID
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 用户名
              Text(
                profile.username,
                style: TextStyle(
                  fontSize: 40.sp,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              SizedBox(height: 12.h),
              // 用户ID（可复制）
              _buildUserId(context),
            ],
          ),
        ),
      ],
    );
  }

  /// 构建用户头像
  Widget _buildAvatar() {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: 0.06),
      ),
      child: ClipOval(
        child: SizedBox(
          width: 144.r,
          height: 144.r,
          child: profile.avatar != null && profile.avatar!.isNotEmpty
              ? CachedNetworkImage(
                  imageUrl: profile.avatar!,
                  fit: BoxFit.cover,
                  memCacheWidth: 288,
                  memCacheHeight: 288,
                  placeholder: (context, url) => Container(
                    color: Colors.white.withValues(alpha: 0.08),
                    child: Icon(
                      Icons.person,
                      size: 72.r,
                      color: Colors.white.withValues(alpha: 0.35),
                    ),
                  ),
                  errorWidget: (context, url, error) => Container(
                    color: Colors.white.withValues(alpha: 0.08),
                    child: Icon(
                      Icons.person,
                      size: 72.r,
                      color: Colors.white.withValues(alpha: 0.35),
                    ),
                  ),
                )
              : Container(
                  color: Colors.white.withValues(alpha: 0.08),
                  child: Icon(
                    Icons.person,
                    size: 72.r,
                    color: Colors.white.withValues(alpha: 0.35),
                  ),
                ),
        ),
      ),
    );
  }

  /// 构建用户ID（可复制）
  /// 显示用户的 PeerID
  Widget _buildUserId(BuildContext context) {
    // 优先使用 PeerID，如果没有则使用 id
    final displayId = profile.peerId ?? profile.id;
    // 截取 PeerID 前 8 位 + ... + 后 4 位显示
    final shortId = displayId.length > 16
        ? '${displayId.substring(0, 8)}...${displayId.substring(displayId.length - 4)}'
        : displayId;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _copyUserId(context, displayId),
        borderRadius: BorderRadius.circular(12.r),
        overlayColor: WidgetStateProperty.all(
          Colors.white.withValues(alpha: 0.08),
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'ID: $shortId',
                style: TextStyle(
                  fontSize: 26.sp,
                  color: Colors.white.withValues(alpha: 0.55),
                ),
              ),
              SizedBox(width: 12.w),
              Icon(
                Icons.copy_rounded,
                size: 28.r,
                color: Colors.white.withValues(alpha: 0.55),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 复制用户ID
  void _copyUserId(BuildContext context, String id) {
    Clipboard.setData(ClipboardData(text: id));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('用户ID已复制'),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        margin: EdgeInsets.all(32.w),
      ),
    );
  }

  /// 构建个人标签/简介（左对齐，每行一个标签）+ 右侧按钮
  Widget _buildBioAndButtons(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // 左侧：个人标签
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 个人标签（每行一个，带emoji前缀）
              ...profile.tags.map(
                (tag) => Padding(
                  padding: EdgeInsets.only(bottom: 8.h),
                  child: Text(
                    tag,
                    style: TextStyle(
                      fontSize: 28.sp,
                      color: Colors.white.withValues(alpha: 0.9),
                      height: 1.4,
                    ),
                  ),
                ),
              ),
              // 个人简介
              if (profile.bio != null && profile.bio!.isNotEmpty)
                Text(
                  profile.bio!,
                  style: TextStyle(
                    fontSize: 26.sp,
                    color: Colors.white.withValues(alpha: 0.55),
                    height: 1.4,
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
            ],
          ),
        ),
        // 右侧：关注/聊天按钮
        _buildActionButtons(context),
      ],
    );
  }

  /// 构建操作按钮（关注/聊天）- 小尺寸，右对齐
  Widget _buildActionButtons(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // 关注按钮
        _buildFollowButton(),
        SizedBox(width: 20.w),
        // 聊天按钮
        _buildChatButton(),
      ],
    );
  }

  /// 构建关注按钮 - 小尺寸蓝色填充
  Widget _buildFollowButton() {
    return SizedBox(
      height: 72.h,
      child: ElevatedButton(
        onPressed: onFollowTap,
        style:
            ElevatedButton.styleFrom(
              backgroundColor: isFollowing
                  ? Colors.transparent
                  : const Color(0xFF317EF9),
              foregroundColor: Colors.white,
              elevation: 0,
              padding: EdgeInsets.symmetric(horizontal: 36.w),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(36.r),
                side: isFollowing
                    ? BorderSide(color: Colors.white.withValues(alpha: 0.35))
                    : BorderSide.none,
              ),
            ).copyWith(
              overlayColor: WidgetStateProperty.all(
                Colors.white.withValues(alpha: 0.10),
              ),
            ),
        child: Text(
          isFollowing ? '已关注' : '关注',
          style: TextStyle(fontSize: 28.sp, fontWeight: FontWeight.w500),
        ),
      ),
    );
  }

  /// 构建聊天按钮 - 小尺寸白色描边
  Widget _buildChatButton() {
    return SizedBox(
      height: 72.h,
      child: OutlinedButton(
        onPressed: onChatTap,
        style:
            OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(horizontal: 28.w),
              side: BorderSide(
                color: Colors.white.withValues(alpha: 0.35),
                width: 1.5,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(36.r),
              ),
            ).copyWith(
              overlayColor: WidgetStateProperty.all(
                Colors.white.withValues(alpha: 0.10),
              ),
            ),
        child: Text(
          '聊天',
          style: TextStyle(fontSize: 28.sp, fontWeight: FontWeight.w500),
        ),
      ),
    );
  }
}
