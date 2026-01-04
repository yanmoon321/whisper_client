/// 系统资源监测数据模型
///
/// 用于 ResourceMonitor 组件显示 CPU、内存、GPU、网络、硬盘和温度信息
class ResourceData {
  /// CPU 使用率，取值范围 0.0 到 1.0
  final double cpuUsage;

  /// 内存使用率，取值范围 0.0 到 1.0
  final double memoryUsage;

  /// 内存使用值（例如 "2.37"）
  final String memoryValue;

  /// 内存单位（例如 "GB"）
  final String memoryUnit;

  /// GPU 使用率，取值范围 0.0 到 1.0
  final double gpuUsage;

  /// 网络上传速度（例如 "0 B/s"）
  final String networkUpload;

  /// 网络下载速度（例如 "0 B/s"）
  final String networkDownload;

  /// 硬盘读取速度（例如 "0 B/s"）
  final String diskRead;

  /// 硬盘写入速度（例如 "0 B/s"）
  final String diskWrite;

  /// CPU 温度（例如 "45°C" 或 "--"）
  final String cpuTemp;

  const ResourceData({
    required this.cpuUsage,
    required this.memoryUsage,
    required this.memoryValue,
    required this.memoryUnit,
    required this.gpuUsage,
    required this.networkUpload,
    required this.networkDownload,
    required this.diskRead,
    required this.diskWrite,
    required this.cpuTemp,
  });

  /// 工厂构造函数，用于创建空/默认状态
  factory ResourceData.empty() => const ResourceData(
    cpuUsage: 0,
    memoryUsage: 0,
    memoryValue: '0',
    memoryUnit: 'GB',
    gpuUsage: 0,
    networkUpload: '0 B/s',
    networkDownload: '0 B/s',
    diskRead: '0 B/s',
    diskWrite: '0 B/s',
    cpuTemp: '--',
  );
}
