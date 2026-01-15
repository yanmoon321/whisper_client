import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../local_file_picker/providers/local_file_picker_provider.dart';
import '../../../media_picker/providers/mixed_media_picker_provider.dart';
import '../../models/post_attachment.dart';
import 'local_file_tab.dart';
import 'local_media_tab.dart';
import 'nas_media_tab.dart';
import 'nas_picker_tab.dart';
import 'picker_config.dart';

/// 通用选择器页面
///
/// 支持 NAS 和 本地 两个 Tab
/// 本地 Tab 支持 媒体(相册) 和 文件(文件系统) 两种模式
class UniversalPickerPage extends ConsumerStatefulWidget {
  final PickerConfig config;

  const UniversalPickerPage({super.key, required this.config});

  /// 打开选择器
  static Future<List<PostAttachment>?> show(
    BuildContext context, {
    required PickerConfig config,
  }) async {
    return Navigator.of(context).push<List<PostAttachment>>(
      MaterialPageRoute(
        builder: (context) => UniversalPickerPage(config: config),
      ),
    );
  }

  @override
  ConsumerState<UniversalPickerPage> createState() =>
      _UniversalPickerPageState();
}

/// 全局选择项（用于跨 Tab 维护选择顺序）
class GlobalSelectionItem {
  final String id; // 唯一标识：NAS 用 nodeid，本地用 asset.id
  final String source; // 'nas' 或 'local'

  GlobalSelectionItem({required this.id, required this.source});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GlobalSelectionItem &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          source == other.source;

  @override
  int get hashCode => id.hashCode ^ source.hashCode;
}

class _UniversalPickerPageState extends ConsumerState<UniversalPickerPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final NasPickerController _nasFileController = NasPickerController();
  final NasMediaController _nasMediaController = NasMediaController();
  final LocalFileTabController _localFileController = LocalFileTabController();
  final LocalMediaTabController _localMediaController =
      LocalMediaTabController();

  // 全局选择顺序列表（跨 Tab 维护）
  final List<GlobalSelectionItem> _globalSelectionOrder = [];

  /// 获取 NAS Tab 选中数量
  int get _nasSelectedCount =>
      _globalSelectionOrder.where((item) => item.source == 'nas').length;

  /// 获取本地 Tab 选中数量（包括 local_file 和 local 两种来源）
  int get _localSelectedCount => _globalSelectionOrder
      .where((item) => item.source == 'local_file' || item.source == 'local')
      .length;

  /// 获取总选中数量（NAS + 本地）
  int get _totalSelectedCount => _globalSelectionOrder.length;

  /// 获取剩余可选数量
  int get _remainingCount =>
      widget.config.maxCount -
      widget.config.alreadySelectedCount -
      _totalSelectedCount;

  /// 获取某个项目的全局序号（从 1 开始，未选中返回 null）
  int? getGlobalSelectionIndex(String id, String source) {
    final index = _globalSelectionOrder.indexWhere(
      (item) => item.id == id && item.source == source,
    );
    return index >= 0 ? index + 1 : null;
  }

  /// 添加选择项到全局列表
  void addToGlobalSelection(String id, String source) {
    final item = GlobalSelectionItem(id: id, source: source);
    if (!_globalSelectionOrder.contains(item)) {
      setState(() {
        _globalSelectionOrder.add(item);
      });
    }
  }

  /// 从全局列表移除选择项
  void removeFromGlobalSelection(String id, String source) {
    setState(() {
      _globalSelectionOrder.removeWhere(
        (item) => item.id == id && item.source == source,
      );
    });
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  /// 重置 Provider 状态
  void _resetProviders() {
    try {
      if (widget.config.fileType == 'all') {
        // 本地文件模式
        ref.read(localFilePickerProvider.notifier).reset();
      } else {
        // 本地媒体模式
        ref.read(mixedMediaPickerProvider.notifier).reset();
      }
    } catch (e) {
      debugPrint('[UniversalPickerPage] reset providers error (ignored): $e');
    }
  }

  /// 确认选择，返回两个 Tab 的所有选中项
  Future<void> _handleConfirm() async {
    final List<PostAttachment> allAttachments = [];

    // 获取 NAS Tab 的选中项
    if (widget.config.fileType == 'all') {
      final nasAttachments = _nasFileController.getSelectedAttachments();
      allAttachments.addAll(nasAttachments);
    } else {
      final nasAttachments = _nasMediaController.getSelectedAttachments();
      allAttachments.addAll(nasAttachments);
    }

    // 获取本地 Tab 的选中项
    if (widget.config.fileType == 'all') {
      // 本地文件模式
      final localAttachments = _localFileController.getSelectedAttachments();
      allAttachments.addAll(localAttachments);
    } else {
      // 本地媒体模式
      final localAttachments = await _localMediaController
          .getSelectedAttachments();
      allAttachments.addAll(localAttachments);
    }

    // 重置 Provider 状态，避免页面关闭后状态残留
    _resetProviders();

    if (mounted) {
      Navigator.of(context).pop(allAttachments);
    }
  }

  Future<bool> _onWillPop() async {
    // 如果当前是 NAS Tab，且可以返回上一级目录
    if (_tabController.index == 0) {
      if (widget.config.fileType == 'all') {
        if (_nasFileController.handleBack()) {
          return false;
        }
      } else {
        if (_nasMediaController.handleBack()) {
          return false;
        }
      }
    }
    // 如果当前是本地文件 Tab，且可以返回上一级目录
    if (_tabController.index == 1 && widget.config.fileType == 'all') {
      if (_localFileController.handleBack()) {
        return false;
      }
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    // 按钮可用性：总选中数量 > 0 时可用
    final canConfirm = _totalSelectedCount > 0;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final shouldPop = await _onWillPop();
        if (shouldPop && context.mounted) {
          _resetProviders();
          Navigator.of(context).pop(result);
        }
      },
      child: Scaffold(
        backgroundColor: appColors?.scaffoldBackground,
        appBar: AppBar(
          backgroundColor: appColors?.scaffoldBackground,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.close, color: appColors?.iconColor),
            onPressed: () {
              _resetProviders();
              Navigator.of(context).pop();
            },
          ),
          title: Text(
            widget.config.title,
            style: TextStyle(
              fontSize: 34.sp,
              fontWeight: FontWeight.w600,
              color: appColors?.defaultTextColor,
            ),
          ),
          centerTitle: true,
          bottom: TabBar(
            controller: _tabController,
            labelColor: appColors?.primaryBlue,
            unselectedLabelColor: appColors?.hintText,
            indicatorColor: appColors?.primaryBlue,
            indicatorSize: TabBarIndicatorSize.label,
            labelStyle: TextStyle(fontSize: 30.sp, fontWeight: FontWeight.w600),
            tabs: [
              Tab(text: widget.config.nasTabLabel),
              Tab(text: widget.config.localTabLabel),
            ],
          ),
        ),
        body: Column(
          children: [
            Expanded(
              child: TabBarView(
                controller: _tabController,
                physics: const NeverScrollableScrollPhysics(), // 禁止滑动切换，避免手势冲突
                children: [
                  // Tab 1: NAS（根据 fileType 使用不同组件）
                  widget.config.fileType == 'all'
                      ? NasPickerTab(
                          config: widget.config,
                          controller: _nasFileController,
                          otherTabSelectedCount: _localSelectedCount,
                          onSelectionChanged: (_) {},
                          getGlobalSelectionIndex: (id) =>
                              getGlobalSelectionIndex(id, 'nas'),
                          onAddToGlobalSelection: (id) =>
                              addToGlobalSelection(id, 'nas'),
                          onRemoveFromGlobalSelection: (id) =>
                              removeFromGlobalSelection(id, 'nas'),
                        )
                      : NasMediaTab(
                          config: widget.config,
                          controller: _nasMediaController,
                          otherTabSelectedCount: _localSelectedCount,
                          onSelectionChanged: (_) {},
                          getGlobalSelectionIndex: (id) =>
                              getGlobalSelectionIndex(id, 'nas'),
                          onAddToGlobalSelection: (id) =>
                              addToGlobalSelection(id, 'nas'),
                          onRemoveFromGlobalSelection: (id) =>
                              removeFromGlobalSelection(id, 'nas'),
                        ),
                  // Tab 2: Local
                  widget.config.fileType == 'all'
                      ? LocalFileTab(
                          config: widget.config,
                          controller: _localFileController,
                          otherTabSelectedCount: _nasSelectedCount,
                          onSelectionChanged: (_) {},
                          getGlobalSelectionIndex: (path) =>
                              getGlobalSelectionIndex(path, 'local_file'),
                          onAddToGlobalSelection: (path) =>
                              addToGlobalSelection(path, 'local_file'),
                          onRemoveFromGlobalSelection: (path) =>
                              removeFromGlobalSelection(path, 'local_file'),
                        )
                      : LocalMediaTab(
                          config: widget.config,
                          controller: _localMediaController,
                          otherTabSelectedCount: _nasSelectedCount,
                          onSelectionChanged: (_) {},
                          getGlobalSelectionIndex: (id) =>
                              getGlobalSelectionIndex(id, 'local'),
                          onAddToGlobalSelection: (id) =>
                              addToGlobalSelection(id, 'local'),
                          onRemoveFromGlobalSelection: (id) =>
                              removeFromGlobalSelection(id, 'local'),
                        ),
                ],
              ),
            ),
            // 底部确认栏
            _buildBottomBar(context, appColors, canConfirm),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomBar(
    BuildContext context,
    AppColors? appColors,
    bool canConfirm,
  ) {
    // 总已选数量 = 之前已选 + 本次选择
    final totalSelected =
        widget.config.alreadySelectedCount + _totalSelectedCount;
    final remaining = _remainingCount > 0 ? _remainingCount : 0;

    return Container(
      padding: EdgeInsets.only(
        left: 32.w,
        right: 32.w,
        top: 24.h,
        bottom: MediaQuery.of(context).padding.bottom + 24.h,
      ),
      decoration: BoxDecoration(
        color: appColors?.scaffoldBackground,
        border: Border(
          top: BorderSide(color: appColors?.dividerColor ?? Colors.grey[200]!),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              totalSelected > 0
                  ? '已选择 $totalSelected (还能选 $remaining)'
                  : '请选择 (最多 ${widget.config.maxCount})',
              style: TextStyle(
                fontSize: 28.sp,
                color: appColors?.explainTextColor,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: canConfirm ? _handleConfirm : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: appColors?.primaryBlue,
              foregroundColor: Colors.white,
              disabledBackgroundColor: Colors.grey[300],
              disabledForegroundColor: Colors.grey[500],
              padding: EdgeInsets.symmetric(horizontal: 48.w, vertical: 24.h),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(40.r),
              ),
            ),
            child: Text(
              '确定',
              style: TextStyle(fontSize: 32.sp, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
