import 'package:flutter/widgets.dart';

/// 编辑器焦点、选区、IME 组合区与滚动偏移快照（对齐《卷 C-01 §5 UML 图 4》）。
@immutable
class EditorInteractionSnapshot {
  const EditorInteractionSnapshot({
    required this.amountValue,
    required this.noteValue,
    required this.feeValue,
    required this.discountValue,
    required this.amountHadFocus,
    required this.noteHadFocus,
    required this.formScrollOffset,
    this.titleValue = TextEditingValue.empty,
    this.titleHadFocus = false,
  });

  final TextEditingValue amountValue;
  final TextEditingValue titleValue;
  final TextEditingValue noteValue;
  final TextEditingValue feeValue;
  final TextEditingValue discountValue;
  final bool amountHadFocus;
  final bool titleHadFocus;
  final bool noteHadFocus;
  final double formScrollOffset;
}

/// 根级常驻输入控制器与焦点注册表（`EditorControllerRegistry`）。
///
/// 【工程约束 / 防误报】由 `AdaptivePostureShell` 顶层单一持有并注入唯一 `StableEditorHost`，
/// 保证在任意姿态切换（手机竖横屏、折叠屏双翼/半折、平板双栏/三栏）期间：
/// `TextEditingController`、`FocusNode` 与底层 `EditableTextState` 的 `GlobalKey` 恒定不变，
/// 实现中文输入法未上屏 `composing` 区间、算式选中选区 `selection` 与滚动偏移 `0` 丢失。
class EditorControllerRegistry {
  EditorControllerRegistry({
    String initialAmountText = '',
    String initialTitleText = '',
    String initialNoteText = '',
  })  : amountCtrl = TextEditingController(text: initialAmountText),
        titleCtrl = TextEditingController(text: initialTitleText),
        noteCtrl = TextEditingController(text: initialNoteText),
        feeCtrl = TextEditingController(),
        discountCtrl = TextEditingController(),
        amountFocusNode = FocusNode(debugLabel: 'StableEditor.amountFocus'),
        titleFocusNode = FocusNode(debugLabel: 'StableEditor.titleFocus'),
        noteFocusNode = FocusNode(debugLabel: 'StableEditor.noteFocus'),
        formScrollCtrl = ScrollController(),
        wholePaneScrollCtrl = ScrollController() {
    formScrollCtrl.addListener(_recordScrollOffset);
    wholePaneScrollCtrl.addListener(_recordScrollOffset);
  }

  final GlobalKey stableEditorHostKey =
      GlobalKey(debugLabel: 'StableEditorHostGlobalKey');
  final GlobalKey<EditableTextState> amountEditableKey =
      GlobalKey<EditableTextState>(debugLabel: 'StableAmountEditableKey');
  final GlobalKey<EditableTextState> titleEditableKey =
      GlobalKey<EditableTextState>(debugLabel: 'StableTitleEditableKey');
  final GlobalKey<EditableTextState> noteEditableKey =
      GlobalKey<EditableTextState>(debugLabel: 'StableNoteEditableKey');

  final TextEditingController amountCtrl;
  final TextEditingController titleCtrl;
  final TextEditingController noteCtrl;
  final TextEditingController feeCtrl;
  final TextEditingController discountCtrl;

  final FocusNode amountFocusNode;
  final FocusNode titleFocusNode;
  final FocusNode noteFocusNode;

  final ScrollController formScrollCtrl;
  final ScrollController wholePaneScrollCtrl;

  double _preservedScrollOffset = 0.0;
  EditorInteractionSnapshot? _lastSnapshot;

  double get preservedScrollOffset => _preservedScrollOffset;
  EditorInteractionSnapshot? get lastSnapshot => _lastSnapshot;

  FocusNode? get activeFocusNode {
    if (amountFocusNode.hasFocus) {
      return amountFocusNode;
    }
    if (titleFocusNode.hasFocus) {
      return titleFocusNode;
    }
    if (noteFocusNode.hasFocus) {
      return noteFocusNode;
    }
    return null;
  }

  void _recordScrollOffset() {
    if (formScrollCtrl.hasClients && formScrollCtrl.offset > 0.0) {
      _preservedScrollOffset = formScrollCtrl.offset;
    } else if (wholePaneScrollCtrl.hasClients &&
        wholePaneScrollCtrl.offset > 0.0) {
      _preservedScrollOffset = wholePaneScrollCtrl.offset;
    }
  }

  /// 捕获当前输入值（含 `selection` 与 IME `composing`）及滚动偏移快照。
  EditorInteractionSnapshot preserveSelectionAndOffset() {
    _recordScrollOffset();
    final EditorInteractionSnapshot snap = EditorInteractionSnapshot(
      amountValue: amountCtrl.value,
      titleValue: titleCtrl.value,
      noteValue: noteCtrl.value,
      feeValue: feeCtrl.value,
      discountValue: discountCtrl.value,
      amountHadFocus: amountFocusNode.hasFocus,
      titleHadFocus: titleFocusNode.hasFocus,
      noteHadFocus: noteFocusNode.hasFocus,
      formScrollOffset: _preservedScrollOffset,
    );
    _lastSnapshot = snap;
    return snap;
  }

  void dispose() {
    formScrollCtrl
      ..removeListener(_recordScrollOffset)
      ..dispose();
    wholePaneScrollCtrl
      ..removeListener(_recordScrollOffset)
      ..dispose();
    amountCtrl.dispose();
    titleCtrl.dispose();
    noteCtrl.dispose();
    feeCtrl.dispose();
    discountCtrl.dispose();
    amountFocusNode.dispose();
    titleFocusNode.dispose();
    noteFocusNode.dispose();
  }
}
