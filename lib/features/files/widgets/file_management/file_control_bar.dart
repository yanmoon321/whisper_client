import 'package:flutter/material.dart';
import '../browser/file_toolbar.dart';
import '../common/sort_selector.dart';

class FileControlBar extends StatelessWidget {
  final bool isGridMode;
  final ValueChanged<bool> onModeChange;
  final VoidCallback onSelectTap;
  final SortConfig? sortConfig;
  final ValueChanged<SortConfig>? onSortChanged;

  const FileControlBar({
    super.key,
    required this.isGridMode,
    required this.onModeChange,
    required this.onSelectTap,
    this.sortConfig,
    this.onSortChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: SortSelector(
            config: sortConfig ?? const SortConfig(),
            onChanged: onSortChanged ?? (_) {},
          ),
        ),
        FileToolbar(
          isGridMode: isGridMode,
          onModeChange: onModeChange,
          onSelectTap: onSelectTap,
        ),
      ],
    );
  }
}
