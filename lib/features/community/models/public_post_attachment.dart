/// 公共帖子附件模型
///
/// 来自 `/community/firstPagePostsAtts` 接口
/// 仅用于展示，暂不支持下载
class PublicPostAttachment {
  /// 文件名
  final String filename;

  /// MIME 类型
  final String filetype;

  /// 排序顺序
  final int order;

  const PublicPostAttachment({
    required this.filename,
    required this.filetype,
    required this.order,
  });

  factory PublicPostAttachment.fromJson(Map<String, dynamic> json) {
    return PublicPostAttachment(
      filename: json['filename']?.toString() ?? '',
      filetype: json['filetype']?.toString() ?? '',
      order: json['order'] is int
          ? json['order']
          : int.tryParse(json['order']?.toString() ?? '0') ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {'filename': filename, 'filetype': filetype, 'order': order};
  }

  /// 是否为图片
  bool get isImage => filetype.startsWith('image/');

  /// 是否为视频
  bool get isVideo => filetype.startsWith('video/');

  /// 是否为音频
  bool get isAudio => filetype.startsWith('audio/');

  @override
  String toString() {
    return 'PublicPostAttachment(filename: $filename, filetype: $filetype, order: $order)';
  }
}
