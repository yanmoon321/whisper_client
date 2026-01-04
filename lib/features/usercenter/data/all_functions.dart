import '../models/function_item.dart';

/// 所有可用功能列表
///
/// 定义系统中所有可配置的功能项
/// 包含4个默认快捷功能 + 2个其他功能（网络设置、远程访问）
const List<FunctionItem> allAvailableFunctions = [
  // 默认快捷功能
  FunctionItem(
    id: 'storage',
    svgPath: 'assets/icons/storage_icon.svg',
    label: '存储',
  ),
  FunctionItem(
    id: 'hard_disk',
    svgPath: 'assets/icons/hard_disk_icon.svg',
    label: '硬盘',
  ),
  FunctionItem(id: 'user', svgPath: 'assets/icons/user_icon.svg', label: '用户'),
  FunctionItem(
    id: 'nas_settings',
    svgPath: 'assets/icons/nas_settings_icon.svg',
    label: 'NAS设置',
  ),
  // 其他功能
  FunctionItem(
    id: 'network_settings',
    svgPath: 'assets/icons/devices_icon.svg',
    label: '网络设置',
  ),
  FunctionItem(
    id: 'remote_access',
    svgPath: 'assets/icons/transmission_icon.svg',
    label: '远程访问',
  ),
];

/// 默认快捷功能 ID 列表
///
/// 系统预设的4个快捷功能配置
const List<String> defaultQuickFunctionIds = [
  'storage',
  'hard_disk',
  'user',
  'nas_settings',
];

/// 根据 ID 获取功能项
FunctionItem? getFunctionById(String id) {
  try {
    return allAvailableFunctions.firstWhere((item) => item.id == id);
  } catch (_) {
    return null;
  }
}

/// 根据 ID 列表获取功能项列表
List<FunctionItem> getFunctionsByIds(List<String> ids) {
  return ids
      .map((id) => getFunctionById(id))
      .where((item) => item != null)
      .cast<FunctionItem>()
      .toList();
}
