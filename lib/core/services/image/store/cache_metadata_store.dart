// 缓存元数据存储接口
//
// 隔离持久化细节，当前使用 SQLite/Drift，未来可替换实现
// Requirements: 12.1, 12.2, 12.5, 12.6

import '../models/cache_entry_metadata.dart';

/// 缓存元数据存储接口
///
/// 定义缓存索引持久化的最小操作集，包括：
/// - 基本 CRUD 操作（upsert, get, delete）
/// - LRU 淘汰支持（touchLastAccess, getLruCandidates）
/// - 统计查询（getTotalBytes, getEntryCount）
///
/// 业务层（ImageCacheService）依赖此接口而非具体实现，
/// 确保可以通过更换绑定点来替换存储后端（如 SQLite/Drift → 其他）
///
/// 版本迁移策略：
/// - 实现类应通过 [schemaVersion] 标识当前版本
/// - 版本升级时应执行兼容迁移或清理重建
/// - 迁移过程不应阻塞 UI 线程
///
/// Requirements: 12.1, 12.2, 12.5, 12.6
abstract class CacheMetadataStore {
  /// 存储版本号（用于数据迁移与兼容）
  ///
  /// 版本变更时可触发迁移逻辑：
  /// - 兼容升级：保留数据，执行增量迁移
  /// - 不兼容升级：清理并重建
  ///
  /// Requirements: 12.5
  int get schemaVersion;

  /// 初始化存储
  ///
  /// 在使用其他方法前必须调用，用于：
  /// - 打开数据库连接
  /// - 执行必要的版本迁移（Requirements: 12.6）
  /// - 初始化内部缓存（如 _cachedTotalBytes）
  ///
  /// 迁移行为：
  /// - 首次创建：创建所有表和索引
  /// - 版本升级：执行增量迁移或清理重建
  /// - 迁移失败：降级为清理重建，不阻塞启动
  ///
  /// Requirements: 12.6
  Future<void> initialize();

  /// 关闭存储
  ///
  /// 释放资源，关闭数据库连接
  Future<void> close();

  /// 获取条目元数据
  ///
  /// [key] 缓存键
  /// 返回对应的元数据，如果不存在返回 null
  Future<CacheEntryMetadata?> get(String key);

  /// 写入或更新条目
  ///
  /// 如果 key 已存在则更新，否则插入新条目
  /// 实现应维护 _cachedTotalBytes 的增量更新
  ///
  /// [metadata] 要写入的元数据
  Future<void> upsert(CacheEntryMetadata metadata);

  /// 更新访问时间
  ///
  /// 用于 LRU 淘汰策略，每次访问缓存条目时调用
  ///
  /// [key] 缓存键
  /// [time] 新的访问时间
  Future<void> touchLastAccess(String key, DateTime time);

  /// 删除条目
  ///
  /// [key] 要删除的缓存键
  Future<void> delete(String key);

  /// 批量删除条目
  ///
  /// [keys] 要删除的缓存键列表
  Future<void> deleteAll(List<String> keys);

  /// 获取所有条目（用于统计和调试）
  ///
  /// 注意：大量数据时可能影响性能，仅用于调试或统计
  Future<List<CacheEntryMetadata>> getAll();

  /// 按 LRU 排序获取淘汰候选（最旧的在前）
  ///
  /// 返回按 lastAccessedAt 升序排列的条目列表
  /// 用于文件缓存淘汰时选择要删除的条目
  ///
  /// [limit] 可选，限制返回的条目数量
  Future<List<CacheEntryMetadata>> getLruCandidates({int? limit});

  /// 计算总大小（字节）
  ///
  /// 实现应为 O(1) 或接近 O(1)（通过增量维护聚合值），
  /// 避免在淘汰循环中反复全量扫描
  Future<int> getTotalBytes();

  /// 获取条目数量
  ///
  /// 实现应为 O(1) 或接近 O(1)
  Future<int> getEntryCount();

  /// 清空所有数据
  ///
  /// 删除所有缓存索引条目
  Future<void> clear();
}
