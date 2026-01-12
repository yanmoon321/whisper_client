# 帖子编辑器重构计划

> 创建时间: 2026-01-05
> 状态: 待确认

---

## 一、项目概述

根据最新 UI 设计图，对帖子编辑页面 (`PostEditorPage`) 进行全面重构。主要变化包括：

- 移除大图预览区，改为横向滚动的媒体列表
- 发布按钮从底部移至顶部导航栏
- 新增全屏图片/视频查看器（带封面设置和删除功能）
- 新增混合媒体选择器（图片+视频）
- 话题标签交互优化（深蓝色字体+删除提示）

---

## 二、需求汇总

### 2.1 顶部导航栏 (AppBar)

| 元素 | 说明 |
|------|------|
| 左侧 | 关闭按钮 (X)，点击时若有内容则弹窗询问"是否保存草稿" |
| 右侧 | 发布入口（纸飞机图标 + "发布"文字），无内容时灰色不可点击，满足发布条件的时候才可点击 |

**发布条件**：必须上传至少 1 个图片/视频 **且** 标题不为空

### 2.2 媒体展示区

| 功能 | 说明 |
|------|------|
| 展示形式 | 横向滚动列表，正方形大圆角卡片 |
| 卡片内容 | 图片/视频缩略图；视频需叠加播放图标 |
| 删除按钮 | 每个卡片右上角半透明黑色圆形 X 按钮 |
| 添加按钮 | 列表末尾虚线框 "+" 按钮 |
| 数量限制 | 最多 9 个（图片+视频合计） |
| 点击卡片 | 打开全屏查看器 |
| 空状态 | 无媒体时仅显示 "+" 按钮 |

### 2.3 全屏查看器（新建组件）

| 功能 | 说明 |
|------|------|
| 基础 | 参考 `fullscreen_image_viewer.dart` 新建 |
| 关闭方式 | 支持：顶部关闭按钮、下滑手势、点击外部区域 |
| 底部按钮 | 居中胶囊"设为封面"、删除按钮（胶囊） |
| 左右滑动 | 支持滑动查看其他媒体 |
| 封面逻辑 | 设为封面后，该媒体自动移到列表第一位 |
| 视频封面 | 允许视频作封面，封面图显示播放图标 |

### 2.4 输入区域

| 元素 | 说明 |
|------|------|
| 标题输入 | 提示文案"标题"，字体较大加粗，必填 |
| 正文输入 | 提示文案"此刻的想法..."，支持话题标签 |

### 2.5 话题标签

| 功能 | 说明 |
|------|------|
| 来源 | 后端返回推荐话题列表 |
| 展示样式 | 横向滚动，选中状态有灰色背景 |
| 点击行为 | 将 "#话题 "（后跟空格）插入到正文光标位置 |
| 正文中样式 | 深蓝色字体，不使用胶囊 UI |
| 删除交互 | 1. 第一次删除：删掉空格，光标贴到 #话题 后<br>2. #话题 添加粉色背景色提示<br>3. 再次删除：整体移除 #话题 |
| 编辑 | 话题不可编辑 |

### 2.6 上传文件区

| 元素 | 说明 |
|------|------|
| 按钮样式 | 通栏深色（黑色）圆角按钮，文案"上传文件"居中 |
| 点击行为 | 跳转到 NAS 文件选择器，可选择任意类型文件 |
| 文件列表 | 左侧：文件类型图标<br>中间：文件名 + 文件大小（灰色）<br>右侧：删除按钮 (X) |

### 2.7 底部设置项

| 设置项 | 图标 | 点击行为 | 右侧显示 |
|--------|------|----------|----------|
| 设置兑换积分 | 钻石 | 弹出输入框对话框 | 数值（默认 0） |
| 你在哪儿？ | 定位 | 弹出输入框对话框（暂时手动输入） | 箭头 |
| 公开可见 | 眼睛 | 弹出选项列表 | 箭头 |

**可见性选项**：公开可见、仅好友可见、指定好友可见（占位符）

### 2.8 草稿功能

| 触发条件 | 行为 |
|----------|------|
| 点击关闭按钮时有内容 | 弹窗询问"是否保存草稿" |
| 用户选择"是" | 保存草稿到本地 |
| 下次进入编辑页面 | 自动加载上次保存的草稿 |

---

## 三、组件规划

### 3.1 新建组件

| 组件名 | 路径 | 说明 |
|--------|------|------|
| `EditorMediaList` | `widgets/editor/editor_media_list.dart` | 横向滚动媒体列表（替代旧的 MediaThumbnailList） |
| `EditorMediaCard` | `widgets/editor/editor_media_card.dart` | 单个媒体卡片（正方形，带删除按钮） |
| `EditorMediaViewer` | `widgets/editor/editor_media_viewer.dart` | 编辑器专用全屏查看器（带封面设置、删除） |
| `MixedMediaPicker` | `features/media_picker/pages/mixed_media_picker_page.dart` | 混合媒体选择器（图片+视频） |
| `TopicTextField` | `widgets/editor/topic_text_field.dart` | 支持话题标签样式和删除交互的输入框 |

### 3.2 修改组件

| 组件 | 修改内容 |
|------|----------|
| `PostEditorPage` | 完全重构页面布局和交互逻辑 |
| `PostEditorState` | 添加发布条件判断逻辑 |
| `PostEditorNotifier` | 添加封面移动逻辑、混合选择器支持 |
| `TopicTagBar` | 调整样式，支持选中状态 |

### 3.3 删除组件

| 组件 | 原因 |
|------|------|
| `CoverPreview` | 新设计移除了大图预览区 |

---

## 四、实现步骤

### 阶段一：基础组件开发（预计 2-3 小时）

1. **创建 `EditorMediaCard`**
   - 正方形大圆角卡片
   - 图片/视频缩略图展示
   - 视频播放图标叠加
   - 右上角删除按钮
   - 封面标识（如果是封面）

2. **创建 `EditorMediaList`**
   - 横向滚动列表
   - 集成 EditorMediaCard
   - 末尾添加虚线框 "+" 按钮
   - 点击卡片回调（打开查看器）

3. **创建 `EditorMediaViewer`**
   - 参考 `fullscreen_image_viewer.dart`
   - 全屏展示图片/视频
   - 支持左右滑动切换
   - 底部居中"设为封面"胶囊按钮
   - 底部删除按钮
   - 支持关闭按钮/下滑/点击外部关闭

### 阶段二：选择器开发（预计 1-2 小时）

1. **创建 `MixedMediaPicker`**
   - 参考现有图片选择器结构
   - 移除视频过滤逻辑，同时展示图片和视频
   - 选中样式：右上角显示蓝色小圆，圆内显示选中顺序数字（1, 2, 3...），类似小红书
   - 未选中时右上角显示空心圆
   - 支持最多选择 9 个

### 阶段三：话题输入框开发（预计 2-3 小时）

1. **创建 `TopicTextField`**
   - 基于原生 TextField 实现
   - #话题 显示为深蓝色
   - 删除交互：先删空格 → 粉色背景提示 → 再删整体移除
   - 自定义 TextEditingController 管理话题状态

### 阶段四：页面重构（预计 2-3 小时）

1. **重构 `PostEditorPage`**
   - AppBar：左侧关闭按钮、右侧发布按钮
   - Body：媒体列表 → 标题输入 → 正文输入 → 话题标签栏 → 上传文件按钮 → 文件列表 → 设置项列表
   - 移除底部操作栏

2. **更新 `PostEditorNotifier`**
   - 封面移动逻辑（设为封面后移到第一位）
   - 发布条件判断（至少 1 个媒体 + 标题不为空）
   - 混合选择器数据处理

### 阶段五：清理与测试（预计 1 小时）

1. **删除 `CoverPreview` 组件**

2. **测试所有交互流程**
   - 添加/删除媒体
   - 设置封面
   - 话题插入和删除
   - 草稿保存和加载
   - 发布流程

---

## 五、技术难点

### 5.1 话题删除交互

需要自定义 `TextEditingController` 来追踪话题位置和状态：

- 记录每个话题的起始和结束位置
- 监听光标位置变化
- 判断删除操作是否触发话题高亮/整体删除

### 5.2 封面移动逻辑

当用户设置封面时：

1. 从 `mediaItems` 中找到目标项
2. 将其移动到列表第一位
3. 更新 `coverIndex` 为 0
4. 确保 UI 列表同步刷新

### 5.3 混合选择器

需要修改相册获取逻辑，确保：

- 不过滤掉视频
- 正确识别媒体类型
- 返回统一的数据结构

---

## 六、文件变更清单

### 新建文件

```
lib/features/community/widgets/editor/editor_media_list.dart
lib/features/community/widgets/editor/editor_media_card.dart
lib/features/community/widgets/editor/editor_media_viewer.dart
lib/features/community/widgets/editor/topic_text_field.dart
lib/features/media_picker/pages/mixed_media_picker_page.dart
```

### 修改文件

```
lib/features/community/pages/post_editor_page.dart
lib/features/community/providers/post_editor_provider.dart
lib/features/community/providers/post_editor_state.dart
lib/features/community/widgets/editor/topic_tag_bar.dart
```

### 删除文件

```
lib/features/community/widgets/editor/cover_preview.dart
```

---

## 七、确认清单

请确认以下内容是否正确：

- [ ] 移除大图预览区，改为横向媒体列表 ✅
- [ ] 发布按钮移至右上角 ✅
- [ ] 新建全屏查看器组件（带封面设置、删除） ✅
- [ ] 新建混合媒体选择器（图片+视频） ✅
- [ ] 话题标签：深蓝色字体 + 特殊删除交互 ✅
- [ ] 上传文件按钮：通栏深色按钮 ✅
- [ ] 底部设置项：积分、位置、可见性 ✅
- [ ] 发布条件：至少 1 个媒体 + 标题必填 ✅
- [ ] 删除 CoverPreview 组件 ✅

---

**请确认此计划是否符合您的预期，确认后我将开始编码实现。**

---

## 八、现有实现自检结果（2026-01-05）

本节用于记录当前代码库对本重构计划的实现情况、自检发现的问题以及后续优化方向，便于后续迭代时统一参考。

### 8.1 实现度概览

- 页面结构基本按设计落地：`PostEditorPage` 已重构，包含顶部 AppBar、横向媒体列表、标题/正文输入、话题栏、上传文件按钮、文件列表及底部设置项。
- 新组件已按规划创建并接入：
  - 媒体列表相关：
    - `lib/features/community/widgets/editor/editor_media_list.dart`
    - `lib/features/community/widgets/editor/editor_media_card.dart`
    - `lib/features/community/widgets/editor/editor_media_viewer.dart`
  - 话题输入相关：
    - `lib/features/community/widgets/editor/topic_text_field.dart`
    - `lib/features/community/widgets/editor/topic_tag_bar.dart`
  - 媒体选择器相关：
    - `lib/features/media_picker/pages/mixed_media_picker_page.dart`
    - `lib/features/media_picker/providers/mixed_media_picker_provider.dart`
- 状态与逻辑扩展：
  - `PostEditorState` 增加了封面索引、光标位置、草稿状态等字段。
  - `PostEditorNotifier` 实现了附件创建、封面移动、草稿保存/加载、话题解析与发帖流程。
- 旧组件清理：
  - `CoverPreview` 已从工程中移除。

### 8.2 与需求不一致的关键问题

1. **发布条件实现不符合需求 2.1/4.2**
   - 需求：发布必须满足“至少 1 个图片/视频 + 标题非空”。
   - 当前实现：`PostEditorState.canPublish` 仅判断 `mediaItems.isNotEmpty && title.trim().isNotEmpty`，未区分媒体类型。
   - 影响：仅上传文档附件（`MediaType.document`）+ 标题也会满足发布条件，与需求不符。

2. **“上传文件”无法选择任意类型文件（需求 2.6 偏差）**
   - 页面通过 `NasFilePickerPage` 实现“上传文件”，但传入的 `fileType` 为 `'document'`：
     - `NasFilePickerPage(fileType: 'document')`
   - `NasFilePickerPage._filterNodes` 只对 `image` / `video` / `all` 做了显式处理，其余值走 `else` 分支，逻辑为“展示图片或视频”。
   - 结果：`'document'` 实际效果等价于 `all`，只能选择图片/视频，无法选择任意类型文件。

3. **混合媒体选择器与附件创建流程在“路径语义”上的不一致**
   - `MixedMediaPickerPage` 从本地相册资产构造 `PostAttachment`：
     - `path` 使用手机本地目录路径（如 `/storage/emulated/0/DCIM/...`）。
     - `fileName` 为本地文件名。
     - `fileType` 为 `'image'` 或 `'video'`。
   - `PostEditorNotifier.addMediaList` 将这些 `path/fileName/fileType` 直接传给后端 `createAttachment` 接口，并尝试通过 NAS API 按 `fullPath` 下载图片以解析宽高。
   - 从现有 NAS 相关代码和接口命名看，`createAttachment.attachments[].path` 更像是“NAS 内部路径”而非“终端本地路径”。
   - 风险：
     - 若后端按 NAS 路径解析，则本地路径会导致创建附件失败或异常。
     - 若后端未严格校验路径，存在客户端可控路径带来的潜在安全风险（需后端接口进一步确认与约束）。

4. **全屏查看器交互与设计不一致   已修复** 
   -- 已修复 
  static const double _dismissThreshold = 0.1; // 屏幕高度的 10% 触发关闭
  static const double _velocityThreshold = 800.0; // 速度阈值
  static const double _startAngleTolerance = 100.0; // 初始方向容忍角度（±60°）
   - 设计要求：
     - 顶部关闭按钮。
     - 左右滑动切换媒体。
     - 下滑手势关闭。
     - 点击外部区域关闭。
   - 当前实现：
     - 使用 `PhotoViewGallery` 实现左右滑动及缩放。
     - 在其上叠加了 `Positioned.fill GestureDetector`，点击任意位置都会触发关闭。
   - 问题：
     - 该透明层会与图片缩放/拖拽/轻点等手势冲突，实际体验上可能几乎无法正常缩放浏览。
     - 未实现“下滑手势关闭”，仅支持按钮/点击关闭。

5. **封面索引在“可视媒体子集”与“全附件列表”之间存在错位风险**
   - 页面渲染媒体时会将 `mediaItems` 过滤为只包含图片/视频的 `visualItems`。
   - 传给 `EditorMediaList`/`EditorMediaViewer` 的 `coverIndex` 仍基于 `PostEditorState.coverIndex`，仅做了简单的“越界则置 0”处理。
   - 一旦 `mediaItems` 中夹杂文档，封面实际位置与显示位置可能不一致，导致“当前封面”标识错误。

6. **`EditorMediaCard` 未实现“封面标识”**
   - 组件已有 `isCover` 入参，但 UI 中未对封面做任何特殊标记（例如角标/边框），与需求 3.1 的“封面标识（如果是封面）”不一致。

7. **话题推荐来源仍为本地常量**
   - 当前 `TopicTagBar` 在 `PostEditorPage` 中直接传入一个固定列表 `['话题', '音乐', '书籍', '旅行', '美食']`。
   - 尚未接入“后端返回推荐话题列表”的接口，属于需求未完全落地。

### 8.3 潜在安全与业务风险

1. **日志中包含敏感信息**
   - `CommunityRepository.createAttachment/createPost` 与 `PostEditorNotifier.addMediaList/publish` 中打印了如下敏感字段：
     - `storage_uuid`
     - `username`
     - 附件的 `path/file_name`
     - `temp_post_id`、`attachment_ids`
   - 若线上环境保留这些日志，存在用户数据、存储结构信息泄露的风险，建议在发布环境关闭或瘦身相关日志。

2. **话题标签解析缺少约束，可能导致标签膨胀**
   - 使用正则 `#(\\S+)` 从内容中提取话题，随后对每个命中执行“查询或创建标签”的逻辑。
   - 当前没有：
     - 长度限制。
     - 数量限制。
     - 去重策略（同一文本多次出现会多次参与逻辑）。
   - 风险：恶意构造长文本或重复 `#xxx` 可能触发大量标签创建请求，造成后端压力与标签库污染。

3. **积分输入缺少范围校验**
   - “设置兑换积分”对话框中直接 `int.tryParse` 后写入状态，允许负数与非常大的正整数。
   - 若后端未进行二次校验，可能出现业务逻辑层面的漏洞（如负积分、超大积分等）。

4. **草稿存储未区分用户**
   - 草稿使用固定 key：`post_editor_draft`。
   - 在同一设备多账号场景下，可能会出现 A 账号看到 B 账号草稿的情况，且草稿中包含标题、正文、附件路径等内容。
   - 建议草稿 key 中包含 username（甚至 storageUuid）以隔离不同用户/空间。

### 8.4 性能与健壮性问题

1. **图片下载与解析策略对内存与耗时不友好**
   - `_downloadAndParseImages` 对每个新增图片附件：
     - 使用 NAS API 下载原图（`thumbnail=false`）。
     - 解码图片获取宽高。
     - 将整张图片的 bytes 存入 `thumbnailData` 字段，用于编辑器预览。
   - 风险：
     - 9 张大图会显著增加内存占用与网络耗时。
     - 若网络较慢或图片分辨率极高，编辑器体验可能明显卡顿。
   - 优化方向：
     - 优先使用选择器（例如 `MixedMediaPicker`）返回的缩略图数据与 width/height。
     - 或改为仅下载缩略图，而不是原图。

2. **`mediaItems` 与 `attachmentIds` 的一致性在并发场景下较脆弱**
   - 当前策略：
     - 添加附件时，先把 `PostAttachment` 直接追加到 `mediaItems` 更新 UI。
     - 然后异步调用 `createAttachment`，成功后将返回的 ids 按追加顺序附加到 `attachmentIds`。
   - 删除附件时，通过索引同步删除 `mediaItems[index]` 与 `attachmentIds[index]`。
   - 问题：
     - 若用户在上传过程中快速添加/删除，或上传失败/重试，`mediaItems` 与 `attachmentIds` 的一一对应关系可能被打乱。
     - 删除时按索引移除 `attachmentIds` 可能导致“多删/少删/错删”，产生残留附件或索引错位。

3. **话题输入框仅覆盖了一部分编辑场景**
   - 当前 `TopicTextField` 的交互逻辑主要针对“单光标 + 退格删除空格”这一路径进行了特殊处理：
     - 第一次删除空格：高亮待删除话题（粉色背景）。
     - 第二次删除：整块删除话题。
   - 对于以下场景尚未充分处理：
     - 选中一段文本后删除。
     - 输入法合成（例如中文输入）带来的批量替换。
     - 光标移动到话题内部编辑/删除。
   - 实际运行中可能出现高亮范围不准确、状态不同步等边界问题，需要在后续迭代中结合更多用例完善。

### 8.5 后续改进建议（概览）

1. 发布条件与 UI 状态：
   - 将 `canPublish` 改为仅统计图片/视频附件。
   - 发布按钮禁用逻辑与错误提示文案保持一致。
2. 文件选择与上传链路：
   - 为“上传文件”新增真正的“任意类型文件选择”能力（可扩展 NAS 文件浏览/本地文件上传能力）。
   - 明确 `PostAttachment.path` 在“编辑器新增媒体”场景下的语义（本地临时？NAS 目标路径？）并与后端接口对齐。
3. 媒体查看与封面逻辑：
   - 优化全屏查看器的手势冲突（透明层、下滑关闭手势）。
   - 在 `EditorMediaCard` 中实现封面标识，并修正封面索引在“全列表 vs 可视子集”间的换算问题。
4. 安全与鲁棒性：
   - 清理或降级敏感日志。
   - 为标签创建、积分设置等业务增加合理的前后端校验。
   - 为草稿存储增加按用户维度的隔离。
