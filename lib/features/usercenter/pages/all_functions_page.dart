import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/common/app_bar_icon_button.dart';
import '../providers/all_functions_page_provider.dart';
import '../utils/toast_helper.dart';
import '../widgets/capsule_button_bar.dart';
import '../widgets/function_item_widget.dart';
import '../widgets/unsaved_changes_dialog.dart';

/// 全部功能页面
///
/// 展示所有可用功能并支持快捷功能编辑
/// 用户可以在该页面中编辑快捷功能的配置，将常用功能添加到用户中心首页的快捷入口区域（最多4个）
///
/// Requirements: 1.1, 1.2, 1.3, 1.4, 1.5, 2.1, 2.2, 3.1, 3.4, 4.1, 5.1, 5.2, 5.3, 6.1, 6.2, 6.3, 7.1, 7.3, 7.4, 7.5
class AllFunctionsPage extends ConsumerStatefulWidget {
  const AllFunctionsPage({super.key});

  @override
  ConsumerState<AllFunctionsPage> createState() => _AllFunctionsPageState();
}

class _AllFunctionsPageState extends ConsumerState<AllFunctionsPage> {
  // 使用 autoDispose provider，页面离开时自动销毁状态
  // 下次进入时会重新创建，确保每次进入都是非编辑模式

  /// 处理返回按钮逻辑
  ///
  /// 如果有未保存的更改，显示确认对话框
  /// Requirements: 7.1, 7.5
  Future<bool> _onWillPop() async {
    final notifier = ref.read(allFunctionsPageProvider.notifier);
    final asyncState = ref.read(allFunctionsPageProvider);
    final state = asyncState.value;

    // 如果状态未加载完成，直接返回
    if (state == null) return true;

    // 如果不在编辑模式或没有未保存的更改，直接返回
    if (!state.isEditMode || !notifier.hasUnsavedChanges()) {
      return true;
    }

    // 显示未保存更改对话框
    final action = await _showUnsavedChangesDialog();
    return action != null;
  }

  /// 显示未保存更改对话框
  ///
  /// Requirements: 7.1, 7.2, 7.3, 7.4
  Future<UnsavedChangesAction?> _showUnsavedChangesDialog() async {
    final action = await UnsavedChangesDialog.show(context);

    if (action == UnsavedChangesAction.save) {
      // 保存配置并返回
      await ref.read(allFunctionsPageProvider.notifier).saveConfiguration();
    } else if (action == UnsavedChangesAction.discard) {
      // 放弃更改并返回
      ref.read(allFunctionsPageProvider.notifier).exitEditMode();
    }

    return action;
  }

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final asyncState = ref.watch(allFunctionsPageProvider);

    return asyncState.when(
      loading: () => Scaffold(
        backgroundColor: appColors?.scaffoldBackground ?? Colors.white,
        appBar: _buildAppBar(context, appColors, false),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (error, stack) => Scaffold(
        backgroundColor: appColors?.scaffoldBackground ?? Colors.white,
        appBar: _buildAppBar(context, appColors, false),
        body: Center(child: Text('加载失败: $error')),
      ),
      data: (state) => PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) async {
          if (didPop) return;
          final shouldPop = await _onWillPop();
          if (shouldPop && context.mounted) {
            Navigator.of(context).pop();
          }
        },
        child: Scaffold(
          backgroundColor: appColors?.scaffoldBackground ?? Colors.white,
          appBar: _buildAppBar(context, appColors, state.isEditMode),
          body: SizedBox.expand(
            child: Stack(
              children: [
                // 主内容区域
                SingleChildScrollView(
                  padding: EdgeInsets.symmetric(horizontal: 32.w),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(height: 32.h),
                      // 快捷功能区域
                      _buildQuickFunctionsSection(context, appColors, state),
                      SizedBox(height: 48.h),
                      // 其他功能区域
                      _buildOtherFunctionsSection(context, appColors, state),
                      SizedBox(height: 200.h), // 底部留白给胶囊按钮栏
                    ],
                  ),
                ),
                // 胶囊按钮栏（浮动在底部，带动画效果）
                CapsuleButtonBar(
                  onReset: _handleReset,
                  onConfirm: _handleConfirm,
                  isVisible: state.isEditMode,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// 构建 AppBar
  ///
  /// Requirements: 1.5
  PreferredSizeWidget _buildAppBar(
    BuildContext context,
    AppColors? appColors,
    bool isEditMode,
  ) {
    return AppBar(
      backgroundColor: appColors?.scaffoldBackground ?? Colors.white,
      elevation: 0,
      leading: IconButton(
        padding: EdgeInsets.zero,
        iconSize: 46.r,
        icon: Icon(
          Icons.arrow_back_ios_new,
          color: appColors?.defaultTextColor ?? const Color(0xFF1F2329),
          size: 46.r,
        ),
        onPressed: () async {
          final shouldPop = await _onWillPop();
          if (shouldPop && context.mounted) {
            Navigator.of(context).pop();
          }
        },
      ),
      title: Text(
        '全部功能',
        style: TextStyle(
          fontSize: 34.sp,
          fontWeight: FontWeight.w600,
          color: appColors?.defaultTextColor ?? const Color(0xFF1F2329),
        ),
      ),
      centerTitle: true,
      actions: [
        // 编辑图标按钮
        AppBarActions(
          items: [
            AppBarActionItem(
              icon: isEditMode ? Icons.close : Icons.edit_outlined,
              onTap: _handleEditToggle,
            ),
          ],
        ),
      ],
    );
  }

  /// 构建快捷功能区域
  ///
  /// Requirements: 1.2, 1.4
  Widget _buildQuickFunctionsSection(
    BuildContext context,
    AppColors? appColors,
    AllFunctionsPageState state,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 提示文字（居中显示）
        Center(
          child: Text(
            '暂只支持4个',
            style: TextStyle(
              fontSize: 24.sp,
              color: appColors?.explainTextColor ?? const Color(0xFF6C737E),
            ),
          ),
        ),
        SizedBox(height: 24.h),
        // 快捷功能列表
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            ...state.quickFunctions.map((item) {
              return FunctionItemWidget(
                item: item.copyWith(onTap: () => _handleFunctionTap(item.id)),
                isEditMode: state.isEditMode,
                isQuickFunction: true,
                onBadgeTap: () => _handleRemoveQuickFunction(item),
              );
            }),
          ],
        ),
      ],
    );
  }

  /// 构建其他功能区域
  ///
  /// Requirements: 1.3
  Widget _buildOtherFunctionsSection(
    BuildContext context,
    AppColors? appColors,
    AllFunctionsPageState state,
  ) {
    // 如果没有其他功能，不显示此区域
    if (state.otherFunctions.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 分隔线
        Divider(
          color: appColors?.dividerColor ?? const Color(0xFFE5E5E5),
          thickness: 1,
        ),
        SizedBox(height: 24.h),
        // 其他功能列表（水平排列）
        Row(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            ...state.otherFunctions.map((item) {
              return Padding(
                padding: EdgeInsets.only(right: 48.w),
                child: FunctionItemWidget(
                  item: item.copyWith(onTap: () => _handleFunctionTap(item.id)),
                  isEditMode: state.isEditMode,
                  isQuickFunction: false,
                  isAddDisabled: !state.canAddMoreQuickFunctions,
                  onBadgeTap: () => _handleAddQuickFunction(item),
                ),
              );
            }),
          ],
        ),
      ],
    );
  }

  /// 处理功能项点击跳转
  void _handleFunctionTap(String functionId) {
    switch (functionId) {
      case 'nas_settings':
        context.push('/nas_settings');
        break;
      case 'storage':
        context.push('/storage_management');
        break;
      case 'hard_disk':
      case 'user':
      case 'network_settings':
      case 'remote_access':
        // TODO: 实现其他功能页面跳转
        break;
    }
  }

  /// 处理编辑模式切换
  ///
  /// Requirements: 2.1
  void _handleEditToggle() {
    final notifier = ref.read(allFunctionsPageProvider.notifier);
    final asyncState = ref.read(allFunctionsPageProvider);
    final state = asyncState.value;

    if (state == null) return;

    if (state.isEditMode) {
      // 退出编辑模式（不保存）
      notifier.exitEditMode();
    } else {
      // 进入编辑模式
      notifier.enterEditMode();
    }
  }

  /// 处理添加快捷功能
  ///
  /// Requirements: 3.1, 3.4
  void _handleAddQuickFunction(item) {
    final asyncState = ref.read(allFunctionsPageProvider);
    final state = asyncState.value;

    if (state == null) return;

    // 检查是否已达到最大数量
    if (!state.canAddMoreQuickFunctions) {
      ToastHelper.show(context, '最多只能添加4个快捷功能');
      return;
    }

    ref.read(allFunctionsPageProvider.notifier).addQuickFunction(item);
  }

  /// 处理移除快捷功能
  ///
  /// Requirements: 4.1
  void _handleRemoveQuickFunction(item) {
    ref.read(allFunctionsPageProvider.notifier).removeQuickFunction(item);
  }

  /// 处理确认按钮
  ///
  /// Requirements: 5.1, 5.2, 5.3
  Future<void> _handleConfirm() async {
    await ref.read(allFunctionsPageProvider.notifier).saveConfiguration();
  }

  /// 处理重置按钮
  ///
  /// Requirements: 6.1, 6.2, 6.3
  Future<void> _handleReset() async {
    await ref.read(allFunctionsPageProvider.notifier).resetToDefault();
  }
}
