# NAS App 连接与认证管理策略

> 最后更新: 2025-12

## 概述

本文档描述 NAS App 的连接与认证管理策略，包括网络切换、认证状态、代理生命周期等核心逻辑。

## 目标与验收
- 目标：在未登录状态不进行任何自动联网（LAN/Relay、目录拉取、代理启动），仅在登录后按网络类型智能选择连接路径；退出登录或离开 Relay 时自动关闭代理。
- 验收：
  - 退出登录后，网络切换不会触发 `checkConnection()` 的 LAN/Relay 建连与目录拉取。
  - 登录成功后，WiFi 走 LAN 优先，移动数据走 Relay；Relay 成功后以 `checkSuper` 验证管道；离开 Relay/登出停止代理。

## 状态模型
- 认证状态：`unauthenticated` / `authenticated`（来源：`authProvider`，`DioFactory.token` + `auth_username`）。
- 连接状态：`disconnected` / `connecting` / `connectedLan` / `connectedRelay`（来源：`ConnectionService`）。
- 节点状态：`stopped` / `starting` / `running`（来源：`NasBridge`）。

## 触发器
- App 启动：仅启动 Host（生成/加载密钥、提供 PeerID），不启动 Proxy。
- 网络变化：`Connectivity().onConnectivityChanged` → `checkConnection()`。
- 登录成功：`authProvider.loginSuccess` → 可显式触发 `checkConnection()`。
- 登出：清空 Token/User，设置 `unauthenticated` 并停止 Proxy，连接状态切换为 `disconnected`。

## 行为策略
1) 未登录（unauthenticated）
- `checkConnection()` 直接返回，不进行任何 LAN/Relay 建连或目录拉取。
- 不启动 Proxy；Go Host 保持运行以提供 PeerID（注册、登录需要）。

2) 已登录（authenticated）
- WiFi：
  - Phase 1 直连已知 IP；成功 → `connectedLan`。
  - Phase 2 mDNS 发现；成功 → `connectedLan`。
  - Phase 3 Relay；成功后用 `checkSuper` 验证管道 → `connectedRelay`。
- 移动数据：
  - 直接跳过 LAN，进入 Relay；按需启动 Proxy；`checkSuper` 验证管道成功后进入 `connectedRelay`。

3) 代理生命周期
- 启动：仅在 Relay Path 需要时调用 `NasBridge.startProxy()`（内部保证 Host 已启动）。
- 停止：离开 Relay（切到 LAN）、断网、登出时调用 `NasBridge.stopProxy()`（幂等）。

## 关键实现位置

> **2025-12 更新**: `ConnectionService` 已迁移到 `ConnectionProvider` (Riverpod)

- 认证状态与会话管理：`lib/core/providers/auth_provider.dart`
- 连接状态管理：`lib/core/providers/connection_provider.dart`
  - `ConnectionNotifier` - 状态管理器
  - `ConnectionState` - 不可变状态类
  - `unauthorizedStreamProvider` - 401 事件流
- 认证状态检查：`ConnectionNotifier._isAuthenticated()` - 通过 `DioFactory.token` 检查
- Relay 健康检查：`ConnectionNotifier._verifyRelayStream()` - 使用 `checkSuper` API
- Proxy 按需启动：`lib/core/services/nas/nas_bridge.dart`
- 停止代理幂等：`android/app/src/main/kotlin/com/example/nas_app/MainActivity.kt`

## 潜在风险与边界
- 登录页若需要通过 Relay 执行 `checkSuper`/注册流程，应由页面显式触发，不依赖自动连接。
- LAN 路径下的目录拉取需具备有效 Token 与用户名，否则将被跳过。
- 多次网络事件在极端情况下仍可能重复触发检查，可考虑 300–500ms 去抖（后续优化）。

## 回滚步骤
- 若需要恢复“始终自动连接”策略：移除 `checkConnection()` 中的未登录早返回；将 `_refreshFileManagementData()` 的认证校验移除。

## 后续优化建议
- 为 `onConnectivityChanged` 增加去抖窗口，降低抖动与重复重试。
- 将 `checkSuper` 的判定改为“必须 JSON 内 `success == true`”，提高健康检查的语义准确度。
- 在 `ConnectionService` 暴露 `connectIfNeeded()` 接口，供页面显式触发（登录页/注册页）。


## 网络类型切换处理 (2024-12 新增)

当网络类型发生变化时（WiFi ↔ 移动），即使当前连接仍然有效，也会强制重新评估连接路径：

| 切换场景 | 行为 |
|---------|------|
| 移动 → WiFi | 停止 Relay，尝试 LAN 优先 |
| WiFi → 移动 | 跳过 LAN，直接尝试 Relay |
| WiFi A → WiFi B | 验证 LAN 是否仍可达，失败则重新发现 |
| 同类型网络波动 | 保持现有连接，仅在断开时重连 |

**实现机制：**
- `_lastWasMobile` 字段追踪上一次网络类型
- `forceReconnect` 参数控制是否强制重新评估
- 网络类型变化时 `forceReconnect=true`，跳过"已连接"的早返回逻辑

**已完成优化：**
- ✅ 500ms 防抖窗口
- ✅ 连接互斥锁 (`_isConnecting`)
- ✅ 网络类型变化检测


## 应用生命周期处理 (2025-12 更新)

### 生命周期场景

| 场景 | 处理逻辑 |
|------|---------|
| 冷启动（已登录） | `AuthNotifier._init()` 恢复会话后调用 `ref.read(connectionProvider.notifier).checkConnection()` |
| 冷启动（未登录） | 路由重定向到登录页，不触发自动连接 |
| 登录成功 | `connectExplicit()` 建立连接并刷新文件数据 |
| 登出 | `ref.read(connectionProvider.notifier).onLogout()` 停止 Proxy、清除缓存、重置状态 |
| App 进入后台 | `onAppPaused()` 暂停自动连接 |
| App 从后台恢复 | `onAppResumed()` + `checkConnection()` 验证连接状态 |
| App 被系统杀死 | `NasBridge.dispose()` 清理 Go 节点 |

### 关键实现

1. **冷启动会话恢复** (`auth_provider.dart`)
   - `_init()` 中恢复 Token 和 Username
   - 恢复成功后调用 `ref.read(connectionProvider.notifier).checkConnection()`
   - 认证状态通过 `DioFactory.token` 检查，避免循环依赖

2. **后台恢复** (`main.dart`)
   - `AppLifecycleObserver` 通过 `ProviderContainer` 访问 `connectionProvider`
   - 监听 `AppLifecycleState.resumed` 触发 `checkConnection()`
   - 超过 5 分钟后台则强制重连 (`connectExplicit()`)

3. **401 未授权处理**
   - `DioFactory.onUnauthorized` 触发 `_unauthorizedController.add(null)`
   - `AuthNotifier` 监听 `unauthorizedStreamProvider` 自动登出

4. **文件页面监听** (`file_management_page.dart`)
   - 使用 `ref.watch(connectionProvider)` 响应式监听连接状态
   - 连接成功后自动刷新文件列表
