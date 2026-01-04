import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/theme/app_colors.dart';

/// 排序字段枚举
enum SortField {
  name('名称'),
  createTime('创建时间'),
  modifyTime('修改时间'),
  size('文件大小');

  final String label;
  const SortField(this.label);
}

/// 排序方向
enum SortDirection {
  asc, // 升序
  desc, // 降序
}

/// 排序配置
class SortConfig {
  final SortField field;
  final SortDirection direction;

  const SortConfig({
    this.field = SortField.createTime,
    this.direction = SortDirection.asc,
  });

  SortConfig copyWith({SortField? field, SortDirection? direction}) {
    return SortConfig(
      field: field ?? this.field,
      direction: direction ?? this.direction,
    );
  }

  /// 切换排序方向
  SortConfig toggleDirection() {
    return copyWith(
      direction: direction == SortDirection.asc
          ? SortDirection.desc
          : SortDirection.asc,
    );
  }
}

/// 排序选择器组件
class SortSelector extends StatefulWidget {
  final SortConfig config;
  final ValueChanged<SortConfig> onChanged;

  const SortSelector({
    super.key,
    required this.config,
    required this.onChanged,
  });

  @override
  State<SortSelector> createState() => _SortSelectorState();
}

class _SortSelectorState extends State<SortSelector> {
  bool _isExpanded = false;
  final LayerLink _layerLink = LayerLink();
  OverlayEntry? _overlayEntry;

  @override
  void dispose() {
    _removeOverlay();
    super.dispose();
  }

  void _toggleExpanded() {
    if (_isExpanded) {
      _removeOverlay();
    } else {
      _showOverlay();
    }
    setState(() {
      _isExpanded = !_isExpanded;
    });
  }

  void _removeOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  void _showOverlay() {
    _overlayEntry = _createOverlayEntry();
    Overlay.of(context).insert(_overlayEntry!);
  }

  OverlayEntry _createOverlayEntry() {
    final renderBox = context.findRenderObject() as RenderBox;
    final size = renderBox.size;

    return OverlayEntry(
      builder: (context) => Stack(
        children: [
          // 点击外部关闭
          Positioned.fill(
            child: GestureDetector(
              onTap: () {
                _removeOverlay();
                setState(() => _isExpanded = false);
              },
              behavior: HitTestBehavior.opaque,
              child: Container(color: Colors.transparent),
            ),
          ),
          // 下拉菜单
          Positioned(
            width: 280.w,
            child: CompositedTransformFollower(
              link: _layerLink,
              showWhenUnlinked: false,
              offset: Offset(0, size.height + 8.h),
              child: Material(
                elevation: 4,
                borderRadius: BorderRadius.circular(12.r),
                child: _buildDropdownContent(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDropdownContent() {
    final appColors = AppColors.of(context);

    return Container(
      decoration: BoxDecoration(
        color: appColors?.cardBackground ?? Colors.white,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(
          color: appColors?.dividerColor ?? const Color(0xFFE5E6EB),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: SortField.values.map((field) {
          final isSelected = widget.config.field == field;
          return _buildSortItem(field, isSelected, appColors);
        }).toList(),
      ),
    );
  }

  Widget _buildSortItem(
    SortField field,
    bool isSelected,
    AppColors? appColors,
  ) {
    return InkWell(
      onTap: () {
        if (isSelected) {
          // 二次点击切换排序方向
          widget.onChanged(widget.config.toggleDirection());
        } else {
          // 选择新的排序字段，默认降序
          widget.onChanged(
            SortConfig(field: field, direction: SortDirection.desc),
          );
        }
        _removeOverlay();
        setState(() => _isExpanded = false);
      },
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
        child: Row(
          children: [
            Expanded(
              child: Text(
                field.label,
                style: TextStyle(
                  fontSize: 28.sp,
                  color: isSelected
                      ? appColors?.primaryBlue
                      : appColors?.defaultTextColor,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            ),
            if (isSelected)
              Icon(
                widget.config.direction == SortDirection.asc
                    ? Icons.arrow_upward
                    : Icons.arrow_downward,
                size: 32.r,
                color: appColors?.primaryBlue,
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    return CompositedTransformTarget(
      link: _layerLink,
      child: GestureDetector(
        onTap: _toggleExpanded,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '智能排序',
              style: TextStyle(
                fontSize: 30.sp,
                fontWeight: FontWeight.w600,
                color: appColors?.defaultTextColor,
              ),
            ),
            SizedBox(width: 8.w),
            Container(
              width: 32.r,
              height: 32.r,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: appColors?.hintText ?? const Color(0xFF9AA2AE),
              ),
              child: Center(
                child: Icon(
                  _isExpanded ? Icons.arrow_drop_up : Icons.arrow_drop_down,
                  size: 32.r,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
