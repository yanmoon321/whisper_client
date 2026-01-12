import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

/// 支持话题标签特殊交互的输入框
class TopicTextField extends StatefulWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final String hintText;
  final ValueChanged<String>? onChanged;
  final TextStyle? style;
  final TextStyle? hintStyle;

  const TopicTextField({
    super.key,
    required this.controller,
    required this.focusNode,
    this.hintText = '',
    this.onChanged,
    this.style,
    this.hintStyle,
  });

  @override
  State<TopicTextField> createState() => _TopicTextFieldState();
}

class _TopicTextFieldState extends State<TopicTextField> {
  // 待删除的话题范围（从#到空格）
  TextRange? _pendingDeleteRange;
  String _lastText = '';

  @override
  void initState() {
    super.initState();
    _lastText = widget.controller.text;
    widget.controller.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTextChanged);
    super.dispose();
  }

  void _onTextChanged() {
    final currentText = widget.controller.text;

    // 如果文本没有变化（可能是光标移动），检查是否需要取消待删除状态
    if (currentText == _lastText) {
      if (_pendingDeleteRange != null) {
        final selection = widget.controller.selection;
        // 如果光标移出了待删除区域，取消待删除状态
        if (selection.isCollapsed &&
            (selection.baseOffset < _pendingDeleteRange!.start ||
                selection.baseOffset > _pendingDeleteRange!.end)) {
          setState(() {
            _pendingDeleteRange = null;
          });
        }
      }
      return;
    }

    // 检测删除操作
    if (currentText.length < _lastText.length) {
      _handleDelete(currentText);
    } else {
      // 增加文本，取消待删除状态
      if (_pendingDeleteRange != null) {
        setState(() {
          _pendingDeleteRange = null;
        });
      }
    }

    _lastText = currentText;
    widget.onChanged?.call(currentText);
  }

  void _handleDelete(String currentText) {
    // 简单的差异比较逻辑（假设单光标操作）
    // 实际 diff 可能更复杂，这里简化处理：
    // 如果之前有待删除的话题，且这次删除了该话题的一部分，则应该整块删除
    if (_pendingDeleteRange != null) {
      // 如果当前文本不包含完整的待删除话题（说明用户确实在删除它）
      // 我们在 buildTextSpan 里处理了高亮，这里主要处理逻辑?
      // 其实在 TextField 的 onChange 里已经是删除后的结果了。
      // 所以如果 _pendingDeleteRange 不为空，且用户进行了删除操作
      // 我们需要判断这次删除是否发生在该范围内。

      // 这是一个比较棘手的地方。更简单的方式是：
      // 如果 _pendingDeleteRange 不为空，且用户按下了退格（导致文本变短），
      // 我们检查变短的位置是否在 Range 附近。

      // 实际上，为了实现"第一次删空格变色，第二次全删"，我们需要自定义 TextEditingController
      // 因为 onChange 收到的是结果，这时候空格已经被删了。
    }
  }

  @override
  Widget build(BuildContext context) {
    return _TopicEditableText(
      controller: widget.controller,
      focusNode: widget.focusNode,
      style: widget.style,
      hintText: widget.hintText,
      hintStyle: widget.hintStyle,
      pendingDeleteRange: _pendingDeleteRange,
      onDeleteTopic: (range) {
        // Controller 已经完成了删除操作，我们只需要更新 UI 状态
        setState(() {
          _pendingDeleteRange = null;
          // 确保 lastText 同步
          _lastText = widget.controller.text;
        });
      },
      onSetPendingDelete: (range) {
        setState(() {
          _pendingDeleteRange = range;
        });
      },
    );
  }
}

class _TopicEditableText extends StatefulWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final TextStyle? style;
  final String hintText;
  final TextStyle? hintStyle;
  final TextRange? pendingDeleteRange;
  final Function(TextRange) onDeleteTopic;
  final Function(TextRange) onSetPendingDelete;

  const _TopicEditableText({
    required this.controller,
    required this.focusNode,
    this.style,
    this.hintText = '',
    this.hintStyle,
    this.pendingDeleteRange,
    required this.onDeleteTopic,
    required this.onSetPendingDelete,
  });

  @override
  State<_TopicEditableText> createState() => _TopicEditableTextState();
}

class _TopicEditableTextState extends State<_TopicEditableText> {
  late _TopicTextController _internalController;

  @override
  void initState() {
    super.initState();
    // 使用自定义 Controller 接管传入的 controller
    _internalController = _TopicTextController(
      originalController: widget.controller,
      onDeleteTopic: widget.onDeleteTopic,
      onSetPendingDelete: widget.onSetPendingDelete,
      getPendingDeleteRange: () => widget.pendingDeleteRange,
    );
  }

  @override
  void didUpdateWidget(_TopicEditableText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      _internalController = _TopicTextController(
        originalController: widget.controller,
        onDeleteTopic: widget.onDeleteTopic,
        onSetPendingDelete: widget.onSetPendingDelete,
        getPendingDeleteRange: () => widget.pendingDeleteRange,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _internalController,
      focusNode: widget.focusNode,
      style: widget.style,
      maxLines: null,
      minLines: 8,
      decoration: InputDecoration(
        hintText: widget.hintText,
        hintStyle: widget.hintStyle,
        border: InputBorder.none,
        contentPadding: EdgeInsets.zero,
      ),
    );
  }
}

/// 核心逻辑 Controller
class _TopicTextController extends TextEditingController {
  final TextEditingController originalController;
  final Function(TextRange) onDeleteTopic;
  final Function(TextRange) onSetPendingDelete;
  final TextRange? Function() getPendingDeleteRange;

  // 匹配标准话题: # + 有效内容 + 空格
  // 规则：以字母/数字/中文开头，后续可以是任意非空白字符（包括 emoji）
  // 排除 ## 这种情况
  static final RegExp _fullTopicRegex = RegExp(
    r'#[a-zA-Z0-9_\u4e00-\u9fff]\S* ',
    unicode: true,
  );

  _TopicTextController({
    required this.originalController,
    required this.onDeleteTopic,
    required this.onSetPendingDelete,
    required this.getPendingDeleteRange,
  }) : super(text: originalController.text) {
    originalController.addListener(_syncFromOriginal);
  }

  void _syncFromOriginal() {
    if (text != originalController.text) {
      text = originalController.text;
      selection = originalController.selection;
    }
  }

  @override
  set value(TextEditingValue newValue) {
    final oldValue = value;
    final newText = newValue.text;
    final oldText = oldValue.text;

    // 检测删除操作
    if (newText.length < oldText.length) {
      final pending = getPendingDeleteRange();

      // 场景1：已有 pendingDelete，再次删除（无论删的是什么，只要是删除操作）
      if (pending != null) {
        // 计算整块删除后的文本和光标
        // 使用 oldText 作为基准
        if (pending.start >= 0 && pending.end <= oldText.length) {
          final newTextAfterDelete = oldText.replaceRange(
            pending.start,
            pending.end,
            '',
          );
          final newSelection = TextSelection.collapsed(offset: pending.start);

          final finalValue = TextEditingValue(
            text: newTextAfterDelete,
            selection: newSelection,
          );

          // 应用变更
          super.value = finalValue;
          if (originalController.text != finalValue.text) {
            originalController.value = finalValue;
          }

          // 通知 UI 清除 pending 状态
          onDeleteTopic(pending);
          return;
        }
      }

      // 场景2：没有 pending，检查是否删除了末尾空格
      final diff = oldText.length - newText.length;
      final pos = newValue.selection.baseOffset;

      if (diff == 1) {
        final deletedChar = oldText.substring(pos, pos + 1);
        if (deletedChar == ' ') {
          // 检查被删掉空格的前面是不是一个无空格的话题
          final textBefore = oldText.substring(0, pos);
          final lastHashIndex = textBefore.lastIndexOf('#');

          if (lastHashIndex != -1) {
            final potentialTopic = textBefore.substring(lastHashIndex);
            // 确保中间没有空格 (即确实是 #abc)
            // 且话题内容不为空（排除只有 "# " 的情况）
            // 且话题内容必须以字母/数字/中文开头（排除 ## 等情况）
            final isValidTopic =
                !potentialTopic.contains(' ') &&
                potentialTopic.length > 1 &&
                RegExp(
                  r'^#[a-zA-Z0-9_\u4e00-\u9fff]',
                  unicode: true,
                ).hasMatch(potentialTopic);

            if (isValidTopic) {
              // 找到了话题边界。
              // 此时 newText 已经是 "#abc" (无空格)。
              // 此时光标在 c 后面。

              // 定义高亮范围 (不含空格，因为空格已经被删了)
              final range = TextRange(start: lastHashIndex, end: pos);

              onSetPendingDelete(range);

              // 允许这次删除生效 (UI上空格消失，话题变色)
              super.value = newValue;
              if (originalController.text != newValue.text) {
                originalController.value = newValue;
              }
              return;
            }
          }
        }
      }
    }

    super.value = newValue;
    if (originalController.text != newValue.text) {
      originalController.value = newValue;
    }
  }

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final List<InlineSpan> children = [];
    final text = this.text;
    final pendingRange = getPendingDeleteRange();

    final topicColor = const Color(0xFF1B4582); // 深蓝色
    final deleteBgColor = const Color(0xFFFFEBEB); // 粉色背景

    int currentIndex = 0;

    // 1. 如果有 pendingRange，它可能不符合 _fullTopicRegex (因为没了空格)
    // 我们需要把 pendingRange 作为一个特殊的高亮块单独处理，或者将其合并在正则匹配流程中。
    // 为了简单，我们先按正则匹配所有“正常”话题，然后再处理 pending。
    // 但 pending 可能会和正则冲突（它是正则匹配不到的）。

    // 更好的方式：手动遍历。
    final matches = _fullTopicRegex.allMatches(text);

    // 如果 pendingRange 存在，且不在 matches 里（通常就是这样），我们把它作为一个虚拟 match 加入列表
    if (pendingRange != null) {
      // 检查 range 是否合法
      if (pendingRange.start >= 0 && pendingRange.end <= text.length) {
        // 注意：pendingRange 是没有空格的，所以它不会被正则匹配到。
        // 我们需要确保不重叠。
        // 简单起见，我们假设 pendingRange 总是最新的一个编辑焦点，
        // 我们按 start 排序处理。
      }
    }

    // 重新构建匹配列表，包含 pendingRange
    // 定义一个简单的结构来表示高亮块
    final highlights = <_HighlightRegion>[];

    for (final m in matches) {
      highlights.add(_HighlightRegion(m.start, m.end, false));
    }

    if (pendingRange != null &&
        pendingRange.start >= 0 &&
        pendingRange.end <= text.length) {
      // 检查是否重叠（通常不会，除非正则也匹配到了它？正则要求有空格，Pending通常是删了空格的）
      // 如果 Pending 的文本恰好也有空格（极其罕见，除非用户在中间删？），我们优先 Pending
      highlights.removeWhere(
        (h) => (pendingRange.start < h.end && pendingRange.end > h.start),
      );

      highlights.add(
        _HighlightRegion(pendingRange.start, pendingRange.end, true),
      );
    }

    // 按位置排序
    highlights.sort((a, b) => a.start.compareTo(b.start));

    for (final hl in highlights) {
      // 添加普通文本
      if (hl.start > currentIndex) {
        children.add(
          TextSpan(text: text.substring(currentIndex, hl.start), style: style),
        );
      }

      // 添加高亮文本
      children.add(
        TextSpan(
          text: text.substring(hl.start, hl.end),
          style: style?.copyWith(
            color: topicColor,
            backgroundColor: hl.isPending ? deleteBgColor : null,
            fontWeight: FontWeight.w500,
          ),
        ),
      );

      currentIndex = hl.end;
    }

    // 剩余文本
    if (currentIndex < text.length) {
      children.add(TextSpan(text: text.substring(currentIndex), style: style));
    }

    return TextSpan(style: style, children: children);
  }
}

class _HighlightRegion {
  final int start;
  final int end;
  final bool isPending;

  _HighlightRegion(this.start, this.end, this.isPending);
}
