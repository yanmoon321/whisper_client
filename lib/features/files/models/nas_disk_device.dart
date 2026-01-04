/// NAS 磁盘设备模型
///
/// 用于表示物理磁盘或分区的信息，对应后端 `/getDiskDev` 接口返回的数据项。
class NasDiskDevice {
  /// 磁盘大小 (e.g., "1.8T", "500G")
  final String size;

  /// 设备名称 (e.g., "sda", "nvme0n1")
  final String name;

  /// 设备类型 (e.g., "disk", "part")
  final String type;

  /// 设备唯一标识符 (UUID)
  final String uuid;

  /// 文件系统类型 (e.g., "ext4", "ntfs", "btrfs")
  /// 如果为空，通常表示未格式化或未知
  final String fstype;

  NasDiskDevice({
    required this.size,
    required this.name,
    required this.type,
    required this.uuid,
    required this.fstype,
  });

  /// 从 JSON Map 解析生成实例
  factory NasDiskDevice.fromJson(Map<String, dynamic> json) {
    return NasDiskDevice(
      size: (json['size'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      type: (json['type'] ?? '').toString(),
      uuid: (json['uuid'] ?? '').toString(),
      fstype: (json['fstype'] ?? '').toString(),
    );
  }
}

/// NAS 磁盘设备列表响应模型
///
/// 用于解析后端 `/getDiskDev` 接口返回的完整 JSON 结构。
class NasDiskDevResponse {
  /// 请求是否成功
  final bool success;

  /// 响应消息
  final String message;

  /// 磁盘设备列表
  final List<NasDiskDevice> data;

  /// 设备数量
  final int count;

  NasDiskDevResponse({
    required this.success,
    required this.message,
    required this.data,
    required this.count,
  });

  /// 从 JSON Map 解析生成实例
  factory NasDiskDevResponse.fromJson(Map<String, dynamic> json) {
    final items = (json['data'] as List?) ?? const [];
    return NasDiskDevResponse(
      success: json['success'] == true,
      message: (json['message'] ?? '').toString(),
      data: items
          .map(
            (e) => NasDiskDevice.fromJson((e as Map).cast<String, dynamic>()),
          )
          .toList(growable: false),
      count: json['count'] is int
          ? (json['count'] as int)
          : int.tryParse((json['count'] ?? '0').toString()) ?? 0,
    );
  }
}
