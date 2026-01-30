import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/theme/app_colors.dart';

/// 编辑文本页面
///
/// 从右向左滑入，用于编辑昵称或简介
/// 使用 flutter_hooks 优化性能，避免键盘弹出时的卡顿
class EditTextPage extends HookWidget {
  /// 页面标题
  final String title;

  /// 初始值
  final String initialValue;

  /// 输入提示
  final String hintText;

  /// 最大字符数
  final int maxLength;

  /// 最大行数（1 表示单行，> 1 表示多行）
  final int maxLines;

  const EditTextPage({
    super.key,
    required this.title,
    required this.initialValue,
    this.hintText = '',
    this.maxLength = 50,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    // 使用 hooks 管理状态
    final controller = useTextEditingController(text: initialValue);
    final focusNode = useFocusNode();
    final hasChanges = useValueNotifier(false);
    final textLength = useValueNotifier(initialValue.length);

    // 监听文本变化
    useEffect(() {
      void listener() {
        hasChanges.value = controller.text != initialValue;
        textLength.value = controller.text.length;
      }

      controller.addListener(listener);
      return () => controller.removeListener(listener);
    }, [controller]);

    // 延迟聚焦，等待页面转场动画完成后再弹出键盘
    useEffect(() {
      Future.delayed(const Duration(milliseconds: 350), () {
        if (focusNode.canRequestFocus) {
          focusNode.requestFocus();
        }
      });
      return null;
    }, []);

    // 缓存 appColors
    final appColors = AppColors.of(context);

    // 预计算所有尺寸值，避免在子组件中重复计算
    final dimensions = useMemoized(
      () => _Dimensions(
        toolbarHeight: 88.h,
        iconSize: 44.sp,
        titleFontSize: 36.sp,
        buttonFontSize: 32.sp,
        inputFontSize: 32.sp,
        counterFontSize: 24.sp,
        topMargin: 24.h,
        horizontalPadding: 32.w,
        verticalPadding: 24.h,
        counterVerticalPadding: 16.h,
        actionButtonWidth: 16.w,
      ),
      [],
    );

    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: appColors?.surfaceBackground ?? Colors.grey[100],
      appBar: _AppBar(
        title: title,
        hasChanges: hasChanges,
        appColors: appColors,
        dimensions: dimensions,
        onSave: () => Navigator.of(context).pop(controller.text.trim()),
      ),
      body: _Body(
        controller: controller,
        focusNode: focusNode,
        hintText: hintText,
        maxLength: maxLength,
        maxLines: maxLines,
        textLength: textLength,
        hasChanges: hasChanges,
        appColors: appColors,
        dimensions: dimensions,
        onSubmit: () => Navigator.of(context).pop(controller.text.trim()),
      ),
    );
  }
}

/// 预计算的尺寸值，避免在键盘弹出时重复计算
class _Dimensions {
  final double toolbarHeight;
  final double iconSize;
  final double titleFontSize;
  final double buttonFontSize;
  final double inputFontSize;
  final double counterFontSize;
  final double topMargin;
  final double horizontalPadding;
  final double verticalPadding;
  final double counterVerticalPadding;
  final double actionButtonWidth;

  const _Dimensions({
    required this.toolbarHeight,
    required this.iconSize,
    required this.titleFontSize,
    required this.buttonFontSize,
    required this.inputFontSize,
    required this.counterFontSize,
    required this.topMargin,
    required this.horizontalPadding,
    required this.verticalPadding,
    required this.counterVerticalPadding,
    required this.actionButtonWidth,
  });
}

/// AppBar 组件
class _AppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final ValueNotifier<bool> hasChanges;
  final AppColors? appColors;
  final _Dimensions dimensions;
  final VoidCallback onSave;

  const _AppBar({
    required this.title,
    required this.hasChanges,
    required this.appColors,
    required this.dimensions,
    required this.onSave,
  });

  @override
  Size get preferredSize => Size.fromHeight(dimensions.toolbarHeight);

  @override
  Widget build(BuildContext context) {
    final textColor = appColors?.defaultTextColor ?? Colors.black87;
    final primaryColor = appColors?.primaryBlue ?? Colors.blue;
    final hintColor = appColors?.hintText ?? Colors.grey[400];

    return AppBar(
      backgroundColor: appColors?.elevatedCardBackground ?? Colors.white,
      elevation: 0,
      toolbarHeight: dimensions.toolbarHeight,
      leading: IconButton(
        icon: Icon(
          Icons.arrow_back_ios,
          color: textColor,
          size: dimensions.iconSize,
        ),
        onPressed: () => Navigator.of(context).pop(),
      ),
      title: Text(
        title,
        style: TextStyle(
          color: textColor,
          fontSize: dimensions.titleFontSize,
          fontWeight: FontWeight.w600,
        ),
      ),
      centerTitle: true,
      actions: [
        ValueListenableBuilder<bool>(
          valueListenable: hasChanges,
          builder: (context, changed, _) {
            return TextButton(
              onPressed: changed ? onSave : null,
              child: Text(
                '完成',
                style: TextStyle(
                  color: changed ? primaryColor : hintColor,
                  fontSize: dimensions.buttonFontSize,
                  fontWeight: FontWeight.w500,
                ),
              ),
            );
          },
        ),
        SizedBox(width: dimensions.actionButtonWidth),
      ],
    );
  }
}

/// Body 组件
class _Body extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final String hintText;
  final int maxLength;
  final int maxLines;
  final ValueNotifier<int> textLength;
  final ValueNotifier<bool> hasChanges;
  final AppColors? appColors;
  final _Dimensions dimensions;
  final VoidCallback onSubmit;

  const _Body({
    required this.controller,
    required this.focusNode,
    required this.hintText,
    required this.maxLength,
    required this.maxLines,
    required this.textLength,
    required this.hasChanges,
    required this.appColors,
    required this.dimensions,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = appColors?.defaultTextColor ?? Colors.black87;
    final hintColor = appColors?.hintText ?? Colors.grey[400];
    final bgColor = appColors?.elevatedCardBackground ?? Colors.white;

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      behavior: HitTestBehavior.opaque,
      child: Column(
        children: [
          // 输入区域
          Container(
            margin: EdgeInsets.only(top: dimensions.topMargin),
            padding: EdgeInsets.symmetric(
              horizontal: dimensions.horizontalPadding,
              vertical: dimensions.verticalPadding,
            ),
            decoration: BoxDecoration(color: bgColor),
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              maxLength: maxLength,
              maxLines: maxLines,
              minLines: maxLines > 1 ? 3 : 1,
              style: TextStyle(
                fontSize: dimensions.inputFontSize,
                color: textColor,
              ),
              decoration: InputDecoration(
                hintText: hintText,
                hintStyle: TextStyle(
                  fontSize: dimensions.inputFontSize,
                  color: hintColor,
                ),
                border: InputBorder.none,
                counterText: '',
                contentPadding: EdgeInsets.zero,
              ),
              textInputAction: maxLines > 1
                  ? TextInputAction.newline
                  : TextInputAction.done,
              onSubmitted: maxLines == 1
                  ? (_) {
                      if (hasChanges.value) onSubmit();
                    }
                  : null,
            ),
          ),
          // 字数统计
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: dimensions.horizontalPadding,
              vertical: dimensions.counterVerticalPadding,
            ),
            child: Align(
              alignment: Alignment.centerRight,
              child: ValueListenableBuilder<int>(
                valueListenable: textLength,
                builder: (context, length, _) {
                  return Text(
                    '$length/$maxLength',
                    style: TextStyle(
                      fontSize: dimensions.counterFontSize,
                      color: hintColor,
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
