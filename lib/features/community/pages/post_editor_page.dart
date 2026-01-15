import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/theme/app_colors.dart';
import '../../files/data/repositories/file_repository.dart';
import '../models/post_attachment.dart';
import '../providers/post_editor_provider.dart';
import '../widgets/editor/editor_media_list.dart';
import '../widgets/editor/editor_media_viewer.dart';
import '../widgets/editor/topic_tag_bar.dart';
import '../widgets/editor/topic_text_field.dart';
import '../widgets/dialogs/visibility_dialog.dart';
import '../widgets/picker/picker_config.dart';
import '../widgets/picker/universal_picker_page.dart';
import '../../../core/services/toast/app_toast.dart';

/// 编辑帖子页面（重构版）
///
/// 根据新设计图重构：
/// - 发布按钮移至 AppBar 右侧
/// - 移除大图预览区，改为横向媒体列表
/// - 上传文件改为通栏深色按钮
/// - 移除底部操作栏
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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadDraft();
      // 加载推荐话题列表
      ref.read(postEditorProvider.notifier).loadSuggestedTags();
    });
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

  Future<void> _loadDraft() async {
    final loaded = await ref.read(postEditorProvider.notifier).loadDraft();
    if (loaded) {
      final state = ref.read(postEditorProvider);
      _titleController.text = state.title;
      _contentController.text = state.content;
    }
  }

  void _onContentChanged() {
    final position = _contentController.selection.baseOffset;
    if (position >= 0) {
      ref.read(postEditorProvider.notifier).updateCursorPosition(position);
    }
  }

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    // 监听 Provider content 变化并同步到 Controller (用于插入话题等外部操作)
    ref.listen(postEditorProvider.select((s) => s.content), (previous, next) {
      if (_contentController.text != next) {
        // 使用 value setter 避免 listener 循环触发
        _contentController.value = _contentController.value.copyWith(
          text: next,
          selection: TextSelection.collapsed(
            offset: ref.read(postEditorProvider).cursorPosition,
          ),
        );
      }
    });

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        await _handleClose(context);
      },
      child: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: Scaffold(
          backgroundColor: appColors?.scaffoldBackground,
          appBar: _buildAppBar(context, appColors),
          body: _buildBody(context, appColors),
        ),
      ),
    );
  }

  /// 构建顶部导航栏（新设计）
  PreferredSizeWidget _buildAppBar(BuildContext context, AppColors? appColors) {
    return AppBar(
      backgroundColor: appColors?.scaffoldBackground,
      elevation: 0,
      leading: IconButton(
        icon: Icon(Icons.close, color: appColors?.iconColor),
        onPressed: () => _handleClose(context),
      ),
      actions: [
        // 发布按钮
        Consumer(
          builder: (context, ref, child) {
            final isPublishing = ref.watch(
              postEditorProvider.select((s) => s.isPublishing),
            );
            final canPublish = ref.watch(
              postEditorProvider.select((s) => s.canPublish),
            );

            return Padding(
              padding: EdgeInsets.only(right: 16.w),
              child: GestureDetector(
                onTap: isPublishing || !canPublish ? null : _publish,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isPublishing)
                      SizedBox(
                        width: 32.r,
                        height: 32.r,
                        child: CircularProgressIndicator(
                          strokeWidth: 3,
                          color: appColors?.primaryBlue,
                        ),
                      )
                    else
                      Icon(
                        Icons.send,
                        size: 40.r,
                        color: canPublish
                            ? appColors?.defaultTextColor
                            : appColors?.hintText,
                      ),
                    SizedBox(width: 8.w),
                    Text(
                      '发布',
                      style: TextStyle(
                        fontSize: 32.sp,
                        color: canPublish
                            ? appColors?.defaultTextColor
                            : appColors?.hintText,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  /// 构建主体内容（新设计）
  Widget _buildBody(BuildContext context, AppColors? appColors) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: 16.h),
          // 媒体列表（横向滚动）
          _buildMediaSection(),
          SizedBox(height: 32.h),
          // 标题输入
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 32.w),
            child: _buildTitleInput(appColors),
          ),
          SizedBox(height: 24.h),
          // 内容输入
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 32.w),
            child: _buildContentInput(appColors),
          ),
          SizedBox(height: 32.h),
          // 话题标签栏（从后端获取推荐话题）
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 32.w),
            child: Consumer(
              builder: (context, ref, child) {
                final suggestedTags = ref.watch(
                  postEditorProvider.select((s) => s.suggestedTags),
                );
                final isLoadingTags = ref.watch(
                  postEditorProvider.select((s) => s.isLoadingTags),
                );

                // 从后端获取的话题列表
                final topics = suggestedTags.map((t) => t.tagName).toList();

                return TopicTagBar(
                  suggestedTopics: topics,
                  onTopicTap: (topic) => _insertTopicTag(topic),
                  isLoading: isLoadingTags,
                );
              },
            ),
          ),
          SizedBox(height: 32.h),
          // 分隔线
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 32.w),
            child: Divider(height: 1, color: appColors?.dividerColor),
          ),
          SizedBox(height: 24.h),
          // 上传文件按钮（通栏深色按钮）
          _buildUploadFileButton(appColors),
          // 已上传文件列表
          _buildDocumentList(appColors),
          SizedBox(height: 16.h),
          // 设置项区域
          _buildSettingsSection(appColors),
          SizedBox(height: 64.h),
        ],
      ),
    );
  }

  /// 构建媒体区域
  Widget _buildMediaSection() {
    return Consumer(
      builder: (context, ref, child) {
        final carouselItems = ref.watch(
          postEditorProvider.select((s) => s.carouselItems),
        );
        final coverIndex = ref.watch(
          postEditorProvider.select((s) => s.coverIndex),
        );

        return EditorMediaList(
          items: carouselItems,
          coverIndex: coverIndex != null && coverIndex < carouselItems.length
              ? coverIndex
              : 0,
          onItemTap: (index) => _openMediaViewer(index, carouselItems),
          onDeleteTap: (index) {
            ref.read(postEditorProvider.notifier).removeCarousel(index);
          },
          onRetryTap: (index) {
            // 根据不同情况调用不同的重试方法
            final item = carouselItems[index];
            if (item.hasUploadError &&
                item.source == AttachmentSourceType.local) {
              // 本地文件上传失败，重试上传
              ref.read(postEditorProvider.notifier).retryCarouselUpload(index);
            } else {
              // NAS 图片预览下载失败，重试下载预览
              ref.read(postEditorProvider.notifier).retryCarouselPreview(index);
            }
          },
          onAddTap: _showMediaPicker,
        );
      },
    );
  }

  /// 打开媒体查看器
  void _openMediaViewer(int index, List<PostAttachment> carouselItems) {
    final state = ref.read(postEditorProvider);

    EditorMediaViewer.show(
      context,
      mediaItems: carouselItems,
      initialIndex: index,
      coverIndex: state.coverIndex,
      postUsername: '', // TODO: 从状态获取
      storageUuid: null,
      onSetCover: (viewerIndex) {
        ref
            .read(postEditorProvider.notifier)
            .setCoverAndMoveToFirst(viewerIndex);
      },
    );
  }

  /// 构建标题输入框
  Widget _buildTitleInput(AppColors? appColors) {
    return TextField(
      controller: _titleController,
      style: TextStyle(
        fontSize: 34.sp,
        fontWeight: FontWeight.w600,
        color: appColors?.defaultTextColor,
      ),
      decoration: InputDecoration(
        hintText: '标题',
        hintStyle: TextStyle(
          fontSize: 34.sp,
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
  Widget _buildContentInput(AppColors? appColors) {
    return TopicTextField(
      controller: _contentController,
      focusNode: _contentFocusNode,
      style: TextStyle(fontSize: 32.sp, color: appColors?.defaultTextColor),
      hintText: '此刻的想法...',
      hintStyle: TextStyle(fontSize: 32.sp, color: appColors?.hintText),
      onChanged: (value) {
        ref.read(postEditorProvider.notifier).setContent(value);
      },
    );
  }

  /// 构建上传文件按钮（通栏深色按钮）
  Widget _buildUploadFileButton(AppColors? appColors) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 32.w),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: _showFilePicker,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF2C2C2C),
            foregroundColor: Colors.white,
            padding: EdgeInsets.symmetric(vertical: 28.h),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16.r),
            ),
          ),
          child: Text('上传文件', style: TextStyle(fontSize: 32.sp)),
        ),
      ),
    );
  }

  /// 构建已上传文档列表
  Widget _buildDocumentList(AppColors? appColors) {
    return Consumer(
      builder: (context, ref, child) {
        final attachmentItems = ref.watch(
          postEditorProvider.select((s) => s.attachmentItems),
        );

        if (attachmentItems.isEmpty) {
          return const SizedBox.shrink();
        }

        return Padding(
          padding: EdgeInsets.symmetric(horizontal: 32.w),
          child: Column(
            children: [
              ...attachmentItems.asMap().entries.map(
                (entry) => _buildFileItem(appColors, entry.value, entry.key),
              ),
            ],
          ),
        );
      },
    );
  }

  /// 构建已上传文件项
  Widget _buildFileItem(AppColors? appColors, PostAttachment item, int index) {
    // 上传中状态
    final isUploading = item.isUploading;
    // 上传失败状态
    final hasError = item.hasUploadError;

    return Padding(
      padding: EdgeInsets.symmetric(vertical: 16.h),
      child: Row(
        children: [
          // 文件图标或状态图标
          if (isUploading)
            SizedBox(
              width: 48.r,
              height: 48.r,
              child: Padding(
                padding: EdgeInsets.all(8.r),
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.blue,
                ),
              ),
            )
          else if (hasError)
            Container(
              width: 48.r,
              height: 48.r,
              decoration: BoxDecoration(
                color: Colors.red[50],
                borderRadius: BorderRadius.circular(8.r),
              ),
              child: Icon(Icons.error_outline, size: 28.r, color: Colors.red),
            )
          else
            _buildFileIcon(item.fileType, appColors),
          SizedBox(width: 16.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.fileName,
                  style: TextStyle(
                    fontSize: 28.sp,
                    color: hasError
                        ? Colors.red
                        : (isUploading
                              ? appColors?.hintText
                              : appColors?.defaultTextColor),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (isUploading)
                  Text(
                    '上传中...',
                    style: TextStyle(fontSize: 22.sp, color: Colors.blue),
                  )
                else if (hasError)
                  Text(
                    '上传失败',
                    style: TextStyle(fontSize: 22.sp, color: Colors.red),
                  ),
              ],
            ),
          ),
          // 重试按钮（失败时显示）
          if (hasError)
            GestureDetector(
              onTap: () {
                ref
                    .read(postEditorProvider.notifier)
                    .retryAttachmentUpload(index);
              },
              child: Container(
                width: 48.r,
                height: 48.r,
                margin: EdgeInsets.only(right: 8.w),
                decoration: BoxDecoration(
                  color: Colors.blue.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.refresh, size: 24.r, color: Colors.blue),
              ),
            ),
          // 删除按钮（上传中不显示）
          if (!isUploading)
            GestureDetector(
              onTap: () {
                ref.read(postEditorProvider.notifier).removeAttachment(index);
              },
              child: Container(
                width: 40.r,
                height: 40.r,
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.close,
                  size: 24.r,
                  color: appColors?.hintText,
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// 构建文件图标
  Widget _buildFileIcon(String fileType, AppColors? appColors) {
    final type = fileType.toLowerCase();
    IconData icon;
    Color color;

    if (type.contains('pdf')) {
      icon = Icons.picture_as_pdf;
      color = Colors.red;
    } else if (type.contains('word') || type.contains('doc')) {
      icon = Icons.description;
      color = Colors.blue;
    } else if (type.contains('excel') || type.contains('xls')) {
      icon = Icons.table_chart;
      color = Colors.green;
    } else if (type.contains('ppt') || type.contains('powerpoint')) {
      icon = Icons.slideshow;
      color = Colors.orange;
    } else {
      icon = Icons.insert_drive_file;
      color = appColors?.hintText ?? Colors.grey;
    }

    return Container(
      width: 48.r,
      height: 48.r,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8.r),
      ),
      child: Icon(icon, size: 32.r, color: color),
    );
  }

  /// 构建设置项区域
  Widget _buildSettingsSection(AppColors? appColors) {
    return Consumer(
      builder: (context, ref, child) {
        final points = ref.watch(postEditorProvider.select((s) => s.points));
        final location = ref.watch(
          postEditorProvider.select((s) => s.location),
        );
        final visibilityText = ref.watch(
          postEditorProvider.select((s) => s.visibilityText),
        );

        return Padding(
          padding: EdgeInsets.symmetric(horizontal: 32.w),
          child: Column(
            children: [
              // 设置兑换积分
              _buildSettingItem(
                context,
                appColors: appColors,
                icon: Icons.diamond_outlined,
                label: '设置兑换积分',
                trailing: Text(
                  '${points ?? 0}',
                  style: TextStyle(fontSize: 28.sp, color: appColors?.hintText),
                ),
                onTap: () => _showPointsDialog(context),
              ),
              Divider(height: 1, color: appColors?.dividerColor),
              // 你在哪儿？
              _buildSettingItem(
                context,
                appColors: appColors,
                icon: Icons.location_on_outlined,
                label: location ?? '你在哪儿？',
                onTap: () => _showLocationPicker(context),
              ),
              Divider(height: 1, color: appColors?.dividerColor),
              // 公开可见
              _buildSettingItem(
                context,
                appColors: appColors,
                icon: Icons.visibility_outlined,
                label: visibilityText,
                onTap: () => _showVisibilityDialog(context),
              ),
            ],
          ),
        );
      },
    );
  }

  /// 构建设置项
  Widget _buildSettingItem(
    BuildContext context, {
    required AppColors? appColors,
    required IconData icon,
    required String label,
    Widget? trailing,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 28.h),
        child: Row(
          children: [
            Icon(icon, size: 44.r, color: appColors?.secondaryIconColor),
            SizedBox(width: 20.w),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 30.sp,
                  color: appColors?.defaultTextColor,
                ),
              ),
            ),
            if (trailing != null) trailing,
            SizedBox(width: 8.w),
            Icon(
              Icons.chevron_right,
              size: 44.r,
              color: appColors?.secondaryIconColor,
            ),
          ],
        ),
      ),
    );
  }

  /// 获取存储空间信息
  Future<(String, String)?> _getStorageInfo() async {
    final repository = ref.read(fileRepositoryProvider);
    final volumes = repository.getStorageVolumes();

    if (volumes.isEmpty) {
      if (!mounted) return null;
      AppToast.warning('请先连接 NAS 或创建存储空间');
      return null;
    }

    final volume = volumes.first;
    final storageName =
        volume['storagename']?.toString() ??
        volume['name']?.toString() ??
        '存储空间';
    final storageUuid = volume['uuid']?.toString() ?? '';
    return (storageName, storageUuid);
  }

  /// 显示媒体选择器
  Future<void> _showMediaPicker() async {
    final info = await _getStorageInfo();
    if (info == null) return;

    final state = ref.read(postEditorProvider);
    final carouselCount = state.carouselItems.length;

    if (!mounted) return;

    final result = await UniversalPickerPage.show(
      context,
      config: PickerConfig(
        maxCount: 9,
        fileType: 'media',
        title: '添加媒体',
        nasTabLabel: 'NAS 媒体',
        localTabLabel: '本地媒体',
        alreadySelectedCount: carouselCount,
        storageName: info.$1,
        storageUuid: info.$2,
      ),
    );

    if (result != null && result.isNotEmpty && mounted) {
      // 添加到轮播图区域
      final success = await ref
          .read(postEditorProvider.notifier)
          .addCarouselList(result);
      if (!success && mounted) {
        final errorMessage = ref.read(postEditorProvider).error ?? '添加媒体失败';
        AppToast.error(errorMessage, context: context);
      }
    }
  }

  /// 显示文件选择器
  Future<void> _showFilePicker() async {
    final info = await _getStorageInfo();
    if (info == null) return;

    final state = ref.read(postEditorProvider);
    final attachmentCount = state.attachmentItems.length;

    if (!mounted) return;

    final result = await UniversalPickerPage.show(
      context,
      config: PickerConfig(
        maxCount: 6,
        fileType: 'all',
        title: '上传文件',
        nasTabLabel: 'NAS 文件',
        localTabLabel: '本地文件',
        alreadySelectedCount: attachmentCount,
        storageName: info.$1,
        storageUuid: info.$2,
      ),
    );

    if (result != null && result.isNotEmpty && mounted) {
      // 添加到附件区域
      final success = await ref
          .read(postEditorProvider.notifier)
          .addAttachmentList(result);
      if (!success && mounted) {
        final errorMessage = ref.read(postEditorProvider).error ?? '添加文件失败';
        AppToast.error(errorMessage, context: context);
      }
    }
  }

  /// 插入话题标签
  void _insertTopicTag(String topic) {
    final currentText = _contentController.text;
    final cursorPos = _contentController.selection.baseOffset;
    final tagText = '#$topic ';

    String newText;
    int newCursorPos;

    if (cursorPos < 0 || cursorPos > currentText.length) {
      newText = currentText + tagText;
      newCursorPos = newText.length;
    } else {
      newText =
          currentText.substring(0, cursorPos) +
          tagText +
          currentText.substring(cursorPos);
      newCursorPos = cursorPos + tagText.length;
    }

    _contentController.text = newText;
    _contentController.selection = TextSelection.collapsed(
      offset: newCursorPos,
    );
    ref.read(postEditorProvider.notifier).setContent(newText);
  }

  /// 处理关闭按钮点击
  Future<void> _handleClose(BuildContext context) async {
    final editorState = ref.read(postEditorProvider);

    // 只要有内容就提示保存，无论是否修改过
    if (editorState.isEmpty) {
      Navigator.pop(context);
      return;
    }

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
            onPressed: () => Navigator.pop(context, 'save'),
            child: const Text('保存'),
          ),
        ],
      ),
    );

    if (!mounted) return;

    if (result == 'save') {
      await ref.read(postEditorProvider.notifier).saveDraft();
    } else if (result == 'discard') {
      await ref.read(postEditorProvider.notifier).discardDraft();
    }

    if (result != null && mounted) {
      Navigator.pop(context);
    }
  }

  /// 发布帖子
  Future<void> _publish() async {
    final success = await ref.read(postEditorProvider.notifier).publish();
    if (mounted) {
      if (success) {
        AppToast.success('发布成功');
        Navigator.pop(context, true);
      } else {
        final error = ref.read(postEditorProvider).error;
        AppToast.error(error ?? '发布失败');
      }
    }
  }

  /// 显示位置选择器
  void _showLocationPicker(BuildContext context) {
    // TODO: 实现位置选择器
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('设置位置'),
        content: TextField(
          decoration: const InputDecoration(hintText: '请输入位置'),
          onSubmitted: (value) {
            ref.read(postEditorProvider.notifier).setLocation(value);
            Navigator.pop(context);
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
        ],
      ),
    );
  }

  /// 显示可见性选择对话框
  void _showVisibilityDialog(BuildContext context) {
    VisibilityDialog.show(
      context,
      currentVisibility: ref.read(postEditorProvider).visibility,
      onVisibilitySelected: (visibility) {
        ref.read(postEditorProvider.notifier).setVisibility(visibility);
      },
      onSelectFriendsTap: () {
        _showFriendSelector(context);
      },
    );
  }

  /// 显示好友选择器（占位符，功能待确定）
  void _showFriendSelector(BuildContext context) {
    // TODO: 好友选择功能待确定，当前使用占位符
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('选择好友'),
        content: const Text('好友选择功能开发中...'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('确定'),
          ),
        ],
      ),
    );
  }

  /// 显示积分设置对话框
  void _showPointsDialog(BuildContext context) {
    final appColors = AppColors.of(context);
    final currentPoints = ref.read(postEditorProvider).points ?? 0;
    final controller = TextEditingController(text: '$currentPoints');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('设置兑换积分'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            hintText: '请输入积分数量',
            hintStyle: TextStyle(color: appColors?.hintText),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () {
              final points = int.tryParse(controller.text) ?? 0;
              ref.read(postEditorProvider.notifier).setPoints(points);
              Navigator.pop(context);
            },
            child: const Text('确定'),
          ),
        ],
      ),
    );
  }
}
