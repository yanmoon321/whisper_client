# Android 存储权限方案

## 当前配置

- **targetSdk**: 29
- **requestLegacyExternalStorage**: true
- **权限获取方式**: 三级降级策略

## 可选的权限管理方式

### 1. Storage 权限（阿里云盘方式）

```dart
Permission.storage.request()
```

| 优点 | 缺点 |
|------|------|
| 弹窗授权，体验好 | 仅 targetSdk ≤ 29 有效 |
| 一键授权全盘访问 | 高版本 SDK 直接返回 denied |
| 用户操作简单 | 部分应用商店可能要求更高 SDK |

### 2. 媒体权限（Android 13+ 细分权限）

```dart
[Permission.photos, Permission.videos, Permission.audio].request()
```

| 优点 | 缺点 |
|------|------|
| 符合新版 Android 规范 | 只能访问媒体文件 |
| 弹窗授权 | 无法访问 zip/txt 等非媒体文件 |
| Google Play 友好 | Android 14 可能只授权部分照片 |

### 3. MANAGE_EXTERNAL_STORAGE（百度网盘方式）

```dart
Permission.manageExternalStorage.request()
```

| 优点 | 缺点 |
|------|------|
| 全盘访问所有文件 | 跳转设置页，体验差 |
| 不受 SDK 版本限制 | Google Play 政策敏感 |
| 包括非媒体文件 | 部分国产 ROM 可能不显示开关 |

### 4. SAF（Storage Access Framework）

```dart
// 使用 file_picker 等库调用系统文档选择器
```

| 优点 | 缺点 |
|------|------|
| 最合规，Google Play 推荐 | 需要用户选择目录 |
| 跨版本稳定 | 无法自定义 UI |
| 无需特殊权限 | 代码需走 DocumentFile/URI 体系 |

## 当前实现：三级降级策略

```dart
// 1. 先尝试 storage 权限（弹窗体验好）
final storageStatus = await Permission.storage.request();
if (storageStatus.isGranted) return true;

// 2. 尝试媒体权限（Android 13+）
final mediaResults = await [
  Permission.photos,
  Permission.videos,
  Permission.audio,
].request();
if (mediaResults.values.any((s) => s.isGranted)) return true;

// 3. 最后请求 manageExternalStorage（跳设置页兜底）
final manageStatus = await Permission.manageExternalStorage.request();
return manageStatus.isGranted;
```

## Android SDK 版本变化

| SDK | Android 版本 | 存储权限相关变化 |
|-----|-------------|-----------------|
| 29 | Android 10 | 引入分区存储，可用 `requestLegacyExternalStorage` 绕过 |
| 30 | Android 11 | 分区存储强制执行，`requestLegacyExternalStorage` 失效 |
| 31 | Android 12 | 蓝牙权限细分、大致位置权限 |
| 32 | Android 12L | 大屏适配，无重大权限变化 |
| 33 | Android 13 | 媒体权限细分为 photos/videos/audio |
| 34 | Android 14 | 部分媒体访问（用户可只授权部分照片）、前台服务类型必须声明 |

## 为什么选择 targetSdk 29

1. **用户体验最好**：`Permission.storage.request()` 会弹窗，类似阿里云盘
2. **全盘访问**：配合 `requestLegacyExternalStorage=true` 可访问所有文件
3. **国内应用商店兼容**：不上 Google Play，对 SDK 版本要求不严格
4. **降级兜底**：即使 storage 失败，还有媒体权限和 manageExternalStorage 兜底

## 相关文件

- `android/app/build.gradle.kts` - targetSdk 配置
- `android/app/src/main/AndroidManifest.xml` - requestLegacyExternalStorage 配置
- `lib/features/files/pages/file_management_page.dart` - 权限请求逻辑
