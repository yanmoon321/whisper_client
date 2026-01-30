# 并行拨号 + Relay 协商打洞升级 + UI 语义设计

> 目标：在不中断现有 NAS 请求（尤其是文件上传）的前提下，引入更智能的连接路径选择：并行拨号、通过中继协商 NAT 打洞升级、清晰的 UI 语义展示。

## 一、整体设计概览

- 连接路径抽象（数据面）：
  - `direct_lan`：内网直连（IP:Port）
  - `direct_holepunch`：公网打洞直连（P2P）
  - `relay`：中继 + 本地 HTTP 代理
- 控制面与数据面拆分：
  - 控制面：libp2p host、relay 连接、打洞协商、连接健康检查
  - 数据面：HTTP 流量（Dio）走当前“首选路径”
- 核心约束：
  - 允许同时存在多条可用路径（例如 relay + direct_holepunch 并存）
  - 现有上传/接口调用不被“路径切换”打断（make-before-break）
  - UI 始终展示“当前主要数据路径”，同时可展示“备用路径”信息

## 二、并行拨号策略（Happy-Eyeballs 风格）

### 2.1 设计目标

- 减少“先等 IP:Port 超时、再等 relay、再等打洞”的总等待时间
- 在不牺牲稳定性的前提下优先选择直连路径
- 当网络条件变化时，尽快收敛到新的最优路径

### 2.2 拨号候选集合

- 候选优先级（逻辑层面）：
  1. 显式 IP:Port（用户输入、登录页面）
  2. 缓存的成功直连地址（LAN、公网）
  3. mDNS 发现的 LAN 地址
  4. Relay（预设中继节点）
- Go 层维护候选地址列表，区分：
  - `lan_addrs`：内网地址（含 mDNS / anet 探测）
  - `public_addrs`：公网可达地址（含 AutoNAT 结果）
  - `relay_addrs`：中继地址（用于 relay 连接和 DCUtR 协商）

### 2.3 并行拨号流程（抽象）

- 指导性流程：
  - Phase 1：快速尝试直连候选（LAN / 已知公网），整体超时较短
  - Phase 2：并行发起 relay 连接（用于兜底 + 协商打洞）
  - Phase 3：在 relay 建立后，通过 DCUtR 协商 direct_holepunch
- 核心原则：
  - 第一条成功的路径立即可用于数据面
  - 其它路径可继续在后台尝试（用于升级），但不打断当前数据流
  - 失败路径根据错误类型写入负反馈（短期内降低其优先级）

示意代码（Go，简化）：

```go
func (m *MobileNode) ConnectHappyEyeballs(ctx context.Context, peerID peer.ID) {
    ctx, cancel := context.WithTimeout(ctx, 8*time.Second)
    defer cancel()

    lanAddrs := m.lanAddrsFor(peerID)
    relayAddrs := m.relayAddrsFor(peerID)

    resultCh := make(chan ConnectResult, 2)

    go m.tryDirectAddrs(ctx, peerID, lanAddrs, resultCh)
    go m.tryRelay(ctx, peerID, relayAddrs, resultCh)

    var firstSuccess *ConnectResult

    for i := 0; i < 2; i++ {
        select {
        case r := <-resultCh:
            if r.Err != nil {
                m.onConnectFailed(peerID, r)
                continue
            }
            if firstSuccess == nil {
                firstSuccess = &r
                m.onPathAvailable(peerID, r.PathType)
            } else {
                m.onSecondaryPathAvailable(peerID, r.PathType)
            }
        case <-ctx.Done():
            return
        }
    }
}
```

## 三、Relay 协商打洞升级（make-before-break）

### 3.1 设计目标

- 当当前路径为 relay 时，在带宽/延迟更优的 direct 路径可行的情况下自动升级
- 升级过程不重启本地代理、不主动关闭现有 relay 流
- 如果升级失败，保持 relay 路径可用，不影响用户操作

### 3.2 控制面状态机（Go 层）

- 推荐在 Go 层维护“连接路径状态机”，与 Flutter 层展示解耦：
  - `PathState` 示例：
    - `RelayOnly`
    - `RelayPlusDirectCandidate`（已有 direct 尝试中）
    - `RelayAndDirectActive`（两条路径都可用）
    - `DirectOnly`
  - 对于每个 peer，记录：
    - 当前已建立的 relay 连接句柄
    - 当前 direct 连接句柄（若有）
    - 最近一次 DCUtR 尝试结果与时间

### 3.3 升级规则

- 前置条件：
  - 已有 relay 连接可用
  - 从 identify/AutoNAT 收到对方的公网/LAN 候选地址
- 操作步骤：
  - 保持 relay 连接与本地 HTTP 代理稳定运行
  - 在后台发起 DCUtR 打洞尝试，限制整体尝试时长和次数
  - 一旦 direct 连接建立：
    - 在 Go 层标记 `DirectActive`
    - 对新建 HTTP stream 优先选择 direct 路径
    - 等待一段“迁移稳定期”后，再考虑是否关闭 relay（可配置）
- 回退策略：
  - 若 direct 连接在稳定期内频繁失败，降级回仅 relay 模式，并在一定时间内不再尝试打洞

示意代码（Go，简化 PathState）：

```go
func (m *MobileNode) maybeUpgradeToDirect(ctx context.Context, peerID peer.ID) {
    st := m.pathState[peerID]
    if st != RelayOnly {
        return
    }
    m.updatePathState(peerID, RelayPlusDirectCandidate)

    if err := m.dcutr.Punch(ctx, peerID); err != nil {
        m.markDirectPenalty(peerID, err)
        m.updatePathState(peerID, RelayOnly)
        return
    }

    m.updatePathState(peerID, RelayAndDirectActive)
    go m.startDirectStabilizationTimer(peerID)
}
```

## 四、HTTP 数据面与代理生命周期

### 4.1 不再“随意关闭”本地代理

- 原策略：从 relay 切到 LAN 时立即 stopProxy，导致：
  - 通过 127.0.0.1 代理的 HTTP 请求立即失败
  - 上传中断需依赖上层重试逻辑兜底
- 新策略：
  - 本地代理视为“长期运行的能力”，只在以下情况停止：
    - 显式登出
    - 节点整体关闭（App 退出）
    - 确认长时间不会再使用 relay（可选优化）
  - 普通的路径升级（relay → direct_holepunch / direct_lan）不主动 stopProxy

### 4.2 Dio 与 host 绑定策略

- 全局概念：
  - `baseUrl`：当前 HTTP 入口（可能是 NAS IP:Port，也可能是 127.0.0.1:proxyPort）
  - `Host` 头：NAS 实际地址（Ip:Port 或域名）
- 建议：
  - 对于 relay 模式，`baseUrl` 固定为本地代理地址
  - 对于 LAN/公网直连，可以选择：
    - 直接使用 NAS IP:Port 作为 `baseUrl`
    - 或者仍通过代理，由代理转发到 direct 流（简化上层感知）
  - 对单个长时任务（如上传），在任务创建时固定其使用的 `baseUrl + Host` 组合，中途不受全局切换影响

示意代码（Dart，固定任务使用的 baseUrl/Host）：

```dart
class UploadContext {
  final String baseUrlAtStart;
  final String hostHeaderAtStart;
  final String connectionTypeAtStart;

  UploadContext.fromConnection(ConnectionState state)
      : baseUrlAtStart = state.currentBaseUrl,
        hostHeaderAtStart = state.currentHostHeader,
        connectionTypeAtStart = state.connectionType;
}

Future<Response> sendChunk(
  Api api,
  UploadContext ctx, {
  required int index,
  required List<int> bytes,
}) {
  return api.post(
    '/upload/chunk',
    host: ctx.hostHeaderAtStart,
    data: bytes,
  );
}
```

## 五、上传/长任务不中断策略

### 5.1 任务感知连接路径

- 每个上传任务在启动时记录：
  - `connectionTypeAtStart`（direct_lan / direct_holepunch / relay）
  - `baseUrlAtStart`
  - `hostHeaderAtStart`
- 上传分片过程中：
  - 默认始终使用 `baseUrlAtStart + hostHeaderAtStart`
  - 若出现网络错误，先依赖重试和 `checkConnection()`，但尽量保持同一条路径

示意代码（Dart，上传任务初始化上下文）：

```dart
class FileUploadTask {
  final UploadContext ctx;
  final Api api;

  FileUploadTask({
    required ConnectionState connection,
    required this.api,
  }) : ctx = UploadContext.fromConnection(connection);

  Future<void> uploadChunk(int index, List<int> bytes) async {
    final resp = await sendChunk(api, ctx, index: index, bytes: bytes);
    // 解析 resp 判断成功/失败
  }
}
```

### 5.2 网络切换与升级时的约束

- 当存在活跃上传任务时：
  - 控制面可以执行并行拨号、建立 direct 连接
  - 但不立即强制切换全局 `baseUrl`，也不 stopProxy
  - 控制面可标记“有更优路径可用”，供新任务使用
- 当“所有活跃任务完成”或“任务允许迁移”时：
  - 再执行数据面升级（例如调整默认 `baseUrl`）
  - 迁移过程仍保持旧路径若干时间作为备用，防止瞬时抖动

## 六、UI 语义与状态展示

### 6.1 主状态与辅状态

- UI 主展示字段：
  - `连接状态`：disconnected / connecting / connected
  - `连接类型`：LAN 直连 / 打洞直连 / 中继连接
- 辅助信息（在详情或调试页展示）：
  - 当前路径集合（例如：direct + relay）
  - 当前数据面首选路径
  - 是否启用打洞尝试、最近一次尝试结果

### 6.2 状态映射建议

- 当同时存在 direct 和 relay 时：
  - 主 UI 仍显示 direct（LAN 或打洞直连），体现“用户体验上是直连”
  - 在详情中标注“已保留中继作为备用”
- 当 direct 失败并自动降级为 relay 时：
  - 主 UI 更新为“中继连接”
  - 可以短暂展示提示，让用户感知带宽可能下降

## 七、错误处理与退避策略

### 7.1 打洞相关错误

- 按错误类型区分处理：
  - 网络不可达 / 对称 NAT / STUN 失败：降低打洞优先级，一定时间内不再尝试
  - 协商超时：当前回合终止，但不影响下次网络变化时重试
  - 对端不支持 DCUtR：永久标记该 peer 不再尝试打洞

### 7.2 并行拨号退避

- 对失败的直连候选：
  - 记录失败次数与最后失败时间
  - 在短时间内下降优先级，避免每次都先撞同一不可达地址
- 对 relay 失败：
  - 使用指数退避重新连接
  - 尽量保持“有至少一条路径可用”的目标不变

## 八、实现落地建议（分阶段）

- Phase 1：文档与接口约定
  - 固化 PathState 与连接事件的定义
  - 约定好 Flutter 与 Go 之间关于“路径集合”和“首选路径”的信息格式
- Phase 2：Go 层实现并行拨号与打洞升级
  - 实现路径状态机与 DCUtR 协商逻辑
  - 确保升级过程不主动关闭现有连接
- Phase 3：Flutter 层调整
  - 更新 ConnectionProvider 只消费“首选路径”和“路径集合”
  - 上传/下载等长任务记录启动时的路径信息，并遵循不中断策略
- Phase 4：UI 调整与调试
  - UI 按“主状态 + 辅状态”展示
  - 增加调试日志和开关，便于在线排查打洞与并行拨号问题

## 九、可观测性与商用级指标

### 9.1 关键指标（用于监控与调优）

- 连接相关：
  - 首次连接成功率（区分 LAN / 打洞直连 / Relay）
  - 首包延迟 P50/P95/P99（从发起连接到首个 HTTP 请求成功）
  - 打洞成功率（按网络类型拆分：WiFi/移动网络）
  - Relay 兜底率（多少请求最终落在 Relay）
- 传输相关：
  - 上传成功率（按文件大小分 bucket）
  - 单任务平均重试次数、最大重试次数分布
  - 任务中断原因分布（网络变更、NAS 不可达、用户取消等）
- 稳定性相关：
  - PathState 变更频率（例如一小时内 direct↔relay 切换次数）
  - DCUtR 尝试频率与失败原因统计

### 9.2 日志与打点建议

- Go 层（libp2p/节点侧）：
  - 记录每次 PathState 变化（从 RelayOnly → RelayAndDirectActive 等）及原因
  - 记录每次 DCUtR 尝试的开始、结束、结果（成功/超时/对称 NAT 等）
  - 记录网络接口变化、AutoNAT 结果变化（可用于诊断复杂 NAT 环境）
- Flutter 层：
  - 记录 ConnectionStatus 变化与用户感知的连接类型变化（LAN/打洞/Relay）
  - 记录前后台切换时的连接状态快照和后续重连结果
  - 对上传任务，记录任务启动路径、结束路径、是否经历降级/升级

### 9.3 告警与阈值示例

- 打洞成功率在一定时间窗口内持续低于阈值（例如 10%）时，可以：
  - 暂时降低打洞尝试频率，避免无效消耗
  - 标记部分网络环境为“打洞不友好”，优先使用 Relay
  - 首包延迟/连接时间 P95 持续攀升时：
    - 检查并行拨号参数是否过于保守（超时太长、候选列表顺序不合理）
    - 检查 Relay 负载与响应时间

示意代码（Dart，简单上报连接事件）：

```dart
void _trackConnectionEvent(String event, ConnectionState state) {
  final payload = {
    'event': event,
    'type': state.connectionType,
    'status': state.status.name,
  };
  Analytics.log('connection_event', payload);
}
```

```dart
void _onConnectionStatusChanged(
  ConnectionStatus oldStatus,
  ConnectionStatus newStatus,
) {
  _trackConnectionEvent('status_changed', state);
}
```

## 十、生命周期与网络变更场景

### 10.1 App 前后台切换

- 前台 → 后台：
  - 暂停高频心跳和自动重连，避免后台过度耗电和无效打洞
  - 不主动关闭既有路径（包括 Relay 和 Direct），长任务是否继续由业务策略决定
  - 如需要，在后台对 DCUtR 尝试设置更长的退避时间或完全禁用
- 后台 → 前台：
  - 恢复心跳和自动重连逻辑，但避免瞬间触发大量并行拨号和重试
  - 先验证当前路径是否仍然健康，只有在明确不可用时才重新评估路径
  - 若 PathState 已存在更优路径（例如 direct 已建立），可在前台恢复后一段时间内逐步迁移数据面

### 10.2 WiFi 变更与 IP 变化

- 识别网络环境变化：
  - Flutter 侧基于 connectivity_plus 的网络类型/SSID/BSSID 变化事件
  - Go 层基于 RefreshListenAddrs、AutoNAT 结果和接口列表变化
  
- WiFi 切换场景：
  - WiFi A → WiFi B：
    - 视为新的 LAN 环境，缓存的 NAS IP 失效，重新触发 LAN 探测
    - 在新的 LAN 路径未验证前，保持 Relay 连接不中断，上传等长任务继续使用原有数据路径
  - WiFi → 移动网络：
    - LAN 路径视为不可用，路径评估偏向 Relay
    - 仍不立即关闭 Proxy，保证短时间内的重试和任务恢复
  - **移动网络 → WiFi（关键优化）**：
    - 立即调用 `RefreshListenAddrs()` 刷新监听地址，监听新的内网 IP
    - 刷新后，libp2p 的 `identify` 协议会自动广播新地址给 NAS
    - NAS 收到新地址后，DCUtR 会自动尝试打洞升级到直连
    - 延迟 3 秒后尝试 LAN 探测，给 DCUtR 足够时间完成打洞
    - 如果打洞成功，自动升级到 `direct_holepunch`；否则尝试 LAN 直连
    
- IP 变化对长任务的影响：
  - 若任务在 LAN 路径上启动，期间 WiFi IP 改变导致 LAN 不可达：
    - 任务分片上传遇到网络错误时，重试前由 ConnectionProvider 触发路径重评估，优先建立 Relay
    - 在新的路径建立成功后，后续分片可以切换到 Relay，但整体策略仍遵循 make-before-break：先建立新路径，再放弃旧路径
  - 若任务在 Relay 路径上启动，WiFi 切换只影响后续是否可升级为 direct，不影响当前任务继续进行

### 10.3 极端网络波动与保护策略

- 在短时间内发生频繁的网络类型切换（WiFi 与移动网络来回抖动）时：
  - 对连接重评估引入去抖窗口（例如 500ms–1s），避免在每次瞬间波动时都重新发起并行拨号
  - 对打洞尝试设置全局节流参数，限制单位时间内的 DCUtR 尝试次数
  - 若在一个较长时间窗口内发现：
    - 连接路径多次在 direct 与 relay 之间来回切换，且伴随大量失败：
      - 可暂时锁定在 relay 路径一段时间，提升稳定性优先级
      - 同时在监控层面标记该环境需要人工分析或策略调优

示意代码（Dart，前后台生命周期与网络变化处理）：

```dart
class AppLifecycleObserver extends WidgetsBindingObserver {
  final WidgetRef ref;

  AppLifecycleObserver(this.ref);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final notifier = ref.read(connectionProvider.notifier);
    if (state == AppLifecycleState.paused) {
      notifier.onAppPaused();
    } else if (state == AppLifecycleState.resumed) {
      notifier.onAppResumed();
    }
  }
}
```

```dart
class ConnectivityWatcher {
  final WidgetRef ref;
  StreamSubscription<ConnectivityResult>? _sub;

  ConnectivityWatcher(this.ref);

  void start() {
    _sub = Connectivity().onConnectivityChanged.listen((result) {
      ref.read(connectionProvider.notifier).onConnectivityChanged(result);
    });
  }

  void dispose() => _sub?.cancel();
}
```

## 十一、连接健康检查与轻量心跳策略

### 11.1 分层健康检查目标

- 分层判断“是否连上 NAS”：
  - P2P 层：libp2p 是否仍与目标 Peer 保持连接
  - 传输层：LAN 场景下 TCP 是否可达
  - HTTP 层：业务接口是否正常响应
- 心跳策略：
  - 常规周期只使用 P2P 层和 TCP 层的轻量检查
  - HTTP 检查仅在建连阶段和异常诊断场景使用

### 11.2 Go 层：P2P 层健康检查示例

```go
func (m *MobileNode) IsP2PHealthy(target peer.ID) bool {
    c := m.host.Network().Connectedness(target)
    return c == network.Connected
}

func (m *MobileNode) GetConnectionInfo(target peer.ID) ConnectionInfo {
    return ConnectionInfo{
        Type:          m.currentPathType(target),
        RemoteAddr:    m.currentRemoteAddr(target),
        Connectedness: m.host.Network().Connectedness(target).String(),
    }
}
```

Relay 场景下，可在 HTTP 代理层额外维护“libp2p stream 是否可用”的轻量计数，用于判断是否需要重建 relay。

### 11.3 Flutter 层：轻量心跳替代 HTTP 心跳

心跳不再直接调业务接口，而是优先查询 `NasBridge` 的连接信息：

```dart
Future<void> _performHeartbeat() async {
  if (_isInBackground) return;
  if (!state.isConnected) {
    _stopHeartbeat();
    return;
  }
  if (_isConnecting) return;

  try {
    final info = await NasBridge.getConnectionInfo();
    final type = info['type'] as String? ?? 'disconnected';
    final connectedness = info['connectedness'] as String? ?? 'Unknown';

    final p2pHealthy = type != 'disconnected' &&
        connectedness.toLowerCase() == 'connected';

    if (p2pHealthy) {
      _heartbeatFailCount = 0;
      return;
    }

    _handleHeartbeatFailure('p2p_unhealthy');
  } catch (e) {
    _handleHeartbeatFailure(e);
  }
}
```

在 Relay 场景中，可以结合 `NasBridge.isConnectedToTarget()`：

```dart
Future<bool> _isRelayP2PHealthy() async {
  final connected = await NasBridge.isConnectedToTarget();
  return connected == true;
}
```

### 11.4 TCP 层：LAN 场景的快速探测

LAN 策略中的 `verify()` 可以拆分为：

- 常规心跳阶段只依赖 TCP ping：
  - 成功 → 认为 LAN 路径网络层仍然健康
  - 失败 → 触发一次路径重评估或降级到 Relay
- 仅在建连或疑难故障时使用 `checkSuper` 等 HTTP 接口。

示意代码（Dart，基于现有 `_ping` 方法）：

```dart
Future<bool> verifyLanHealth(String baseUrl) async {
  final uri = Uri.parse(baseUrl);
  final ok = await _ping(uri.host, uri.port);
  return ok;
}
```

### 11.5 HTTP 层：降频健康检查与异常诊断

- HTTP 层不再作为高频心跳，只在以下情况使用：
  - 新建连接成功后的一次性验证（保证路径可用于业务）
  - 连续多次业务请求因网络错误失败，需要区分“网络断开 vs 业务错误”
- 可在连接管理器中维护一个简单的“HTTP 健康状态”：

```dart
class HttpHealthState {
  DateTime? lastSuccessAt;
  int consecutiveFailures = 0;

  bool get isHealthyRecently {
    final t = lastSuccessAt;
    if (t == null) return false;
    return DateTime.now().difference(t) < const Duration(seconds: 30);
  }
}
```

业务请求成功时更新 `lastSuccessAt`，失败时递增 `consecutiveFailures`。只有在“最近没有成功 + 连续失败超过阈值”时，再触发一次 HTTP 级别的诊断接口（如 `checkSuper`）。
