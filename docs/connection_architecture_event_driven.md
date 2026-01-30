# 下一代 NAS 连接与通信架构 (v2.0)

本文档详细描述了从当前的“轮询+被动探测”模式向“双源融合+事件驱动”架构演进的设计方案。核心目标是实现秒级网络状态感知、无缝连接切换以及更精准的连接策略决策。

## 1. 核心理念：双源融合 (Twin Sources Fusion)

连接状态不再由单一的检测结果决定，而是由 **Flutter (LAN 探测)** 和 **Go (P2P 推送)** 两路信号汇总后，经过 **决策引擎 (makeDecision)** 综合研判得出。

### 架构图示

```mermaid
graph TD
    subgraph Signal Sources
        A[Flutter LAN Probe] -->|Status Change| Brain
        B[Go Libp2p Node] -->|EventChannel Push| Brain
    end

    subgraph The Brain (ConnectionManager)
        Brain{makeDecision} -->|Priority Check| Strategy[Apply Strategy]
    end

    Strategy -->|Update| GlobalState[App Connection State]
    GlobalState -->|Notify| UI[User Interface]
```

---

## 2. Go 端职责：事件推送源

Go 端需利用 EventChannel 主动向 Flutter 推送关键的底层网络变更事件，取代 Flutter 的轮询查询。

### 2.1 需要推送的事件类型 (Event Types)

建议定义统一的 JSON 结构：`{ "type": "p2p_status_change", "data": { ... } }`

| 事件场景 | 触发时机 | 数据 Payload (示例) | 含义 |
| :--- | :--- | :--- | :--- |
| **Relay 连接成功** | 与中继服务器建立连接/握手完成 | `{"status": "relay_connected", "addr": "..."}` | 基础 P2P 链路已通，可用作保底连接。 |
| **打洞成功 (Holepunch)** | DCUtR 协议完成，与 NAS 建立直连 | `{"status": "holepunch_success", "addr": "/ip4/..."}` | **高价值事件**。意味着带宽大幅提升，应优先切换。 |
| **P2P 断开** | 底层链路彻底断开 (无中继也无直连) | `{"status": "disconnected", "reason": "timeout"}` | 需结合 LAN 状态判断是否显示“离线”。 |
| **连接质量变更** | RTT 延迟显著变化 (可选) | `{"status": "quality_change", "rtt": 50}` | 可用于微调超时参数。 |

### 2.2 实现建议

* 在 `node.go` 中监听 libp2p 的 EventBus (`event.EvtPeerConnectednessChanged`, `event.EvtPeerIdentificationCompleted`)。
* 通过 `nasMsg` Channel (或新建专用 Channel) 将事件桥接到 Android/iOS 层。

---

## 3. Flutter 端职责：决策引擎 (makeDecision)

`ConnectionManager` 内部需实现一个核心决策函数 `makeDecision()`（或 `_refreshBestStrategy`），作为唯一的连接状态收敛点。

### 3.1 触发机制 (Trigger)

以下任一情况发生时，立即调用 `makeDecision()`：

1. **LAN 状态变更**：`LanStrategy` 探测成功或失败。
2. **P2P 事件到达**：收到 Go 端的 `p2p_status_change` 事件。
3. **App 生命周期变化**：从后台切回前台。
4. **网络环境变化**：系统通知 WiFi/Mobile 切换。

### 3.2 决策逻辑与优先级 (The Logic)

遵循 **“LAN 优先，无缝升级，只升不降”** 的原则。

```dart
Future<void> makeDecision() async {
  // 1. 获取当前两路信号的最新状态
  final bool lanAvailable = _checkLanStatus(); // Flutter 侧状态
  final String p2pStatus = _latestP2pStatus;   // Go 推送的缓存状态 (relay/holepunch/none)

  // 2. 优先级判定 (Priority Ladder)
  
  // 🏆 优先级 1: 局域网直连 (LAN)
  // 只要 LAN 可用，它就是王者。无论 P2P 是什么状态，强制切到 LAN。
  if (lanAvailable) {
    if (currentStrategy is! LanStrategy) {
      await _switchTo(LanStrategy);
      log("🚀 切换到 LAN 直连");
    }
    return;
  }

  // 🥈 优先级 2: P2P 打洞直连 (Holepunch)
  // LAN 不通，但 P2P 打洞成功。这是广域网下的最优解。
  if (p2pStatus == 'holepunch') {
    // 即使当前正在用 Relay，也要升级到 Holepunch
    if (currentStrategy is! RelayStrategy || !_isUsingHolepunch) {
      await _switchTo(RelayStrategy, mode: 'holepunch');
      log("⚡️ P2P 通道升级为打洞直连");
    }
    return;
  }

  // 🥉 优先级 3: 中继连接 (Relay)
  // 最后的保底。
  if (p2pStatus == 'relay') {
    if (currentStrategy is! RelayStrategy) {
      await _switchTo(RelayStrategy, mode: 'relay');
      log("🐢 切换到中继连接");
    }
    return;
  }

  // ☠️ 优先级 4: 全断 (Disconnected)
  // 两路都不通
  _setStatus(Disconnected);
  // 此时可触发 AutoReconnectManager 进行重试
}
```

---

## 4. 与 AutoReconnectManager 的关系

* **MakeDecision (MD)**: 负责 **"择优"**。在有连接（哪怕是差连接）的情况下，不断尝试升级到更好的连接。
* **AutoReconnectManager (ARM)**: 负责 **"救活"**。只有在 `makeDecision` 判定为 **全断 (Disconnected)** 后，ARM 才介入。

### 协作模式

1. 当 `makeDecision` 进入 "Disconnected" 状态，ARM 开始倒计时重试。
2. 一旦 Go 端推送 "Relay Connected" 事件 -> 触发 `makeDecision` -> 切到 Relay 模式。
3. 此时不再是 Disconnected，ARM 自动重置/休眠。
4. **结论**：Event 驱动架构下，ARM 的工作量会大幅减少，仅作为最后的保底机制存在。

## 5. 常见场景演练 (Walkthrough)

### 场景 A：回家 (Mobile -> WiFi)

1. **初始**：使用 Relay (Mobile)。
2. **动作**：连上 WiFi。
3. **事件 1**：Flutter 探测到 LAN IP 可达 (`lanAvailable = true`)。
4. **决策**：`makeDecision` 命中优先级 1。
5. **结果**：**立即切换到 LAN。** (此时 Go 可能还在后台重连 P2P，但不影响 App 使用)。

### 场景 B：在外面打开 App

1. **初始**：全断。
2. **事件 1**：Go 发现本地缓存，推送 "Relay Connected"。
3. **决策**：`makeDecision` 命中优先级 3。
4. **结果**：**App 显示“中继连接”并可用。**
5. **事件 2** (3秒后)：Go 后台打洞成功，推送 "Holepunch Success"。
6. **决策**：`makeDecision` 命中优先级 2。
7. **结果**：**App 状态图标变为“P2P 直连”，传输速度提升。** (BaseURL 不变，依旧是本地代理，但底层快了)。

---
*Created by Antigravity Agent*
