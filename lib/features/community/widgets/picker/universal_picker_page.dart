import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/theme/app_colors.dart';
import '../../models/post_attachment.dart';
import 'local_file_tab.dart';
import 'local_media_tab.dart';
import 'nas_picker_tab.dart';
import 'picker_config.dart';

/// 通用选择器页面
///
/// 支持 NAS 和 本地 两个 Tab
/// 本地 Tab 支持 媒体(相册) 和 文件(文件系统) 两种模式
class UniversalPickerPage extends StatefulWidget {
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
  State<UniversalPickerPage> createState() => _UniversalPickerPageState();
}

class _UniversalPickerPageState extends State<UniversalPickerPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final NasPickerController _nasController = NasPickerController();
  final LocalFileTabController _localFileController = LocalFileTabController();
  final LocalMediaTabController _localMediaController =
      LocalMediaTabController();

  // 选中数量状态
  int _nasSelectedCount = 0;
  int _localSelectedCount = 0;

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

  void _handleConfirm() {
    if (_tabController.index == 0) {
      // NAS Tab
      final attachments = _nasController.getSelectedAttachments();
      Navigator.of(context).pop(attachments);
    } else {
      // 本地 Tab
      _handleLocalConfirm();
    }
  }

  /// 处理本地 Tab 的确认
  Future<void> _handleLocalConfirm() async {
    if (widget.config.fileType == 'all') {
      // 本地文件模式
      final attachments = _localFileController.getSelectedAttachments();
      Navigator.of(context).pop(attachments);
    } else {
      // 本地媒体模式 - 从控制器获取选中的媒体
      final attachments = await _localMediaController.getSelectedAttachments();
      if (mounted) {
        Navigator.of(context).pop(attachments);
      }
    }
  }

  Future<bool> _onWillPop() async {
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
    final isNasTab = _tabController.index == 0;

    // 计算当前 Tab 的选中数量
    final currentSelectedCount = isNasTab
        ? _nasSelectedCount
        : _localSelectedCount;

    // 按钮可用性：当前 Tab 有选中项时可用
    final canConfirm = currentSelectedCount > 0;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final shouldPop = await _onWillPop();
        if (shouldPop && context.mounted) {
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
            onPressed: () => Navigator.of(context).pop(),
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
                  // Tab 1: NAS
                  NasPickerTab(
                    config: widget.config,
                    controller: _nasController,
                    onSelectionChanged: (count) {
                      setState(() => _nasSelectedCount = count);
                    },
                  ),
                  // Tab 2: Local
                  widget.config.fileType == 'all'
                      ? LocalFileTab(
                          config: widget.config,
                          controller: _localFileController,
                          onSelectionChanged: (count) {
                            setState(() => _localSelectedCount = count);
                          },
                        )
                      : LocalMediaTab(
                          config: widget.config,
                          controller: _localMediaController,
                          onSelectionChanged: (count) {
                            setState(() => _localSelectedCount = count);
                          },
                        ),
                ],
              ),
            ),
            // 底部确认栏
            _buildBottomBar(
              context,
              appColors,
              canConfirm,
              currentSelectedCount,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomBar(
    BuildContext context,
    AppColors? appColors,
    bool canConfirm,
    int selectedCount,
  ) {
    // 剩余可选数量
    final remaining =
        widget.config.maxCount - widget.config.alreadySelectedCount;
    // 本次选择数量
    final currentCount = selectedCount;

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
              currentCount > 0
                  ? '已选择 $currentCount (还能选 ${remaining > currentCount ? remaining - currentCount : 0})'
                  : '请选择',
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
