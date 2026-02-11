import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/widgets/common/app_avatar.dart';
import '../../providers/user_profile_state.dart';

/// 个人主页头部组件
///
/// 按照设计图布局：
/// - 头像在左侧，用户名和ID在右侧（横向排列）
/// - 个人标签/简介在下方（左对齐）
/// - 关注和聊天按钮在底部横向排列
class ProfileHeader extends ConsumerWidget {
  /// 用户资料
  final UserProfile profile;

  /// 是否已关注
  final bool isFollowing;

  /// 是否是当前登录用户
  final bool isMe;

  /// 关注按钮点击回调
  final VoidCallback? onFollowTap;

  /// 聊天按钮点击回调
  final VoidCallback? onChatTap;

  /// 编辑资料按钮点击回调
  final VoidCallback? onEditProfileTap;

  /// 设置按钮点击回调
  final VoidCallback? onSettingsTap;

  const ProfileHeader({
    super.key,
    required this.profile,
    this.isFollowing = false,
    this.isMe = false,
    this.onFollowTap,
    this.onChatTap,
    this.onEditProfileTap,
    this.onSettingsTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authNickname = isMe
        ? ref.watch(authProvider.select((s) => s.nickname))
        : null;
    final authAvatarPath = isMe
        ? ref.watch(authProvider.select((s) => s.avatarPath))
        : null;
    final authIntro = isMe
        ? ref.watch(authProvider.select((s) => s.intro))
        : null;

    final displayName = (authNickname?.trim().isNotEmpty == true)
        ? authNickname!.trim()
        : profile.username;
    final displayAvatar = isMe
        ? (authAvatarPath ?? profile.avatar)
        : profile.avatar;
    final displayBio = isMe ? (authIntro ?? profile.bio) : profile.bio;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildUserInfoRow(
          context,
          displayName: displayName,
          avatar: displayAvatar,
        ),
        SizedBox(height: 30.h),
        _buildBioSection(context, bio: displayBio),
        SizedBox(height: 30.h),
        _buildButtonsRow(context),
        SizedBox(height: 30.h),
      ],
    );
  }

  /// 构建用户信息行（头像 + 用户名/ID）
  Widget _buildUserInfoRow(
    BuildContext context, {
    required String displayName,
    required String? avatar,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // 用户头像
        _buildAvatar(avatar),
        SizedBox(width: 30.w),
        // 用户名和ID
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 用户名 + 设置备注按钮
              Row(
                children: [
                  Flexible(
                    child: Text(
                      displayName,
                      style: TextStyle(
                        fontSize: 40.sp,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (!isMe) ...[
                    SizedBox(width: 16.w),
                    _buildSetAliasButton(context),
                  ],
                ],
              ),
              // 用户ID（可复制）- 仅当有 PeerID 时显示
              if (profile.peerId != null && profile.peerId!.isNotEmpty) ...[
                SizedBox(height: 12.h),
                _buildUserId(context),
              ],
            ],
          ),
        ),
      ],
    );
  }

  /// 构建用户头像
  Widget _buildAvatar(String? avatar) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: 0.06),
      ),
      child: ClipOval(
        child: SizedBox(
          width: 144.r,
          height: 144.r,
          child: AppAvatar(avatar: avatar, size: 144.r),
        ),
      ),
    );
  }

  /// 构建用户ID（可复制）
  /// 显示用户的 PeerID
  Widget _buildUserId(BuildContext context) {
    final peerId = profile.peerId!;
    // 截取 PeerID 前 8 位 + ... + 后 4 位显示
    final shortId = peerId.length > 16
        ? '${peerId.substring(0, 8)}...${peerId.substring(peerId.length - 4)}'
        : peerId;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _copyUserId(context, peerId),
        borderRadius: BorderRadius.circular(12.r),
        overlayColor: WidgetStateProperty.all(
          Colors.white.withValues(alpha: 0.08),
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 0.w, vertical: 8.h),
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

  /// 构建设置备注按钮
  Widget _buildSetAliasButton(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          // TODO: 实现设置备注功能
        },
        borderRadius: BorderRadius.circular(20.r),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(20.r),
          ),
          child: Text(
            '设置备注',
            style: TextStyle(
              fontSize: 22.sp,
              color: Colors.white.withValues(alpha: 0.8),
            ),
          ),
        ),
      ),
    );
  }

  /// 构建个人简介区域（动态高度，最多5行）
  Widget _buildBioSection(BuildContext context, {required String? bio}) {
    // 简介内容
    String bioText;
    bool hasBio = bio?.isNotEmpty == true;
    if (hasBio) {
      bioText = bio ?? '';
    } else {
      bioText = '暂无简介';
    }

    return Text(
      bioText,
      style: TextStyle(
        fontSize: 26.sp,
        color: Colors.white, // 白色字体
        height: 1.4,
      ),
    );
  }

  /// 构建按钮区域（底部右对齐）
  Widget _buildButtonsRow(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (isMe)
          _buildSelfActionButtons(context)
        else
          _buildActionButtons(context),
      ],
    );
  }

  /// 构建他人主页操作按钮（关注/聊天）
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

  /// 构建自己主页操作按钮（编辑资料/设置）
  Widget _buildSelfActionButtons(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // 编辑资料按钮
        _buildEditProfileButton(),
        SizedBox(width: 20.w),
        // 设置按钮
        _buildSettingsButton(),
      ],
    );
  }

  /// 构建关注按钮 - 小尺寸蓝色填充
  Widget _buildFollowButton() {
    return SizedBox(
      height: 64.h, //稍微调小一点，适配底部对齐
      child: ElevatedButton(
        onPressed: onFollowTap,
        style:
            ElevatedButton.styleFrom(
              backgroundColor: isFollowing
                  ? Colors.transparent
                  : const Color(0xFF317EF9),
              foregroundColor: Colors.white,
              elevation: 0,
              padding: EdgeInsets.symmetric(horizontal: 28.w),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(32.r),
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
          style: TextStyle(fontSize: 26.sp, fontWeight: FontWeight.w500),
        ),
      ),
    );
  }

  /// 构建聊天按钮 - 小尺寸白色描边
  Widget _buildChatButton() {
    return SizedBox(
      height: 64.h,
      child: OutlinedButton(
        onPressed: onChatTap,
        style:
            OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(horizontal: 24.w),
              side: BorderSide(
                color: Colors.white.withValues(alpha: 0.35),
                width: 1.0, // 稍微细一点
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
          style: TextStyle(fontSize: 26.sp, fontWeight: FontWeight.w500),
        ),
      ),
    );
  }

  /// 构建编辑资料按钮 - 样式同关注按钮（未关注状态：蓝色填充）
  Widget _buildEditProfileButton() {
    return SizedBox(
      height: 64.h,
      child: ElevatedButton(
        onPressed: onEditProfileTap,
        style:
            ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF317EF9),
              foregroundColor: Colors.white,
              elevation: 0,
              padding: EdgeInsets.symmetric(horizontal: 28.w),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(32.r),
                side: BorderSide.none,
              ),
            ).copyWith(
              overlayColor: WidgetStateProperty.all(
                Colors.white.withValues(alpha: 0.10),
              ),
            ),
        child: Text(
          '编辑资料',
          style: TextStyle(fontSize: 26.sp, fontWeight: FontWeight.w500),
        ),
      ),
    );
  }

  /// 构建设置按钮 - 样式同聊天按钮（白色描边）
  Widget _buildSettingsButton() {
    return SizedBox(
      height: 64.h,
      child: OutlinedButton(
        onPressed: onSettingsTap,
        style:
            OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(horizontal: 24.w),
              side: BorderSide(
                color: Colors.white.withValues(alpha: 0.35),
                width: 1.0,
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
          '设置',
          style: TextStyle(fontSize: 26.sp, fontWeight: FontWeight.w500),
        ),
      ),
    );
  }
}
