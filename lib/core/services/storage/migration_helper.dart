// 存储迁移辅助工具
//
// 用于处理从 Hive 到 Drift 的一次性迁移
// 迁移失败不阻塞启动，允许丢弃旧数据并继续运行

import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

/// 迁移状态
enum MigrationStatus {
  /// 未迁移
  notMigrated,

  /// 迁移完成
  completed,

  /// 迁移跳过（无旧数据或迁移失败）
  skipped,
}

/// 存储迁移辅助类
///
/// 处理从 Hive 到 Drift 的一次性迁移
/// 迁移策略：
/// 1. 检测是否存在旧的 Hive 数据目录
/// 2. 如果存在，标记为已迁移（实际数据丢弃，因为已移除 Hive 依赖）
/// 3. 清理旧的 Hive 数据目录
class MigrationHelper {
  static const _migrationKey = 'hive_to_drift_migration_completed';

  /// 执行迁移检查和清理
  ///
  /// 返回迁移状态
  static Future<MigrationStatus> performMigration() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // 检查是否已完成迁移
      if (prefs.getBool(_migrationKey) == true) {
        debugPrint('[MigrationHelper] 迁移已完成，跳过');
        return MigrationStatus.completed;
      }

      // 检查是否存在旧的 Hive 数据
      final hiveDir = await _getHiveDirectory();
      if (hiveDir == null || !await hiveDir.exists()) {
        debugPrint('[MigrationHelper] 未找到 Hive 数据目录，标记为跳过');
        await prefs.setBool(_migrationKey, true);
        return MigrationStatus.skipped;
      }

      // 检查 Hive 目录是否有数据
      final files = await hiveDir.list().toList();
      if (files.isEmpty) {
        debugPrint('[MigrationHelper] Hive 数据目录为空，标记为跳过');
        await prefs.setBool(_migrationKey, true);
        return MigrationStatus.skipped;
      }

      debugPrint('[MigrationHelper] 发现旧的 Hive 数据，开始清理...');
      debugPrint('[MigrationHelper] Hive 目录: ${hiveDir.path}');
      debugPrint('[MigrationHelper] 文件数量: ${files.length}');

      // 清理旧的 Hive 数据
      // 注意：由于已移除 Hive 依赖，无法读取旧数据进行迁移
      // 这里只是清理旧文件，新数据将从空白开始
      await _cleanupHiveData(hiveDir);

      // 标记迁移完成
      await prefs.setBool(_migrationKey, true);
      debugPrint('[MigrationHelper] 迁移完成（旧数据已清理）');

      return MigrationStatus.completed;
    } catch (e) {
      debugPrint('[MigrationHelper] 迁移过程出错: $e');
      // 迁移失败不阻塞启动
      return MigrationStatus.skipped;
    }
  }

  /// 获取 Hive 数据目录
  static Future<Directory?> _getHiveDirectory() async {
    try {
      final appDir = await getApplicationDocumentsDirectory();
      // Hive 默认存储在应用文档目录下
      return Directory(appDir.path);
    } catch (e) {
      debugPrint('[MigrationHelper] 获取 Hive 目录失败: $e');
      return null;
    }
  }

  /// 清理旧的 Hive 数据
  static Future<void> _cleanupHiveData(Directory hiveDir) async {
    try {
      // 查找并删除 Hive box 文件
      // Hive 文件通常以 .hive 或 .lock 结尾
      final files = await hiveDir.list().toList();
      for (final entity in files) {
        if (entity is File) {
          final name = p.basename(entity.path);
          // 只删除 Hive 相关文件
          if (name.endsWith('.hive') ||
              name.endsWith('.lock') ||
              name.startsWith('transfer_tasks_') ||
              name == 'search_history.hive' ||
              name == 'search_history.lock') {
            debugPrint('[MigrationHelper] 删除旧文件: $name');
            await entity.delete();
          }
        }
      }
    } catch (e) {
      debugPrint('[MigrationHelper] 清理 Hive 数据失败: $e');
      // 清理失败不阻塞
    }
  }

  /// 重置迁移状态（仅用于测试）
  @visibleForTesting
  static Future<void> resetMigrationStatus() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_migrationKey);
  }
}
