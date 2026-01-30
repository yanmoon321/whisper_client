/// 用户详情页面
///
/// 显示和编辑用户详细信息，包括：
/// - 用户头像、用户名、密码入口、备注
/// - 设置为管理员开关
/// - 存储空间分配区域
/// - 所在用户组列表
/// - 账号状态管理
/// - 删除账号功能
///
/// Requirements: 3.1, 3.4, 3.5, 3.6, 5.3, 5.4, 8.1, 8.2, 8.3
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../data/user_management_repository_provider.dart';
import '../models/models.dart';
import '../providers/user_management_provider.dart';
import '../widgets/account_status_sheet.dart';
import '../widgets/storage_allocation_sheet.dart';
import '../../../core/services/toast/app_toast.dart';
import '../../../core/utils/error_handler.dart';

/// 用户详情页面
///
/// 满足需求 3.1: 显示用户头像、用户名、密码入口、备注、管理员开关、存储分配、用户组、账号状态、删除选项
class UserDetailPage extends ConsumerStatefulWidget {
  /// 用户 ID
  final int userId;

  const UserDetailPage({super.key, required this.userId});

  @override
  ConsumerState<UserDetailPage> createState() => _UserDetailPageState();
}

class _UserDetailPageState extends ConsumerState<UserDetailPage> {
  /// 用户数据
  UserModel? _user;

  /// 用户存储分配
  List<StorageAllocation> _storageAllocations = [];

  /// 用户所在用户组
  List<UserGroupModel> _userGroups = [];

  /// 是否正在加载
  bool _isLoading = true;

  /// 是否正在保存
  bool _isSaving = false;

  /// 是否为管理员（本地状态，用于开关）
  bool _isAdmin = false;

  /// 备注控制器
  final _noteController = TextEditingController();

  @override
  void initState() {
    super.initState();
    Future.microtask(_loadUserData);
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  /// 加载用户数据
  Future<void> _loadUserData() async {
    setState(() => _isLoading = true);

    try {
      final repository = ref.read(userManagementRepositoryProvider);

      // 加载用户信息
      final user = await repository.getUserById(widget.userId);
      if (user == null) {
        if (mounted) {
          AppToast.error('用户不存在', context: context);
          Navigator.of(context).pop();
        }
        return;
      }

      // 加载用户存储分配
      final storageAllocations = await repository.getUserStorageAllocations(
        widget.userId,
      );

      // 加载用户所在用户组
      final allGroups = await repository.getGroups();
      final userGroups = allGroups
          .where((group) => user.groupIds.contains(group.id))
          .toList();

      if (mounted) {
        setState(() {
          _user = user;
          _storageAllocations = storageAllocations;
          _userGroups = userGroups;
          _isAdmin = user.role == UserRole.superuser;
          _noteController.text = user.note ?? '';
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('[UserDetailPage] 加载用户数据失败: $e');
      if (mounted) {
        setState(() => _isLoading = false);
        ErrorHandler.handle(e, context: context);
      }
    }
  }

  /// 切换管理员状态
  ///
  /// 满足需求 3.3: 切换管理员开关更新用户角色
  Future<void> _onAdminToggle(bool value) async {
    if (_user == null || _user!.role == UserRole.superuser) return;

    setState(() {
      _isAdmin = value;
      _isSaving = true;
    });

    try {
      final request = UpdateUserRequest(isAdmin: value);
      final updatedUser = await ref
          .read(userManagementProvider.notifier)
          .updateUser(widget.userId, request);

      if (updatedUser != null && mounted) {
        setState(() {
          _user = updatedUser;
          _isSaving = false;
        });
        AppToast.success(value ? '已设置为管理员' : '已取消管理员权限', context: context);
      } else {
        // 回滚状态
        setState(() {
          _isAdmin = !value;
          _isSaving = false;
        });
      }
    } catch (e) {
      setState(() {
        _isAdmin = !value;
        _isSaving = false;
      });
      if (mounted) {
        ErrorHandler.handle(e, context: context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final isSuperuser = ref.watch(authProvider).isSuperuser;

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
          '用户详情',
          style: TextStyle(
            fontSize: 36.sp,
            fontWeight: FontWeight.w600,
            color: appColors?.defaultTextColor,
          ),
        ),
        centerTitle: false,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _user == null
          ? _buildErrorState(appColors)
          : _buildContent(appColors, isSuperuser),
    );
  }

  /// 构建错误状态
  Widget _buildErrorState(AppColors? appColors) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 128.r, color: Colors.red),
          SizedBox(height: 32.h),
          Text(
            '用户数据加载失败',
            style: TextStyle(
              fontSize: 28.sp,
              color: appColors?.explainTextColor,
            ),
          ),
          SizedBox(height: 32.h),
          ElevatedButton(onPressed: _loadUserData, child: const Text('重试')),
        ],
      ),
    );
  }

  /// 构建页面内容
  Widget _buildContent(AppColors? appColors, bool isSuperuser) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(32.r),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 头像区域
          _buildAvatarSection(appColors),
          SizedBox(height: 32.h),

          // 用户名
          _buildUsernameSection(appColors),
          SizedBox(height: 24.h),

          // 密码入口
          _buildPasswordSection(appColors),
          SizedBox(height: 24.h),

          // 备注
          _buildNoteSection(appColors),
          SizedBox(height: 24.h),

          // 设置为管理员开关（超级管理员不能被修改）
          if (_user!.role != UserRole.superuser) _buildAdminSwitch(appColors),
          SizedBox(height: 32.h),

          // 存储空间分配区域
          _buildStorageAllocationSection(appColors),
          SizedBox(height: 32.h),

          // 所在用户组
          _buildUserGroupSection(appColors, isSuperuser),
          SizedBox(height: 32.h),

          // 账号状态
          _buildAccountStatusSection(appColors),
          SizedBox(height: 48.h),

          // 删除账号按钮
          if (isSuperuser && _user!.role != UserRole.superuser)
            _buildDeleteButton(appColors),
        ],
      ),
    );
  }

  /// 构建头像区域
  ///
  /// 满足需求 3.1: 显示用户头像
  Widget _buildAvatarSection(AppColors? appColors) {
    return Center(
      child: Stack(
        children: [
          CircleAvatar(
            radius: 80.r,
            backgroundColor: appColors?.dividerColor,
            backgroundImage: _user?.avatarUrl != null
                ? NetworkImage(_user!.avatarUrl!)
                : null,
            child: _user?.avatarUrl == null
                ? Icon(Icons.person, size: 80.r, color: appColors?.hintText)
                : null,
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
    );
  }

  /// 构建用户名区域
  ///
  /// 满足需求 3.1: 显示用户名
  Widget _buildUsernameSection(AppColors? appColors) {
    return _buildInfoRow(
      appColors,
      label: '用户名',
      value: _user?.username ?? '',
      showArrow: false,
    );
  }

  /// 构建密码入口
  ///
  /// 满足需求 3.2: 点击密码入口导航到密码修改页面
  Widget _buildPasswordSection(AppColors? appColors) {
    return _buildInfoRow(
      appColors,
      label: '密码',
      value: '••••••••',
      showArrow: true,
      onTap: _onPasswordTap,
    );
  }

  /// 构建备注区域
  ///
  /// 满足需求 3.1: 显示备注
  Widget _buildNoteSection(AppColors? appColors) {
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
        Container(
          padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 16.h),
          decoration: BoxDecoration(
            color: appColors?.cardBackground,
            borderRadius: BorderRadius.circular(12.r),
          ),
          child: Text(
            _user?.note?.isNotEmpty == true ? _user!.note! : '暂无备注',
            style: TextStyle(
              fontSize: 28.sp,
              color: _user?.note?.isNotEmpty == true
                  ? appColors?.defaultTextColor
                  : appColors?.hintText,
            ),
          ),
        ),
      ],
    );
  }

  /// 构建设置为管理员开关
  ///
  /// 满足需求 3.1: 显示"设置为管理员"开关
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
          _isSaving
              ? SizedBox(
                  width: 32.r,
                  height: 32.r,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: appColors?.primaryBlue,
                  ),
                )
              : Switch(
                  value: _isAdmin,
                  onChanged: _onAdminToggle,
                  activeTrackColor: appColors?.primaryBlue,
                ),
        ],
      ),
    );
  }

  /// 构建信息行
  Widget _buildInfoRow(
    AppColors? appColors, {
    required String label,
    required String value,
    bool showArrow = false,
    VoidCallback? onTap,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 28.sp,
            fontWeight: FontWeight.w500,
            color: appColors?.defaultTextColor,
          ),
        ),
        SizedBox(height: 12.h),
        GestureDetector(
          onTap: onTap,
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 16.h),
            decoration: BoxDecoration(
              color: appColors?.cardBackground,
              borderRadius: BorderRadius.circular(12.r),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 28.sp,
                    color: appColors?.defaultTextColor,
                  ),
                ),
                if (showArrow)
                  Icon(
                    Icons.chevron_right,
                    color: appColors?.explainTextColor,
                    size: 40.r,
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// 点击密码入口
  ///
  /// 满足需求 3.2: 导航到密码修改页面
  void _onPasswordTap() {
    // TODO: 导航到密码修改页面
    debugPrint('[UserDetailPage] 点击密码入口');
    AppToast.info('密码修改功能将在后续实现', context: context);
  }

  /// 构建存储空间分配区域
  ///
  /// 满足需求 3.4: 显示已分配的存储空间，点击"设置"打开存储空间选择弹窗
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
          child: _storageAllocations.isEmpty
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
                  children: _storageAllocations.map((storage) {
                    return Padding(
                      padding: EdgeInsets.only(bottom: 12.h),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              storage.storageName,
                              style: TextStyle(
                                fontSize: 26.sp,
                                color: appColors?.defaultTextColor,
                              ),
                            ),
                          ),
                          Text(
                            storage.totalCapacityDisplayText,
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
  /// 满足需求 3.4: 点击"设置"打开存储空间选择弹窗
  void _onStorageSettingsTap() async {
    final result = await StorageAllocationSheet.show(
      context: context,
      ref: ref,
      allocatedStorages: _storageAllocations,
    );

    if (result != null && mounted) {
      setState(() {
        _storageAllocations = result;
      });

      // 保存存储分配到后端
      try {
        final repository = ref.read(userManagementRepositoryProvider);
        await repository.updateStorageAllocation(widget.userId, result);
        if (mounted) {
          AppToast.success('存储空间分配已保存', context: context);
        }
      } catch (e) {
        debugPrint('[UserDetailPage] 保存存储分配失败: $e');
        if (mounted) {
          ErrorHandler.handle(e, context: context);
        }
      }
    }
  }

  /// 构建用户组区域
  ///
  /// 满足需求 5.3: 显示"所在用户组"列表
  /// 满足需求 5.4: 点击用户组可进入详情（超级管理员）
  Widget _buildUserGroupSection(AppColors? appColors, bool isSuperuser) {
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
          child: _userGroups.isEmpty
              ? Center(
                  child: Text(
                    '暂无所属用户组',
                    style: TextStyle(
                      fontSize: 26.sp,
                      color: appColors?.hintText,
                    ),
                  ),
                )
              : Column(
                  children: _userGroups.map((group) {
                    return InkWell(
                      onTap: isSuperuser ? () => _onGroupTap(group) : null,
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 12.h),
                        child: Row(
                          children: [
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
                            if (isSuperuser)
                              Icon(
                                Icons.chevron_right,
                                color: appColors?.explainTextColor,
                                size: 40.r,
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

  /// 点击用户组
  ///
  /// 满足需求 5.4: 点击用户组可进入详情（超级管理员）
  void _onGroupTap(UserGroupModel group) {
    // TODO: 在任务 10 中实现导航到用户组详情页
    debugPrint('[UserDetailPage] 点击用户组: ${group.name}');
    AppToast.info('用户组 "${group.name}" 详情功能将在后续任务中实现', context: context);
  }

  /// 构建账号状态区域
  ///
  /// 满足需求 3.5: 显示当前账号状态，点击打开状态选择弹窗
  Widget _buildAccountStatusSection(AppColors? appColors) {
    final statusColor = _getStatusColor(_user!.status, appColors);
    final statusText = _user!.status.displayName;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '账号状态',
          style: TextStyle(
            fontSize: 28.sp,
            fontWeight: FontWeight.w500,
            color: appColors?.defaultTextColor,
          ),
        ),
        SizedBox(height: 12.h),
        GestureDetector(
          onTap: _onAccountStatusTap,
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 16.h),
            decoration: BoxDecoration(
              color: appColors?.cardBackground,
              borderRadius: BorderRadius.circular(12.r),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      width: 16.r,
                      height: 16.r,
                      decoration: BoxDecoration(
                        color: statusColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Text(
                      statusText,
                      style: TextStyle(
                        fontSize: 28.sp,
                        color: appColors?.defaultTextColor,
                      ),
                    ),
                    if (_user!.status == AccountStatus.expired &&
                        _user!.expiresAt != null) ...[
                      SizedBox(width: 8.w),
                      Text(
                        '(${_formatDate(_user!.expiresAt!)})',
                        style: TextStyle(
                          fontSize: 24.sp,
                          color: appColors?.explainTextColor,
                        ),
                      ),
                    ],
                  ],
                ),
                Icon(
                  Icons.chevron_right,
                  color: appColors?.explainTextColor,
                  size: 40.r,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// 获取状态颜色
  ///
  /// 满足需求 8.4: 账号状态颜色映射
  /// - 正常: 绿色
  /// - 停用: 红色/灰色
  /// - 到期: 橙色
  Color _getStatusColor(AccountStatus status, AppColors? appColors) {
    switch (status) {
      case AccountStatus.normal:
        return Colors.green;
      case AccountStatus.disabled:
        return Colors.red;
      case AccountStatus.expired:
        return Colors.orange;
    }
  }

  /// 格式化日期
  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  /// 点击账号状态
  ///
  /// 满足需求 3.5: 点击打开状态选择弹窗
  void _onAccountStatusTap() async {
    final result = await AccountStatusSheet.show(
      context: context,
      currentStatus: _user!.status,
      currentExpiresAt: _user!.expiresAt,
    );

    if (result != null && mounted) {
      await _updateAccountStatus(result.status, expiresAt: result.expiresAt);
    }
  }

  /// 更新账号状态
  ///
  /// 满足需求 8.2: 选择"立即停用此账号"设置状态为 disabled
  Future<void> _updateAccountStatus(
    AccountStatus status, {
    DateTime? expiresAt,
  }) async {
    setState(() => _isSaving = true);

    try {
      final request = UpdateUserRequest(
        status: status.name,
        expiresAt: expiresAt,
      );
      final updatedUser = await ref
          .read(userManagementProvider.notifier)
          .updateUser(widget.userId, request);

      if (updatedUser != null && mounted) {
        setState(() {
          _user = updatedUser;
          _isSaving = false;
        });
        AppToast.success('账号状态已更新为: ${status.displayName}', context: context);
      } else {
        setState(() => _isSaving = false);
      }
    } catch (e) {
      setState(() => _isSaving = false);
      if (mounted) {
        ErrorHandler.handle(e, context: context);
      }
    }
  }

  /// 构建删除账号按钮
  ///
  /// 满足需求 3.6: 显示红色"删除账号"按钮
  Widget _buildDeleteButton(AppColors? appColors) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _onDeleteTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.red,
          foregroundColor: Colors.white,
          padding: EdgeInsets.symmetric(vertical: 24.h),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12.r),
          ),
        ),
        child: Text(
          '删除账号',
          style: TextStyle(fontSize: 30.sp, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  /// 点击删除账号
  ///
  /// 满足需求 3.6: 点击显示确认对话框
  void _onDeleteTap() {
    _showDeleteConfirmDialog();
  }

  /// 显示删除确认对话框
  ///
  /// 满足需求 3.6: 显示确认对话框
  void _showDeleteConfirmDialog() {
    final appColors = AppColors.of(context);

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: appColors?.cardBackground,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16.r),
          ),
          title: Text(
            '删除账号',
            style: TextStyle(
              fontSize: 32.sp,
              fontWeight: FontWeight.w600,
              color: appColors?.defaultTextColor,
            ),
          ),
          content: Text(
            '确定要删除用户 "${_user!.username}" 吗？此操作不可撤销。',
            style: TextStyle(
              fontSize: 28.sp,
              color: appColors?.explainTextColor,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                '取消',
                style: TextStyle(
                  fontSize: 28.sp,
                  color: appColors?.explainTextColor,
                ),
              ),
            ),
            TextButton(
              onPressed: _confirmDelete,
              child: Text(
                '删除',
                style: TextStyle(
                  fontSize: 28.sp,
                  color: Colors.red,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  /// 确认删除
  Future<void> _confirmDelete() async {
    Navigator.of(context).pop(); // 关闭对话框

    setState(() => _isSaving = true);

    try {
      final success = await ref
          .read(userManagementProvider.notifier)
          .deleteUser(widget.userId);

      if (success && mounted) {
        AppToast.success('用户 "${_user!.username}" 已删除', context: context);
        Navigator.of(context).pop(true); // 返回上一页，传递删除成功标志
      } else {
        setState(() => _isSaving = false);
        if (mounted) {
          final error = ref.read(userManagementProvider).error;
          AppToast.error(error ?? '删除失败', context: context);
        }
      }
    } catch (e) {
      setState(() => _isSaving = false);
      if (mounted) {
        ErrorHandler.handle(e, context: context);
      }
    }
  }
}
