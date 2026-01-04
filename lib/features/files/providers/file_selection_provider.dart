import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 管理文件选择模式的状态
final fileSelectionProvider = NotifierProvider<FileSelectionNotifier, bool>(() {
  return FileSelectionNotifier();
});

class FileSelectionNotifier extends Notifier<bool> {
  @override
  bool build() {
    return false;
  }

  void set(bool value) {
    state = value;
  }

  void toggle() {
    state = !state;
  }
}
