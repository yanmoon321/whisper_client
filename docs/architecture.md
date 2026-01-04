# NAS App 架构设计

## 整体架构

```
┌─────────────────────────────────────────────────────────────┐
│                      Flutter UI Layer                        │
│  ┌─────────┐ ┌─────────┐ ┌─────────┐ ┌─────────┐            │
│  │  Auth   │ │  Files  │ │  Home   │ │  User   │  ...       │
│  └────┬────┘ └────┬────┘ └────┬────┘ └────┬────┘            │
└───────┼──────────┼──────────┼──────────┼────────────────────┘
        │          │          │          │
┌───────┴──────────┴──────────┴──────────┴────────────────────┐
│                    Provider Layer (Riverpod)                 │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐       │
│  │ AuthProvider │  │ FileProvider │  │ UserProvider │  ...  │
│  └──────┬───────┘  └──────┬───────┘  └──────┬───────┘       │
└─────────┼─────────────────┼─────────────────┼───────────────┘
          │                 │                 │
┌─────────┴─────────────────┴─────────────────┴───────────────┐
│                      Service Layer                           │
│  ┌───────────────────┐  ┌─────────────┐  ┌───────────────┐  │
│  │ ConnectionService │  │   NasApi    │  │  DioFactory   │  │
│  └─────────┬─────────┘  └──────┬──────┘  └───────┬───────┘  │
└────────────┼───────────────────┼─────────────────┼──────────┘
             │                   │                 │
┌────────────┴───────────────────┴─────────────────┴──────────┐
│                      Bridge Layer                            │
│  ┌─────────────────────────────────────────────────────┐    │
│  │                    NasBridge                         │    │
│  │  (Flutter ↔ Go Mobile / Platform Channel)           │    │
│  └──────────────────────┬──────────────────────────────┘    │
└─────────────────────────┼───────────────────────────────────┘
                          │
┌─────────────────────────┴───────────────────────────────────┐
│                    Native Layer (Go Mobile)                  │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐          │
│  │   GoHost    │  │   Proxy     │  │   libp2p    │          │
│  │ (PeerID生成) │  │ (HTTP代理)  │  │  (P2P连接)  │          │
│  └─────────────┘  └─────────────┘  └─────────────┘          │
└─────────────────────────────────────────────────────────────┘
```

## 核心模块

### 1. ConnectionProvider (连接管理) - Riverpod Provider

> **2025-12 更新**: 已从单例 `ConnectionService` 迁移到 Riverpod `ConnectionNotifier`

负责管理应用与 NAS 设备的连接状态，使用不可变状态模式。

**文件位置**: `lib/core/providers/connection_provider.dart`

**职责：**
- 监听网络状态变化
- 智能选择连接路径 (LAN/Relay)
- 管理连接生命周期
- 通过 Riverpod 提供响应式连接状态

**使用方式：**
```dart
// 监听状态
final connectionState = ref.watch(connectionProvider);
final status = connectionState.status;

// 调用方法
await ref.read(connectionProvider.notifier).connectExplicit();
await ref.read(connectionProvider.notifier).checkConnection();
```

**状态机：**
```
                    ┌──────────────┐
                    │ disconnected │
                    └──────┬───────┘
                           │ checkConnection()
                           ▼
                    ┌──────────────┐
                    │  connecting  │
                    └──────┬───────┘
                           │
              ┌────────────┴────────────┐
              │                         │
              ▼                         ▼
       ┌─────────────┐          ┌─────────────┐
       │ connectedLan │          │connectedRelay│
       └─────────────┘          └─────────────┘
```

**连接优先级：**
1. 显式指定 IP (登录场景)
2. 缓存的已知 IP 直连
3. mDNS 设备发现
4. P2P 中继连接

### 2. NasBridge (原生桥接)

Flutter 与 Go Mobile 库的桥接层。

**功能：**
- `startHost()` - 启动 libp2p 节点，生成 PeerID
- `startProxy(port)` - 启动本地 HTTP 代理
- `stopProxy()` - 停止代理
- `connectToRelay(peerId)` - 建立中继连接
- `isConnectedToTarget()` - 检查连接状态

**生命周期：**
```
App启动 → startHost() → [用户登录] → startProxy() → connectToRelay()
                                              ↓
App退出 ← dispose() ← [用户登出] ← stopProxy()
```

### 3. DioFactory (HTTP 客户端)

统一的 HTTP 请求工厂。

**特性：**
- 动态 BaseUrl 切换
- Cookie 管理
- 401 未授权处理
- 连接错误重试

### 4. NasApi (API 接口)

封装所有 NAS 后端 API 调用。

**主要接口：**
- 认证：`login()`, `register()`, `checkSuper()`
- 文件：`getDirs()`, `getFiles()`, `uploadFile()`, `downloadFile()`
- 存储：`getStorageInfo()`

## 数据流

### 登录流程

```
用户输入 → IPLoginPage → ref.read(connectionProvider.notifier).connectExplicit()
                              │
                              ▼
                    _tryDirectLanConnection() 或 _tryRelayConnection()
                              │
                              ▼
                    NasApi.login() → AuthNotifier.loginSuccess() → 刷新文件列表
```

### 网络切换流程

```
网络变化 → connectivity_plus → ConnectionNotifier._handleConnectivityChange()
                                      │
                                      ▼
                              检测网络类型变化 + 认证状态检查
                                      │
                    ┌─────────────────┴─────────────────┐
                    │                                   │
                    ▼                                   ▼
            WiFi (非移动)                          移动网络
                    │                                   │
                    ▼                                   ▼
            尝试 LAN 连接                        直接尝试 Relay
                    │                                   │
                    ▼                                   ▼
            失败则 Relay                         启动 Proxy
```

> **注意**: 未登录时 `_isAuthenticated()` 返回 false，跳过所有自动连接逻辑

## 状态管理

使用 Riverpod 进行状态管理：

```dart
// 认证状态 (Notifier)
final authProvider = NotifierProvider<AuthNotifier, AuthState>(() => AuthNotifier());

// 连接状态 (Notifier) - 2025-12 迁移完成
final connectionProvider = NotifierProvider<ConnectionNotifier, ConnectionState>(() => ConnectionNotifier());

// 401 未授权事件流
final unauthorizedStreamProvider = StreamProvider<void>((ref) => ...);

// 文件传输管理
final transferManagerProvider = NotifierProvider<TransferManager, List<TransferTask>>(...);
```

**Provider 依赖关系：**
```
connectionProvider ──────► authProvider (读取认证状态)
       │
       └──► unauthorizedStreamProvider (401 事件)
                    │
                    └──► authProvider (触发登出)
```

## 安全考虑

1. **Token 存储** - 使用 `flutter_secure_storage` 加密存储
2. **PeerID 密钥** - 由 Go 层生成并安全存储
3. **网络传输** - 中继连接使用 libp2p 加密通道

## 错误处理

```dart
// 连接错误
ConnectionResult.failure(String error)

// API 错误
DioFactory.onUnauthorized → 触发重新登录
DioFactory.onConnectionError → 尝试重连

// 原生层错误
NasBridge 方法返回 Result 对象，包含 success 和 message
```

## 扩展点

1. **新增连接方式** - 在 `_doConnect()` 中添加新的 Phase
2. **新增 API** - 在 `NasApi` 中添加方法
3. **新增功能模块** - 在 `features/` 下创建新目录


## 最近更新 (2024-12)

### 1. App 生命周期管理优化

**文件**: `main.dart`, `connection_service.dart`

**改进内容**:
- 添加后台时间追踪，超过 5 分钟后恢复前台时强制重连
- App 进入后台时暂停自动连接检查，避免不必要的网络操作
- 完善所有生命周期状态处理 (resumed, paused, detached, inactive, hidden)

```dart
// main.dart - AppLifecycleObserver
case AppLifecycleState.resumed:
  ConnectionService().onAppResumed();
  if (wasInBackgroundTooLong) {
    ConnectionService().connectExplicit(); // 强制重连
  }
  
case AppLifecycleState.paused:
  ConnectionService().onAppPaused();
```

### 2. 网络切换智能处理

**文件**: `connection_service.dart`

**改进内容**:
- 修复移动网络 ↔ WiFi 切换时的连接路径重新评估
- 添加 `networkTypeChanged` 标志，强制重新评估最优连接
- 切换到 WiFi 时优先尝试 LAN 连接，而非继续使用中继

```
移动网络 → WiFi 切换:
1. 检测到 networkTypeChanged = true
2. forceReconnect = true
3. 停止当前 Proxy
4. 尝试 LAN 直连 → mDNS 发现 → 回退到 Relay
```

### 3. 后台文件传输 (前台服务)

**新增文件**: `foreground_transfer_service.dart`

**功能**:
- 使用 Android 前台服务保持文件传输在后台继续
- 状态栏通知显示传输进度
- 自动管理服务生命周期（有任务时启动，完成后停止）

**依赖**: `flutter_foreground_task: ^8.12.0`

**权限** (AndroidManifest.xml):
```xml
<uses-permission android:name="android.permission.FOREGROUND_SERVICE" />
<uses-permission android:name="android.permission.FOREGROUND_SERVICE_DATA_SYNC" />
<uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
```

**权限请求策略** (2025-12 更新):
- 通知权限：App 首次启动时请求（`main.dart`），避免在传输时打扰用户
- 电池优化权限：不再请求，减少用户干扰

### 4. 中继上传优化

**文件**: `file_uploader.dart`

**问题**: 中继连接上传大文件时 `connection reset by peer`

**解决方案**: 根据连接类型动态调整上传参数

| 参数 | 局域网模式 | 中继模式 |
|------|-----------|---------|
| 分片大小 | 20MB | 2MB |
| 并发数 | 3 | 1 (串行) |
| 重试次数 | 3 | 5 |

```dart
final isRelay = ConnectionService().status == ConnectionStatus.connectedRelay;
final chunkSize = isRelay ? kChunkSizeRelay : kChunkSizeLan;
final maxConcurrency = isRelay ? kMaxConcurrencyRelay : kMaxConcurrencyLan;
```

### 5. 上传完成自动刷新

**文件**: `file_management_page.dart`, `folder_browser_page.dart`

**改进内容**:
- 监听 `transferManagerProvider` 状态变化
- 检测到上传完成且路径匹配时，自动刷新文件列表

```dart
ref.listen<List<TransferTask>>(transferManagerProvider, (previous, next) {
  // 检测新完成的任务
  if (task.status == TransferStatus.completed && !prevCompleted.contains(task.id)) {
    _refreshDirTree();
    _loadChildren();
  }
});
```

### 6. Go 层性能优化

**文件**: `Nas_GoMobile/node.go`

**改进内容**:
- `sync.Mutex` → `sync.RWMutex`，提升并发读取性能
- 添加 backoff 清除逻辑，解决 `dial backoff` 连接失败问题
- 优化日志输出，减少生产环境 IO 开销

```go
// 清除 backoff 记录，避免 "dial backoff" 错误
if sw, ok := n.h.Network().(interface{ Backoff() interface{ Clear(peer.ID) } }); ok {
    sw.Backoff().Clear(relayInfo.ID)
}
```

## 架构图更新 (2025-12)

```
┌─────────────────────────────────────────────────────────────┐
│                      Flutter UI Layer                        │
│  ┌─────────┐ ┌─────────┐ ┌─────────┐ ┌─────────┐            │
│  │  Auth   │ │  Files  │ │  Home   │ │  User   │  ...       │
│  └────┬────┘ └────┬────┘ └────┬────┘ └────┬────┘            │
└───────┼──────────┼──────────┼──────────┼────────────────────┘
        │          │          │          │
┌───────┴──────────┴──────────┴──────────┴────────────────────┐
│                    Provider Layer (Riverpod)                 │
│  ┌────────────────────┐  ┌──────────────────┐               │
│  │ connectionProvider │  │   authProvider   │               │
│  │ (ConnectionNotifier)│  │  (AuthNotifier)  │               │
│  └─────────┬──────────┘  └────────┬─────────┘               │
│            │                      │                          │
│  ┌─────────┴──────────────────────┴─────────┐               │
│  │      unauthorizedStreamProvider (401)     │               │
│  └───────────────────────────────────────────┘               │
│                                                              │
│  ┌──────────────────┐  ┌───────────────┐                    │
│  │ TransferManager  │  │ FileSelection │                    │
│  └──────────────────┘  └───────────────┘                    │
└───────────────────────────┬─────────────────────────────────┘
                            │
┌───────────────────────────┴─────────────────────────────────┐
│                      Service Layer                           │
│  ┌─────────────────────────────────┐  ┌─────────────────┐   │
│  │ ForegroundTransferService       │  │   DioFactory    │   │
│  │ (后台传输前台服务)                │  │  (HTTP 客户端)   │   │
│  └─────────────────────────────────┘  └─────────────────┘   │
└───────────────────────────┬─────────────────────────────────┘
                            │
┌───────────────────────────┴─────────────────────────────────┐
│                      Bridge Layer                            │
│  ┌─────────────────────────────────────────────────────┐    │
│  │                    NasBridge                         │    │
│  │  (Flutter ↔ Go Mobile / Platform Channel)           │    │
│  └──────────────────────┬──────────────────────────────┘    │
└─────────────────────────┼───────────────────────────────────┘
                          │
┌─────────────────────────┴───────────────────────────────────┐
│                    Native Layer (Go Mobile)                  │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐          │
│  │   GoHost    │  │   Proxy     │  │   libp2p    │          │
│  │ (RWMutex)   │  │ (优化超时)   │  │ (Backoff清除)│          │
│  └─────────────┘  └─────────────┘  └─────────────┘          │
└─────────────────────────────────────────────────────────────┘
```

**关键变更 (2025-12):**
- `ConnectionService` (单例) → `connectionProvider` (Riverpod Notifier)
- 认证状态检查通过 `DioFactory.token` 避免循环依赖
- 401 事件通过 `unauthorizedStreamProvider` 传递给 `authProvider`
