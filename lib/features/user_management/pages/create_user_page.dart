/// 新增用户页面
///
/// 实现用户创建功能，包括：
/// - 头像上传区域（相机图标）
/// - 用户名、密码、确认密码输入框
/// - 随机密码功能
/// - 设置为管理员开关
/// - 备注输入框
/// - 存储空间分配区域
/// - 用户组选择区域
///
/// Requirements: 2.2, 2.3, 2.4, 2.5, 2.6, 2.7, 2.8, 2.9, 4.1
library;

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/theme/app_colors.dart';
import '../widgets/storage_allocation_sheet.dart';
import '../models/models.dart';
import '../data/user_management_repository.dart';
import '../providers/user_management_provider.dart';
import '../../../core/services/toast/app_toast.dart';
import '../../../core/utils/error_handler.dart';

/// 新增用户页面
///
/// 满足需求 2.2: 创建用户时需要用户名和密码输入框
/// 满足需求 2.3: 随机密码功能
/// 满足需求 2.4: 设置为管理员开关
/// 满足需求 2.5: 备注输入框
/// 满足需求 2.6: 用户组选择（模拟数据）
/// 满足需求 2.7, 2.8, 2.9: 表单提交和 API 调用
/// 满足需求 4.1: 存储空间分配区域
class CreateUserPage extends ConsumerStatefulWidget {
  const CreateUserPage({super.key});

  @override
  ConsumerState<CreateUserPage> createState() => _CreateUserPageState();
}

class _CreateUserPageState extends ConsumerState<CreateUserPage> {
  /// 表单 Key
  final _formKey = GlobalKey<FormState>();

  /// 用户名控制器
  final _usernameController = TextEditingController();

  /// 密码控制器
  final _passwordController = TextEditingController();

  /// 确认密码控制器
  final _confirmPasswordController = TextEditingController();

  /// 备注控制器
  final _noteController = TextEditingController();

  /// 是否显示密码
  bool _obscurePassword = true;

  /// 是否显示确认密码
  bool _obscureConfirmPassword = true;

  /// 是否设置为管理员
  bool _isAdmin = false;

  /// 是否正在提交
  bool _isSubmitting = false;

  /// 已选择的存储空间分配
  final List<StorageAllocation> _selectedStorageAllocations = [];

  /// 已选择的用户组 ID
  final List<String> _selectedGroupIds = [];

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  /// 生成随机密码
  ///
  /// 满足需求 2.3: 随机密码功能
  /// 生成至少 8 位，包含字母和数字的密码
  String _generateRandomPassword() {
    const letters = 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ';
    const numbers = '0123456789';
    const allChars = letters + numbers;
    final random = Random.secure();

    // 确保至少包含一个字母和一个数字
    final password = StringBuffer();
    password.write(letters[random.nextInt(letters.length)]);
    password.write(numbers[random.nextInt(numbers.length)]);

    // 填充剩余字符（总长度 8-12 位）
    final remainingLength = 6 + random.nextInt(5); // 6-10 个额外字符
    for (var i = 0; i < remainingLength; i++) {
      password.write(allChars[random.nextInt(allChars.length)]);
    }

    // 打乱密码字符顺序
    final chars = password.toString().split('');
    chars.shuffle(random);
    return chars.join();
  }

  /// 点击随机密码按钮
  ///
  /// 满足需求 2.3: 点击"随机密码"生成随机密码并填入密码框
  void _onRandomPasswordTap() {
    final password = _generateRandomPassword();
    _passwordController.text = password;
    _confirmPasswordController.text = password;
    setState(() {
      _obscurePassword = false;
      _obscureConfirmPassword = false;
    });
  }

  /// 验证用户名
  String? _validateUsername(String? value) {
    if (value == null || value.trim().isEmpty) {
      return '请输入用户名';
    }
    if (value.length < 2) {
      return '用户名至少 2 个字符';
    }
    if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(value)) {
      return '用户名只能包含字母、数字和下划线';
    }
    return null;
  }

  /// 验证密码
  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return '请输入密码';
    }
    if (value.length < 6) {
      return '密码至少 6 个字符';
    }
    return null;
  }

  /// 验证确认密码
  String? _validateConfirmPassword(String? value) {
    if (value == null || value.isEmpty) {
      return '请确认密码';
    }
    if (value != _passwordController.text) {
      return '两次输入的密码不一致';
    }
    return null;
  }

  /// 提交表单
  ///
  /// 满足需求 2.7: 调用真实 API 创建用户
  /// 满足需求 2.8: 处理成功响应
  /// 满足需求 2.9: 处理失败响应
  Future<void> _onSubmit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final request = CreateUserRequest(
        username: _usernameController.text.trim(),
        password: _passwordController.text,
        isAdmin: _isAdmin,
        note: _noteController.text.trim().isEmpty
            ? null
            : _noteController.text.trim(),
        storageAllocations: _selectedStorageAllocations.isEmpty
            ? null
            : _selectedStorageAllocations,
        groupIds: _selectedGroupIds.isEmpty ? null : _selectedGroupIds,
      );

      final result = await ref
          .read(userManagementProvider.notifier)
          .createUser(request);

      if (!mounted) return;

      // 满足需求 2.8: 创建成功，返回用户列表页
      AppToast.success('用户 "${result.username}" 创建成功', context: context);
      Navigator.of(context).pop(true);
    } on UsernameExistsException {
      if (!mounted) return;
      AppToast.error('用户名已存在', context: context);
    } catch (e) {
      if (!mounted) return;
      // 满足需求 2.9: 创建失败，使用 ErrorHandler 处理
      ErrorHandler.handle(e, context: context);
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
          '新增用户',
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
              // 头像上传区域
              _buildAvatarSection(appColors),
              SizedBox(height: 32.h),

              // 用户名输入框
              _buildUsernameField(appColors),
              SizedBox(height: 24.h),

              // 密码输入框
              _buildPasswordField(appColors),
              SizedBox(height: 24.h),

              // 确认密码输入框
              _buildConfirmPasswordField(appColors),
              SizedBox(height: 24.h),

              // 设置为管理员开关
              _buildAdminSwitch(appColors),
              SizedBox(height: 24.h),

              // 备注输入框
              _buildNoteField(appColors),
              SizedBox(height: 32.h),

              // 存储空间分配区域
              _buildStorageAllocationSection(appColors),
              SizedBox(height: 32.h),

              // 用户组选择区域
              _buildUserGroupSection(appColors),
            ],
          ),
        ),
      ),
    );
  }

  /// 构建头像上传区域
  ///
  /// 满足需求 2.2: 头像上传区域（相机图标）
  Widget _buildAvatarSection(AppColors? appColors) {
    return Center(
      child: GestureDetector(
        onTap: () {
          // TODO: 实现头像上传功能
          debugPrint('[CreateUserPage] 点击头像上传');
        },
        child: Stack(
          children: [
            CircleAvatar(
              radius: 80.r,
              backgroundColor: appColors?.dividerColor,
              child: Icon(Icons.person, size: 80.r, color: appColors?.hintText),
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

  /// 构建用户名输入框
  ///
  /// 满足需求 2.2: 用户名输入框
  Widget _buildUsernameField(AppColors? appColors) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '用户名',
          style: TextStyle(
            fontSize: 28.sp,
            fontWeight: FontWeight.w500,
            color: appColors?.defaultTextColor,
          ),
        ),
        SizedBox(height: 12.h),
        TextFormField(
          controller: _usernameController,
          validator: _validateUsername,
          decoration: InputDecoration(
            hintText: '请输入用户名',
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

  /// 构建密码输入框
  ///
  /// 满足需求 2.2: 密码输入框
  /// 满足需求 2.3: 随机密码按钮
  Widget _buildPasswordField(AppColors? appColors) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '密码',
              style: TextStyle(
                fontSize: 28.sp,
                fontWeight: FontWeight.w500,
                color: appColors?.defaultTextColor,
              ),
            ),
            // 随机密码按钮
            GestureDetector(
              onTap: _onRandomPasswordTap,
              child: Text(
                '随机密码',
                style: TextStyle(
                  fontSize: 26.sp,
                  color: appColors?.primaryBlue,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: 12.h),
        TextFormField(
          controller: _passwordController,
          validator: _validatePassword,
          obscureText: _obscurePassword,
          decoration: InputDecoration(
            hintText: '请输入密码',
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
            suffixIcon: IconButton(
              icon: Icon(
                _obscurePassword ? Icons.visibility_off : Icons.visibility,
                color: appColors?.hintText,
              ),
              onPressed: () {
                setState(() => _obscurePassword = !_obscurePassword);
              },
            ),
          ),
          style: TextStyle(fontSize: 28.sp, color: appColors?.defaultTextColor),
        ),
      ],
    );
  }

  /// 构建确认密码输入框
  ///
  /// 满足需求 2.2: 确认密码输入框
  Widget _buildConfirmPasswordField(AppColors? appColors) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '确认密码',
          style: TextStyle(
            fontSize: 28.sp,
            fontWeight: FontWeight.w500,
            color: appColors?.defaultTextColor,
          ),
        ),
        SizedBox(height: 12.h),
        TextFormField(
          controller: _confirmPasswordController,
          validator: _validateConfirmPassword,
          obscureText: _obscureConfirmPassword,
          decoration: InputDecoration(
            hintText: '请再次输入密码',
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
            suffixIcon: IconButton(
              icon: Icon(
                _obscureConfirmPassword
                    ? Icons.visibility_off
                    : Icons.visibility,
                color: appColors?.hintText,
              ),
              onPressed: () {
                setState(
                  () => _obscureConfirmPassword = !_obscureConfirmPassword,
                );
              },
            ),
          ),
          style: TextStyle(fontSize: 28.sp, color: appColors?.defaultTextColor),
        ),
      ],
    );
  }

  /// 构建设置为管理员开关
  ///
  /// 满足需求 2.4: 设置为管理员开关
  Widget _buildAdminSwitch(AppColors? appColors) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 16.h),
      decoration: BoxDecoration(
        color: appColors?.cardBackground,
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '设置为管理员',
            style: TextStyle(
              fontSize: 28.sp,
              color: appColors?.defaultTextColor,
            ),
          ),
          Switch(
            value: _isAdmin,
            onChanged: (value) {
              setState(() => _isAdmin = value);
            },
            activeTrackColor: appColors?.primaryBlue,
          ),
        ],
      ),
    );
  }

  /// 构建备注输入框
  ///
  /// 满足需求 2.5: 备注输入框
  Widget _buildNoteField(AppColors? appColors) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '备注',
          style: TextStyle(
            fontSize: 28.sp,
            fontWeight: FontWeight.w500,
            color: appColors?.defaultTextColor,
          ),
        ),
        SizedBox(height: 12.h),
        TextFormField(
          controller: _noteController,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: '请输入备注（可选）',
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

  /// 构建存储空间分配区域
  ///
  /// 满足需求 4.1: 存储空间分配区域
  Widget _buildStorageAllocationSection(AppColors? appColors) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '存储空间',
              style: TextStyle(
                fontSize: 28.sp,
                fontWeight: FontWeight.w500,
                color: appColors?.defaultTextColor,
              ),
            ),
            GestureDetector(
              onTap: _onStorageSettingsTap,
              child: Text(
                '设置',
                style: TextStyle(
                  fontSize: 26.sp,
                  color: appColors?.primaryBlue,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: 12.h),
        Container(
          padding: EdgeInsets.all(24.r),
          decoration: BoxDecoration(
            color: appColors?.cardBackground,
            borderRadius: BorderRadius.circular(12.r),
          ),
          child: _selectedStorageAllocations.isEmpty
              ? Center(
                  child: Text(
                    '暂未分配存储空间',
                    style: TextStyle(
                      fontSize: 26.sp,
                      color: appColors?.hintText,
                    ),
                  ),
                )
              : Column(
                  children: _selectedStorageAllocations.map((storage) {
                    return Padding(
                      padding: EdgeInsets.only(bottom: 12.h),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            storage.storageName,
                            style: TextStyle(
                              fontSize: 26.sp,
                              color: appColors?.defaultTextColor,
                            ),
                          ),
                          Text(
                            storage.quotaDisplayText,
                            style: TextStyle(
                              fontSize: 26.sp,
                              color: appColors?.explainTextColor,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
        ),
      ],
    );
  }

  /// 点击存储空间设置
  ///
  /// 满足需求 4.1: 点击"设置"打开存储空间选择弹窗
  void _onStorageSettingsTap() async {
    final result = await StorageAllocationSheet.show(
      context: context,
      ref: ref,
      allocatedStorages: _selectedStorageAllocations,
    );

    if (result != null && mounted) {
      setState(() {
        _selectedStorageAllocations.clear();
        _selectedStorageAllocations.addAll(result);
      });
    }
  }

  /// 构建用户组选择区域
  ///
  /// 满足需求 2.6: 用户组选择（模拟数据）
  Widget _buildUserGroupSection(AppColors? appColors) {
    final groups = ref.watch(userManagementProvider).groups;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '所在用户组',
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
          child: groups.isEmpty
              ? Center(
                  child: Text(
                    '暂无可选用户组',
                    style: TextStyle(
                      fontSize: 26.sp,
                      color: appColors?.hintText,
                    ),
                  ),
                )
              : Column(
                  children: groups.map((group) {
                    final isSelected = _selectedGroupIds.contains(group.id);
                    return InkWell(
                      onTap: () {
                        setState(() {
                          if (isSelected) {
                            _selectedGroupIds.remove(group.id);
                          } else {
                            _selectedGroupIds.add(group.id);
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
                              backgroundColor: appColors?.primaryBlue
                                  ?.withValues(alpha: 0.2),
                              child: Icon(
                                Icons.group,
                                color: appColors?.primaryBlue,
                                size: 28.r,
                              ),
                            ),
                            SizedBox(width: 16.w),
                            Expanded(
                              child: Text(
                                group.name,
                                style: TextStyle(
                                  fontSize: 26.sp,
                                  color: appColors?.defaultTextColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
        ),
      ],
    );
  }
}
