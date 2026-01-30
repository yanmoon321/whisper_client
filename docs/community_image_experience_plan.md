# 社区图片体验改造计划

## 1. 目标

- 进入帖子详情时，顶部媒体区域不出现白屏或明显闪烁。
- 列表封面图和详情页第一张图保持一致：视觉上是“同一张高清图放大”。
- 轮播左右滑动时，尽量避免下一张图片切换时的空白闪烁。
- 保持社区图片缓存与文件管理图片缓存在物理和策略上的隔离。

## 2. 当前现状与问题

### 2.1 社区图片系统现状

- 组件：`NasCachedImage` + `MediaCarousel` + `FullscreenImageViewer`。
- 缓存服务：`ImageCacheService`，key 形如 `storageUuid/username/path`，通过 `thumbnail` 区分缩略图与原图。
- 详情页媒体区域：
  - 之前：加载中时显示封面缩略图，加载完毕后再切换到轮播原图。
  - 当前：加载中阶段使用纯背景色占位，有了轮播数据后直接显示轮播原图。

### 2.2 文件管理图片系统现状

- 组件：`FileCachedImage` + `FileFullscreenImageViewer`。
- 缓存服务：`FileImageCacheService`，独立的 Drift DB 与磁盘目录。
- 已实现缩略图与原图双缓存、单一 `Image.memory` + `gaplessPlayback` 的无闪烁切换。
- 文档明确要求与社区缓存完全隔离。

### 2.3 主要体验问题

- 进入详情时，轮播第一张图片在首帧仍然存在可见的“白/灰闪”：
  - 原因：虽然 bytes 在内存缓存里，但首次解码和 GPU 纹理上传仍需时间。
  - 目前 frameBuilder 已取消额外灰色占位，但容器背景在这段时间内仍会暴露。
- 列表封面和详情第一张图资源不统一：
  - 列表多使用 `post.coverImage + thumbnail=true`。
  - 详情轮播使用 `carousel.fullPath + thumbnail=false`。
  - 导致“封面图 → 大图”在视觉上是换图，而不是同一张图放大。

## 3. 设计原则

1. **封面即轮播图的一部分**  
   - 封面不再是独立的预览资源，而是轮播数组中的某一张高清图片。
   - 列表封面与详情首张图应共享相同的 key/path 和加载组件。

2. **领域缓存隔离，体验规范统一**  
   - 社区继续使用 `ImageCacheService`，文件管理继续使用 `FileImageCacheService`。
   - 在 UI 和交互层统一图片体验规范（封面策略、无闪切换、预加载策略），不同领域分别实现。

3. **原图接口承担 display 职责，解码尺寸由客户端控制**  
   - 后端仅提供缩略图与原图接口。
   - display 级别图片通过原图 + `cacheWidth/memCacheWidth` 控制解码尺寸实现。

4. **尽量复用已解码内容，减少重新解码首帧的场景**  
   - 列表 → 详情标准路径尽量通过 Hero 复用已绘制的封面。
   - 对相邻图片做按需预解码，优化轮播切换体验。

## 4. 具体改动项（社区域）

### 4.1 数据模型与封面策略

- 调整帖子数据模型含义：
  - 明确约定：封面图对应轮播附件中的一张图，而不是独立的预览文件。
  - 优先方案：在后端/模型中增加或使用 `coverIndex` 概念，表示封面在轮播列表中的索引。
- 在社区前端：
  - 列表封面使用 `carouselAttachments[coverIndex]` 的原图路径（受控解码宽度），不再单独使用 `post.coverImage` 缩略图。
  - 如确需保留 `post.coverImage` 字段，用于兼容旧数据，可在解析层将其映射为相应的轮播项。

### 4.2 列表封面组件改造

- 修改帖子卡片组件（PostCard 相关）：
  - 封面区域改用一个统一的“社区图片视图”，内部调用 `NasCachedImage`。
  - 使用轮播第一张的原图路径 + `memCacheWidth` 限制解码尺寸（接近 display 级别）。
  - 不再为封面单独请求缩略图 variant。
- 为封面图添加 Hero：
  - Hero tag 采用稳定规则，例如：`post-$postId-image-$coverIndex`。
  - 详情页对应的轮播第一张图使用相同 tag。

### 4.3 详情页媒体区域改造

- `_buildMediaSection` 中的逻辑调整：
  - 加载中阶段只保留统一高度的背景占位，不再渲染封面缩略图。
  - 有轮播数据时，直接以 `MediaCarousel` 占满媒体区域。
- `MediaCarousel` 首张图改造：
  - 与列表封面共享相同的资源路径和缓存 key。
  - 保持 `thumbnail=false`，通过 `memCacheWidth` 控制解码尺寸。
  - 使用 Hero 包裹第一张媒体项，tag 与列表封面一致。

### 4.4 预解码与预加载策略

- 进入详情前的预解码（可选增强）：
  - 在列表点击帖子进入详情前，对封面对应的原图做一次 `precacheImage` 或基于 `ImageProvider.resolve` 的预解码。
  - 预解码等待时间设置为短超时（如 80–120ms），避免弱网场景阻塞导航。
- 轮播内部相邻图片预解码：
  - 在 `MediaCarousel` 的 `onPageChanged` 中，对 index±1 的图片调用预解码辅助方法。
  - 依赖 `ImageCacheService` 提前准备好 bytes 后，再触发 Flutter 级别的解码。

### 4.5 NasCachedImage 行为规范化

- 保持最新调整：
  - `frameBuilder` 在 `frame == null` 时直接返回 `child`，只记录日志，不再绘制灰色占位。
  - `gaplessPlayback: true`，避免图片 key 相同情况下切换时闪烁。
- 明确调用约定：
  - 当 `preferOriginal=true` 时，调用方应将场景限定在需要原图或 display 级别图片的地方（详情、全屏），而非小缩略图场景。
  - 缩略图场景统一使用 `thumbnail=true` 并限制显示尺寸，避免误用原图。

## 5. 与文件管理图片系统的关系

- 保持服务和资源级别隔离：
  - 社区：`ImageCacheService` + `NasCachedImage`。
  - 文件：`FileImageCacheService` + `FileCachedImage`。
  - 各自使用独立 DB 与磁盘目录，互不挤占缓存空间。
- 统一体验规范：
  - 社区全屏查看器可对齐文件管理中的“单一 Image + gaplessPlayback + 从缩略图到原图无感切换”的模式。
  - 两个域都遵守“封面/预览图与详情/全屏使用同一张 display 图”的原则。

## 6. 落地顺序建议

1. **定义封面=轮播中的一张图的协议与模型**  
   - 与后端约定 `coverIndex` 或等价字段。
   - 调整前端模型解析与封面选择逻辑。

2. **改造帖子卡片封面实现**  
   - 列表封面改为使用轮播第一张原图（受控解码宽度）。
   - 增加 Hero，将封面与详情首张图连接起来。

3. **改造详情页媒体区域与 MediaCarousel**  
   - 移除加载阶段封面图渲染，仅保留背景占位。
   - 对首张轮播图增加 Hero，并与列表封面统一资源和 tag。

4. **补充预解码与相邻图片预加载**  
   - 封面图片在特定入口（非列表）打开详情时进行轻量预解码。
   - MediaCarousel 内部实现 index±1 的预解码。

5. **对齐全屏查看器体验（可选增强）**  
   - 借鉴文件管理中的实现方式，在社区全屏查看器里复用“缩略图→原图无闪烁切换”的模式。

6. **统一文档与代码注释中的图片体验规范**  
   - 在社区与文件相关文档中补充统一的图片体验规范说明，降低后续维护成本。

