# NAS App

私有 NAS 设备的 Flutter 移动客户端，支持局域网直连和 P2P 中继两种连接方式。

## 功能特性

- 🔐 用户认证（登录/注册）
- 📁 文件管理（浏览、上传、下载）
- 🌐 智能网络连接（LAN 优先，自动切换中继）
- 📱 跨平台支持（Android/iOS）

## 项目结构

```
nas_app/
├── lib/
│   ├── main.dart                 # 应用入口
│   ├── core/                     # 核心模块
│   │   ├── providers/            # 状态管理 (Riverpod)
│   │   ├── router/               # 路由配置 (go_router)
│   │   ├── services/             # 核心服务
│   │   │   ├── connection_service.dart  # 连接管理
│   │   │   ├── nas/              # NAS 相关服务
│   │   │   │   ├── nas_api.dart  # API 接口
│   │   │   │   └── nas_bridge.dart # Go 桥接层
│   │   │   └── network/          # 网络层
│   │   │       └── dio_factory.dart # HTTP 客户端
│   │   ├── theme/                # 主题配置
│   │   └── widgets/              # 通用组件
│   └── features/                 # 功能模块
│       ├── auth/                 # 认证模块
│       ├── files/                # 文件管理
│       ├── home/                 # 首页
│       ├── community/            # 社区
│       ├── message/              # 消息
│       └── usercenter/           # 用户中心
├── docs/                         # 项目文档
└── assets/                       # 静态资源
```

## 技术栈

- **框架**: Flutter 3.x (Dart SDK ^3.9.2)
- **状态管理**: flutter_riverpod
- **路由**: go_router
- **网络**: dio + dio_cookie_manager
- **本地存储**: hive_flutter, flutter_secure_storage
- **设备发现**: nsd (mDNS)
- **网络监听**: connectivity_plus
- **原生桥接**: Go Mobile (libp2p)

## 快速开始

### 环境要求

- Flutter SDK >= 3.9.2
- Android Studio / Xcode
- Go 1.21+ (用于编译 Go Mobile 库)

### 安装依赖

```bash
cd nas_app
flutter pub get
```

### 运行应用

```bash
# Debug 模式
flutter run

# Release 模式
flutter run --release
```

### 编译 Go Mobile 库

参考 `Nas_GoMobile/` 目录下的说明编译 `.aar` 文件。

## 核心架构

### 连接管理

应用支持两种连接方式：

1. **局域网直连 (LAN)** - WiFi 环境下优先使用
   - 通过 mDNS 发现 NAS 设备
   - 直接 TCP 连接，低延迟

2. **P2P 中继 (Relay)** - 移动网络或 LAN 不可达时使用
   - 基于 libp2p 的中继连接
   - 本地 Proxy 代理 HTTP 请求

### 连接状态

```
disconnected → connecting → connectedLan / connectedRelay
```

### 网络切换策略

| 网络变化 | 行为 |
|---------|------|
| WiFi → 移动 | 停止 LAN，启动 Relay |
| 移动 → WiFi | 停止 Relay，尝试 LAN |
| WiFi A → WiFi B | 重新发现 LAN |

详细策略见 [docs/connection_auth_policy.md](docs/connection_auth_policy.md)

## 文档

- [连接与认证策略](docs/connection_auth_policy.md)
- [架构设计](docs/architecture.md)

## 开发指南

### 代码规范

- 使用 `flutter_lints` 进行代码检查
- 中文注释和日志
- 遵循 Flutter 官方代码风格

### 调试日志

关键日志标签：
- `[ConnectionService]` - 连接管理
- `[NasBridge]` - Go 桥接层
- `[Proxy]` - 本地代理

## License

Private - All Rights Reserved
