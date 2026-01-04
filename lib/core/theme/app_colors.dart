// lib/theme/app_colors.dart

import 'package:flutter/material.dart';

// 1. 定义一个继承自 ThemeExtension 的类来存放你的自定义颜色
class AppColors extends ThemeExtension<AppColors> {
  // 定义你所有想在全局使用的颜色
  final Color? primaryBlue; // 主蓝色，用于按钮、图标等
  final Color? buttonColor;
  final Color? defaultTextColor; //文字颜色
  final Color? explainTextColor; //解释文字颜色
  final Color? hintText; // 暗示/提示文字颜色
  final Color? deviceCardBackground; // 设备卡片背景
  final Color? deviceIconBackground; // 设备图标背景
  final Color? deviceArrowBackground; // 设备箭头背景

  // 新增语义化颜色（阶段二）
  final Color? scaffoldBackground; // 页面背景色
  final Color? cardBackground; // 卡片背景色（用于白色背景页面上的卡片）
  final Color? elevatedCardBackground; // 悬浮卡片背景色（用于浅灰背景页面上的卡片）
  final Color? surfaceBackground; // 表面背景色（如用户中心等浅灰背景页面）
  final Color? dividerColor; // 分隔线颜色
  final Color? inputBackground; // 输入框背景色
  final Color? selectedBackground; // 选中状态背景色
  final Color? iconColor; // 图标颜色
  final Color? secondaryIconColor; // 次要图标颜色

  // 搜索框相关颜色
  final Color? searchBoxBorder; // 搜索框边框颜色
  final Color? searchBoxBackground; // 搜索框背景色
  final Color? searchIconColor; // 搜索图标颜色

  const AppColors({
    required this.primaryBlue,
    required this.buttonColor,
    required this.defaultTextColor,
    required this.explainTextColor,
    required this.hintText,
    required this.deviceCardBackground,
    required this.deviceIconBackground,
    required this.deviceArrowBackground,
    required this.scaffoldBackground,
    required this.cardBackground,
    required this.elevatedCardBackground,
    required this.surfaceBackground,
    required this.dividerColor,
    required this.inputBackground,
    required this.selectedBackground,
    required this.iconColor,
    required this.secondaryIconColor,
    required this.searchBoxBorder,
    required this.searchBoxBackground,
    required this.searchIconColor,
  });

  // 2. 必须实现 copyWith 方法，用于主题切换时的平滑过渡
  @override
  ThemeExtension<AppColors> copyWith({
    Color? primaryBlue,
    Color? buttonColor,
    Color? defaultTextColor,
    Color? explainTextColor,
    Color? hintText,
    Color? deviceCardBackground,
    Color? deviceIconBackground,
    Color? deviceArrowBackground,
    Color? scaffoldBackground,
    Color? cardBackground,
    Color? elevatedCardBackground,
    Color? surfaceBackground,
    Color? dividerColor,
    Color? inputBackground,
    Color? selectedBackground,
    Color? iconColor,
    Color? secondaryIconColor,
    Color? searchBoxBorder,
    Color? searchBoxBackground,
    Color? searchIconColor,
  }) {
    return AppColors(
      primaryBlue: primaryBlue ?? this.primaryBlue,
      buttonColor: buttonColor ?? this.buttonColor,
      defaultTextColor: defaultTextColor ?? this.defaultTextColor,
      explainTextColor: explainTextColor ?? this.explainTextColor,
      hintText: hintText ?? this.hintText,
      deviceCardBackground: deviceCardBackground ?? this.deviceCardBackground,
      deviceIconBackground: deviceIconBackground ?? this.deviceIconBackground,
      deviceArrowBackground:
          deviceArrowBackground ?? this.deviceArrowBackground,
      scaffoldBackground: scaffoldBackground ?? this.scaffoldBackground,
      cardBackground: cardBackground ?? this.cardBackground,
      elevatedCardBackground:
          elevatedCardBackground ?? this.elevatedCardBackground,
      surfaceBackground: surfaceBackground ?? this.surfaceBackground,
      dividerColor: dividerColor ?? this.dividerColor,
      inputBackground: inputBackground ?? this.inputBackground,
      selectedBackground: selectedBackground ?? this.selectedBackground,
      iconColor: iconColor ?? this.iconColor,
      secondaryIconColor: secondaryIconColor ?? this.secondaryIconColor,
      searchBoxBorder: searchBoxBorder ?? this.searchBoxBorder,
      searchBoxBackground: searchBoxBackground ?? this.searchBoxBackground,
      searchIconColor: searchIconColor ?? this.searchIconColor,
    );
  }

  // 3. 必须实现 lerp 方法，用于在主题之间进行动画插值
  @override
  ThemeExtension<AppColors> lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) {
      return this;
    }
    return AppColors(
      primaryBlue: Color.lerp(primaryBlue, other.primaryBlue, t),
      buttonColor: Color.lerp(buttonColor, other.buttonColor, t),
      defaultTextColor: Color.lerp(defaultTextColor, other.defaultTextColor, t),
      explainTextColor: Color.lerp(explainTextColor, other.explainTextColor, t),
      hintText: Color.lerp(hintText, other.hintText, t),
      deviceCardBackground: Color.lerp(
        deviceCardBackground,
        other.deviceCardBackground,
        t,
      ),
      deviceIconBackground: Color.lerp(
        deviceIconBackground,
        other.deviceIconBackground,
        t,
      ),
      deviceArrowBackground: Color.lerp(
        deviceArrowBackground,
        other.deviceArrowBackground,
        t,
      ),
      scaffoldBackground: Color.lerp(
        scaffoldBackground,
        other.scaffoldBackground,
        t,
      ),
      cardBackground: Color.lerp(cardBackground, other.cardBackground, t),
      elevatedCardBackground: Color.lerp(
        elevatedCardBackground,
        other.elevatedCardBackground,
        t,
      ),
      surfaceBackground: Color.lerp(
        surfaceBackground,
        other.surfaceBackground,
        t,
      ),
      dividerColor: Color.lerp(dividerColor, other.dividerColor, t),
      inputBackground: Color.lerp(inputBackground, other.inputBackground, t),
      selectedBackground: Color.lerp(
        selectedBackground,
        other.selectedBackground,
        t,
      ),
      iconColor: Color.lerp(iconColor, other.iconColor, t),
      secondaryIconColor: Color.lerp(
        secondaryIconColor,
        other.secondaryIconColor,
        t,
      ),
      searchBoxBorder: Color.lerp(searchBoxBorder, other.searchBoxBorder, t),
      searchBoxBackground: Color.lerp(
        searchBoxBackground,
        other.searchBoxBackground,
        t,
      ),
      searchIconColor: Color.lerp(searchIconColor, other.searchIconColor, t),
    );
  }

  // 方便的 getter，可以直接通过 AppColors.of(context) 来访问
  static AppColors? of(BuildContext context) {
    return Theme.of(context).extension<AppColors>();
  }
}

const AppColors lightAppColors = AppColors(
  // 主题色 & 按钮色
  primaryBlue: Color(0xFF317EF9),
  buttonColor: Color(0xFF317EF9), // 通常按钮颜色和主色一致
  // 文字颜色
  defaultTextColor: Color(0xFF1F2329), // 用于主要内容的深灰色文字
  explainTextColor: Color(0xFF6C737E), // 用于次要解释、描述的灰色文字
  hintText: Color(0xFF9AA2AE), // 用于输入框提示等最浅的灰色文字
  // 设备卡片相关颜色
  deviceCardBackground: Colors.white,
  deviceIconBackground: Color(0xFF2F343B),
  deviceArrowBackground: Color(0xFF1F2329),
  // 新增语义化颜色
  scaffoldBackground: Color(0xFFFFFFFF), // 页面背景色（白色）
  cardBackground: Color(0xFFF5F5F7), // 卡片背景色（浅灰，用于白色背景页面上的文件卡片等）
  elevatedCardBackground: Color(0xFFFFFFFF), // 悬浮卡片背景色（白色，用于浅灰背景页面上的卡片）
  surfaceBackground: Color(0xFFF5F5F7), // 特殊页面背景色（浅灰，用于用户中心等）
  dividerColor: Color(0xFFE5E6EB), // 分隔线颜色
  inputBackground: Colors.white, // 输入框背景色
  selectedBackground: Color(0xFFE3F2FD), // 选中状态背景色
  iconColor: Color(0xFF1F2329), // 图标颜色
  secondaryIconColor: Color(0xFF6C737E), // 次要图标颜色
  // 搜索框相关颜色
  searchBoxBorder: Color(0xFF2A2E31), // 搜索框边框颜色
  searchBoxBackground: Colors.white, // 搜索框背景色
  searchIconColor: Color(0xFF2A2E31), // 搜索图标颜色
);

const AppColors darkAppColors = AppColors(
  // 主题色 & 按钮色
  primaryBlue: Color(0xFF4A8DFF), // 深色模式下蓝色可以更亮一点，以保证对比度
  buttonColor: Color(0xFF4A8DFF),
  // 文字颜色
  defaultTextColor: Color(0xFFF5F5F7), // 用于主要内容的近白色文字
  explainTextColor: Color(0xFFADB3BE), // 用于次要解释的灰色文字
  hintText: Color(0xFF8A929E), // 用于输入框提示的更深的灰色文字
  // 设备卡片相关颜色
  deviceCardBackground: Color(0xFF2A2E33), // 深色卡片背景
  deviceIconBackground: Color(0xFF42474E), // 深色图标背景
  deviceArrowBackground: Color(0xFF3B4046), // 深色箭头背景
  // 新增语义化颜色
  scaffoldBackground: Color(0xFF1C1F22), // 页面背景色
  cardBackground: Color(0xFF2A2E33), // 卡片背景色
  elevatedCardBackground: Color(0xFF2A2E33), // 悬浮卡片背景色（深色模式下与cardBackground相同）
  surfaceBackground: Color(0xFF1C1F22), // 表面背景色
  dividerColor: Color(0xFF3B4046), // 分隔线颜色
  inputBackground: Color(0xFF2A2E33), // 输入框背景色
  selectedBackground: Color(0xFF1E3A5F), // 选中状态背景色
  iconColor: Color(0xFFF5F5F7), // 图标颜色
  secondaryIconColor: Color(0xFFADB3BE), // 次要图标颜色
  // 搜索框相关颜色
  searchBoxBorder: Color(0xFFE5E6EB), // 搜索框边框颜色
  searchBoxBackground: Color(0xFF2A2E33), // 搜索框背景色
  searchIconColor: Colors.white, // 搜索图标颜色
);
