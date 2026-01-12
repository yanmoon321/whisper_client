// 存储层 Provider
//
// 提供 TransferTaskStore 和 SearchHistoryStore 的单一绑定点
// 未来替换实现只需修改此处

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart';

import 'app_database.dart';
import 'transfer_task_store.dart';
import 'drift_transfer_task_store.dart';
import 'search_history_store.dart';
import 'drift_search_history_store.dart';

/// TransferTaskStore Provider
///
/// 提供 TransferTaskStore 的单一绑定点
/// 当前使用 DriftTransferTaskStore（SQLite），未来可替换为其他实现
final transferTaskStoreProvider = Provider<TransferTaskStore>((ref) {
  return DriftTransferTaskStore();
});

/// SearchHistoryStore Provider
///
/// 提供 SearchHistoryStore 的单一绑定点
/// 当前使用 DriftSearchHistoryStore（SQLite），未来可替换为其他实现
final searchHistoryStoreProvider = Provider<SearchHistoryStore>((ref) {
  return DriftSearchHistoryStore();
});

/// 应用存储初始化状态 Notifier
class _AppStorageInitializedNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void setInitialized(bool value) {
    state = value;
  }
}

/// 应用存储初始化状态 Provider
final appStorageInitializedProvider =
    NotifierProvider<_AppStorageInitializedNotifier, bool>(
      _AppStorageInitializedNotifier.new,
    );

/// 初始化应用存储
///
/// 在应用启动时调用，确保数据库和 Store 在使用前已初始化
///
/// 使用方式（在 main.dart 中）：
/// ```dart
/// final container = ProviderContainer();
/// await initializeAppStorage(container);
/// ```
Future<void> initializeAppStorage(ProviderContainer container) async {
  debugPrint('[StorageProvider] 开始初始化应用存储...');

  // 初始化 TransferTaskStore
  final transferStore = container.read(transferTaskStoreProvider);
  await transferStore.initialize();
  debugPrint('[StorageProvider] TransferTaskStore 初始化完成');

  // 初始化 SearchHistoryStore
  final searchStore = container.read(searchHistoryStoreProvider);
  await searchStore.initialize();
  debugPrint('[StorageProvider] SearchHistoryStore 初始化完成');

  // 更新初始化状态
  container.read(appStorageInitializedProvider.notifier).setInitialized(true);
  debugPrint('[StorageProvider] 应用存储初始化完成');
}

/// 关闭应用存储
///
/// 在应用退出时调用（可选）
Future<void> closeAppStorage(ProviderContainer container) async {
  final transferStore = container.read(transferTaskStoreProvider);
  await transferStore.close();

  final searchStore = container.read(searchHistoryStoreProvider);
  await searchStore.close();

  // 关闭数据库
  await AppDatabase.instance.close();

  container.read(appStorageInitializedProvider.notifier).setInitialized(false);
}
