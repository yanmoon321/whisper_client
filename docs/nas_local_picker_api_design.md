# NAS/本地 通用选择器 API 设计草案

> 创建时间：2026-01-06  
> 背景：帖子编辑器需要在“NAS 来源”与“手机本地来源”之间切换选择；但当前后端未支持“手机本地选择 → 创建帖子附件”的链路，因此本地 Tab 暂仅展示，确认按钮始终禁用。

---

## 1. 目标与约束

### 1.1 目标

- 提供一个统一的“来源切换选择器”，支持顶部 Tab 在 **NAS** 与 **本地** 之间切换。
- 该选择器可复用于两个入口：
  - **上传图片**：允许选择图片/视频（区分 NAS/本地）。
  - **上传文件**：允许选择任意类型（图片/视频/文档等，不做限制；区分 NAS/本地）。
- 对调用方输出一个“选择结果”，由调用方决定如何消费（发帖编辑器：只接受 NAS 结果；本地结果暂不可确认）。

### 1.2 当前硬约束（必须满足）

- **后端未实现本地媒体/文件的附件创建接口**：
  - 切到“本地”Tab 时，底部确认按钮必须始终为灰色不可点击。
  - 可选：在按钮文案/提示位展示“暂不支持从本地添加”。
- 只有 “NAS” Tab 可以正常选择并确认，返回结果给调用方。

---

## 2. 现有能力可复用点（不强制）

### 2.1 NAS 侧（强复用建议）

- `NasFilePickerPage`（`lib/features/community/pages/nas_file_picker_page.dart`）
  - 已具备：目录浏览、面包屑、网格/列表模式、多选、最大数量限制、确认返回 `List<PostAttachment>`。
  - 需要补齐：文件过滤策略应支持“任意文件”（当前 `fileType == 'all'` 实际只放开图片+视频）。

### 2.2 本地媒体侧（强复用建议）

- `MixedMediaPickerPage` / `mixedMediaPickerProvider`（`lib/features/media_picker/pages/mixed_media_picker_page.dart`）
  - 已具备：相册切换、图片/视频混选、选中序号、分页加载、底部确认栏。
  - 适配点：在通用选择器的“本地”Tab 下，仅复用网格与选择状态，但确认按钮始终禁用（或不渲染该页自带的确认栏，由外层统一渲染）。

### 2.3 本地文件侧（可选复用）

- `LocalFilePickerPage`（`lib/features/local_file_picker/pages/local_file_picker_page.dart`）
  - 已具备：本地目录浏览、多选、权限提示。
  - 与发帖场景差异：现实现以“上传到 NAS”为目标，不以“返回选择结果”为目标；如果未来要支持“本地文件 Tab”，建议抽离为“选择视图”与“上传动作”两层。

---

## 3. 通用选择器对外 API（草案）

选择器应以“一个页面 + 两个 Tab”呈现，并用静态 `show()` 方法返回结果。

### 3.1 类型定义（建议）

```dart
/// 选择器用途：决定“可选内容类型”与默认文案
enum SourcePickerScenario {
  media, // 图片/视频
  file,  // 任意文件（图片/视频/文档等）
}

/// 来源 Tab
enum SourcePickerSource {
  nas,
  local,
}

/// 文件过滤策略（作用于 NAS Tab）
enum NasFileFilterPolicy {
  mediaOnly, // 图片/视频
  anyFile,   // 任意非目录文件
}

/// 选择器配置
class SourcePickerConfig {
  final SourcePickerScenario scenario;

  /// 最大可选数量（上传图片默认 9；上传文件可配置为 10 等）
  final int maxCount;

  /// 进入时已选数量（仅用于“上传图片/媒体”入口，用来计算剩余可选）
  final int alreadySelectedCount;

  /// 默认打开的 Tab（设计可要求默认本地或默认 NAS）
  final SourcePickerSource initialSource;

  /// 本地 Tab 是否允许确认（当前阶段必须为 false）
  final bool localConfirmEnabled;

  /// Tab 文案可配置：例如 “NAS媒体/本地媒体”、“NAS文件/本地文件”
  final String nasTabLabel;
  final String localTabLabel;

  /// NAS 侧过滤策略（mediaOnly/anyFile）
  final NasFileFilterPolicy nasFilterPolicy;

  const SourcePickerConfig({
    required this.scenario,
    required this.maxCount,
    this.alreadySelectedCount = 0,
    this.initialSource = SourcePickerSource.nas,
    this.localConfirmEnabled = false,
    this.nasTabLabel = 'NAS媒体',
    this.localTabLabel = '本地媒体',
    required this.nasFilterPolicy,
  });
}
```

### 3.2 结果类型（建议）

当前发帖编辑器只消费 NAS 选择结果；但为了未来接口开通后可以无缝扩展，建议返回一个带 `source` 的结果，而不是直接返回 `List<PostAttachment>`。

```dart
sealed class SourcePickerResult {
  const SourcePickerResult();
  SourcePickerSource get source;
}

class NasSourcePickerResult extends SourcePickerResult {
  @override
  final SourcePickerSource source = SourcePickerSource.nas;
  final List<PostAttachment> attachments;
  const NasSourcePickerResult(this.attachments);
}

/// 未来扩展：后端支持后再启用
class LocalMediaSourcePickerResult extends SourcePickerResult {
  @override
  final SourcePickerSource source = SourcePickerSource.local;

  /// 建议返回 photo_manager 的引用（例如 entityId），而不是本地路径
  final List<String> assetIds;
  const LocalMediaSourcePickerResult(this.assetIds);
}
```

### 3.3 页面入口（建议）

```dart
class SourcePickerPage extends StatelessWidget {
  static Future<SourcePickerResult?> show(
    BuildContext context, {
    required SourcePickerConfig config,
    required String storageName,
    required String storageUuid,
  });
}
```

- `storageName/storageUuid`：用于 NAS Tab 内部复用现有 NAS 文件浏览逻辑。
- `config.localConfirmEnabled`：当前阶段必须传 `false`，确保本地 Tab “确认/添加”按钮始终禁用。

---

## 4. 交互与 UI 约定（与截图/设计对齐）

### 4.1 顶部区域

- 左侧返回按钮。
- 中间 Tab：`nasTabLabel` / `localTabLabel`。
- Tab 下方内容：
  - NAS Tab：目录浏览 + 网格/列表。
  - 本地 Tab：
    - `scenario == media`：相册网格（图片/视频混选）。
    - `scenario == file`：可先放占位页（未来接本地文件选择），或直接复用本地媒体网格但仅作为浏览展示。

### 4.2 底部确认栏（统一由 SourcePickerPage 渲染）

- 文案示例：
  - NAS Tab：`添加 1/9 →`（启用时）/ `添加 0/9 →`（禁用时）
  - 本地 Tab：始终禁用，文案可为 `暂不支持从本地添加` 或 `添加 0/9 →`
- 启用条件：
  - NAS Tab：`selectedCount > 0 && selectedCount <= maxCountRemaining`
  - 本地 Tab：`localConfirmEnabled == true` 且满足数量条件；当前阶段强制禁用。

---

## 5. 两个入口的调用示例（发帖编辑器）

### 5.1 “上传图片”（图片/视频）

```dart
final result = await SourcePickerPage.show(
  context,
  storageName: storageName,
  storageUuid: storageUuid,
  config: SourcePickerConfig(
    scenario: SourcePickerScenario.media,
    maxCount: 9,
    alreadySelectedCount: visualCount,
    initialSource: SourcePickerSource.nas, // 或根据设计改为 local
    localConfirmEnabled: false,
    nasTabLabel: 'NAS媒体',
    localTabLabel: '本地媒体',
    nasFilterPolicy: NasFileFilterPolicy.mediaOnly,
  ),
);

if (result is NasSourcePickerResult) {
  ref.read(postEditorProvider.notifier).addMediaList(result.attachments);
}
```

### 5.2 “上传文件”（任意类型）

```dart
final result = await SourcePickerPage.show(
  context,
  storageName: storageName,
  storageUuid: storageUuid,
  config: const SourcePickerConfig(
    scenario: SourcePickerScenario.file,
    maxCount: 10,
    initialSource: SourcePickerSource.nas,
    localConfirmEnabled: false,
    nasTabLabel: 'NAS文件',
    localTabLabel: '本地文件',
    nasFilterPolicy: NasFileFilterPolicy.anyFile,
  ),
);

if (result is NasSourcePickerResult) {
  ref.read(postEditorProvider.notifier).addMediaList(result.attachments);
}
```

---

## 6. 实现建议（不作为强约束）

### 6.1 NAS Tab 的最小改造

- 给 `NasFilePickerPage` 增加过滤策略：
  - `mediaOnly`：沿用“图片/视频”过滤。
  - `anyFile`：展示所有非目录文件（不按扩展名过滤）。

### 6.2 本地 Tab 的最小实现

- `scenario == media`：复用 `mixedMediaPickerProvider` 的网格展示与选择状态。
- `scenario == file`：先做占位页（展示“暂不支持”），避免误导。

