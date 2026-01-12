# 文件管理图片缓存系统技术设计文档

## 更新摘要

- 启动初始化
  - 新增文件管理缓存初始化入口并在应用启动接入，确保服务可用：[file_store_provider.dart](file:///D:/flutterworkspace/whisper_client/lib/core/services/image/store/file_store_provider.dart)、[main.dart](file:///D:/flutterworkspace/whisper_client/lib/main.dart#L80-L81)
- 缓存键与下载路径
  - 统一采用 uuid/username/目录路径/file_uuid_name 作为缓存键与下载 key，缩略图与原图一致：[file_cached_image.dart](file:///D:/flutterworkspace/whisper_client/lib/features/files/widgets/common/file_cached_image.dart#L63-L73)、[file_fullscreen_image_viewer.dart](file:///D:/flutterworkspace/whisper_client/lib/features/files/widgets/detail/file_fullscreen_image_viewer.dart#L237-L245)
  - 优先使用 downloadByKey；当缺少 uuid/username 时回退到 downloadNormalFile，path=/目录路径/file_uuid_name：[file_cached_image.dart](file:///D:/flutterworkspace/whisper_client/lib/features/files/widgets/common/file_cached_image.dart#L112-L117)、[nas_api.dart](file:///D:/flutterworkspace/whisper_client/lib/core/services/nas/nas_api.dart#L983-L993)
- 列表/网格集成
  - FileList 与 FileGrid 对图片类型使用 FileCachedImage 展示真实缩略图：[file_list.dart](file:///D:/flutterworkspace/whisper_client/lib/features/files/widgets/browser/file_list.dart#L148-L161)、[file_grid.dart](file:///D:/flutterworkspace/whisper_client/lib/features/files/widgets/browser/file_grid.dart#L169-L172)
- 全屏查看器体验
  - **无闪烁切换**：使用单一 `Image.memory` 组件 + `gaplessPlayback: true` 实现缩略图到原图的无感切换，原图解码完成前保持显示缩略图，避免空白闪烁：[file_fullscreen_image_viewer.dart](file:///D:/flutterworkspace/whisper_client/lib/features/files/widgets/detail/file_fullscreen_image_viewer.dart#L280-L295)
  - 移除整页点击关闭遮罩避免拦截按钮
- 隔离与可维护性
  - 文件管理图片缓存完全独立于社区缓存，使用独立 Drift 索引与磁盘目录，避免互相干扰：[drift_file_cache_metadata_store.dart](file:///D:/flutterworkspace/whisper_client/lib/core/services/image/store/drift/drift_file_cache_metadata_store.dart)
- 校验
  - 静态检查通过；下载日志符合新路径规则（uuid/username/目录路径/file_uuid_name）

## 1. 概述

本系统旨在为文件管理模块提供一套独立、可控的图片缓存解决方案，支持缩略图和原图双缓存策略，与社区图片缓存完全隔离，确保资源互不干扰。

## 2. 核心架构

### 2.1 架构图

```
UI Layer:
  FileGrid / FileList
      |
      v
  FileCachedImage (Thumbnail)
      |
      v
  FileFullscreenImageViewer (Original/Thumbnail)

Service Layer:
  FileImageCacheService (Singleton)
      |
      +--> MemoryLruCache (Memory)
      |
      +--> FileCacheManager (Disk)
              |
              +--> DriftFileCacheMetadataStore (SQLite Metadata)
              |
              +--> File System (file_image_cache_v1/)
```

### 2.2 核心组件

1.  **FileImageCacheConfig**: 配置类，定义内存/磁盘上限、缩略图与原图的 TTL。
2.  **FileImageCacheService**: 核心服务，协调内存、磁盘缓存和网络下载。
3.  **DriftFileCacheMetadataStore**: 基于 SQLite 的元数据存储，管理缓存索引、LRU 淘汰和过期检查。
4.  **FileCachedImage**: UI 组件，封装了缓存加载逻辑，自动处理占位符和错误状态。
5.  **FileFullscreenImageViewer**: 全屏查看器，支持从缩略图平滑过渡到原图，并提供"查看原图"功能。

## 3. 详细设计

### 3.1 缓存策略

*   **Key 设计**: `{storageUuid}/{fullPathWithoutLeadingSlash}:{isThumbnail}`
    *   缩略图后缀: `:true`
    *   原图后缀: `:false`
*   **分层缓存**:
    1.  **内存缓存 (L1)**: LRU 策略，限制总字节数（默认 32MB）。
    2.  **磁盘缓存 (L2)**: 持久化文件，LRU 淘汰（默认 200MB），配合 TTL 过期。
    3.  **网络层**: 仅在缓存未命中时下载。
*   **Stale-while-revalidate**: 读取磁盘缓存时若发现过期，先返回旧数据，同时后台触发刷新。

### 3.2 存储设计

*   **数据库**: `AppSupportDir/databases/file_image_cache.db`
    *   表名: `file_cache_entries`
    *   字段: `cacheKey`, `sizeBytes`, `createdAtMillis`, `lastAccessedAtMillis`, `isThumbnail`, `fileName`
*   **文件目录**: `AppCacheDir/file_image_cache_v{version}`
    *   文件名: Key 的 MD5 哈希。

### 3.3 接口设计 (FileImageCacheService)

*   `initializeShared({required CacheMetadataStore store})`: 初始化服务。
*   `getFromMemoryCacheSync(String fileKey, {bool thumbnail})`: 同步获取内存缓存。
*   `getOrDownload(String fileKey, {required bool thumbnail, required Future<List<int>?> Function() downloader})`: 核心获取方法。
*   `clear()`: 清空所有缓存。

## 4. UI 集成

### 4.1 列表/网格视图

在 `FileGrid` 和 `FileList` 中，通过判断 `FileNode.type == FileType.image`，使用 `FileCachedImage` 组件替换默认图标。

```dart
FileCachedImage(
  file: item,
  thumbnail: true,
  placeholder: _buildDefaultIcon(),
  // ...
)
```

### 4.2 全屏查看器

`FileFullscreenImageViewer` 支持：
1.  **初始加载**: 优先尝试加载原图缓存（不下载）。
2.  **回退机制**: 若无原图缓存，加载缩略图（若无则下载缩略图）。
3.  **查看原图**: 提供按钮，点击后下载原图并缓存，更新 UI 显示。
4.  **无闪烁切换**: 使用单一 `Image.memory` 组件 + `gaplessPlayback: true`，原图下载完成后直接替换数据源，Flutter 会在新图片完全解码后才切换显示，中间不会有空白帧。

```dart
// 核心实现：单一数据源 + gaplessPlayback
Image.memory(
  _displayData!,  // 缩略图或原图，直接替换
  fit: BoxFit.contain,
  filterQuality: FilterQuality.high,
  gaplessPlayback: true,  // 关键：新图片解码完成前保持显示旧图片
)
```

## 5. 初始化流程

在 `main.dart` 的启动流程中，通过 `store_provider.dart` 的 `initializeCacheStore` 方法统一初始化：

1.  初始化社区图片缓存 (`ImageCacheService`)。
2.  初始化文件管理图片缓存 (`FileImageCacheService`)。

## 6. 未来扩展

*   **预取策略**: 在文件列表滑动时预取下一屏图片的缩略图。
*   **网络适配**: 根据 LAN/Relay 模式动态调整缓存配置（如 TTL 和并发数）。
