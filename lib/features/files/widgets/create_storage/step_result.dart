import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// 创建状态枚举
enum CreateState { idle, creating, success, failed }

/// 步骤4: 创建结果
class StepResult extends StatelessWidget {
  final CreateState state;
  final String message;
  final VoidCallback onRetry;

  const StepResult({
    super.key,
    required this.state,
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    switch (state) {
      case CreateState.creating:
      case CreateState.idle:
        return _buildCreatingState();
      case CreateState.success:
        return _buildSuccessState();
      case CreateState.failed:
        return _buildFailedState();
    }
  }

  Widget _buildCreatingState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SvgPicture.asset(
            'assets/icons/storage_space_creating.svg',
            width: 200.w,
            height: 200.w,
          ),
          SizedBox(height: 48.h),
          SizedBox(
            width: 240.w,
            child: const LinearProgressIndicator(
              backgroundColor: Color(0xFFE5E6EB),
              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF1F7AF9)),
            ),
          ),
          SizedBox(height: 32.h),
          Text(
            '存储空间创建中...',
            style: TextStyle(
              fontSize: 30.sp,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF1D2129),
            ),
          ),
          SizedBox(height: 16.h),
          Text(
            '请勿关闭应用或断开连接',
            style: TextStyle(fontSize: 24.sp, color: const Color(0xFF86909C)),
          ),
        ],
      ),
    );
  }

  Widget _buildSuccessState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SvgPicture.asset(
            'assets/icons/storage_create_success.svg',
            width: 200.w,
            height: 200.w,
          ),
          SizedBox(height: 48.h),
          Text(
            '存储空间创建成功！',
            style: TextStyle(
              fontSize: 32.sp,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF1D2129),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFailedState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.error_outline,
            size: 120.w,
            color: const Color(0xFFF53F3F),
          ),
          SizedBox(height: 32.h),
          Text(
            '创建失败',
            style: TextStyle(
              fontSize: 32.sp,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF1D2129),
            ),
          ),
          SizedBox(height: 16.h),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 48.w),
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 24.sp, color: const Color(0xFF86909C)),
            ),
          ),
          SizedBox(height: 48.h),
          SizedBox(
            width: 200.w,
            height: 80.h,
            child: OutlinedButton(
              onPressed: onRetry,
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Color(0xFF1F7AF9)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(40.r),
                ),
              ),
              child: Text(
                '重试',
                style: TextStyle(
                  fontSize: 28.sp,
                  color: const Color(0xFF1F7AF9),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
