import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../services/local_file_service.dart';

/// LocalFileService Provider
final localFileServiceProvider = Provider<LocalFileService>((ref) {
  return LocalFileService();
});

/// 本地文件选择器 Provider
final localFilePickerProvider =
    NotifierProvider<LocalFilePickerNotifier, LocalFilePickerState>(() {
      return LocalFilePickerNotifier();
    });

/// 本地文件选择器状态
class LocalFilePickerState {
  /// 当前目录路径
  final String currentPath;

  /// 当前目录名称
  final String currentName;

  /// 文件列表
  final List<LocalFile> files;

  /// 选中的文件 Map（路径 -> LocalFile）
  /// 支持跨目录选择，切换目录时不会丢失已选中的文件
  final Map<String, LocalFile> selectedFiles;

  /// 是否正在加载
  final bool isLoading;

  /// 错误信息
  final String? error;

  /// 导航历史栈
  final List<String> navigationStack;

  const LocalFilePickerState({
    this.currentPath = '',
    this.currentName = '',
    this.files = const [],
    this.selectedFiles = const {},
    this.isLoading = false,
    this.error,
    this.navigationStack = const [],
  });

  /// 选中的文件路径集合（兼容旧代码）
  Set<String> get selectedPaths => selectedFiles.keys.toSet();

  LocalFilePickerState copyWith({
    String? currentPath,
    String? currentName,
    List<LocalFile>? files,
    Map<String, LocalFile>? selectedFiles,
    bool? isLoading,
    String? error,
    List<String>? navigationStack,
  }) {
    return LocalFilePickerState(
      currentPath: currentPath ?? this.currentPath,
      currentName: currentName ?? this.currentName,
      files: files ?? this.files,
      selectedFiles: selectedFiles ?? this.selectedFiles,
      isLoading: isLoading ?? this.isLoading,
      error: error,
      navigationStack: navigationStack ?? this.navigationStack,
    );
  }

  /// 是否在根目录（未初始化或在内部存储根目录）
  bool get isAtRoot => currentPath.isEmpty || navigationStack.isEmpty;

  /// 是否可以返回上级
  bool get canGoBack => navigationStack.isNotEmpty;

  /// 选中的文件数量（不含文件夹）
  int get selectedFileCount => selectedFiles.length;

  /// 获取选中的文件列表（跨目录）
  List<LocalFile> get selectedFilesList => selectedFiles.values.toList();
}

/// 本地文件选择器状态管理器
class LocalFilePickerNotifier extends Notifier<LocalFilePickerState> {
  LocalFileService get _service => ref.read(localFileServiceProvider);

  @override
  LocalFilePickerState build() {
    return const LocalFilePickerState();
  }

  /// 初始化 - 直接进入内部存储根目录（权限已在调用方处理）
  Future<void> initialize() async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      // 直接进入内部存储根目录
      const rootPath = '/storage/emulated/0';
      final files = await _service.listDirectory(rootPath);

      state = state.copyWith(
        currentPath: rootPath,
        currentName: '内部存储',
        files: files,
        isLoading: false,
      );

      debugPrint('[LocalFilePicker] 初始化完成，文件数: ${files.length}');
    } catch (e) {
      debugPrint('[LocalFilePicker] 初始化失败: $e');
      state = state.copyWith(isLoading: false, error: '无法访问存储，请检查权限');
    }
  }

  /// 进入目录
  Future<void> enterDirectory(String path, {String? name}) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final files = await _service.listDirectory(path);
      final dirName = name ?? path.split('/').last;

      // 更新导航栈
      final newStack = [...state.navigationStack];
      if (state.currentPath.isNotEmpty) {
        newStack.add(state.currentPath);
      }

      state = state.copyWith(
        currentPath: path,
        currentName: dirName,
        files: files,
        isLoading: false,
        navigationStack: newStack,
      );

      debugPrint('[LocalFilePicker] 进入目录: $path, 文件数: ${files.length}');
    } catch (e) {
      debugPrint('[LocalFilePicker] 进入目录失败: $e');
      state = state.copyWith(isLoading: false, error: '无法访问此目录');
    }
  }

  /// 返回上级目录
  Future<void> goBack() async {
    if (state.navigationStack.isEmpty) {
      // 已经在根目录，不做任何操作（由页面处理关闭）
      return;
    }

    final newStack = [...state.navigationStack];
    final parentPath = newStack.removeLast();

    state = state.copyWith(isLoading: true, error: null);

    try {
      final files = await _service.listDirectory(parentPath);
      final dirName = parentPath == '/storage/emulated/0'
          ? '内部存储'
          : parentPath.split('/').last;

      state = state.copyWith(
        currentPath: parentPath,
        currentName: dirName,
        files: files,
        isLoading: false,
        navigationStack: newStack,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: '无法访问此目录');
    }
  }

  /// 返回根目录（存储位置选择）
  void goToRoot() {
    state = state.copyWith(
      currentPath: '',
      currentName: '',
      files: [],
      selectedFiles: {},
      navigationStack: [],
    );
  }

  /// 切换文件选择状态
  void toggleSelection(String path) {
    // 只能选择文件，不能选择文件夹
    final file = state.files.firstWhere(
      (f) => f.path == path,
      orElse: () => const LocalFile(path: '', name: '', isDirectory: true),
    );

    if (file.isDirectory) return;

    final newSelected = Map<String, LocalFile>.from(state.selectedFiles);
    if (newSelected.containsKey(path)) {
      newSelected.remove(path);
    } else {
      newSelected[path] = file;
    }

    state = state.copyWith(selectedFiles: newSelected);
    debugPrint('[LocalFilePicker] 选择: $path, 已选: ${newSelected.length}');
  }

  /// 全选当前目录的文件
  void selectAll({int? maxAdditional}) {
    final allFiles = state.files.where((f) => !f.isDirectory).toList();
    final allFilePaths = allFiles.map((f) => f.path).toSet();

    final allSelected = allFilePaths.every(
      (path) => state.selectedPaths.contains(path),
    );

    if (allSelected) {
      // 取消选择当前目录的所有文件
      final newSelected = Map<String, LocalFile>.from(state.selectedFiles);
      for (final path in allFilePaths) {
        newSelected.remove(path);
      }
      state = state.copyWith(selectedFiles: newSelected);
      return;
    }

    if (maxAdditional == null) {
      // 选择当前目录的所有文件
      final newSelected = Map<String, LocalFile>.from(state.selectedFiles);
      for (final file in allFiles) {
        newSelected[file.path] = file;
      }
      state = state.copyWith(selectedFiles: newSelected);
      return;
    }

    if (maxAdditional <= 0) {
      return;
    }

    final newSelected = Map<String, LocalFile>.from(state.selectedFiles);
    final unselected = allFiles
        .where((f) => !newSelected.containsKey(f.path))
        .toList();
    if (unselected.isEmpty) {
      return;
    }

    final allowedCount = maxAdditional < unselected.length
        ? maxAdditional
        : unselected.length;
    for (final file in unselected.take(allowedCount)) {
      newSelected[file.path] = file;
    }

    state = state.copyWith(selectedFiles: newSelected);
  }

  /// 清空选择
  void clearSelection() {
    state = state.copyWith(selectedFiles: {});
  }

  /// 重置状态
  void reset() {
    state = const LocalFilePickerState();
  }

  /// 刷新当前目录
  Future<void> refresh() async {
    if (state.currentPath.isEmpty) return;
    await enterDirectory(state.currentPath, name: state.currentName);
  }

  /// 直接导航到指定路径（用于面包屑跳转）
  Future<void> navigateToPath(String targetPath) async {
    const rootPath = '/storage/emulated/0';

    state = state.copyWith(isLoading: true, error: null);

    try {
      final files = await _service.listDirectory(targetPath);
      final dirName = targetPath == rootPath
          ? '内部存储'
          : targetPath.split('/').last;

      // 重建导航栈
      final newStack = <String>[];
      if (targetPath != rootPath) {
        // 从根目录到目标路径的父目录都加入栈
        var currentBuildPath = rootPath;
        final relativePath = targetPath.substring(rootPath.length);
        final segments = relativePath
            .split('/')
            .where((s) => s.isNotEmpty)
            .toList();

        for (var i = 0; i < segments.length - 1; i++) {
          currentBuildPath = '$currentBuildPath/${segments[i]}';
          newStack.add(currentBuildPath);
        }
        // 根目录也要加入栈（如果不是直接在根目录）
        if (newStack.isEmpty && segments.isNotEmpty) {
          newStack.insert(0, rootPath);
        } else if (newStack.isNotEmpty) {
          newStack.insert(0, rootPath);
        }
      }

      state = state.copyWith(
        currentPath: targetPath,
        currentName: dirName,
        files: files,
        isLoading: false,
        navigationStack: newStack,
      );

      debugPrint('[LocalFilePicker] 导航到: $targetPath, 文件数: ${files.length}');
    } catch (e) {
      debugPrint('[LocalFilePicker] 导航失败: $e');
      state = state.copyWith(isLoading: false, error: '无法访问此目录');
    }
  }

  /// 是否全选
  bool get isAllSelected {
    final allFilePaths = state.files
        .where((f) => !f.isDirectory)
        .map((f) => f.path)
        .toSet();

    if (allFilePaths.isEmpty) return false;
    return allFilePaths.every((path) => state.selectedPaths.contains(path));
  }
}
