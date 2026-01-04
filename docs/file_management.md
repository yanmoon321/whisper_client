# 文件管理模块文档

## 概述

文件管理模块是 NAS App 的核心功能模块，负责文件和文件夹的浏览、上传、下载、创建、删除等操作。模块采用三层架构设计，使用 Riverpod 进行状态管理，Freezed 实现不可变状态模型。

## 架构设计

```
┌─────────────────────────────────────────────────────────────┐
│                    Presentation Layer                        │
│  ┌─────────────────┐ ┌─────────────────┐ ┌───────────────┐  │
│  │FileManagementPage│ │FolderBrowserPage│ │FileSearchPage │  │
│  └────────┬────────┘ └────────┬────────┘ └───────┬───────┘  │
│           │                   │                   │          │
│           └───────────────────┼───────────────────┘          │
│                               ↓                              │
│  ┌─────────────────────────────────────────────────────────┐│
│  │              FileBrowserProvider (Riverpod)              ││
│  │              FileBrowserState (Freezed)                  ││
│  └────────────────────────────┬────────────────────────────┘│
└───────────────────────────────┼─────────────────────────────┘
                                ↓
┌───────────────────────────────┴─────────────────────────────┐
│                       Domain Layer                           │
│  ┌─────────────────────────────────────────────────────────┐│
│  │                    FileRepository                        ││
│  │  - getRootNodes()      - getChildNodes()                 ││
│  │  - createFolder()      - deleteNodes()                   ││
│  │  - searchNodes()       - refreshDirTree()                ││
│  └────────────────────────────┬────────────────────────────┘│
└───────────────────────────────┼─────────────────────────────┘
                                ↓
┌───────────────────────────────┴─────────────────────────────┐
│                        Data Layer                            │
│  ┌─────────────────┐  ┌─────────────────┐                   │
│  │    NasBridge    │  │ConnectionProvider│                   │
│  │  (目录树缓存)    │  │   (API 调用)     │                   │
│  └─────────────────┘  └─────────────────┘                   │
└─────────────────────────────────────────────────────────────┘
```

## 目录结构

```
features/files/
├── data/
│   └── repositories/
│       └── file_repository.dart      # 文件数据仓库
├── models/
│   ├── file_node.dart                # 文件节点模型
│   ├── nas_disk_device.dart          # NAS 磁盘设备模型
│   ├── search_history.dart           # 搜索历史模型
│   ├── transfer_task.dart            # 传输任务模型
│   └── transfer_task_adapter.dart    # 传输任务适配器
├── pages/
│   ├── file_management_page.dart     # 文件管理主页面
│   ├── folder_browser_page.dart      # 文件夹浏览页面
│   ├── file_search_page.dart         # 文件搜索页面
│   ├── create_disk_space_page.dart   # 创建存储空间页面
│   ├── creating_storage_page.dart    # 存储空间创建中页面
│   ├── fs_format_page.dart           # 文件系统格式化页面
│   ├── storage_mode_page.dart        # 存储模式选择页面
│   └── transmission_page.dart        # 传输列表页面
├── providers/
│   ├── file_browser_provider.dart    # 文件浏览状态管理器
│   ├── file_browser_state.dart       # 文件浏览状态模型 (Freezed)
│   ├── file_browser_state.freezed.dart # Freezed 生成代码
│   ├── file_selection_provider.dart  # 文件选择状态 Provider
│   └── transfer_manager.dart         # 传输任务管理器
├── services/
│   └── file_uploader.dart            # 文件上传服务
├── utils/
│   ├── file_format_utils.dart        # 文件格式化工具
│   └── file_upload_helper.dart       # 文件上传辅助工具
└── widgets/
    ├── browser/
    │   ├── file_grid.dart            # 网格视图组件
    │   ├── file_list.dart            # 列表视图组件
    │   ├── file_toolbar.dart         # 文件工具栏
    │   └── folder_icon_painter.dart  # 文件夹图标绘制器 (单例)
    ├── dialogs/
    │   ├── connect_nas_dialog.dart   # 连接 NAS 对话框
    │   ├── create_folder_sheet.dart  # 创建文件夹底部弹窗
    │   ├── create_storage_prompt_dialog.dart # 创建存储提示对话框
    │   ├── file_detail_sheet.dart    # 文件详情底部弹窗
    │   ├── file_more_menu.dart       # 文件更多菜单
    │   └── location_permission_dialog.dart # 定位权限对话框
    ├── file_management/
    │   ├── file_control_bar.dart     # 文件控制栏 (排序/视图切换)
    │   ├── file_header_actions.dart  # 头部操作按钮
    │   ├── file_search_bar.dart      # 搜索栏 (假搜索框)
    │   ├── quick_actions_bar.dart    # 快捷操作栏
    │   ├── selection_bottom_bar.dart # 选择模式底部操作栏
    │   └── selection_top_bar.dart    # 选择模式顶部栏
    └── transmission/
        ├── upload_task_item.dart     # 上传任务项组件
        └── upload_task_list.dart     # 上传任务列表组件
```

## 核心组件

### 1. FileNode (文件节点模型)

文件和文件夹的统一数据模型。

**文件位置**: `models/file_node.dart`

```dart
class FileNode {
  final int nodeid;           // 节点 ID（整数，对应后端 nodeid）
  final String id;            // 字符串 ID（兼容性）
  final String name;          // 文件/文件夹名称
  final String path;          // 绝对路径
  final bool isDirectory;     // 是否为文件夹
  final String? parentId;     // 父节点 ID
  final int? sizeBytes;       // 文件大小（字节）
  final DateTime? createdAt;  // 创建时间
  final DateTime? modifiedAt; // 修改时间
  final String? mimeType;     // MIME 类型
  final String? extension;    // 文件扩展名
  final FileType type;        // 文件类型枚举
  final DocumentKind? documentKind; // 文档子类型
}
```

**文件类型枚举**:
```dart
enum FileType {
  folder,   // 文件夹
  image,    // 图片
  video,    // 视频
  audio,    // 音频
  document, // 文档
  archive,  // 压缩包
  code,     // 代码文件
  text,     // 文本文件
  other,    // 其他
}
```

**便捷构造方法**:
- `FileNode.folder(...)` - 创建文件夹节点
- `FileNode.file(...)` - 创建文件节点（自动推断类型）

### 2. FileBrowserState (状态模型)

使用 Freezed 定义的不可变状态类。

**文件位置**: `providers/file_browser_state.dart`

```dart
@freezed
abstract class FileBrowserState with _$FileBrowserState {
  const factory FileBrowserState({
    @Default([]) List<FileNode> nodes,        // 当前目录的文件节点列表
    @Default(true) bool isLoading,            // 是否正在加载
    @Default(false) bool isSelectionMode,     // 是否处于选择模式
    @Default({}) Set<int> selectedIds,        // 已选中的节点 ID 集合
    @Default(true) bool isGridMode,           // 是否为网格视图模式
    @Default('/') String currentPath,         // 当前路径
    @Default(0) int currentParentId,          // 当前父节点 ID
    String? errorMessage,                     // 错误信息
  }) = _FileBrowserState;
}
```

### 3. FileBrowserProvider (状态管理器)

统一管理文件浏览的所有状态。

**文件位置**: `providers/file_browser_provider.dart`

```dart
final fileBrowserProvider = NotifierProvider<FileBrowserNotifier, FileBrowserState>(...);

class FileBrowserNotifier extends Notifier<FileBrowserState> {
  // 加载节点
  Future<void> loadNodes({int parentId = 0, String path = '/'});
  
  // 选择模式
  void enterSelectionMode([FileNode? initialNode]);
  void exitSelectionMode();
  void toggleSelection(FileNode node);
  void selectAll();
  void deselectAll();
  
  // 视图模式
  void toggleViewMode();
  void setViewMode(bool isGridMode);
  
  // 文件操作
  Future<bool> deleteSelected();
  Future<bool> createFolder({...});
  Future<bool> refreshDirTree({String? username});
  
  // 辅助方法
  bool isSelected(FileNode node);
  List<FileNode> getSelectedNodes();
  void updateNodes(List<FileNode> nodes);
  void setLoading(bool isLoading);
  void setError(String? errorMessage);
}
```

**使用示例**:
```dart
// 监听状态
final state = ref.watch(fileBrowserProvider);
final nodes = state.nodes;
final isLoading = state.isLoading;

// 调用方法
await ref.read(fileBrowserProvider.notifier).loadNodes(parentId: 0);
ref.read(fileBrowserProvider.notifier).enterSelectionMode(node);
await ref.read(fileBrowserProvider.notifier).deleteSelected();
```

### 4. FileRepository (数据仓库)

负责文件操作的数据访问层，与 UI 组件解耦。

**文件位置**: `data/repositories/file_repository.dart`

```dart
final fileRepositoryProvider = Provider<FileRepository>((ref) => FileRepository(ref));

class FileRepository {
  // 获取节点
  List<FileNode> getRootNodes();
  List<FileNode> getChildNodes(int parentId);
  List<FileNode> getChildNodesByPath(String path);
  FileNode? getNodeById(int nodeId);
  
  // 文件操作
  Future<bool> createFolder({
    required String dirname,
    required String storagename,
    required String uuid,
    required int parentid,
    String? username,
  });
  Future<bool> deleteNodes(List<int> nodeIds);
  
  // 搜索
  List<FileNode> searchNodes(String keyword);      // 智能排序搜索
  List<FileNode> searchNodesSimple(String keyword); // 简单搜索
  
  // 刷新
  Future<bool> refreshDirTree({String? username});
  
  // 存储卷
  List<Map<String, dynamic>> getStorageVolumes();
}
```

**搜索排序规则**:
1. 名称以关键词开头 > 名称包含关键词
2. 文件夹 > 文件
3. 按名称字母排序

### 5. FileFormatUtils (格式化工具)

提供文件大小、日期格式化和文件图标获取功能。

**文件位置**: `utils/file_format_utils.dart`

```dart
class FileFormatUtils {
  // 格式化字节数为人类可读的大小字符串
  // 例如: 1536 -> "1.5 KB", 1073741824 -> "1 GB"
  static String formatBytes(int? bytes);
  
  // 格式化日期时间
  // 例如: DateTime(2024, 1, 15, 14, 30) -> "2024.01.15 14:30"
  static String formatDate(DateTime? dt);
  
  // 根据文件名获取对应的图标和颜色
  // 使用缓存避免重复计算
  static (IconData, Color) getFileIcon(String fileName);
  
  // 清除图标缓存
  static void clearIconCache();
}
```

## 页面说明

### FileManagementPage (文件管理主页面)

文件管理的入口页面，显示根目录文件列表。

**主要功能**:
- 显示根目录文件/文件夹列表
- 支持网格/列表视图切换
- 支持多选模式（长按进入）
- 支持文件上传、创建文件夹
- 支持文件删除
- 监听连接状态变化自动刷新
- 监听上传完成自动刷新

**关键监听**:
```dart
// 监听连接状态变化
ref.listen<ConnectionState>(connectionProvider, _onConnectionStatusChanged);

// 监听上传任务完成
ref.listen<List<TransferTask>>(transferManagerProvider, (previous, next) {
  // 检测新完成的任务，自动刷新文件列表
});
```

### FolderBrowserPage (文件夹浏览页面)

进入子文件夹后的浏览页面，支持面包屑导航。

**主要功能**:
- 显示子目录文件/文件夹列表
- 面包屑导航（可点击返回上级）
- PageView 实现页面历史栈（类似轮播图滑动）
- 支持多选模式
- 支持文件上传、创建文件夹
- 与主页面共享视图模式状态

**页面历史栈**:
```dart
class _FolderPageData {
  final String path;
  final List<FileNode> nodes;
  final bool loading;
  final int folderId;
}

final List<_FolderPageData> _pageHistory = [];
```

### FileSearchPage (文件搜索页面)

独立的搜索页面，点击主页面搜索框跳转。

**主要功能**:
- 自动聚焦键盘
- 实时搜索（调用 FileRepository.searchNodes）
- 显示搜索历史
- 搜索结果显示文件路径
- 点击结果导航到文件位置

**设计说明**:
采用"假搜索框"模式，点击主页面搜索框时不直接弹出键盘，而是跳转到独立搜索页面。这样可以避免键盘弹出时的卡顿问题，提升用户体验。

## 组件说明

### FileGrid / FileList (文件视图组件)

文件的网格和列表展示组件。

**共同属性**:
```dart
final List<FileNode> files;
final Function(FileNode) onOpen;
final bool isSelectionMode;
final Set<int> selectedIds;
final Function(FileNode) onSelectionChanged;
final VoidCallback onSelectionModeExit;
final Function(FileNode) onLongPress;
final Function(FileNode) onMoreTap;
```

### FolderIconPainter (文件夹图标绘制器)

使用 CustomPainter 绘制文件夹图标，采用单例模式避免重复创建。

```dart
class FolderIconPainter extends CustomPainter {
  static final FolderIconPainter instance = FolderIconPainter._();
  FolderIconPainter._();
  
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
```

### SelectionTopBar / SelectionBottomBar (选择模式操作栏)

选择模式下的顶部和底部操作栏。

**顶部栏功能**: 取消选择、全选、显示选中数量
**底部栏功能**: 删除、复制、移动、下载、更多

### FileMoreMenu (文件更多菜单)

文件/文件夹的操作菜单。

```dart
static Future<void> show(
  BuildContext context,
  FileNode node, {
  VoidCallback? onDetails,
  VoidCallback? onRename,
  VoidCallback? onCopy,
  VoidCallback? onMove,
  VoidCallback? onDelete,
});
```

## 数据流

### 文件列表加载流程

```
用户进入页面
      ↓
FileBrowserProvider.loadNodes(parentId, path)
      ↓
FileRepository.getRootNodes() / getChildNodes()
      ↓
从 NasBridge.dirTree 获取缓存数据
      ↓
映射为 FileNode 列表
      ↓
更新 FileBrowserState.nodes
      ↓
UI 自动刷新
```

### 文件删除流程

```
用户选择文件 → 点击删除
      ↓
显示确认对话框
      ↓
FileBrowserProvider.deleteSelected()
      ↓
FileRepository.deleteNodes(nodeIds)
      ↓
调用 API 删除 → 刷新目录树缓存
      ↓
退出选择模式 → 重新加载节点
      ↓
UI 自动刷新
```

### 文件上传流程

```
用户点击上传 → 选择文件
      ↓
FileUploadHelper.pickAndUpload()
      ↓
创建 TransferTask → 添加到 TransferManager
      ↓
FileUploader 执行分片上传
      ↓
上传完成 → TransferTask.status = completed
      ↓
页面监听 transferManagerProvider
      ↓
检测到完成 → 刷新目录树
```

## 状态管理

### Provider 依赖关系

```
fileBrowserProvider
      │
      ├──► fileRepositoryProvider (数据访问)
      │         │
      │         └──► connectionProvider (API 调用)
      │
      └──► fileSelectionProvider (选择状态同步)

transferManagerProvider (传输任务管理)
      │
      └──► 页面监听上传完成事件
```

### 选择模式状态同步

`FileBrowserProvider` 管理选择模式状态，同时同步更新 `fileSelectionProvider`，以便 `MainTabPage` 根据选择模式显示/隐藏底部导航栏。

```dart
void enterSelectionMode([FileNode? initialNode]) {
  state = state.copyWith(isSelectionMode: true, selectedIds: {...});
  // 同步更新全局选择状态
  ref.read(fileSelectionProvider.notifier).set(true);
}

void exitSelectionMode() {
  state = state.copyWith(isSelectionMode: false, selectedIds: {});
  ref.read(fileSelectionProvider.notifier).set(false);
}
```

## 性能优化

### 已实现的优化

1. **Freezed 不可变状态**: 使用 `@freezed` 注解生成不可变状态类，配合 Riverpod 实现高效的状态更新
2. **FolderIconPainter 单例**: 文件夹图标绘制器使用单例模式，避免重复创建
3. **文件图标缓存**: `FileFormatUtils.getFileIcon()` 使用缓存映射，避免重复计算
4. **假搜索框模式**: 点击搜索框跳转独立页面，避免键盘弹出卡顿
5. **PopScope 替代 WillPopScope**: 使用新的 `PopScope` API 处理返回事件

### 待优化项

1. **RepaintBoundary**: 在 FileGrid/FileList 项外层添加 RepaintBoundary 隔离重绘
2. **withValues 替代 withOpacity**: 使用新的 `withValues` API 替代已废弃的 `withOpacity`
3. **debugPrint 替代 print**: 使用 `debugPrint` 配合字符串插值替代 `print`

## 依赖说明

### 核心依赖

```yaml
dependencies:
  flutter_riverpod: ^2.x.x      # 状态管理
  freezed_annotation: ^2.4.1    # Freezed 注解

dev_dependencies:
  freezed: ^2.4.6               # Freezed 代码生成
  build_runner: ^2.4.8          # 代码生成工具
```

### 生成 Freezed 代码

```bash
dart run build_runner build --delete-conflicting-outputs
```

## 扩展指南

### 添加新的文件操作

1. 在 `FileRepository` 中添加数据访问方法
2. 在 `FileBrowserNotifier` 中添加状态管理方法
3. 在页面中调用 Provider 方法

### 添加新的文件类型支持

1. 在 `FileType` 枚举中添加新类型
2. 在 `file_node.dart` 的 `_classify` 方法中添加分类逻辑
3. 在 `FileFormatUtils._extensionIconMap` 中添加图标映射

### 添加新的视图模式

1. 创建新的视图组件（参考 FileGrid/FileList）
2. 在 `FileBrowserState` 中扩展视图模式状态
3. 在页面中根据状态切换视图组件


## 传输管理

### TransferTask (传输任务模型)

表示一个文件传输任务（上传或下载）。

**文件位置**: `models/transfer_task.dart`

```dart
enum TransferType { upload, download }

enum TransferStatus {
  pending,    // 等待中
  uploading,  // 上传中 (或下载中)
  completed,  // 已完成
  failed,     // 失败
  paused,     // 已暂停
}

class TransferTask {
  final String id;              // 任务 ID
  final TransferType type;      // 传输类型
  final String filePath;        // 源文件路径
  final String targetPath;      // 目标路径
  final String fileName;        // 文件名
  final int fileSize;           // 文件大小
  final DateTime createdAt;     // 创建时间
  final String storageName;     // 存储空间名称
  
  // 可变状态
  TransferStatus status;        // 传输状态
  double progress;              // 进度 (0.0 - 1.0)
  String speed;                 // 传输速度
  String message;               // 状态消息
  int completedChunks;          // 已完成分片数
  int totalChunks;              // 总分片数
}
```

### TransferManager (传输任务管理器)

管理所有文件传输任务，支持持久化存储。

**文件位置**: `providers/transfer_manager.dart`

```dart
final transferManagerProvider = NotifierProvider<TransferManager, List<TransferTask>>(...);

class TransferManager extends Notifier<List<TransferTask>> {
  // 开始上传任务
  Future<void> startUpload({
    required String filePath,
    required String targetPath,
    required String storageUuid,
    required String storageName,
    required String username,
    required int parentId,
  });
  
  // 取消任务
  void cancelTask(String taskId);
  
  // 重试任务
  Future<void> retryTask(String taskId);
  
  // 清除已完成任务
  Future<void> clearCompleted();
  
  // 刷新存储（切换用户/设备后调用）
  Future<void> refreshStorage(String username);
}
```

**持久化存储**:
- 使用 Hive 进行本地持久化
- Box 名称格式: `transfer_tasks_{nas_peer_id}_{username}`
- 应用重启后自动恢复任务状态（uploading → paused）

**前台服务集成**:
- 上传任务启动时启动前台服务
- 更新通知栏显示传输进度
- 任务完成/取消时停止前台服务

### FileUploader (文件上传器)

负责将本地文件分片上传到 NAS 服务器。

**文件位置**: `services/file_uploader.dart`

**上传流程**:
```
1. 预检查 (precheck)
   - 检查存储空间是否足够
   - 检查文件名是否已存在
   
2. 计算文件哈希 (SHA256)
   - 使用 Isolate 异步计算，避免阻塞 UI
   
3. 初始化上传会话 (init)
   - 获取服务端分配的 fileId
   
4. 分片上传 (chunk upload)
   - 滑动窗口并发上传
   - 支持失败重试
   
5. 完成上传 (complete)
   - 通知服务端合并分片
```

**连接模式自适应**:

| 参数 | 局域网模式 | 中继模式 |
|------|-----------|---------|
| 分片大小 | 20MB | 2MB |
| 并发数 | 3 | 1 (串行) |
| 重试次数 | 3 | 5 |

```dart
// 根据连接类型选择参数
final isRelay = getConnectionStatus() == ConnectionStatus.connectedRelay;
final chunkSize = isRelay ? kChunkSizeRelay : kChunkSizeLan;
final maxConcurrency = isRelay ? kMaxConcurrencyRelay : kMaxConcurrencyLan;
```

**错误处理**:
- 网络中断时等待 5 秒后重试
- 超过最大重试次数后标记任务失败
- 用户取消时优雅终止上传

### FileUploadHelper (上传辅助工具)

封装文件选择和上传的完整流程。

**文件位置**: `utils/file_upload_helper.dart`

```dart
class FileUploadHelper {
  static Future<void> pickAndUpload({
    required BuildContext context,
    required WidgetRef ref,
    required String currentPath,
    required String storageUuid,
    required String storageName,
    required String username,
    required int parentId,
  });
}
```

**使用示例**:
```dart
await FileUploadHelper.pickAndUpload(
  context: context,
  ref: ref,
  currentPath: '/Documents',
  storageUuid: 'storage-uuid-123',
  storageName: 'MyStorage',
  username: 'admin',
  parentId: 42,
);
```

## 搜索功能

### SearchHistory (搜索历史模型)

管理用户的搜索历史记录。

**文件位置**: `models/search_history.dart`

```dart
class SearchHistory {
  final List<String> keywords;
  final int maxItems;
  
  void add(String keyword);
  void remove(String keyword);
  void clear();
  Future<void> save();
  static Future<SearchHistory> load();
}
```

**持久化**: 使用 SharedPreferences 存储

### 搜索流程

```
用户输入关键词
      ↓
FileRepository.searchNodes(keyword)
      ↓
遍历 NasBridge.dirTree 匹配文件名
      ↓
智能排序结果
      ↓
返回 List<FileNode>
      ↓
UI 显示搜索结果（包含文件路径）
```

## 常见问题

### Q: 为什么使用"假搜索框"模式？

A: 直接在主页面弹出键盘会导致页面重新布局，造成明显的卡顿感。使用独立搜索页面可以：
- 避免键盘弹出时的布局抖动
- 提供更好的搜索体验（全屏搜索界面）
- 支持搜索历史展示

### Q: FileBrowserProvider 和 FolderBrowserPage 的状态管理有什么区别？

A: 
- `FileBrowserProvider` 管理全局文件浏览状态，主要用于 `FileManagementPage`
- `FolderBrowserPage` 使用本地状态管理选择模式，但视图模式与全局同步
- 这样设计是因为 `FolderBrowserPage` 有自己的页面历史栈，需要独立管理节点列表

### Q: 为什么传输任务需要持久化？

A: 
- 应用被系统杀死后可以恢复任务状态
- 支持跨会话查看传输历史
- 按用户和设备隔离存储，支持多账号

### Q: 如何处理大文件上传？

A: 
- 使用分片上传，避免内存溢出
- 滑动窗口并发，提高上传效率
- 中继模式下自动降低分片大小和并发数
- 支持断点续传（通过 fileId 恢复）

## 相关文档

- [架构设计](./architecture.md) - 整体架构说明
- [连接认证策略](./connection_auth_policy.md) - 连接和认证相关
