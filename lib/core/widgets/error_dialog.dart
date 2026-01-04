import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../utils/app_error.dart';
import '../services/toast/app_toast.dart';

/// 群晖风格错误详情弹窗
class ErrorDialog extends StatelessWidget {
  final AppError error;
  final VoidCallback? onRetry;

  const ErrorDialog({super.key, required this.error, this.onRetry});

  /// 显示错误弹窗
  static Future<void> show(
    BuildContext context,
    AppError error, {
    VoidCallback? onRetry,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => ErrorDialog(error: error, onRetry: onRetry),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
      contentPadding: EdgeInsets.zero,
      content: Container(
        width: 300.w,
        padding: EdgeInsets.all(20.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 标题行
            Row(
              children: [
                Icon(Icons.error_outline, color: Colors.red, size: 24.sp),
                SizedBox(width: 10.w),
                Expanded(
                  child: Text(
                    error.message,
                    style: TextStyle(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),
                ),
              ],
            ),

            // 建议列表
            if (error.suggestions != null && error.suggestions!.isNotEmpty) ...[
              SizedBox(height: 16.h),
              Text(
                '请确认：',
                style: TextStyle(fontSize: 14.sp, color: Colors.black54),
              ),
              SizedBox(height: 8.h),
              ...error.suggestions!.map(
                (suggestion) => Padding(
                  padding: EdgeInsets.only(bottom: 6.h),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '• ',
                        style: TextStyle(
                          fontSize: 14.sp,
                          color: Colors.black54,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          suggestion,
                          style: TextStyle(
                            fontSize: 14.sp,
                            color: Colors.black54,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            // 技术详情（可展开）
            if (error.technicalDetail != null) ...[
              SizedBox(height: 16.h),
              _TechnicalDetailSection(detail: error.technicalDetail!),
            ],

            // 按钮区域
            SizedBox(height: 20.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                // 复制按钮
                TextButton(
                  onPressed: () => _copyError(context),
                  child: Text(
                    '复制',
                    style: TextStyle(fontSize: 14.sp, color: Colors.grey[600]),
                  ),
                ),

                // 重试按钮（如果可重试）
                if (error.canRetry && onRetry != null) ...[
                  SizedBox(width: 8.w),
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                      onRetry?.call();
                    },
                    child: Text(
                      '重试',
                      style: TextStyle(
                        fontSize: 14.sp,
                        color: Theme.of(context).primaryColor,
                      ),
                    ),
                  ),
                ],

                // 关闭按钮
                SizedBox(width: 8.w),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: TextButton.styleFrom(
                    backgroundColor: Theme.of(context).primaryColor,
                    padding: EdgeInsets.symmetric(
                      horizontal: 20.w,
                      vertical: 8.h,
                    ),
                  ),
                  child: Text(
                    '关闭',
                    style: TextStyle(fontSize: 14.sp, color: Colors.white),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _copyError(BuildContext context) {
    Clipboard.setData(ClipboardData(text: error.copyableInfo));
    AppToast.success('已复制错误信息', context: context);
  }
}

/// 技术详情展开区域
class _TechnicalDetailSection extends StatefulWidget {
  final String detail;

  const _TechnicalDetailSection({required this.detail});

  @override
  State<_TechnicalDetailSection> createState() =>
      _TechnicalDetailSectionState();
}

class _TechnicalDetailSectionState extends State<_TechnicalDetailSection> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: () => setState(() => _expanded = !_expanded),
          child: Row(
            children: [
              Icon(
                _expanded ? Icons.expand_less : Icons.expand_more,
                size: 18.sp,
                color: Colors.grey[600],
              ),
              SizedBox(width: 4.w),
              Text(
                '错误详情',
                style: TextStyle(fontSize: 12.sp, color: Colors.grey[600]),
              ),
            ],
          ),
        ),
        if (_expanded) ...[
          SizedBox(height: 8.h),
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(10.w),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(6.r),
            ),
            child: SelectableText(
              widget.detail,
              style: TextStyle(
                fontSize: 11.sp,
                fontFamily: 'monospace',
                color: Colors.grey[700],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
