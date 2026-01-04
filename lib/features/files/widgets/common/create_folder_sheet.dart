import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/common/login_button.dart';

class CreateFolderResult {
  final String name;
  final int selectedLocation;
  final String? storagename;
  final String? uuid;
  CreateFolderResult({
    required this.name,
    required this.selectedLocation,
    this.storagename,
    this.uuid,
  });
}

class CreateFolderLocation {
  final String title;
  final String meta1;
  final String meta2;
  const CreateFolderLocation({
    required this.title,
    this.meta1 = '',
    this.meta2 = '',
  });
}

class CreateFolderSheet {
  static bool _isShowing = false;
  static Future<CreateFolderResult?> show(
    BuildContext context, {
    int initialLocation = 0,
    bool requireLocation = true,
    List<Map<String, dynamic>> locationsData = const [],
  }) {
    if (_isShowing) {
      return Future.value(null);
    }
    _isShowing = true;
    return showModalBottomSheet<CreateFolderResult>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      enableDrag: false,
      useSafeArea: true,
      backgroundColor: AppColors.of(context)?.cardBackground ?? Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      builder: (ctx) {
        final appColors = AppColors.of(ctx);
        final TextEditingController nameCtrl = TextEditingController();
        int selectedLocation = initialLocation;
        return SafeArea(
          child: StatefulBuilder(
            builder: (context, setState) {
              return Padding(
                padding: EdgeInsets.only(
                  left: 24.w,
                  right: 24.w,
                  bottom: MediaQuery.of(context).viewInsets.bottom + 16.h,
                  top: 60.h,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SvgPicture.asset(
                                'assets/icons/create_newfolder_icon.svg',
                                width: 118.w,
                                height: 94.h,
                              ),
                              SizedBox(width: 42.h),
                              Text(
                                '新建文件夹',
                                style: TextStyle(
                                  fontSize: 36.sp,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 16.h),
                    if (requireLocation && locationsData.isNotEmpty) ...[
                      Text(
                        '存储位置',
                        style: TextStyle(
                          fontSize: 24.sp,
                          color: appColors?.explainTextColor,
                        ),
                      ),
                      SizedBox(height: 15.h),
                      Wrap(
                        spacing: 12.w,
                        runSpacing: 12.h,
                        children: List.generate(locationsData.length, (i) {
                          final m = locationsData[i];
                          final name = (m['name'] as String?) ?? '';
                          final typ = (m['type'] as String?) ?? '';
                          final used = (m['usedsize'] as String?) ?? '';
                          final total = (m['totalsize'] as String?) ?? '';
                          final available =
                              (used.isNotEmpty || total.isNotEmpty)
                              ? '$used-$total'
                              : '';
                          return _LocationChip(
                            sataName: name,
                            raid: typ,
                            available: available,
                            selected: selectedLocation == i,
                            onTap: () => setState(() => selectedLocation = i),
                          );
                        }),
                      ),
                    ],
                    SizedBox(height: 41.h),
                    TextField(
                      controller: nameCtrl,
                      decoration: InputDecoration(
                        hintText: '请输入文件夹名称',
                        filled: true,
                        fillColor:
                            appColors?.inputBackground ??
                            const Color(0xFFF7F8FA),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12.w,
                          vertical: 12.h,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12.r),
                          borderSide: BorderSide(
                            color:
                                appColors?.dividerColor ??
                                const Color(0xFFE5E6EB),
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12.r),
                          borderSide: BorderSide(
                            color:
                                appColors?.dividerColor ??
                                const Color(0xFFE5E6EB),
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12.r),
                          borderSide: BorderSide(
                            color:
                                appColors?.primaryBlue ??
                                const Color(0xFF1F7AF9),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: 77.h),
                    LoginButton(
                      text: '创建',
                      onPressed: () {
                        final name = nameCtrl.text.trim();
                        if (name.isEmpty) return;
                        String? storagename;
                        String? uuid;
                        if (requireLocation && locationsData.isNotEmpty) {
                          final msel = locationsData[selectedLocation];
                          storagename = (msel['name'] as String?) ?? '';
                          uuid =
                              (msel['uuid'] as String?) ??
                              (msel['name'] as String?) ??
                              '';
                        }
                        Navigator.of(ctx, rootNavigator: true).pop(
                          CreateFolderResult(
                            name: name,
                            selectedLocation: selectedLocation,
                            storagename: storagename,
                            uuid: uuid,
                          ),
                        );
                      },
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    ).whenComplete(() {
      _isShowing = false;
    });
  }
}

class _LocationChip extends StatelessWidget {
  final String sataName;
  final String raid;
  final String available;
  final bool selected;
  final VoidCallback? onTap;

  const _LocationChip({
    required this.sataName,
    required this.raid,
    required this.available,
    required this.selected,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    // 选中时使用绿色，这是语义化颜色，保持不变
    final borderColor = selected
        ? const Color(0xFF22C55E)
        : (appColors?.dividerColor ?? const Color(0xFFE5E6EB));
    final bgColor = selected
        ? const Color(0xFFEFFBF3)
        : (appColors?.inputBackground ?? const Color(0xFFF7F8FA));
    final textColor = appColors?.defaultTextColor ?? Colors.black87;
    final primaryBlue = appColors?.primaryBlue ?? const Color(0xFF317EF9);

    return InkWell(
      borderRadius: BorderRadius.circular(16.r),
      onTap: onTap,
      child: Container(
        width: 355.w,
        height: 149.h,
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: borderColor, width: selected ? 2 : 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.sd_storage, size: 22, color: primaryBlue),
                SizedBox(width: 8.w),
                Expanded(
                  child: Text(
                    sataName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 28.sp,
                      fontWeight: FontWeight.w600,
                      color: textColor,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 10.h),
            Row(
              children: [
                _metaTag(context, raid),
                SizedBox(width: 8.w),
                _metaTag(context, available),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _metaTag(BuildContext context, String text) {
    final appColors = AppColors.of(context);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
      decoration: BoxDecoration(
        color: appColors?.inputBackground ?? const Color(0xFFEAEFF6),
        borderRadius: BorderRadius.circular(10.r),
        border: Border.all(
          color: appColors?.dividerColor ?? const Color(0xFFE5E6EB),
        ),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 24.sp,
          color: appColors?.explainTextColor ?? const Color(0xFF6C737E),
        ),
      ),
    );
  }
}
