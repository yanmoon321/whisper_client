import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/common/app_avatar.dart';
import '../providers/edit_profile_provider.dart';
import 'edit_text_page.dart';

/// 编辑个人资料页面
///
/// 满足需求：
/// - 参考用户提供的截图设计
/// - 深色头部区域展示头像
/// - 白色卡片区域展示可编辑项
/// - 点击头像弹出内置头像选择
/// - 点击昵称/简介从右向左滑入编辑页面
/// - 用户名（ID）不可编辑
class EditProfilePage extends ConsumerStatefulWidget {
  const EditProfilePage({super.key});

  @override
  ConsumerState<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends ConsumerState<EditProfilePage> {
  @override
  void initState() {
    super.initState();
    // 初始化编辑数据
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(editProfileProvider.notifier).initialize();
    });
  }

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final state = ref.watch(editProfileProvider);

    return Scaffold(
      // 禁用键盘弹出时的自动布局调整，避免重建
      resizeToAvoidBottomInset: false,
      backgroundColor: appColors?.surfaceBackground ?? Colors.grey[100],
      body: Column(
        children: [
          // 深色头部区域
          _buildHeader(context, appColors, state),
          // 白色卡片编辑区域
          Expanded(child: _buildEditForm(context, appColors, state)),
        ],
      ),
    );
  }

  /// 构建深色头部区域
  Widget _buildHeader(
    BuildContext context,
    AppColors? appColors,
    EditProfileState state,
  ) {
    // 只监听 padding，避免被 viewInsets 变化触发重建
    final statusBarHeight = MediaQuery.paddingOf(context).top;

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Color(0xFF2B2F33), // 深色头部背景，与个人主页一致
      ),
      child: Column(
        children: [
          // 状态栏占位
          SizedBox(height: statusBarHeight),
          // AppBar
          _buildAppBar(context, appColors, state),
          // 头像区域
          SizedBox(height: 40.h),
          _buildAvatarSection(context, appColors, state),
          SizedBox(height: 60.h),
        ],
      ),
    );
  }

  /// 构建 AppBar
  Widget _buildAppBar(
    BuildContext context,
    AppColors? appColors,
    EditProfileState state,
  ) {
    return Container(
      height: 88.h,
      padding: EdgeInsets.symmetric(horizontal: 20.w),
      child: Row(
        children: [
          // 返回按钮
          IconButton(
            icon: Icon(Icons.arrow_back_ios, color: Colors.white, size: 44.sp),
            onPressed: () => context.pop(),
          ),
          const Spacer(),
          // 保存按钮
          if (state.hasChanges)
            TextButton(
              onPressed: state.isSaving ? null : () => _handleSave(context),
              child: state.isSaving
                  ? SizedBox(
                      width: 40.w,
                      height: 40.w,
                      child: const CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Text(
                      '保存',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 32.sp,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
            ),
        ],
      ),
    );
  }

  /// 构建头像区域
  Widget _buildAvatarSection(
    BuildContext context,
    AppColors? appColors,
    EditProfileState state,
  ) {
    return GestureDetector(
      onTap: () => _handleAvatarTap(context, state),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // 头像
          AppAvatar(
            avatar: state.newAvatarPath ?? state.avatarPath,
            size: 200.r,
            showBorder: true,
            borderColor: Colors.white.withValues(alpha: 0.3),
            borderWidth: 4.w,
          ),
          // 相机图标
          Container(
            width: 80.r,
            height: 80.r,
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.4),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.camera_alt_outlined,
              color: Colors.white,
              size: 48.sp,
            ),
          ),
        ],
      ),
    );
  }

  /// 构建编辑表单
  Widget _buildEditForm(
    BuildContext context,
    AppColors? appColors,
    EditProfileState state,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: appColors?.elevatedCardBackground ?? Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(32.r),
          topRight: Radius.circular(32.r),
        ),
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(vertical: 20.h),
        child: Column(
          children: [
            // 名字（昵称）
            _buildEditItem(
              context,
              appColors: appColors,
              label: '名字',
              value: state.nickname,
              onTap: () => _handleEditNickname(context, state),
            ),
            _buildDivider(appColors),
            // ID（PeerID，不可编辑）
            _buildEditItem(
              context,
              appColors: appColors,
              label: 'ID',
              value: _formatId(state.userPeerId),
              maxLines: null,
              overflow: TextOverflow.visible,
              showArrow: false,
              onTap: null,
            ),
            _buildDivider(appColors, fullWidth: true),
            // 简介
            _buildEditItem(
              context,
              appColors: appColors,
              label: '简介',
              value: state.intro ?? '没有都留下～',
              isPlaceholder: state.intro == null || state.intro!.isEmpty,
              onTap: () => _handleEditIntro(context, state),
            ),
          ],
        ),
      ),
    );
  }

  String _formatId(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return '';
    if (v.length > 16) {
      return '${v.substring(0, 18)}...${v.substring(v.length - 4)}';
    }
    return v;
  }

  /// 构建编辑项
  Widget _buildEditItem(
    BuildContext context, {
    required AppColors? appColors,
    required String label,
    required String? value,
    int? maxLines,
    TextOverflow? overflow,
    bool showArrow = true,
    bool isPlaceholder = false,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 36.h),
        child: Row(
          children: [
            // 标签
            SizedBox(
              width: 120.w,
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 32.sp,
                  color: appColors?.explainTextColor ?? Colors.grey[600],
                ),
              ),
            ),
            // 值
            Expanded(
              child: Text(
                value ?? '',
                style: TextStyle(
                  fontSize: 32.sp,
                  color: isPlaceholder
                      ? (appColors?.hintText ?? Colors.grey[400])
                      : (appColors?.defaultTextColor ?? Colors.black87),
                ),
                maxLines: maxLines ?? 1,
                overflow: overflow ?? TextOverflow.ellipsis,
              ),
            ),
            // 箭头
            if (showArrow)
              Icon(
                Icons.chevron_right,
                color: appColors?.hintText ?? Colors.grey[400],
                size: 48.sp,
              ),
          ],
        ),
      ),
    );
  }

  /// 构建分隔线
  Widget _buildDivider(AppColors? appColors, {bool fullWidth = false}) {
    return Container(
      margin: fullWidth ? null : EdgeInsets.only(left: 152.w),
      height: 1.h,
      color: appColors?.dividerColor ?? Colors.grey[200],
    );
  }

  /// 处理头像点击
  Future<void> _handleAvatarTap(
    BuildContext context,
    EditProfileState state,
  ) async {
    final initialSelected = ((state.newAvatarPath ?? state.avatarPath) ?? '')
        .trim();
    String tempSelected = initialSelected;

    final result = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        final appColors = AppColors.of(context);
        return StatefulBuilder(
          builder: (context, setModalState) {
            // 使用 sizeOf 避免被其他 MediaQuery 属性变化触发重建
            final maxHeight = MediaQuery.sizeOf(context).height * 0.75;
            final primary = appColors?.primaryBlue ?? const Color(0xFF2F6BFF);

            return SafeArea(
              top: false,
              child: Container(
                constraints: BoxConstraints(maxHeight: maxHeight),
                decoration: BoxDecoration(
                  color: appColors?.elevatedCardBackground ?? Colors.white,
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(32.r),
                  ),
                ),
                padding: EdgeInsets.only(
                  left: 32.w,
                  right: 32.w,
                  top: 24.h,
                  bottom: 24.h + MediaQuery.paddingOf(context).bottom,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 72.w,
                        height: 6.h,
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(99.r),
                        ),
                      ),
                    ),
                    SizedBox(height: 20.h),
                    Text(
                      '选择头像',
                      style: TextStyle(
                        fontSize: 32.sp,
                        fontWeight: FontWeight.w600,
                        color: appColors?.defaultTextColor ?? Colors.black87,
                      ),
                    ),
                    SizedBox(height: 20.h),
                    Center(
                      child: AppAvatar(
                        avatar: tempSelected,
                        size: 140.r,
                        showBorder: true,
                        borderColor: Colors.black.withValues(alpha: 0.08),
                        borderWidth: 2.w,
                      ),
                    ),
                    SizedBox(height: 20.h),
                    Expanded(
                      child: SingleChildScrollView(
                        child: Wrap(
                          spacing: 24.w,
                          runSpacing: 24.h,
                          children: [
                            GestureDetector(
                              onTap: () {
                                setModalState(() {
                                  tempSelected = '';
                                });
                              },
                              child: Container(
                                padding: EdgeInsets.all(4.r),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: tempSelected.isEmpty
                                        ? primary
                                        : Colors.transparent,
                                    width: 4.w,
                                  ),
                                ),
                                child: AppAvatar(avatar: '', size: 96.r),
                              ),
                            ),
                            ...BuiltinAvatars.keys.map((key) {
                              final isSelected = tempSelected == key;
                              return GestureDetector(
                                onTap: () {
                                  setModalState(() {
                                    tempSelected = key;
                                  });
                                },
                                child: Container(
                                  padding: EdgeInsets.all(4.r),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: isSelected
                                          ? primary
                                          : Colors.transparent,
                                      width: 4.w,
                                    ),
                                  ),
                                  child: AppAvatar(avatar: key, size: 96.r),
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: 20.h),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.of(context).pop(),
                            style: OutlinedButton.styleFrom(
                              padding: EdgeInsets.symmetric(vertical: 16.h),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12.r),
                              ),
                              side: BorderSide(
                                color: appColors?.dividerColor ?? Colors.grey,
                              ),
                            ),
                            child: Text(
                              '取消',
                              style: TextStyle(
                                fontSize: 28.sp,
                                color: appColors?.explainTextColor,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 16.w),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () {
                              Navigator.of(context).pop(
                                tempSelected.isEmpty
                                    ? '__reset__'
                                    : tempSelected,
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primary,
                              foregroundColor: Colors.white,
                              padding: EdgeInsets.symmetric(vertical: 16.h),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12.r),
                              ),
                            ),
                            child: Text(
                              '完成',
                              style: TextStyle(
                                fontSize: 28.sp,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (!context.mounted || result == null) return;

    if (result == '__reset__') {
      ref.read(editProfileProvider.notifier).updateAvatar('');
      return;
    }

    ref.read(editProfileProvider.notifier).updateAvatar(result);
  }

  /// 处理编辑昵称
  Future<void> _handleEditNickname(
    BuildContext context,
    EditProfileState state,
  ) async {
    final result = await Navigator.of(context).push<String>(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => EditTextPage(
          title: '修改名字',
          initialValue: state.nickname ?? '',
          hintText: '请输入您的名字',
          maxLength: 20,
        ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return SlideTransition(
            position:
                Tween<Offset>(
                  begin: const Offset(1.0, 0.0),
                  end: Offset.zero,
                ).animate(
                  CurvedAnimation(
                    parent: animation,
                    curve: Curves.easeOutCubic,
                  ),
                ),
            child: child,
          );
        },
      ),
    );

    if (!context.mounted) return;
    if (result != null) {
      ref.read(editProfileProvider.notifier).updateNickname(result);
    }
  }

  /// 处理编辑简介
  Future<void> _handleEditIntro(
    BuildContext context,
    EditProfileState state,
  ) async {
    final result = await Navigator.of(context).push<String>(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => EditTextPage(
          title: '修改简介',
          initialValue: state.intro ?? '',
          hintText: '介绍一下自己吧',
          maxLength: 200,
          maxLines: 5,
        ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return SlideTransition(
            position:
                Tween<Offset>(
                  begin: const Offset(1.0, 0.0),
                  end: Offset.zero,
                ).animate(
                  CurvedAnimation(
                    parent: animation,
                    curve: Curves.easeOutCubic,
                  ),
                ),
            child: child,
          );
        },
      ),
    );

    if (!context.mounted) return;
    if (result != null) {
      ref.read(editProfileProvider.notifier).updateIntro(result);
    }
  }

  /// 处理保存
  Future<void> _handleSave(BuildContext context) async {
    final success = await ref.read(editProfileProvider.notifier).save();

    if (!context.mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('保存成功'),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          margin: EdgeInsets.all(32.w),
        ),
      );
      final latest = ref.read(editProfileProvider);
      context.pop({
        'updated': true,
        'nickname': latest.nickname,
        'avatarPath': latest.avatarPath,
        'intro': latest.intro,
      });
    } else {
      final state = ref.read(editProfileProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(state.error ?? '保存失败'),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          margin: EdgeInsets.all(32.w),
        ),
      );
    }
  }
}
