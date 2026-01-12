/// 通用选择器配置
class PickerConfig {
  /// 最大选择数量
  final int maxCount;

  /// 文件类型过滤
  /// - 'image': 仅图片
  /// - 'video': 仅视频
  /// - 'media': 图片和视频
  /// - 'all': 所有文件
  final String fileType;

  /// 页面标题
  final String title;

  /// NAS Tab 标题
  final String nasTabLabel;

  /// 本地 Tab 标题
  final String localTabLabel;

  /// 已选择的数量（用于计算剩余可选数量）
  final int alreadySelectedCount;

  /// 存储空间名称 (NAS Tab用)
  final String storageName;

  /// 存储空间 UUID (NAS Tab用)
  final String storageUuid;

  const PickerConfig({
    this.maxCount = 9,
    this.fileType = 'media',
    this.title = '选择媒体',
    this.nasTabLabel = 'NAS 媒体',
    this.localTabLabel = '本地媒体',
    this.alreadySelectedCount = 0,
    required this.storageName,
    required this.storageUuid,
  });

  /// 是否是媒体模式（图片/视频）
  bool get isMediaMode =>
      fileType == 'image' || fileType == 'video' || fileType == 'media';
}
