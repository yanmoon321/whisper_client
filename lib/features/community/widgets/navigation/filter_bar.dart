import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/theme/app_colors.dart';

/// 社区主页筛选栏
/// 包含综合/新发/区域下拉，筛选按钮
class FilterBar extends StatelessWidget {
  /// 当前选中的排序方式
  final String selectedSort;

  /// 当前选中的区域
  final String? selectedRegion;

  /// 点击排序下拉回调
  final VoidCallback onSortTap;

  /// 点击区域下拉回调
  final VoidCallback onRegionTap;

  /// 点击筛选按钮回调
  final VoidCallback onFilterTap;

  /// 排序选项列表
  static const List<String> sortOptions = ['综合', '最新', '最热'];

  /// 区域选项列表
  static const List<String> regionOptions = ['全部', '本地', '国内', '海外'];

  const FilterBar({
    super.key,
    this.selectedSort = '综合',
    this.selectedRegion,
    required this.onSortTap,
    required this.onRegionTap,
    required this.onFilterTap,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    return Container(
      height: 88.h,
      padding: EdgeInsets.symmetric(horizontal: 32.w),
      decoration: BoxDecoration(
        color: appColors?.scaffoldBackground,
        border: Border(
          bottom: BorderSide(
            color: appColors?.dividerColor ?? Colors.grey[200]!,
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          // 综合下拉
          _buildDropdownButton(
            context,
            label: selectedSort,
            onTap: onSortTap,
            appColors: appColors,
          ),
          SizedBox(width: 48.w),
          // 新发标签
          _buildTabButton(
            context,
            label: '新发',
            isSelected: selectedSort == '最新',
            onTap: onSortTap,
            appColors: appColors,
          ),
          SizedBox(width: 48.w),
          // 区域下拉
          _buildDropdownButton(
            context,
            label: selectedRegion ?? '区域',
            onTap: onRegionTap,
            appColors: appColors,
          ),
          const Spacer(),
          // 筛选按钮
          _buildFilterButton(context, appColors),
        ],
      ),
    );
  }

  /// 构建下拉按钮
  Widget _buildDropdownButton(
    BuildContext context, {
    required String label,
    required VoidCallback onTap,
    required AppColors? appColors,
  }) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 28.sp,
              color: appColors?.defaultTextColor,
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(width: 8.w),
          Icon(
            Icons.keyboard_arrow_down,
            size: 40.r,
            color: appColors?.secondaryIconColor,
          ),
        ],
      ),
    );
  }

  /// 构建标签按钮
  Widget _buildTabButton(
    BuildContext context, {
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    required AppColors? appColors,
  }) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Text(
        label,
        style: TextStyle(
          fontSize: 28.sp,
          color: isSelected
              ? appColors?.primaryBlue
              : appColors?.defaultTextColor,
          fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
        ),
      ),
    );
  }

  /// 构建筛选按钮
  Widget _buildFilterButton(BuildContext context, AppColors? appColors) {
    return GestureDetector(
      onTap: onFilterTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 28.w, vertical: 16.h),
        decoration: BoxDecoration(
          border: Border.all(
            color: appColors?.dividerColor ?? Colors.grey[300]!,
          ),
          borderRadius: BorderRadius.circular(40.r),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.tune, size: 36.r, color: appColors?.secondaryIconColor),
            SizedBox(width: 12.w),
            Text(
              '筛选',
              style: TextStyle(
                fontSize: 26.sp,
                color: appColors?.defaultTextColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 显示排序选项弹窗
  static Future<String?> showSortOptions(
    BuildContext context, {
    required String currentSort,
  }) async {
    return showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => _OptionsSheet(
        title: '排序方式',
        options: sortOptions,
        selectedOption: currentSort,
      ),
    );
  }

  /// 显示区域选项弹窗
  static Future<String?> showRegionOptions(
    BuildContext context, {
    String? currentRegion,
  }) async {
    return showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => _OptionsSheet(
        title: '选择区域',
        options: regionOptions,
        selectedOption: currentRegion,
      ),
    );
  }

  /// 显示高级筛选弹窗
  static Future<Map<String, dynamic>?> showAdvancedFilter(
    BuildContext context,
  ) async {
    return showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => const _AdvancedFilterSheet(),
    );
  }
}

/// 选项列表弹窗
class _OptionsSheet extends StatelessWidget {
  final String title;
  final List<String> options;
  final String? selectedOption;

  const _OptionsSheet({
    required this.title,
    required this.options,
    this.selectedOption,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    return Container(
      decoration: BoxDecoration(
        color: appColors?.scaffoldBackground ?? Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32.r)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 标题栏
          Container(
            padding: EdgeInsets.symmetric(vertical: 32.h),
            child: Text(
              title,
              style: TextStyle(
                fontSize: 32.sp,
                fontWeight: FontWeight.w600,
                color: appColors?.defaultTextColor,
              ),
            ),
          ),
          Divider(height: 1, color: appColors?.dividerColor),
          // 选项列表
          ...options.map(
            (option) => _buildOptionItem(
              context,
              option: option,
              isSelected: option == selectedOption,
              appColors: appColors,
            ),
          ),
          SizedBox(height: MediaQuery.of(context).padding.bottom + 32.h),
        ],
      ),
    );
  }

  Widget _buildOptionItem(
    BuildContext context, {
    required String option,
    required bool isSelected,
    required AppColors? appColors,
  }) {
    return InkWell(
      onTap: () => Navigator.pop(context, option),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 28.h),
        child: Row(
          children: [
            Text(
              option,
              style: TextStyle(
                fontSize: 28.sp,
                color: isSelected
                    ? appColors?.primaryBlue
                    : appColors?.defaultTextColor,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
            const Spacer(),
            if (isSelected)
              Icon(Icons.check, size: 40.r, color: appColors?.primaryBlue),
          ],
        ),
      ),
    );
  }
}

/// 高级筛选弹窗
class _AdvancedFilterSheet extends StatefulWidget {
  const _AdvancedFilterSheet();

  @override
  State<_AdvancedFilterSheet> createState() => _AdvancedFilterSheetState();
}

class _AdvancedFilterSheetState extends State<_AdvancedFilterSheet> {
  String? _selectedType;
  String? _selectedTime;
  bool _hasMedia = false;

  final List<String> _typeOptions = ['全部', '图文', '视频', '文档'];
  final List<String> _timeOptions = ['全部', '今天', '本周', '本月', '今年'];

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    return Container(
      decoration: BoxDecoration(
        color: appColors?.scaffoldBackground ?? Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32.r)),
      ),
      padding: EdgeInsets.all(32.w),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 标题栏
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '高级筛选',
                style: TextStyle(
                  fontSize: 32.sp,
                  fontWeight: FontWeight.w600,
                  color: appColors?.defaultTextColor,
                ),
              ),
              TextButton(
                onPressed: () {
                  setState(() {
                    _selectedType = null;
                    _selectedTime = null;
                    _hasMedia = false;
                  });
                },
                child: Text(
                  '重置',
                  style: TextStyle(
                    fontSize: 28.sp,
                    color: appColors?.primaryBlue,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 32.h),
          // 内容类型
          _buildSectionTitle('内容类型', appColors),
          SizedBox(height: 16.h),
          _buildChipGroup(_typeOptions, _selectedType, (value) {
            setState(() => _selectedType = value);
          }, appColors),
          SizedBox(height: 32.h),
          // 发布时间
          _buildSectionTitle('发布时间', appColors),
          SizedBox(height: 16.h),
          _buildChipGroup(_timeOptions, _selectedTime, (value) {
            setState(() => _selectedTime = value);
          }, appColors),
          SizedBox(height: 32.h),
          // 其他选项
          _buildSwitchOption('仅显示有附件的帖子', _hasMedia, (value) {
            setState(() => _hasMedia = value);
          }, appColors),
          SizedBox(height: 48.h),
          // 确认按钮
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                Navigator.pop(context, {
                  'type': _selectedType,
                  'time': _selectedTime,
                  'hasMedia': _hasMedia,
                });
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: appColors?.primaryBlue,
                padding: EdgeInsets.symmetric(vertical: 24.h),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16.r),
                ),
              ),
              child: Text(
                '确认',
                style: TextStyle(
                  fontSize: 32.sp,
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          SizedBox(height: MediaQuery.of(context).padding.bottom + 32.h),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title, AppColors? appColors) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 28.sp,
        fontWeight: FontWeight.w500,
        color: appColors?.defaultTextColor,
      ),
    );
  }

  Widget _buildChipGroup(
    List<String> options,
    String? selected,
    ValueChanged<String> onSelected,
    AppColors? appColors,
  ) {
    return Wrap(
      spacing: 16.w,
      runSpacing: 16.h,
      children: options.map((option) {
        final isSelected = option == selected;
        return GestureDetector(
          onTap: () => onSelected(option),
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 16.h),
            decoration: BoxDecoration(
              color: isSelected
                  ? appColors?.primaryBlue?.withValues(alpha: 0.1)
                  : appColors?.cardBackground,
              borderRadius: BorderRadius.circular(32.r),
              border: Border.all(
                color: isSelected
                    ? appColors?.primaryBlue ?? Colors.blue
                    : appColors?.dividerColor ?? Colors.grey[300]!,
              ),
            ),
            child: Text(
              option,
              style: TextStyle(
                fontSize: 26.sp,
                color: isSelected
                    ? appColors?.primaryBlue
                    : appColors?.defaultTextColor,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildSwitchOption(
    String label,
    bool value,
    ValueChanged<bool> onChanged,
    AppColors? appColors,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 28.sp, color: appColors?.defaultTextColor),
        ),
        Switch(
          value: value,
          onChanged: onChanged,
          activeTrackColor: appColors?.primaryBlue,
        ),
      ],
    );
  }
}
