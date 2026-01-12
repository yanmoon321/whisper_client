# 草稿系统升级计划

## 目标

将草稿存储从 `SharedPreferences` 升级为 **SQLite + 沙盒文件** 方案，实现：

- 多草稿支持（列表管理）
- 媒体文件持久化（不依赖系统相册）
- 缩略图预加载
- 数据安全（App 卸载才会清除）

---

## 技术方案

### 1. 数据库设计（Drift）

新建 `DraftDatabase`，包含两张表：

#### 1.1 drafts 表（草稿主表）

| 字段 | 类型 | 说明 |
|------|------|------|
| id | INTEGER PRIMARY KEY | 草稿 ID（自增） |
| title | TEXT | 标题 |
| content | TEXT | 正文（含话题） |
| visibility | TEXT | 可见性（public/friends/private） |
| visibleFriendIds | TEXT | JSON 数组字符串 |
| location | TEXT? | 位置 |
| points | INTEGER? | 积分 |
| coverIndex | INTEGER? | 封面索引 |
| createdAt | INTEGER | 创建时间戳（毫秒） |
| updatedAt | INTEGER | 更新时间戳（毫秒） |

#### 1.2 draft_media 表（草稿媒体表）

| 字段 | 类型 | 说明 |
|------|------|------|
| id | INTEGER PRIMARY KEY | 媒体 ID（自增） |
| draftId | INTEGER | 外键，关联 drafts.id |
| mediaType | TEXT | image / video / document |
| sandboxPath | TEXT | 沙盒中的文件路径 |
| thumbnailPath | TEXT? | 缩略图沙盒路径 |
| originalPath | TEXT? | 原始路径（用于调试） |
| width | INTEGER? | 宽度 |
| height | INTEGER? | 高度 |
| duration | INTEGER? | 视频时长（秒） |
| fileSize | INTEGER? | 文件大小（字节） |
| sortOrder | INTEGER | 排序顺序 |

---

### 2. 沙盒目录结构

```
ApplicationDocumentsDirectory/
└── drafts/
    ├── media/
    │   ├── {draftId}_{timestamp}_{filename}.jpg
    │   ├── {draftId}_{timestamp}_{filename}.mp4
    │   └── ...
    └── thumbnails/
        ├── {draftId}_{timestamp}_{filename}_thumb.jpg
        └── ...
```

---

### 3. 核心流程

#### 3.1 保存草稿 (saveDraft)

```
1. 遍历 mediaItems
2. 对每个 item:
   a. 如果 localPath 存在且不在沙盒中：
      - 复制文件到 drafts/media/
      - 生成缩略图保存到 drafts/thumbnails/
      - 更新 item 的 sandboxPath 和 thumbnailPath
   b. 如果已在沙盒中：跳过复制
3. 插入/更新 drafts 表
4. 批量插入/更新 draft_media 表
5. 返回 draftId
```

#### 3.2 加载草稿 (loadDraft)

```
1. 查询 drafts 表
2. 查询 draft_media 表（按 sortOrder 排序）
3. 构建 PostEditorState
4. 对每个 media:
   - thumbnailData = File(thumbnailPath).readAsBytes()
   - 如果缩略图文件不存在：尝试从 sandboxPath 重新生成
5. 返回完整状态
```

#### 3.3 删除草稿 (deleteDraft)

```
1. 查询该草稿的所有 media 记录
2. 删除沙盒中的文件（media + thumbnail）
3. 删除 draft_media 记录
4. 删除 drafts 记录
```

---

### 4. 文件结构

```
lib/features/community/
├── data/
│   └── database/
│       ├── draft_database.dart        # Drift 数据库定义
│       └── draft_database.g.dart      # 生成代码
├── models/
│   ├── draft.dart                     # Draft 数据模型
│   └── draft_media.dart               # DraftMedia 数据模型
├── repositories/
│   └── draft_repository.dart          # 草稿仓库（封装 DB + 文件操作）
└── providers/
    └── draft_list_provider.dart       # 草稿列表状态管理
```

---

### 5. 实施步骤

#### Phase 1: 基础设施（预计 1 小时）

- [ ] 创建 `draft_database.dart`（Drift 表定义）
- [ ] 运行 `dart run build_runner build` 生成代码
- [ ] 创建 `draft.dart` 和 `draft_media.dart` 模型

#### Phase 2: 仓库层（预计 1 小时）

- [ ] 创建 `draft_repository.dart`
- [ ] 实现 `saveDraft()` - 含文件复制逻辑
- [ ] 实现 `loadDraft()` - 含缩略图加载逻辑
- [ ] 实现 `deleteDraft()` - 含文件清理逻辑
- [ ] 实现 `getAllDrafts()` - 列表查询

#### Phase 3: 集成（预计 30 分钟）

- [ ] 修改 `PostEditorNotifier` 使用新 Repository
- [ ] 移除原有 SharedPreferences 逻辑
- [ ] 添加草稿迁移逻辑（兼容旧数据）

#### Phase 4: 草稿列表 UI（暂时不需要）

- [ ] 创建 `DraftListPage` - 草稿管理页面
- [ ] 创建 `DraftCard` - 草稿卡片组件
- [ ] 集成到帖子编辑器入口

---

### 6. 依赖

已存在于项目中：

- `drift: ^2.x`
- `drift_flutter: ^0.x`
- `path_provider: ^2.x`

---

### 7. 注意事项

1. **空间管理**：沙盒目录可能积累大量文件，需要定期清理无效草稿
2. **迁移兼容**：首次升级时，检测 SharedPreferences 中的旧草稿并迁移
3. **大文件处理**：视频文件复制可能耗时，需要显示进度
4. **并发安全**：数据库操作需要在隔离环境中执行（Drift 已支持）

---

## 确认后开始实施

请确认是否按此计划执行，或有需要调整的地方。
