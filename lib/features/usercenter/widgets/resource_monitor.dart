import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/theme/app_colors.dart';
import '../models/resource_data.dart';

/// 系统资源监测组件
///
/// 使用圆形进度指示器显示 CPU、内存和 GPU 使用率，
/// 并以列的形式显示网络、硬盘和温度信息。
/// 用于 UserCenterPage 显示系统资源状态。
class ResourceMonitor extends StatelessWidget {
  /// 要显示的资源数据
  final ResourceData data;

  const ResourceMonitor({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    return Container(
      padding: EdgeInsets.all(32.w),
      decoration: BoxDecoration(
        color: appColors?.elevatedCardBackground ?? Colors.white,
        borderRadius: BorderRadius.circular(24.r),
        boxShadow: [
          BoxShadow(
            color: (appColors?.iconColor ?? Colors.black).withValues(
              alpha: 0.05,
            ),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // CPU、内存、GPU 圆形进度指示器
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildCircularProgress(
                'CPU',
                _clampValue(data.cpuUsage),
                '${(data.cpuUsage * 100).toInt()}%',
                appColors,
              ),
              _buildCircularProgress(
                '内存',
                _clampValue(data.memoryUsage),
                data.memoryValue,
                appColors,
                unit: data.memoryUnit,
              ),
              _buildCircularProgress(
                'GPU',
                _clampValue(data.gpuUsage),
                '${(data.gpuUsage * 100).toInt()}%',
                appColors,
              ),
            ],
          ),
          SizedBox(height: 40.h),
          // 网络、硬盘、温度信息列
          Row(
            children: [
              Expanded(
                child: _buildInfoColumn('网络', [
                  data.networkUpload,
                  data.networkDownload,
                ], appColors),
              ),
              Expanded(
                child: _buildInfoColumn('硬盘', [
                  '读  ${data.diskRead}',
                  '写  ${data.diskWrite}',
                ], appColors),
              ),
              Expanded(
                child: _buildTempColumn('温度', 'CPU', data.cpuTemp, appColors),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// 将值限制在有效范围 [0.0, 1.0] 内
  double _clampValue(double value) {
    return value.clamp(0.0, 1.0);
  }

  /// 构建带标签的圆形进度指示器
  Widget _buildCircularProgress(
    String label,
    double value,
    String displayValue,
    AppColors? appColors, {
    String? unit,
  }) {
    return Column(
      children: [
        SizedBox(
          width: 140.w,
          height: 140.w,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 140.w,
                height: 140.w,
                child: CircularProgressIndicator(
                  value: value,
                  strokeWidth: 8.w,
                  backgroundColor:
                      appColors?.dividerColor ?? const Color(0xFFE8E8E8),
                  valueColor: AlwaysStoppedAnimation<Color>(
                    appColors?.primaryBlue ?? const Color(0xFF317EF9),
                  ),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    displayValue,
                    style: TextStyle(
                      fontSize: 32.sp,
                      fontWeight: FontWeight.w600,
                      color:
                          appColors?.defaultTextColor ??
                          const Color(0xFF1F2329),
                    ),
                  ),
                  if (unit != null)
                    Text(
                      unit,
                      style: TextStyle(
                        fontSize: 20.sp,
                        color:
                            appColors?.explainTextColor ??
                            const Color(0xFF6C737E),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        SizedBox(height: 16.h),
        Text(
          label,
          style: TextStyle(
            fontSize: 26.sp,
            color: appColors?.explainTextColor ?? const Color(0xFF6C737E),
          ),
        ),
      ],
    );
  }

  /// 构建带标题和值的信息列
  Widget _buildInfoColumn(
    String title,
    List<String> values,
    AppColors? appColors,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 26.sp,
            color: appColors?.primaryBlue ?? const Color(0xFF317EF9),
          ),
        ),
        SizedBox(height: 12.h),
        ...values.map(
          (v) => Padding(
            padding: EdgeInsets.only(bottom: 8.h),
            child: Text(
              v,
              style: TextStyle(
                fontSize: 24.sp,
                color: appColors?.explainTextColor ?? const Color(0xFF6C737E),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// 构建带 CPU 温度指示器的温度列
  Widget _buildTempColumn(
    String title,
    String label,
    String tempValue,
    AppColors? appColors,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 26.sp,
            color: appColors?.explainTextColor ?? const Color(0xFF6C737E),
          ),
        ),
        SizedBox(height: 12.h),
        Row(
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 24.sp,
                color: appColors?.explainTextColor ?? const Color(0xFF6C737E),
              ),
            ),
            SizedBox(width: 16.w),
            Container(
              width: 60.w,
              height: 4.h,
              decoration: BoxDecoration(
                color: appColors?.dividerColor ?? const Color(0xFFE8E8E8),
                borderRadius: BorderRadius.circular(2.r),
              ),
            ),
          ],
        ),
        SizedBox(height: 12.h),
        Row(
          children: [
            SizedBox(width: 48.w),
            Text(
              tempValue,
              style: TextStyle(
                fontSize: 24.sp,
                color: appColors?.explainTextColor ?? const Color(0xFF6C737E),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
