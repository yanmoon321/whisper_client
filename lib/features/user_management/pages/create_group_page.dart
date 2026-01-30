/// 新增用户组页面
///
/// 实现用户组创建功能（模拟数据），包括：
/// - 用户组名称输入框
/// - 用户组描述输入框
/// - 成员选择区域
///
/// Requirements: 5.2
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/theme/app_colors.dart';
import '../models/models.dart';
import '../providers/user_management_provider.dart';
import '../../../core/services/toast/app_toast.dart';

/// 新增用户组页面
///
/// 满足需求 5.2: 新增用户组表单（模拟数据）
class CreateGroupPage extends ConsumerStatefulWidget {
  const CreateGroupPage({super.key});

  @override
  ConsumerState<CreateGroupPage> createState() => _CreateGroupPageState();
}

class _CreateGroupPageState extends ConsumerState<CreateGroupPage> {
  /// 表单 Key
  final _formKey = GlobalKey<FormState>();

  /// 用户组名称控制器
  final _nameController = TextEditingController();

  /// 用户组描述控制器
  final _descriptionController = TextEditingController();

  /// 是否正在提交
  bool _isSubmitting = false;

  /// 已选择的成员用户 ID
  final List<int> _selectedMemberIds = [];

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  /// 验证用户组名称
  String? _validateName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return '请输入用户组名称';
    }
    if (value.length < 2) {
      return '用户组名称至少 2 个字符';
    }
    if (value.length > 20) {
      return '用户组名称最多 20 个字符';
    }
    return null;
  }

  /// 提交表单
  ///
  /// 满足需求 5.2: 创建用户组（模拟数据）
  Future<void> _onSubmit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final request = CreateGroupRequest(
        name: _nameController.text.trim(),
        description: _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        memberIds: _selectedMemberIds.isEmpty ? null : _selectedMemberIds,
      );

      final result = await ref
          .read(userManagementProvider.notifier)
          .createGroup(request);

      if (!mounted) return;

      if (result != null) {
        // 创建成功，返回用户组列表页
        AppToast.success('用户组 "${result.name}" 创建成功', context: context);
        Navigator.of(context).pop(true);
      } else {
        // 创建失败，显示错误信息
        final error = ref.read(userManagementProvider).error;
        AppToast.error(error ?? '创建用户组失败', context: context);
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    return Scaffold(
      backgroundColor: appColors?.scaffoldBackground,
      appBar: AppBar(
        backgroundColor: appColors?.scaffoldBackground,
        elevation: 0,
        leading: IconButton(
          padding: EdgeInsets.zero,
          iconSize: 46.r,
          icon: Icon(
            Icons.arrow_back_ios_new,
            size: 46.r,
            color: appColors?.defaultTextColor,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          '新增用户组',
          style: TextStyle(
            fontSize: 36.sp,
            fontWeight: FontWeight.w600,
            color: appColors?.defaultTextColor,
          ),
        ),
        centerTitle: false,
        actions: [
          // 保存按钮
          TextButton(
            onPressed: _isSubmitting ? null : _onSubmit,
            child: _isSubmitting
                ? SizedBox(
                    width: 32.r,
                    height: 32.r,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: appColors?.primaryBlue,
                    ),
                  )
                : Text(
                    '保存',
                    style: TextStyle(
                      fontSize: 30.sp,
                      color: appColors?.primaryBlue,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
          ),
          SizedBox(width: 16.w),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(32.r),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 用户组头像区域
              _buildAvatarSection(appColors),
              SizedBox(height: 32.h),

              // 用户组名称输入框
              _buildNameField(appColors),
              SizedBox(height: 24.h),

              // 用户组描述输入框
              _buildDescriptionField(appColors),
              SizedBox(height: 32.h),

              // 成员选择区域
              _buildMemberSection(appColors),
            ],
          ),
        ),
      ),
    );
  }

  /// 构建用户组头像区域
  Widget _buildAvatarSection(AppColors? appColors) {
    return Center(
      child: GestureDetector(
        onTap: () {
          // TODO: 实现头像上传功能
          debugPrint('[CreateGroupPage] 点击头像上传');
        },
        child: Stack(
          children: [
            CircleAvatar(
              radius: 80.r,
              backgroundColor: appColors?.primaryBlue?.withValues(alpha: 0.2),
              child: Icon(
                Icons.group,
                size: 80.r,
                color: appColors?.primaryBlue,
              ),
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                padding: EdgeInsets.all(12.r),
                decoration: BoxDecoration(
                  color: appColors?.primaryBlue,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.camera_alt, size: 32.r, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 构建用户组名称输入框
  Widget _buildNameField(AppColors? appColors) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '用户组名称',
          style: TextStyle(
            fontSize: 28.sp,
            fontWeight: FontWeight.w500,
            color: appColors?.defaultTextColor,
          ),
        ),
        SizedBox(height: 12.h),
        TextFormField(
          controller: _nameController,
          validator: _validateName,
          decoration: InputDecoration(
            hintText: '请输入用户组名称',
            hintStyle: TextStyle(fontSize: 28.sp, color: appColors?.hintText),
            filled: true,
            fillColor: appColors?.cardBackground,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.r),
              borderSide: BorderSide.none,
            ),
            contentPadding: EdgeInsets.symmetric(
              horizontal: 24.w,
              vertical: 20.h,
            ),
          ),
          style: TextStyle(fontSize: 28.sp, color: appColors?.defaultTextColor),
        ),
      ],
    );
  }

  /// 构建用户组描述输入框
  Widget _buildDescriptionField(AppColors? appColors) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '描述',
          style: TextStyle(
            fontSize: 28.sp,
            fontWeight: FontWeight.w500,
            color: appColors?.defaultTextColor,
          ),
        ),
        SizedBox(height: 12.h),
        TextFormField(
          controller: _descriptionController,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: '请输入用户组描述（可选）',
            hintStyle: TextStyle(fontSize: 28.sp, color: appColors?.hintText),
            filled: true,
            fillColor: appColors?.cardBackground,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.r),
              borderSide: BorderSide.none,
            ),
            contentPadding: EdgeInsets.symmetric(
              horizontal: 24.w,
              vertical: 20.h,
            ),
          ),
          style: TextStyle(fontSize: 28.sp, color: appColors?.defaultTextColor),
        ),
      ],
    );
  }

  /// 构建成员选择区域
  Widget _buildMemberSection(AppColors? appColors) {
    final users = ref.watch(userManagementProvider).users;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '成员',
          style: TextStyle(
            fontSize: 28.sp,
            fontWeight: FontWeight.w500,
            color: appColors?.defaultTextColor,
          ),
        ),
        SizedBox(height: 12.h),
        Container(
          padding: EdgeInsets.all(24.r),
          decoration: BoxDecoration(
            color: appColors?.cardBackground,
            borderRadius: BorderRadius.circular(12.r),
          ),
          child: users.isEmpty
              ? Center(
                  child: Text(
                    '暂无可选用户',
                    style: TextStyle(
                      fontSize: 26.sp,
                      color: appColors?.hintText,
                    ),
                  ),
                )
              : Column(
                  children: users.map((user) {
                    final isSelected = _selectedMemberIds.contains(user.id);
                    return InkWell(
                      onTap: () {
                        setState(() {
                          if (isSelected) {
                            _selectedMemberIds.remove(user.id);
                          } else {
                            _selectedMemberIds.add(user.id);
                          }
                        });
                      },
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 12.h),
                        child: Row(
                          children: [
                            Icon(
                              isSelected
                                  ? Icons.check_circle
                                  : Icons.circle_outlined,
                              color: isSelected
                                  ? appColors?.primaryBlue
                                  : appColors?.hintText,
                              size: 40.r,
                            ),
                            SizedBox(width: 16.w),
                            CircleAvatar(
                              radius: 28.r,
                              backgroundColor: _getRoleColor(
                                user.role,
                              ).withValues(alpha: 0.2),
                              backgroundImage: user.avatarUrl != null
                                  ? NetworkImage(user.avatarUrl!)
                                  : null,
                              child: user.avatarUrl == null
                                  ? Text(
                                      user.username.isNotEmpty
                                          ? user.username[0].toUpperCase()
                                          : '?',
                                      style: TextStyle(
                                        fontSize: 24.sp,
                                        fontWeight: FontWeight.w600,
                                        color: _getRoleColor(user.role),
                                      ),
                                    )
                                  : null,
                            ),
                            SizedBox(width: 16.w),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    user.username,
                                    style: TextStyle(
                                      fontSize: 26.sp,
                                      color: appColors?.defaultTextColor,
                                    ),
                                  ),
                                  Text(
                                    user.role.displayName,
                                    style: TextStyle(
                                      fontSize: 22.sp,
                                      color: appColors?.explainTextColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
        ),
        if (_selectedMemberIds.isNotEmpty) ...[
          SizedBox(height: 12.h),
          Text(
            '已选择 ${_selectedMemberIds.length} 个成员',
            style: TextStyle(
              fontSize: 24.sp,
              color: appColors?.explainTextColor,
            ),
          ),
        ],
      ],
    );
  }

  /// 获取角色对应的颜色
  Color _getRoleColor(UserRole role) {
    switch (role) {
      case UserRole.superuser:
        return const Color(0xFFE91E63); // 粉红色
      case UserRole.user:
        return const Color(0xFF9E9E9E); // 灰色
    }
  }
}
