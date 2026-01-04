// 网络状态上下文
//
// 封装网络连接状态的判断逻辑，减少重复代码
// 主要用于：
// 1. 判断当前网络类型（WiFi/移动/无网络）
// 2. 检测网络类型变化（用于触发连接策略切换）
// 3. 避免切网时的误判（多网络并存场景）

import 'package:connectivity_plus/connectivity_plus.dart';

/// 网络状态上下文
///
/// 封装 ConnectivityResult 列表的判断逻辑，提供统一的网络状态判断接口。
/// 设计目的：
/// - 集中管理网络状态判断逻辑，避免在多处散落判断代码
/// - 处理多网络并存场景（如 WiFi + 移动网络同时存在）
/// - 记录上一次网络类型，用于检测网络切换
class NetworkContext {
  /// 当前网络连接结果列表
  /// 可能包含多个结果（如同时连接 WiFi 和移动网络）
  final List<ConnectivityResult>? connectivity;

  /// 上一次是否为移动网络
  /// 用于检测网络类型变化（WiFi <-> 移动）
  final bool? lastWasMobile;

  const NetworkContext({this.connectivity, this.lastWasMobile});

  /// 当前是否为移动网络
  /// 只要结果列表中包含 mobile 就认为是移动网络
  bool get isMobile =>
      connectivity?.contains(ConnectivityResult.mobile) == true;

  /// 当前是否为 WiFi
  /// 只要结果列表中包含 wifi 就认为是 WiFi
  bool get isWifi => connectivity?.contains(ConnectivityResult.wifi) == true;

  /// 当前是否无网络
  ///
  /// 判断逻辑：只有当结果列表中**全部**都是 none 时才认为断网。
  /// 这样可以避免以下误判场景：
  /// - 切网时短暂出现 [none, mobile] 的情况
  /// - 多网络并存时出现 [wifi, none] 的情况
  bool get isNone {
    final c = connectivity;
    // 空列表或 null 不认为是断网（可能是初始化状态）
    if (c == null || c.isEmpty) return false;
    // 只有全部是 none 才算断网
    return c.every((e) => e == ConnectivityResult.none);
  }

  /// 当前是否有网络连接
  ///
  /// 判断逻辑：只要结果列表中有**任意一个**不是 none 就认为有网络。
  /// 与 isNone 互补，用于更宽松的网络可用性判断。
  bool get hasConnection {
    final c = connectivity;
    if (c == null || c.isEmpty) return false;
    // 只要有一个不是 none 就认为有网络
    return c.any((e) => e != ConnectivityResult.none);
  }

  /// 网络类型是否发生变化（移动 <-> WiFi）
  ///
  /// 用于触发连接策略重新评估：
  /// - WiFi -> 移动：需要从 LAN 切换到 Relay
  /// - 移动 -> WiFi：需要从 Relay 切换到 LAN
  bool get networkTypeChanged =>
      lastWasMobile != null && lastWasMobile != isMobile;

  /// 是否从移动网络切换到 WiFi
  bool get switchedToWifi => lastWasMobile == true && !isMobile;

  /// 是否从 WiFi 切换到移动网络
  bool get switchedToMobile => lastWasMobile == false && isMobile;

  /// 创建更新后的上下文（记录当前网络类型）
  ///
  /// 在处理完网络变化后调用，将当前网络类型记录为"上一次"，
  /// 用于下次网络变化时检测类型是否发生变化。
  NetworkContext withUpdatedLast() {
    return NetworkContext(connectivity: connectivity, lastWasMobile: isMobile);
  }

  @override
  String toString() {
    return 'NetworkContext(isMobile: $isMobile, isWifi: $isWifi, isNone: $isNone, lastWasMobile: $lastWasMobile)';
  }
}
