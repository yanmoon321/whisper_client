/// 账号状态选择弹窗
///
/// 显示"正常"、"立即停用此账号"、"到期于"选项
/// 支持状态切换和日期选择
///
/// Requirements: 3.5, 8.2, 8.3
library;

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/theme/app_colors.dart';
import '../models/user_model.dart';

/// 账号状态选择结果
class AccountStatusResult {
  /// 选择的状态
  final AccountStatus status;

  /// 到期日期（仅当状态为 expired 时有效）
  final DateTime? expiresAt;

  const AccountStatusResult({required this.status, this.expiresAt});
}

/// 账号状态选择弹窗
///
/// 满足需求 3.5: 显示"正常"、"立即停用此账号"、"到期于"选项
/// 满足需求 8.2: 选择"立即停用"设置状态为 disabled
/// 满足需求 8.3: 选择"到期于"显示日期选择器
class AccountStatusSheet extends StatefulWidget {
  /// 当前账号状态
  final AccountStatus currentStatus;

  /// 当前到期日期
  final DateTime? currentExpiresAt;

  const AccountStatusSheet({
    super.key,
    required this.currentStatus,
    this.currentExpiresAt,
  });

  /// 显示账号状态选择弹窗
  ///
  /// [context] 上下文
  /// [currentStatus] 当前账号状态
  /// [currentExpiresAt] 当前到期日期
  ///
  /// 返回选择的状态结果，如果用户取消则返回 null
  static Future<AccountStatusResult?> show({
    required BuildContext context,
    required AccountStatus currentStatus,
    DateTime? currentExpiresAt,
  }) async {
    return showModalBottomSheet<AccountStatusResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AccountStatusSheet(
        currentStatus: currentStatus,
        currentExpiresAt: currentExpiresAt,
      ),
    );
  }

  @override
  State<AccountStatusSheet> createState() => _AccountStatusSheetState();
}

class _AccountStatusSheetState extends State<AccountStatusSheet> {
  /// 当前选中的状态
  late AccountStatus _selectedStatus;

  /// 选中的到期日期
  DateTime? _selectedExpiresAt;

  @override
  void initState() {
    super.initState();
    _selectedStatus = widget.currentStatus;
    _selectedExpiresAt = widget.currentExpiresAt;
  }

  /// 选择"正常"状态
  ///
  /// 满足需求 8.2: 选择"正常"设置状态为 normal
  void _onSelectNormal() {
    Navigator.of(
      context,
    ).pop(const AccountStatusResult(status: AccountStatus.normal));
  }

  /// 选择"立即停用此账号"
  ///
  /// 满足需求 8.2: 选择"立即停用"设置状态为 disabled
  void _onSelectDisabled() {
    Navigator.of(
      context,
    ).pop(const AccountStatusResult(status: AccountStatus.disabled));
  }

  /// 选择"到期于"
  ///
  /// 满足需求 8.3: 选择"到期于"显示日期选择器
  Future<void> _onSelectExpired() async {
    final now = DateTime.now();
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: _selectedExpiresAt ?? now.add(const Duration(days: 30)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 365 * 10)),
      helpText: '选择账号到期日期',
      cancelText: '取消',
      confirmText: '确定',
    );

    if (selectedDate != null && mounted) {
      Navigator.of(context).pop(
        AccountStatusResult(
          status: AccountStatus.expired,
          expiresAt: selectedDate,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    return Container(
      decoration: BoxDecoration(
        color: appColors?.cardBackground,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(32.r),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 拖动指示器
              _buildDragHandle(appColors),
              SizedBox(height: 16.h),
              // 标题
              _buildHeader(appColors),
              SizedBox(height: 24.h),
              // 正常选项
              _buildStatusOption(
                appColors,
                title: '正常',
                description: '账号可正常使用',
                isSelected: _selectedStatus == AccountStatus.normal,
                statusColor: Colors.green,
                onTap: _onSelectNormal,
              ),
              SizedBox(height: 16.h),
              // 立即停用此账号选项
              _buildStatusOption(
                appColors,
                title: '立即停用此账号',
                description: '账号将被禁用，无法登录',
                isSelected: _selectedStatus == AccountStatus.disabled,
                statusColor: Colors.red,
                onTap: _onSelectDisabled,
              ),
              SizedBox(height: 16.h),
              // 到期于选项
              _buildStatusOption(
                appColors,
                title: '到期于',
                description: _selectedExpiresAt != null
                    ? _formatDate(_selectedExpiresAt!)
                    : '选择日期设置账号到期时间',
                isSelected: _selectedStatus == AccountStatus.expired,
                statusColor: Colors.orange,
                onTap: _onSelectExpired,
              ),
              SizedBox(height: 32.h),
            ],
          ),
        ),
      ),
    );
  }

  /// 构建拖动指示器
  Widget _buildDragHandle(AppColors? appColors) {
    return Center(
      child: Container(
        width: 40.w,
        height: 4.h,
        decoration: BoxDecoration(
          color: appColors?.dividerColor,
          borderRadius: BorderRadius.circular(2.r),
        ),
      ),
    );
  }

  /// 构建标题
  Widget _buildHeader(AppColors? appColors) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          '账号状态',
          style: TextStyle(
            fontSize: 32.sp,
            fontWeight: FontWeight.w600,
            color: appColors?.defaultTextColor,
          ),
        ),
        GestureDetector(
          onTap: () => Navigator.of(context).pop(),
          child: Icon(
            Icons.close,
            size: 40.r,
            color: appColors?.explainTextColor,
          ),
        ),
      ],
    );
  }

  /// 构建状态选项
  ///
  /// 满足需求 3.5: 显示状态选项
  Widget _buildStatusOption(
    AppColors? appColors, {
    required String title,
    required String description,
    required bool isSelected,
    required Color statusColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12.r),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 20.h),
        decoration: BoxDecoration(
          color: isSelected
              ? appColors?.primaryBlue?.withValues(alpha: 0.1)
              : appColors?.scaffoldBackground,
          borderRadius: BorderRadius.circular(12.r),
          border: isSelected
              ? Border.all(
                  color: appColors?.primaryBlue ?? Colors.blue,
                  width: 2,
                )
              : null,
        ),
        child: Row(
          children: [
            // 状态颜色指示器
            Container(
              width: 16.r,
              height: 16.r,
              decoration: BoxDecoration(
                color: statusColor,
                shape: BoxShape.circle,
              ),
            ),
            SizedBox(width: 16.w),
            // 标题和描述
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 28.sp,
                      color: appColors?.defaultTextColor,
                      fontWeight: isSelected
                          ? FontWeight.w600
                          : FontWeight.normal,
                    ),
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    description,
                    style: TextStyle(
                      fontSize: 24.sp,
                      color: appColors?.explainTextColor,
                    ),
                  ),
                ],
              ),
            ),
            // 选中指示器
            if (isSelected)
              Icon(
                Icons.check_circle,
                color: appColors?.primaryBlue,
                size: 40.r,
              ),
          ],
        ),
      ),
    );
  }

  /// 格式化日期
  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }
}
