import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/connection_provider.dart';
import 'backup_repository.dart';

/// BackupRepository Provider
///
/// 提供备份模块的数据访问层实例
final backupRepositoryProvider = Provider<BackupRepository>((ref) {
  // 从 connectionProvider 获取 API 实例
  final api = ref.watch(connectionProvider.notifier).api;

  return BackupRepositoryImpl(api);
});
