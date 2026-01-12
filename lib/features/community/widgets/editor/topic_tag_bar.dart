import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/theme/app_colors.dart';

/// 话题标签栏组件
///
/// 满足需求:
/// - 7.3: 显示话题标签按钮
/// - 7.4: 点击插入#到内容区光标位置
/// - 7.5: 用户输入话题文本创建完整标签
class TopicTagBar extends StatelessWidget {
  /// 建议的话题列表
  final List<String> suggestedTopics;

  /// 点击话题回调
  final Function(String) onTopicTap;

  /// 是否正在加载话题
  final bool isLoading;

  const TopicTagBar({
    super.key,
    required this.suggestedTopics,
    required this.onTopicTap,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    // 如果正在加载，显示加载指示器
    if (isLoading) {
      return SizedBox(
        height: 60.h,
        child: Center(
          child: SizedBox(
            width: 24.r,
            height: 24.r,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: appColors?.primaryBlue,
            ),
          ),
        ),
      );
    }

    // 如果没有话题，不显示
    if (suggestedTopics.isEmpty) {
      return const SizedBox.shrink();
    }

    // 设计图样式：横向滚动的标签列表，无标题
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: suggestedTopics.map((topic) {
          return Padding(
            padding: EdgeInsets.only(right: 16.w),
            child: _buildTopicChip(context, appColors, topic),
          );
        }).toList(),
      ),
    );
  }

  /// 构建话题标签
  Widget _buildTopicChip(
    BuildContext context,
    AppColors? appColors,
    String topic,
  ) {
    return GestureDetector(
      onTap: () => onTopicTap(topic),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 16.h),
        decoration: BoxDecoration(
          color: appColors?.cardBackground ?? Colors.grey[100],
          borderRadius: BorderRadius.circular(32.r),
          border: Border.all(
            color: appColors?.dividerColor ?? Colors.grey[300]!,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '#',
              style: TextStyle(
                fontSize: 28.sp,
                fontWeight: FontWeight.w600,
                color: appColors?.primaryBlue,
              ),
            ),
            SizedBox(width: 4.w),
            Text(
              topic,
              style: TextStyle(
                fontSize: 28.sp,
                color: appColors?.defaultTextColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 话题输入对话框
/// 用于用户自定义输入话题
class TopicInputDialog extends StatefulWidget {
  const TopicInputDialog({super.key});

  /// 显示话题输入对话框
  static Future<String?> show(BuildContext context) {
    return showDialog<String>(
      context: context,
      builder: (context) => const TopicInputDialog(),
    );
  }

  @override
  State<TopicInputDialog> createState() => _TopicInputDialogState();
}

class _TopicInputDialogState extends State<TopicInputDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    return AlertDialog(
      title: Text(
        '添加话题',
        style: TextStyle(
          fontSize: 36.sp,
          fontWeight: FontWeight.w600,
          color: appColors?.defaultTextColor,
        ),
      ),
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: InputDecoration(
          hintText: '输入话题名称',
          hintStyle: TextStyle(color: appColors?.hintText),
          prefixText: '# ',
          prefixStyle: TextStyle(
            color: appColors?.primaryBlue,
            fontWeight: FontWeight.w600,
          ),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16.r)),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16.r),
            borderSide: BorderSide(
              color: appColors?.primaryBlue ?? Colors.blue,
              width: 4,
            ),
          ),
        ),
        onSubmitted: (value) {
          if (value.trim().isNotEmpty) {
            Navigator.pop(context, value.trim());
          }
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(
            '取消',
            style: TextStyle(color: appColors?.explainTextColor),
          ),
        ),
        ElevatedButton(
          onPressed: () {
            final value = _controller.text.trim();
            if (value.isNotEmpty) {
              Navigator.pop(context, value);
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: appColors?.primaryBlue,
            foregroundColor: Colors.white,
          ),
          child: const Text('确定'),
        ),
      ],
    );
  }
}
