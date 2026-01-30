// ConnectionState 扩展方法
//
// 为 ConnectionState 添加便捷的状态判断方法，减少重复代码

import '../connection_provider.dart';
import 'connection_strategy.dart';

/// ConnectionState 扩展方法
/// 提供便捷的状态判断，避免重复的 == 比较
extension ConnectionStateX on ConnectionState {
  /// 是否已连接（LAN 或 Relay）
  bool get isConnected =>
      status == ConnectionStatus.connectedLan ||
      status == ConnectionStatus.connectedRelay;

  /// 是否通过局域网连接
  bool get isLan => status == ConnectionStatus.connectedLan;

  /// 是否通过中继连接
  bool get isRelay => status == ConnectionStatus.connectedRelay;

  /// 是否已断开连接
  bool get isDisconnected => status == ConnectionStatus.disconnected;

  /// 是否正在连接中
  bool get isConnecting => status == ConnectionStatus.connecting;

  /// 获取连接类型的中文描述
  String get statusText {
    switch (status) {
      case ConnectionStatus.disconnected:
        return '未连接';
      case ConnectionStatus.connecting:
        return '连接中';
      case ConnectionStatus.connectedLan:
        return '局域网连接';
      case ConnectionStatus.connectedRelay:
        return '中继连接';
    }
  }

  /// 是否为有效的 LAN BaseUrl（非本地代理地址）
  bool get hasValidLanUrl =>
      currentBaseUrl != null && !currentBaseUrl!.contains('127.0.0.1');

  bool get hasRelayBackup =>
      (availablePathMask & ConnectionState.pathRelay) != 0 &&
      primaryPath != 'relay';

  String? get primaryPathText {
    switch (primaryPath) {
      case 'direct_lan':
        return '局域网直连';
      case 'direct_holepunch':
        return '打洞直连';
      case 'relay':
        return '中继连接';
      default:
        return null;
    }
  }

  /// 是否有失败原因
  bool get hasFailureReason => failureReason != null;

  /// 是否因为无网络而失败
  bool get isNoNetwork => failureReason == ConnectionFailureReason.noNetwork;

  /// 是否因为 NAS 离线而失败
  bool get isNasOffline => failureReason == ConnectionFailureReason.nasOffline;

  /// 是否因为中继连接失败
  bool get isRelayFailed =>
      failureReason == ConnectionFailureReason.relayConnectFailed ||
      failureReason == ConnectionFailureReason.relayVerifyFailed;

  /// 是否因为代理未运行
  bool get isProxyNotRunning =>
      failureReason == ConnectionFailureReason.proxyNotRunning;

  /// 获取失败原因的中文描述
  String? get failureReasonText {
    if (failureReason == null) return null;
    switch (failureReason!) {
      case ConnectionFailureReason.noNetwork:
        return '当前无网络连接';
      case ConnectionFailureReason.lanUnreachable:
        return '局域网不可达';
      case ConnectionFailureReason.relayConnectFailed:
        return '中继连接失败';
      case ConnectionFailureReason.relayVerifyFailed:
        return '连接验证失败';
      case ConnectionFailureReason.proxyNotRunning:
        return '代理不可用';
      case ConnectionFailureReason.nasOffline:
        return 'NAS 不可达';
      case ConnectionFailureReason.unknown:
        return '连接失败';
    }
  }
}
