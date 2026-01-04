import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/theme/app_colors.dart';
import '../../files/data/repositories/file_repository.dart';
import '../models/post_attachment.dart';
import '../providers/post_editor_provider.dart';
import '../widgets/editor/cover_preview.dart';
import '../widgets/editor/media_thumbnail_list.dart';
import '../widgets/editor/topic_tag_bar.dart';
import '../widgets/dialogs/visibility_dialog.dart';
import '../widgets/dialogs/friend_selector_dialog.dart';
import 'nas_file_picker_page.dart';
import 'post_media_picker_page.dart';

/// 编辑帖子页面
///
/// 满足需求:
/// - 5.1: 关闭按钮（点击提示保存草稿或丢弃）
/// - 5.2: 封面预览区
/// - 5.3: 媒体列表
/// - 7.1: 标题输入
/// - 7.2: 内容输入
class PostEditorPage extends ConsumerStatefulWidget {
  const PostEditorPage({super.key});

  @override
  ConsumerState<PostEditorPage> createState() => _PostEditorPageState();
}

class _PostEditorPageState extends ConsumerState<PostEditorPage> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _contentController = TextEditingController();
  final FocusNode _contentFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    // 尝试加载草稿
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadDraft();
    });
    // 监听内容输入框光标位置变化
    _contentController.addListener(_onContentChanged);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.removeListener(_onContentChanged);
    _contentController.dispose();
    _contentFocusNode.dispose();
    super.dispose();
  }

  /// 加载草稿
  Future<void> _loadDraft() async {
    final loaded = await ref.read(postEditorProvider.notifier).loadDraft();
    if (loaded) {
      final state = ref.read(postEditorProvider);
      _titleController.text = state.title;
      _contentController.text = state.content;
    }
  }

  /// 内容变化监听
  void _onContentChanged() {
    final position = _contentController.selection.baseOffset;
    if (position >= 0) {
      ref.read(postEditorProvider.notifier).updateCursorPosition(position);
    }
  }

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final editorState = ref.watch(postEditorProvider);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        await _handleClose(context);
      },
      child: Scaffold(
        backgroundColor: appColors?.scaffoldBackground,
        appBar: _buildAppBar(context, appColors, editorState),
        body: _buildBody(context, appColors, editorState),
        bottomNavigationBar: _buildBottomBar(context, appColors, editorState),
      ),
    );
  }

  /// 构建顶部导航栏
  PreferredSizeWidget _buildAppBar(
    BuildContext context,
    AppColors? appColors,
    dynamic editorState,
  ) {
    return AppBar(
      backgroundColor: appColors?.scaffoldBackground,
      elevation: 0,
      leading: IconButton(
        icon: Icon(Icons.close, color: appColors?.iconColor),
        onPressed: () => _handleClose(context),
      ),
      title: Text(
        '发布帖子',
        style: TextStyle(
          fontSize: 36.sp,
          fontWeight: FontWeight.w600,
          color: appColors?.defaultTextColor,
        ),
      ),
      centerTitle: true,
    );
  }

  /// 构建主体内容
  Widget _buildBody(
    BuildContext context,
    AppColors? appColors,
    dynamic editorState,
  ) {
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: 32.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: 32.h),
          // 封面预览区
          CoverPreview(
            coverMedia: editorState.coverMedia,
            onSetCoverTap: _showMediaPicker,
          ),
          SizedBox(height: 32.h),
          // 媒体缩略图列表
          MediaThumbnailList(
            items: editorState.mediaItems,
            selectedIndex: editorState.coverIndex,
            onDeleteTap: (index) {
              ref.read(postEditorProvider.notifier).removeMedia(index);
            },
            onAddTap: _showMediaPicker,
            onItemTap: (index) {
              ref.read(postEditorProvider.notifier).setCover(index);
            },
          ),
          SizedBox(height: 48.h),
          // 标题输入
          _buildTitleInput(appColors),
          SizedBox(height: 32.h),
          // 内容输入
          _buildContentInput(appColors),
          SizedBox(height: 32.h),
          // 话题标签栏
          TopicTagBar(
            suggestedTopics: const ['话题', '音乐', '书籍', '旅行', '美食'],
            onTopicTap: (topic) {
              _insertTopicTag(topic);
            },
          ),
          SizedBox(height: 48.h),
          // 设置选项区域
          _buildSettingsSection(context, appColors, editorState),
          SizedBox(height: 64.h),
        ],
      ),
    );
  }

  /// 构建标题输入框
  /// 满足需求 7.1
  Widget _buildTitleInput(AppColors? appColors) {
    return TextField(
      controller: _titleController,
      style: TextStyle(
        fontSize: 36.sp,
        fontWeight: FontWeight.w600,
        color: appColors?.defaultTextColor,
      ),
      decoration: InputDecoration(
        hintText: '添加标题',
        hintStyle: TextStyle(
          fontSize: 36.sp,
          fontWeight: FontWeight.w600,
          color: appColors?.hintText,
        ),
        border: InputBorder.none,
        contentPadding: EdgeInsets.zero,
      ),
      onChanged: (value) {
        ref.read(postEditorProvider.notifier).setTitle(value);
      },
    );
  }

  /// 构建内容输入框
  /// 满足需求 7.2
  Widget _buildContentInput(AppColors? appColors) {
    return TextField(
      controller: _contentController,
      focusNode: _contentFocusNode,
      style: TextStyle(fontSize: 32.sp, color: appColors?.defaultTextColor),
      maxLines: null,
      minLines: 5,
      decoration: InputDecoration(
        hintText: '此刻的想法...',
        hintStyle: TextStyle(fontSize: 32.sp, color: appColors?.hintText),
        border: InputBorder.none,
        contentPadding: EdgeInsets.zero,
      ),
      onChanged: (value) {
        ref.read(postEditorProvider.notifier).setContent(value);
      },
    );
  }

  /// 构建设置选项区域
  /// 满足需求 8.1, 8.2, 8.3, 8.4, 8.5, 8.6
  Widget _buildSettingsSection(
    BuildContext context,
    AppColors? appColors,
    dynamic editorState,
  ) {
    return Column(
      children: [
        // 位置选择器
        _buildSettingItem(
          context,
          appColors: appColors,
          icon: Icons.location_on_outlined,
          label: editorState.location ?? '你在哪儿？',
          onTap: () => _showLocationPicker(context),
        ),
        Divider(height: 1, color: appColors?.dividerColor),
        // 可见性选择器
        _buildSettingItem(
          context,
          appColors: appColors,
          icon: Icons.visibility_outlined,
          label: editorState.visibilityText,
          onTap: () => _showVisibilityDialog(context),
        ),
        Divider(height: 1, color: appColors?.dividerColor),
        // 积分设置
        _buildSettingItem(
          context,
          appColors: appColors,
          icon: Icons.diamond_outlined,
          label: editorState.points != null
              ? '${editorState.points} 积分'
              : '设置积分',
          onTap: () => _showPointsDialog(context),
        ),
      ],
    );
  }

  /// 构建设置项
  Widget _buildSettingItem(
    BuildContext context, {
    required AppColors? appColors,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 32.h),
        child: Row(
          children: [
            Icon(icon, size: 48.r, color: appColors?.secondaryIconColor),
            SizedBox(width: 24.w),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 32.sp,
                  color: appColors?.defaultTextColor,
                ),
              ),
            ),
            Icon(
              Icons.chevron_right,
              size: 48.r,
              color: appColors?.secondaryIconColor,
            ),
          ],
        ),
      ),
    );
  }

  /// 构建底部操作栏
  /// 满足需求 9.1, 9.2
  Widget _buildBottomBar(
    BuildContext context,
    AppColors? appColors,
    dynamic editorState,
  ) {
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
          // 存草稿按钮
          Expanded(
            child: OutlinedButton(
              onPressed: editorState.isSavingDraft ? null : _saveDraft,
              style: OutlinedButton.styleFrom(
                padding: EdgeInsets.symmetric(vertical: 28.h),
                side: BorderSide(color: appColors?.primaryBlue ?? Colors.blue),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16.r),
                ),
              ),
              child: Text(
                editorState.isSavingDraft ? '保存中...' : '存草稿',
                style: TextStyle(
                  fontSize: 32.sp,
                  color: appColors?.primaryBlue,
                ),
              ),
            ),
          ),
          SizedBox(width: 32.w),
          // 发布按钮
          Expanded(
            child: ElevatedButton.icon(
              onPressed: editorState.isPublishing || !editorState.canPublish
                  ? null
                  : _publish,
              icon: editorState.isPublishing
                  ? SizedBox(
                      width: 32.r,
                      height: 32.r,
                      child: CircularProgressIndicator(
                        strokeWidth: 4,
                        color: Colors.white,
                      ),
                    )
                  : Icon(Icons.send, size: 36.r),
              label: Text(
                editorState.isPublishing ? '发布中...' : '发布',
                style: TextStyle(fontSize: 32.sp),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: appColors?.primaryBlue,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(vertical: 28.h),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16.r),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 处理关闭按钮点击
  /// 满足需求 5.1, 5.2
  Future<void> _handleClose(BuildContext context) async {
    final editorState = ref.read(postEditorProvider);

    // 如果没有未保存的更改，直接关闭
    if (!editorState.hasUnsavedChanges) {
      Navigator.pop(context);
      return;
    }

    // 显示保存草稿或丢弃的对话框
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('保存草稿？'),
        content: const Text('您有未保存的更改，是否保存为草稿？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, 'discard'),
            child: const Text('丢弃'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, 'cancel'),
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, 'save'),
            child: const Text('保存'),
          ),
        ],
      ),
    );

    if (result == 'save') {
      await _saveDraft();
      if (mounted) Navigator.pop(context);
    } else if (result == 'discard') {
      await ref.read(postEditorProvider.notifier).discardDraft();
      if (mounted) Navigator.pop(context);
    }
    // 'cancel' 或 null 时不做任何操作
  }

  /// 显示媒体选择器
  Future<void> _showMediaPicker() async {
    // 显示选择来源的底部弹窗
    final source = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => _buildMediaSourceSheet(context),
    );

    if (source == null || !mounted) return;

    final currentCount = ref.read(postEditorProvider).mediaItems.length;
    final maxCount = 9 - currentCount;

    if (maxCount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('最多只能添加9个媒体文件'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    List<PostAttachment>? result;

    if (source == 'nas_image' || source == 'nas_video') {
      // 从 NAS 选择
      final repository = ref.read(fileRepositoryProvider);
      final volumes = repository.getStorageVolumes();

      if (volumes.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('请先连接 NAS 或创建存储空间'),
            duration: Duration(seconds: 2),
          ),
        );
        return;
      }

      final volume = volumes.first;
      final storageName =
          volume['storagename']?.toString() ??
          volume['name']?.toString() ??
          '存储空间';
      final storageUuid = volume['uuid']?.toString() ?? '';

      result = await Navigator.push<List<PostAttachment>>(
        context,
        MaterialPageRoute(
          builder: (context) => NasFilePickerPage(
            storageName: storageName,
            storageUuid: storageUuid,
            maxCount: maxCount,
            fileType: source == 'nas_image' ? 'image' : 'video',
          ),
        ),
      );
    } else if (source == 'phone_image' || source == 'phone_video') {
      // 从手机相册选择（保留功能，未来使用）
      result = await Navigator.push<List<PostAttachment>>(
        context,
        MaterialPageRoute(
          builder: (context) => PostMediaPickerPage(
            isVideo: source == 'phone_video',
            maxCount: maxCount,
          ),
        ),
      );
    }

    if (result != null && result.isNotEmpty && mounted) {
      ref.read(postEditorProvider.notifier).addMediaList(result);
    }
  }

  /// 构建媒体来源选择底部弹窗
  Widget _buildMediaSourceSheet(BuildContext context) {
    final appColors = AppColors.of(context);

    return Container(
      decoration: BoxDecoration(
        color: appColors?.scaffoldBackground ?? Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32.r)),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 拖动指示器
            Container(
              margin: EdgeInsets.symmetric(vertical: 24.h),
              width: 80.w,
              height: 8.h,
              decoration: BoxDecoration(
                color: appColors?.dividerColor ?? Colors.grey[300],
                borderRadius: BorderRadius.circular(4.r),
              ),
            ),
            // 标题
            Padding(
              padding: EdgeInsets.only(bottom: 24.h),
              child: Text(
                '选择媒体来源',
                style: TextStyle(
                  fontSize: 32.sp,
                  fontWeight: FontWeight.w600,
                  color: appColors?.defaultTextColor,
                ),
              ),
            ),
            // NAS 图片选项
            _buildMediaSourceOption(
              context,
              icon: Icons.cloud_outlined,
              label: '从 NAS 选择图片',
              onTap: () => Navigator.pop(context, 'nas_image'),
              appColors: appColors,
            ),
            // NAS 视频选项
            _buildMediaSourceOption(
              context,
              icon: Icons.cloud_outlined,
              label: '从 NAS 选择视频',
              onTap: () => Navigator.pop(context, 'nas_video'),
              appColors: appColors,
            ),
            // 分隔线
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 40.w, vertical: 16.h),
              child: Row(
                children: [
                  Expanded(child: Divider(color: appColors?.dividerColor)),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16.w),
                    child: Text(
                      '手机相册（即将支持）',
                      style: TextStyle(
                        fontSize: 24.sp,
                        color: appColors?.hintText,
                      ),
                    ),
                  ),
                  Expanded(child: Divider(color: appColors?.dividerColor)),
                ],
              ),
            ),
            // 手机图片选项（禁用状态）
            _buildMediaSourceOption(
              context,
              icon: Icons.photo_library_outlined,
              label: '从手机相册选择图片',
              onTap: null,
              appColors: appColors,
              isDisabled: true,
            ),
            // 手机视频选项（禁用状态）
            _buildMediaSourceOption(
              context,
              icon: Icons.videocam_outlined,
              label: '从手机相册选择视频',
              onTap: null,
              appColors: appColors,
              isDisabled: true,
            ),
            SizedBox(height: 16.h),
            // 取消按钮
            _buildMediaSourceOption(
              context,
              icon: Icons.close,
              label: '取消',
              onTap: () => Navigator.pop(context),
              appColors: appColors,
              isCancel: true,
            ),
            SizedBox(height: 16.h),
          ],
        ),
      ),
    );
  }

  /// 构建媒体来源选项
  Widget _buildMediaSourceOption(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback? onTap,
    required AppColors? appColors,
    bool isCancel = false,
    bool isDisabled = false,
  }) {
    final color = isDisabled
        ? appColors?.hintText?.withValues(alpha: 0.5)
        : isCancel
        ? appColors?.hintText
        : appColors?.primaryBlue;
    final textColor = isDisabled
        ? appColors?.hintText?.withValues(alpha: 0.5)
        : isCancel
        ? appColors?.hintText
        : appColors?.defaultTextColor;

    return InkWell(
      onTap: isDisabled ? null : onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 40.w, vertical: 32.h),
        child: Row(
          children: [
            Icon(icon, size: 48.r, color: color),
            SizedBox(width: 32.w),
            Text(
              label,
              style: TextStyle(fontSize: 32.sp, color: textColor),
            ),
          ],
        ),
      ),
    );
  }

  /// 插入话题标签
  /// 满足需求 7.4
  void _insertTopicTag(String topic) {
    // 确保内容输入框获得焦点
    _contentFocusNode.requestFocus();

    // 获取当前光标位置
    final position = _contentController.selection.baseOffset;
    final currentPosition = position >= 0
        ? position
        : _contentController.text.length;

    // 插入话题标签
    final tagText = '#$topic ';
    final newText =
        _contentController.text.substring(0, currentPosition) +
        tagText +
        _contentController.text.substring(currentPosition);

    _contentController.text = newText;

    // 更新光标位置
    final newPosition = currentPosition + tagText.length;
    _contentController.selection = TextSelection.collapsed(offset: newPosition);

    // 更新 provider 状态
    ref.read(postEditorProvider.notifier).setContent(newText);
    ref.read(postEditorProvider.notifier).updateCursorPosition(newPosition);
  }

  /// 显示位置选择器
  /// 满足需求 8.4
  Future<void> _showLocationPicker(BuildContext context) async {
    // 简单的位置输入对话框
    final result = await showDialog<String>(
      context: context,
      builder: (context) {
        final controller = TextEditingController(
          text: ref.read(postEditorProvider).location,
        );
        return AlertDialog(
          title: const Text('设置位置'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(
              hintText: '输入位置信息',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () {
                ref.read(postEditorProvider.notifier).setLocation(null);
                Navigator.pop(context);
              },
              child: const Text('清除'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, controller.text),
              child: const Text('确定'),
            ),
          ],
        );
      },
    );

    if (result != null && result.isNotEmpty) {
      ref.read(postEditorProvider.notifier).setLocation(result);
    }
  }

  /// 显示可见性选择对话框
  /// 满足需求 8.5
  Future<void> _showVisibilityDialog(BuildContext context) async {
    final currentVisibility = ref.read(postEditorProvider).visibility;

    await VisibilityDialog.show(
      context,
      currentVisibility: currentVisibility,
      onVisibilitySelected: (visibility) {
        ref.read(postEditorProvider.notifier).setVisibility(visibility);
      },
      onSelectFriendsTap: () {
        _showFriendSelectorDialog(context);
      },
    );
  }

  /// 显示好友选择对话框
  /// 满足需求 8.2
  Future<void> _showFriendSelectorDialog(BuildContext context) async {
    final currentFriendIds = ref.read(postEditorProvider).visibleFriendIds;

    final selectedIds = await FriendSelectorDialog.show(
      context,
      selectedFriendIds: currentFriendIds,
    );

    if (selectedIds != null) {
      ref.read(postEditorProvider.notifier).setVisibleFriends(selectedIds);
    }
  }

  /// 显示积分设置对话框
  /// 满足需求 8.6
  Future<void> _showPointsDialog(BuildContext context) async {
    final currentPoints = ref.read(postEditorProvider).points;
    final controller = TextEditingController(
      text: currentPoints?.toString() ?? '',
    );

    final result = await showDialog<int?>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('设置积分'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            hintText: '输入积分数量',
            border: OutlineInputBorder(),
            suffixText: '积分',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () {
              ref.read(postEditorProvider.notifier).setPoints(null);
              Navigator.pop(context);
            },
            child: const Text('清除'),
          ),
          ElevatedButton(
            onPressed: () {
              final points = int.tryParse(controller.text);
              Navigator.pop(context, points);
            },
            child: const Text('确定'),
          ),
        ],
      ),
    );

    if (result != null) {
      ref.read(postEditorProvider.notifier).setPoints(result);
    }
  }

  /// 保存草稿
  /// 满足需求 9.1, 9.3
  Future<void> _saveDraft() async {
    final success = await ref.read(postEditorProvider.notifier).saveDraft();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(success ? '草稿已保存' : '保存草稿失败'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  /// 发布帖子
  /// 满足需求 9.2, 9.4, 9.5, 9.6
  Future<void> _publish() async {
    final success = await ref.read(postEditorProvider.notifier).publish();

    if (mounted) {
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('发布成功'), duration: Duration(seconds: 2)),
        );
        Navigator.pop(context, true); // 返回 true 表示发布成功
      } else {
        final error = ref.read(postEditorProvider).error;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error ?? '发布失败'),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }
}
