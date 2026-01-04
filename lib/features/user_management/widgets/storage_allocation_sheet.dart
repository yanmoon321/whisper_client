/// 存储空间分配底部弹窗
///
/// 显示"已设置存储空间"和"可设置存储空间"两个区域
/// 支持存储空间的分配和移除操作
///
/// Requirements: 4.1, 4.2, 4.3, 4.4, 4.5, 4.6, 7.4
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/theme/app_colors.dart';
import '../data/user_management_repository_provider.dart';
import '../models/storage_allocation.dart';

/// 存储空间分配底部弹窗
///
/// 满足需求 4.1: 显示"已设置存储空间"和"可设置存储空间"两个区域
/// 满足需求 4.2: 显示存储名称、总容量、配额设置、单位选择器
/// 满足需求 4.3: 已分配存储显示"移出"按钮
/// 满足需求 4.4: 可用存储显示"使用"按钮
/// 满足需求 4.5: 点击"确定"保存并关闭弹窗
/// 满足需求 4.6, 7.4: 使用真实存储数据
class StorageAllocationSheet extends ConsumerStatefulWidget {
  /// 当前已分配的存储空间列表
  final List<StorageAllocation> allocatedStorages;

  /// 可用的存储空间列表（预加载）
  final List<StorageAllocation> availableStorages;

  /// 保存回调
  final void Function(List<StorageAllocation> allocations)? onSave;

  const StorageAllocationSheet({
    super.key,
    required this.allocatedStorages,
    required this.availableStorages,
    this.onSave,
  });

  /// 显示存储空间分配弹窗
  ///
  /// 先加载数据，再显示弹窗，避免弹窗跳动
  ///
  /// [context] 上下文
  /// [ref] WidgetRef 用于获取 repository
  /// [allocatedStorages] 当前已分配的存储空间列表
  /// [onSave] 保存回调
  static Future<List<StorageAllocation>?> show({
    required BuildContext context,
    required WidgetRef ref,
    required List<StorageAllocation> allocatedStorages,
    void Function(List<StorageAllocation> allocations)? onSave,
  }) async {
    try {
      // 加载可用存储空间
      final repository = ref.read(userManagementRepositoryProvider);
      final allStorages = await repository.getAvailableStorages();

      // 过滤掉已分配的存储空间
      final allocatedIds = allocatedStorages.map((s) => s.storageId).toSet();
      final availableStorages = allStorages
          .where((s) => !allocatedIds.contains(s.storageId))
          .toList();

      // 显示弹窗
      if (context.mounted) {
        return showModalBottomSheet<List<StorageAllocation>>(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (context) => StorageAllocationSheet(
            allocatedStorages: allocatedStorages,
            availableStorages: availableStorages,
            onSave: onSave,
          ),
        );
      }
      return null;
    } catch (e) {
      debugPrint('[StorageAllocationSheet] 加载存储空间失败: $e');
      // 显示错误提示（屏幕中间 Toast）
      if (context.mounted) {
        _showCenterToast(context, '获取存储空间失败');
      }
      return null;
    }
  }

  /// 显示屏幕中间的 Toast 提示
  static void _showCenterToast(BuildContext context, String message) {
    final overlay = Overlay.of(context);
    late OverlayEntry overlayEntry;
    overlayEntry = OverlayEntry(
      builder: (context) => Positioned.fill(
        child: IgnorePointer(
          child: Center(
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 12.h),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(8.r),
              ),
              child: Text(
                message,
                style: TextStyle(color: Colors.white, fontSize: 28.sp),
              ),
            ),
          ),
        ),
      ),
    );
    overlay.insert(overlayEntry);
    // 2秒后自动消失
    Future.delayed(const Duration(seconds: 2), () {
      overlayEntry.remove();
    });
  }

  @override
  ConsumerState<StorageAllocationSheet> createState() =>
      _StorageAllocationSheetState();
}

class _StorageAllocationSheetState
    extends ConsumerState<StorageAllocationSheet> {
  /// 已分配的存储空间列表（本地状态）
  late List<StorageAllocation> _allocatedStorages;

  /// 可用的存储空间列表
  late List<StorageAllocation> _availableStorages;

  @override
  void initState() {
    super.initState();
    // 复制列表，避免直接修改原列表
    _allocatedStorages = List.from(widget.allocatedStorages);
    _availableStorages = List.from(widget.availableStorages);
  }

  /// 移出存储空间
  ///
  /// 满足需求 4.3: 点击"移出"将存储移到可用列表
  void _onMoveOut(StorageAllocation storage) {
    setState(() {
      _allocatedStorages.removeWhere((s) => s.storageId == storage.storageId);
      // 重置配额为 null（无限制）
      _availableStorages.add(storage.copyWith(clearQuota: true));
    });
  }

  /// 使用存储空间
  ///
  /// 满足需求 4.4: 点击"使用"将存储移到已分配列表
  void _onUse(StorageAllocation storage) {
    setState(() {
      _availableStorages.removeWhere((s) => s.storageId == storage.storageId);
      // 默认无限制
      _allocatedStorages.add(storage.copyWith(clearQuota: true));
    });
  }

  /// 更新存储配额
  ///
  /// 满足需求 4.2: 配额设置
  void _onQuotaChanged(StorageAllocation storage, int? quotaBytes) {
    final index = _allocatedStorages.indexWhere(
      (s) => s.storageId == storage.storageId,
    );
    if (index != -1) {
      setState(() {
        if (quotaBytes == null) {
          _allocatedStorages[index] = _allocatedStorages[index].copyWith(
            clearQuota: true,
          );
        } else {
          _allocatedStorages[index] = _allocatedStorages[index].copyWith(
            quotaBytes: quotaBytes,
          );
        }
      });
    }
  }

  /// 保存并关闭
  ///
  /// 满足需求 4.5: 点击"确定"保存并关闭弹窗
  void _onSave() {
    widget.onSave?.call(_allocatedStorages);
    Navigator.of(context).pop(_allocatedStorages);
  }

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      decoration: BoxDecoration(
        color: appColors?.cardBackground,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 拖动指示器
          _buildDragHandle(appColors),
          // 标题栏
          _buildHeader(appColors),
          // 内容区域
          Flexible(child: _buildContent(appColors)),
          // 底部按钮
          _buildBottomButtons(appColors),
        ],
      ),
    );
  }

  /// 构建拖动指示器
  Widget _buildDragHandle(AppColors? appColors) {
    return Container(
      margin: EdgeInsets.only(top: 12.h),
      width: 40.w,
      height: 4.h,
      decoration: BoxDecoration(
        color: appColors?.dividerColor,
        borderRadius: BorderRadius.circular(2.r),
      ),
    );
  }

  /// 构建标题栏
  Widget _buildHeader(AppColors? appColors) {
    return Padding(
      padding: EdgeInsets.all(24.r),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '存储空间分配',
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
      ),
    );
  }

  /// 构建内容区域
  ///
  /// 满足需求 4.1: 显示"已设置存储空间"和"可设置存储空间"两个区域
  Widget _buildContent(AppColors? appColors) {
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: 24.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 已设置存储空间区域
          _buildAllocatedSection(appColors),
          SizedBox(height: 32.h),
          // 可设置存储空间区域
          _buildAvailableSection(appColors),
          SizedBox(height: 24.h),
        ],
      ),
    );
  }

  /// 构建已设置存储空间区域
  ///
  /// 满足需求 4.1: 显示"已设置存储空间"区域
  Widget _buildAllocatedSection(AppColors? appColors) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '已设置存储空间',
          style: TextStyle(
            fontSize: 28.sp,
            fontWeight: FontWeight.w500,
            color: appColors?.defaultTextColor,
          ),
        ),
        SizedBox(height: 12.h),
        if (_allocatedStorages.isEmpty)
          _buildEmptyHint(appColors, '暂未分配存储空间')
        else
          ..._allocatedStorages.map(
            (storage) => _buildAllocatedStorageItem(storage, appColors),
          ),
      ],
    );
  }

  /// 构建可设置存储空间区域
  ///
  /// 满足需求 4.1: 显示"可设置存储空间"区域
  Widget _buildAvailableSection(AppColors? appColors) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '可设置存储空间',
          style: TextStyle(
            fontSize: 28.sp,
            fontWeight: FontWeight.w500,
            color: appColors?.defaultTextColor,
          ),
        ),
        SizedBox(height: 12.h),
        if (_availableStorages.isEmpty)
          _buildEmptyHint(appColors, '暂无可用存储空间')
        else
          ..._availableStorages.map(
            (storage) => _buildAvailableStorageItem(storage, appColors),
          ),
      ],
    );
  }

  /// 构建空状态提示
  Widget _buildEmptyHint(AppColors? appColors, String hint) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(24.r),
      decoration: BoxDecoration(
        color: appColors?.scaffoldBackground,
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Text(
        hint,
        style: TextStyle(fontSize: 26.sp, color: appColors?.hintText),
        textAlign: TextAlign.center,
      ),
    );
  }

  /// 构建已分配存储项
  ///
  /// 满足需求 4.2: 显示存储名称、总容量、配额设置、单位选择器
  /// 满足需求 4.3: 已分配存储显示"移出"按钮
  Widget _buildAllocatedStorageItem(
    StorageAllocation storage,
    AppColors? appColors,
  ) {
    return Container(
      margin: EdgeInsets.only(bottom: 12.h),
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: appColors?.scaffoldBackground,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(
          color:
              appColors?.primaryBlue?.withValues(alpha: 0.3) ??
              Colors.blue.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 存储名称和移出按钮
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      storage.storageName,
                      style: TextStyle(
                        fontSize: 28.sp,
                        fontWeight: FontWeight.w500,
                        color: appColors?.defaultTextColor,
                      ),
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      '总容量: ${storage.totalCapacityDisplayText}',
                      style: TextStyle(
                        fontSize: 24.sp,
                        color: appColors?.explainTextColor,
                      ),
                    ),
                  ],
                ),
              ),
              // 移出按钮
              GestureDetector(
                onTap: () => _onMoveOut(storage),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 16.w,
                    vertical: 8.h,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                  child: Text(
                    '移出',
                    style: TextStyle(
                      fontSize: 24.sp,
                      color: Colors.red,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          // 配额设置
          _buildQuotaSelector(storage, appColors),
        ],
      ),
    );
  }

  /// 构建配额选择器
  ///
  /// 满足需求 4.2: 配额设置、单位选择器
  Widget _buildQuotaSelector(StorageAllocation storage, AppColors? appColors) {
    return Row(
      children: [
        Text(
          '配额:',
          style: TextStyle(fontSize: 26.sp, color: appColors?.defaultTextColor),
        ),
        SizedBox(width: 12.w),
        // 无限制选项
        GestureDetector(
          onTap: () => _onQuotaChanged(storage, null),
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
            decoration: BoxDecoration(
              color: storage.isUnlimited
                  ? appColors?.primaryBlue?.withValues(alpha: 0.2)
                  : appColors?.cardBackground,
              borderRadius: BorderRadius.circular(6.r),
              border: Border.all(
                color: storage.isUnlimited
                    ? appColors?.primaryBlue ?? Colors.blue
                    : appColors?.dividerColor ?? Colors.grey,
              ),
            ),
            child: Text(
              '无限制',
              style: TextStyle(
                fontSize: 24.sp,
                color: storage.isUnlimited
                    ? appColors?.primaryBlue
                    : appColors?.explainTextColor,
                fontWeight: storage.isUnlimited
                    ? FontWeight.w500
                    : FontWeight.normal,
              ),
            ),
          ),
        ),
        SizedBox(width: 12.w),
        // 自定义配额输入
        Expanded(
          child: _QuotaInputField(
            storage: storage,
            appColors: appColors,
            onChanged: (quotaBytes) => _onQuotaChanged(storage, quotaBytes),
          ),
        ),
      ],
    );
  }

  /// 构建可用存储项
  ///
  /// 满足需求 4.2: 显示存储名称、总容量
  /// 满足需求 4.4: 可用存储显示"使用"按钮
  Widget _buildAvailableStorageItem(
    StorageAllocation storage,
    AppColors? appColors,
  ) {
    return Container(
      margin: EdgeInsets.only(bottom: 12.h),
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: appColors?.scaffoldBackground,
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  storage.storageName,
                  style: TextStyle(
                    fontSize: 28.sp,
                    fontWeight: FontWeight.w500,
                    color: appColors?.defaultTextColor,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  '总容量: ${storage.totalCapacityDisplayText}',
                  style: TextStyle(
                    fontSize: 24.sp,
                    color: appColors?.explainTextColor,
                  ),
                ),
              ],
            ),
          ),
          // 使用按钮
          GestureDetector(
            onTap: () => _onUse(storage),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
              decoration: BoxDecoration(
                color: appColors?.primaryBlue?.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8.r),
              ),
              child: Text(
                '使用',
                style: TextStyle(
                  fontSize: 24.sp,
                  color: appColors?.primaryBlue,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 构建底部按钮
  ///
  /// 满足需求 4.5: 点击"确定"保存并关闭弹窗
  Widget _buildBottomButtons(AppColors? appColors) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.all(24.r),
        child: Row(
          children: [
            // 取消按钮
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
            // 确定按钮
            Expanded(
              child: ElevatedButton(
                onPressed: _onSave,
                style: ElevatedButton.styleFrom(
                  backgroundColor: appColors?.primaryBlue,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(vertical: 16.h),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                ),
                child: Text(
                  '确定',
                  style: TextStyle(
                    fontSize: 28.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 配额输入字段组件
class _QuotaInputField extends StatefulWidget {
  final StorageAllocation storage;
  final AppColors? appColors;
  final void Function(int? quotaBytes) onChanged;

  const _QuotaInputField({
    required this.storage,
    required this.appColors,
    required this.onChanged,
  });

  @override
  State<_QuotaInputField> createState() => _QuotaInputFieldState();
}

class _QuotaInputFieldState extends State<_QuotaInputField> {
  late TextEditingController _controller;
  String _selectedUnit = 'GB';

  @override
  void initState() {
    super.initState();
    _initController();
  }

  void _initController() {
    if (widget.storage.quotaBytes != null) {
      final quotaGB = widget.storage.quotaBytes! / (1024 * 1024 * 1024);
      if (quotaGB >= 1024) {
        _selectedUnit = 'TB';
        _controller = TextEditingController(
          text: (quotaGB / 1024).toStringAsFixed(0),
        );
      } else {
        _selectedUnit = 'GB';
        _controller = TextEditingController(text: quotaGB.toStringAsFixed(0));
      }
    } else {
      _controller = TextEditingController();
    }
  }

  @override
  void didUpdateWidget(_QuotaInputField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.storage.storageId != widget.storage.storageId ||
        oldWidget.storage.quotaBytes != widget.storage.quotaBytes) {
      _initController();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onValueChanged() {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      return;
    }

    final value = double.tryParse(text);
    if (value == null || value <= 0) {
      return;
    }

    int quotaBytes;
    if (_selectedUnit == 'TB') {
      quotaBytes = (value * 1024 * 1024 * 1024 * 1024).round();
    } else {
      quotaBytes = (value * 1024 * 1024 * 1024).round();
    }

    widget.onChanged(quotaBytes);
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // 数值输入框
        SizedBox(
          width: 100.w,
          child: TextField(
            controller: _controller,
            keyboardType: TextInputType.number,
            enabled: !widget.storage.isUnlimited,
            onChanged: (_) => _onValueChanged(),
            decoration: InputDecoration(
              hintText: '配额',
              hintStyle: TextStyle(
                fontSize: 24.sp,
                color: widget.appColors?.hintText,
              ),
              contentPadding: EdgeInsets.symmetric(
                horizontal: 12.w,
                vertical: 8.h,
              ),
              filled: true,
              fillColor: widget.storage.isUnlimited
                  ? widget.appColors?.dividerColor?.withValues(alpha: 0.5)
                  : widget.appColors?.cardBackground,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(6.r),
                borderSide: BorderSide(
                  color: widget.appColors?.dividerColor ?? Colors.grey,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(6.r),
                borderSide: BorderSide(
                  color: widget.appColors?.dividerColor ?? Colors.grey,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(6.r),
                borderSide: BorderSide(
                  color: widget.appColors?.primaryBlue ?? Colors.blue,
                ),
              ),
              disabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(6.r),
                borderSide: BorderSide(
                  color:
                      widget.appColors?.dividerColor?.withValues(alpha: 0.5) ??
                      Colors.grey.withValues(alpha: 0.5),
                ),
              ),
            ),
            style: TextStyle(
              fontSize: 24.sp,
              color: widget.storage.isUnlimited
                  ? widget.appColors?.hintText
                  : widget.appColors?.defaultTextColor,
            ),
          ),
        ),
        SizedBox(width: 8.w),
        // 单位选择器
        Container(
          padding: EdgeInsets.symmetric(horizontal: 8.w),
          decoration: BoxDecoration(
            color: widget.storage.isUnlimited
                ? widget.appColors?.dividerColor?.withValues(alpha: 0.5)
                : widget.appColors?.cardBackground,
            borderRadius: BorderRadius.circular(6.r),
            border: Border.all(
              color: widget.appColors?.dividerColor ?? Colors.grey,
            ),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _selectedUnit,
              isDense: true,
              items: const [
                DropdownMenuItem(value: 'GB', child: Text('GB')),
                DropdownMenuItem(value: 'TB', child: Text('TB')),
              ],
              onChanged: widget.storage.isUnlimited
                  ? null
                  : (value) {
                      if (value != null) {
                        setState(() {
                          _selectedUnit = value;
                        });
                        _onValueChanged();
                      }
                    },
              style: TextStyle(
                fontSize: 24.sp,
                color: widget.storage.isUnlimited
                    ? widget.appColors?.hintText
                    : widget.appColors?.defaultTextColor,
              ),
              dropdownColor: widget.appColors?.cardBackground,
            ),
          ),
        ),
      ],
    );
  }
}
