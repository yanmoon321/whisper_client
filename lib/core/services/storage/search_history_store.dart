// 搜索历史存储接口
//
// 抽象搜索历史的持久化操作，隔离具体存储实现
// 当前使用 Drift(SQLite) 实现

/// 搜索历史存储接口
///
/// 提供搜索历史的 CRUD 操作
abstract class SearchHistoryStore {
  /// 初始化存储
  Future<void> initialize();

  /// 关闭存储
  Future<void> close();

  /// 获取搜索历史
  ///
  /// [limit] 最大返回数量，null 表示不限制
  /// 返回按添加时间降序排列的关键词列表
  Future<List<String>> getHistory({int? limit});

  /// 添加搜索关键词
  ///
  /// 如果关键词已存在，更新其添加时间（移到最前）
  Future<void> addKeyword(String keyword);

  /// 删除搜索关键词
  Future<void> removeKeyword(String keyword);

  /// 清空搜索历史
  Future<void> clear();

  /// 截断搜索历史到指定数量
  ///
  /// 保留最新的 [maxItems] 条记录
  Future<void> truncate(int maxItems);
}
