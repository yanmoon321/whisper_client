import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/services/toast/app_toast.dart';
import '../../../core/theme/app_colors.dart';
import '../providers/backup_coordinator.dart';

/// 保留策略类型
enum KeepType {
  last('last', '最近', '个'),
  hourly('hourly', '小时', '小时'),
  daily('daily', '天', '天'),
  weekly('weekly', '周', '周'),
  monthly('monthly', '月', '月'),
  yearly('yearly', '年', '年');

  final String value;
  final String label;
  final String unit; // 单位，用于输入框标签

  const KeepType(this.value, this.label, this.unit);
}

/// 快照保留策略底部弹窗
///
/// 实现表单：keepType 下拉选择 + count 数量输入
/// 满足需求 9.1, 9.2, 9.3, 9.4
class KeepPolicySheet extends ConsumerStatefulWidget {
  /// 目录 ID
  final int folderId;

  const KeepPolicySheet({super.key, required this.folderId});

  @override
  ConsumerState<KeepPolicySheet> createState() => _KeepPolicySheetState();
}

class _KeepPolicySheetState extends ConsumerState<KeepPolicySheet> {
  /// 选中的保留策略类型
  KeepType _selectedType = KeepType.last;

  /// 保留数量控制器
  final TextEditingController _countController = TextEditingController(
    text: '3',
  );

  /// 表单 Key
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _countController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final state = ref.watch(backupCoordinatorProvider);
    final folderDetail = state.getFolderDetail(widget.folderId);
    final isLoading = folderDetail.isApplyingKeepPolicy;

    // 获取键盘高度，用于底部 padding
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: BoxDecoration(
        color: appColors?.scaffoldBackground ?? Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32.r)),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(32.w, 24.h, 32.w, 24.h + bottomInset),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 拖动指示器
              Center(
                child: Container(
                  width: 80.w,
                  height: 8.h,
                  decoration: BoxDecoration(
                    color: appColors?.dividerColor ?? const Color(0xFFE5E6EB),
                    borderRadius: BorderRadius.circular(4.r),
                  ),
                ),
              ),
              SizedBox(height: 32.h),
              // 标题
              Text(
                '快照保留策略',
                style: TextStyle(
                  fontSize: 36.sp,
                  fontWeight: FontWeight.w600,
                  color: appColors?.defaultTextColor ?? const Color(0xFF1F2329),
                ),
              ),
              SizedBox(height: 12.h),
              // 说明文字
              Text(
                '根据策略自动清理旧快照，保留指定数量的快照',
                style: TextStyle(
                  fontSize: 26.sp,
                  color: appColors?.explainTextColor ?? const Color(0xFF6C737E),
                ),
              ),
              SizedBox(height: 32.h),
              // 策略类型选择
              _buildTypeSelector(appColors),
              SizedBox(height: 24.h),
              // 保留数量输入
              _buildCountInput(appColors),
              SizedBox(height: 32.h),
              // 操作按钮
              _buildActionButtons(appColors, isLoading),
            ],
          ),
        ),
      ),
    );
  }

  /// 构建策略类型选择器（Chip 选择器）
  Widget _buildTypeSelector(AppColors? appColors) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '保留类型',
          style: TextStyle(
            fontSize: 28.sp,
            fontWeight: FontWeight.w500,
            color: appColors?.defaultTextColor ?? const Color(0xFF1F2329),
          ),
        ),
        SizedBox(height: 16.h),
        // Chip 选择器
        Wrap(
          spacing: 16.w,
          runSpacing: 16.h,
          children: KeepType.values.map((type) {
            final isSelected = _selectedType == type;
            return ChoiceChip(
              label: Text(type.label),
              selected: isSelected,
              onSelected: (selected) {
                if (selected) {
                  setState(() {
                    _selectedType = type;
                  });
                }
              },
              labelStyle: TextStyle(
                fontSize: 26.sp,
                color: isSelected
                    ? Colors.white
                    : (appColors?.defaultTextColor ?? const Color(0xFF1F2329)),
              ),
              selectedColor: Colors.orange,
              backgroundColor:
                  appColors?.cardBackground ?? const Color(0xFFF5F5F5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16.r),
                side: BorderSide(
                  color: isSelected
                      ? Colors.orange
                      : (appColors?.dividerColor ?? const Color(0xFFE5E6EB)),
                ),
              ),
              showCheckmark: false,
            );
          }).toList(),
        ),
      ],
    );
  }

  /// 构建保留数量输入框
  Widget _buildCountInput(AppColors? appColors) {
    // 根据类型动态生成标签
    final inputLabel = _selectedType == KeepType.last
        ? '保留数量'
        : '保留${_selectedType.unit}数';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          inputLabel,
          style: TextStyle(
            fontSize: 28.sp,
            fontWeight: FontWeight.w500,
            color: appColors?.defaultTextColor ?? const Color(0xFF1F2329),
          ),
        ),
        SizedBox(height: 16.h),
        Container(
          decoration: BoxDecoration(
            color: appColors?.cardBackground ?? Colors.white,
            borderRadius: BorderRadius.circular(16.r),
            border: Border.all(
              color: appColors?.dividerColor ?? const Color(0xFFE5E6EB),
            ),
          ),
          child: TextFormField(
            controller: _countController,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(4),
            ],
            decoration: InputDecoration(
              contentPadding: EdgeInsets.symmetric(
                horizontal: 24.w,
                vertical: 20.h,
              ),
              border: InputBorder.none,
              hintText: '请输入$inputLabel',
              hintStyle: TextStyle(
                fontSize: 28.sp,
                color: appColors?.hintText ?? const Color(0xFFBBBFC4),
              ),
            ),
            style: TextStyle(
              fontSize: 28.sp,
              color: appColors?.defaultTextColor ?? const Color(0xFF1F2329),
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return '请输入$inputLabel';
              }
              final count = int.tryParse(value);
              if (count == null || count < 1) {
                return '$inputLabel必须大于 0';
              }
              return null;
            },
          ),
        ),
      ],
    );
  }

  /// 构建操作按钮
  Widget _buildActionButtons(AppColors? appColors, bool isLoading) {
    return Row(
      children: [
        // 取消按钮
        Expanded(
          child: SizedBox(
            height: 96.h,
            child: OutlinedButton(
              onPressed: isLoading ? null : () => Navigator.of(context).pop(),
              style: OutlinedButton.styleFrom(
                side: BorderSide(
                  color: appColors?.dividerColor ?? const Color(0xFFE5E6EB),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24.r),
                ),
              ),
              child: Text(
                '取消',
                style: TextStyle(
                  fontSize: 30.sp,
                  fontWeight: FontWeight.w500,
                  color: appColors?.explainTextColor ?? const Color(0xFF6C737E),
                ),
              ),
            ),
          ),
        ),
        SizedBox(width: 24.w),
        // 应用按钮
        Expanded(
          child: SizedBox(
            height: 96.h,
            child: ElevatedButton(
              onPressed: isLoading ? null : _onApply,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                disabledBackgroundColor: Colors.orange.withValues(alpha: 0.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24.r),
                ),
                elevation: 0,
              ),
              child: isLoading
                  ? SizedBox(
                      width: 36.r,
                      height: 36.r,
                      child: CircularProgressIndicator(
                        strokeWidth: 3,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          Colors.white.withValues(alpha: 0.8),
                        ),
                      ),
                    )
                  : Text(
                      '应用策略',
                      style: TextStyle(
                        fontSize: 30.sp,
                        fontWeight: FontWeight.w500,
                        color: Colors.white,
                      ),
                    ),
            ),
          ),
        ),
      ],
    );
  }

  /// 应用保留策略
  ///
  /// 成功后刷新快照列表，显示保留/删除数量结果
  /// 满足需求 9.2, 9.3
  Future<void> _onApply() async {
    // 验证表单
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final count = int.parse(_countController.text);
    final coordinator = ref.read(backupCoordinatorProvider.notifier);

    final result = await coordinator.keepSnapshots(
      widget.folderId,
      _selectedType.value,
      count,
    );

    if (result != null && mounted) {
      // 显示结果
      AppToast.success('保留 ${result.keptCount} 个，删除 ${result.removedCount} 个');
      Navigator.of(context).pop();
    }
    // 失败时 Coordinator 已经显示了错误消息，保留输入
  }
}
