// Store 绑定点
//
// 提供 CacheMetadataStore 的单一绑定点，未来替换实现只需修改此处
// Requirements: 12.4

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../image_cache_service.dart';
import 'cache_metadata_store.dart';
import 'drift/drift_cache_metadata_store.dart';

/// CacheMetadataStore Provider
///
/// 提供 CacheMetadataStore 的单一绑定点
/// 当前使用 DriftCacheMetadataStore（SQLite），未来可替换为其他实现
///
/// 使用方式：
/// ```dart
/// final store = ref.read(cacheMetadataStoreProvider);
/// ```
///
/// 替换实现时只需修改此处的返回值：
/// ```dart
/// return OtherCacheMetadataStore();
/// ```
///
/// Requirements: 12.4
final cacheMetadataStoreProvider = Provider<CacheMetadataStore>((ref) {
  // 当前使用 Drift(SQLite) 实现
  // 未来替换实现只需修改此处
  return DriftCacheMetadataStore();
});

/// Store 初始化状态 Notifier
///
/// 用于追踪 Store 是否已初始化
class _CacheStoreInitializedNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void setInitialized(bool value) {
    state = value;
  }
}

/// Store 初始化状态 Provider
///
/// 用于追踪 Store 是否已初始化
/// 在应用启动时调用 initializeCacheStore() 后变为 true
final cacheStoreInitializedProvider =
    NotifierProvider<_CacheStoreInitializedNotifier, bool>(
      _CacheStoreInitializedNotifier.new,
    );

/// 初始化缓存存储和图片缓存服务
///
/// 在应用启动时调用，确保 Store 和 ImageCacheService 在使用前已初始化
///
/// 使用方式（在 main.dart 中）：
/// ```dart
/// final container = ProviderContainer();
/// await initializeCacheStore(container);
/// ```
///
/// 初始化流程：
/// 1. 获取 Store 实例
/// 2. 初始化 Store（打开数据库连接）
/// 3. 初始化 ImageCacheService（注入 Store）
/// 4. 更新初始化状态
Future<void> initializeCacheStore(ProviderContainer container) async {
  final store = container.read(cacheMetadataStoreProvider);

  // 初始化 Store
  await store.initialize();

  // 初始化 ImageCacheService（注入 Store）
  await ImageCacheService.initializeShared(store: store);

  // 更新初始化状态
  container.read(cacheStoreInitializedProvider.notifier).setInitialized(true);
}

/// 关闭缓存存储
///
/// 在应用退出时调用（可选）
Future<void> closeCacheStore(ProviderContainer container) async {
  final store = container.read(cacheMetadataStoreProvider);
  await store.close();
  // File store is not in provider, but ideally we should close it too.
  // Since we didn't expose it via provider, we might skip closing or refactor.
  // For now, assuming app termination handles DB close.
  container.read(cacheStoreInitializedProvider.notifier).setInitialized(false);
}
