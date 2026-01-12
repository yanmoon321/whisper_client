import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../file_image_cache_service.dart';
import 'cache_metadata_store.dart';
import 'drift/drift_file_cache_metadata_store.dart';

final fileCacheMetadataStoreProvider = Provider<CacheMetadataStore>((ref) {
  return DriftFileCacheMetadataStore();
});

class _FileCacheStoreInitializedNotifier extends Notifier<bool> {
  @override
  bool build() => false;
  void setInitialized(bool value) {
    state = value;
  }
}

final fileCacheStoreInitializedProvider =
    NotifierProvider<_FileCacheStoreInitializedNotifier, bool>(
  _FileCacheStoreInitializedNotifier.new,
);

Future<void> initializeFileImageCacheStore(ProviderContainer container) async {
  final store = container.read(fileCacheMetadataStoreProvider);
  await store.initialize();
  await FileImageCacheService.initializeShared(store: store);
  container
      .read(fileCacheStoreInitializedProvider.notifier)
      .setInitialized(true);
}

Future<void> closeFileImageCacheStore(ProviderContainer container) async {
  final store = container.read(fileCacheMetadataStoreProvider);
  await store.close();
  container
      .read(fileCacheStoreInitializedProvider.notifier)
      .setInitialized(false);
}
