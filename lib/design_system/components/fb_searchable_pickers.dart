import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:fortuneboot/design_system/components/hig_touch_targets.dart';
import 'package:fortuneboot/design_system/layout/posture_metrics.dart';
import 'package:fortuneboot/design_system/theme/fortune_semantic_theme.dart';
import 'package:fortuneboot/design_system/tokens/registered_hex_whitelist.dart';
import 'package:fortuneboot/design_system/typography/balanced_cjk_label.dart';
import 'package:fortuneboot/design_system/typography/hig_typography_scale.dart';

/// 通用平面/分组可搜索选择项数据契约（L4A 零业务耦合）。
@immutable
class FbPickerOption<T> {
  const FbPickerOption({
    required this.value,
    required this.label,
    this.groupLabel,
    this.subtitle,
    this.subtitleWidget,
    this.trailingBadgeText,
    this.trailingWidget,
    this.leadingIcon,
    this.searchKeywords = const <String>[],
    this.enabled = true,
    this.optionKey,
    this.semanticsLabel,
  });

  final T value;
  final String label;
  final String? groupLabel;
  final String? subtitle;
  final Widget? subtitleWidget;
  final String? trailingBadgeText;
  final Widget? trailingWidget;
  final IconData? leadingIcon;
  final List<String> searchKeywords;
  final bool enabled;
  final Key? optionKey;
  final String? semanticsLabel;

  FbPickerOption<T> withFallbackKey(Key fallbackKey) {
    if (optionKey != null) {
      return this;
    }
    return FbPickerOption<T>(
      value: value,
      label: label,
      groupLabel: groupLabel,
      subtitle: subtitle,
      subtitleWidget: subtitleWidget,
      trailingBadgeText: trailingBadgeText,
      trailingWidget: trailingWidget,
      leadingIcon: leadingIcon,
      searchKeywords: searchKeywords,
      enabled: enabled,
      optionKey: fallbackKey,
      semanticsLabel: semanticsLabel,
    );
  }

  bool matchesQuery(String normalizedQuery) {
    if (normalizedQuery.isEmpty) {
      return true;
    }
    if (label.toLowerCase().contains(normalizedQuery)) {
      return true;
    }
    if (groupLabel != null &&
        groupLabel!.toLowerCase().contains(normalizedQuery)) {
      return true;
    }
    if (subtitle != null && subtitle!.toLowerCase().contains(normalizedQuery)) {
      return true;
    }
    if (trailingBadgeText != null &&
        trailingBadgeText!.toLowerCase().contains(normalizedQuery)) {
      return true;
    }
    for (final String kw in searchKeywords) {
      if (kw.toLowerCase().contains(normalizedQuery)) {
        return true;
      }
    }
    return false;
  }
}

/// 通用三级树节点可搜索选择项契约（支持分类左轨/顶轨联动、标签多选折叠树、父节点选择与搜索拍平路径）。
@immutable
class FbTreePickerNode<T> {
  const FbTreePickerNode({
    required this.value,
    required this.label,
    this.children = const <FbTreePickerNode<Never>>[],
    this.breadcrumb,
    this.subtitle,
    this.trailingBadgeText,
    this.leadingIcon,
    this.searchKeywords = const <String>[],
    this.selectable = true,
    this.nodeKey,
  });

  final T value;
  final String label;
  final List<FbTreePickerNode<T>> children;
  final String? breadcrumb;
  final String? subtitle;
  final String? trailingBadgeText;
  final IconData? leadingIcon;
  final List<String> searchKeywords;
  final bool selectable;
  final Key? nodeKey;

  FbTreePickerNode<T> withRecursiveKeyBuilder(Key Function(T value) builder) {
    return FbTreePickerNode<T>(
      value: value,
      label: label,
      breadcrumb: breadcrumb,
      subtitle: subtitle,
      trailingBadgeText: trailingBadgeText,
      leadingIcon: leadingIcon,
      searchKeywords: searchKeywords,
      selectable: selectable,
      nodeKey: nodeKey ?? builder(value),
      children: <FbTreePickerNode<T>>[
        for (final FbTreePickerNode<T> c in children)
          c.withRecursiveKeyBuilder(builder),
      ],
    );
  }
}

/// 单行紧凑表单触发行（`>= 44×44pt`，左侧图标 + 字段名，右侧已选摘要 + `▾` 指示符，`1.0x~3.0x` 零溢出）。
///
/// 【工程约束 / 防误报】
/// 在 `>= 1.35x ~ 3.0x` 大字阶或极窄宽度下自动切换为上下两行堆叠布局，
/// 确保 `BalancedCjkLabel` 可用宽度恒远大于 `2.5 × scaledFontSize`，彻底杜绝单字竖排与横向越界。
class FbPickerSummaryRow extends StatelessWidget {
  const FbPickerSummaryRow({
    required this.label,
    required this.summaryText,
    super.key,
    this.rowKey,
    this.onTap,
    this.leadingIcon,
    this.placeholder = false,
    this.isPlaceholder,
    this.enabled = true,
    this.isHighlighted = false,
    this.lockedReadOnly = false,
    this.trailingSummaryWidget,
    this.semanticAccent,
    this.semanticsLabel,
  });

  final String label;
  final String summaryText;
  final Key? rowKey;
  final VoidCallback? onTap;
  final IconData? leadingIcon;
  final bool placeholder;
  final bool? isPlaceholder;
  final bool enabled;
  final bool isHighlighted;
  final bool lockedReadOnly;
  final Widget? trailingSummaryWidget;
  final SemanticColorCard? semanticAccent;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final bool expandedScale = scaler is HigTypographyScale
        ? scaler.isExpandedAccessibilityLayout
        : (scaler.scale(10.0) / 10.0) >= 1.35;
    final bool effectivePlaceholder = isPlaceholder ?? placeholder;
    final bool effectiveDisabled = !enabled || lockedReadOnly;
    final bool interactive = enabled && onTap != null && !lockedReadOnly;
    final SemanticColorCard? effectiveAccent =
        semanticAccent ?? (isHighlighted ? semantic.focusBlue : null);

    final Color bg = effectiveDisabled
        ? surfaces.disabledContainer
        : (effectiveAccent != null
            ? effectiveAccent.tintSurface
            : surfaces.insetSurface);
    final Color borderColor = effectiveAccent != null
        ? effectiveAccent.foreground
        : surfaces.inputBorder;
    final Color labelColor =
        effectiveDisabled ? surfaces.mutedInk : surfaces.secondaryInk;
    final Color valueColor = lockedReadOnly
        ? surfaces.primaryInk
        : (!enabled
            ? surfaces.mutedInk
            : (effectivePlaceholder
                ? surfaces.placeholderInk
                : (effectiveAccent?.foreground ?? surfaces.primaryInk)));

    final IconData trailingIcon = lockedReadOnly
        ? Icons.lock_outline_rounded // lock_outline
        : Icons.keyboard_arrow_down_rounded; // keyboard_arrow_down

    final Widget summaryBody = trailingSummaryWidget ??
        BalancedCjkLabel(
          summaryText,
          textAlign: expandedScale ? TextAlign.start : TextAlign.end,
          maxLines: expandedScale ? 3 : 2,
          style: TextStyle(
            fontSize: 13.0,
            fontWeight:
                effectivePlaceholder ? FontWeight.w500 : FontWeight.w600,
            height: 1.28,
            color: valueColor,
          ),
        );

    return HigTouchTarget(
      key: rowKey,
      onTap: interactive ? onTap : null,
      semanticsLabel: semanticsLabel ?? '$label：$summaryText',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12.0),
          border: Border.all(color: borderColor),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final bool stackVertically = expandedScale ||
                  (constraints.maxWidth.isFinite &&
                      constraints.maxWidth < 250.0);
              if (stackVertically) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        if (leadingIcon != null) ...<Widget>[
                          Icon(leadingIcon, size: 17.0, color: labelColor),
                          const SizedBox(width: 6.0),
                        ],
                        Expanded(
                          child: BalancedCjkLabel(
                            label,
                            style: TextStyle(
                              fontSize: 12.0,
                              fontWeight: FontWeight.w600,
                              height: 1.25,
                              color: labelColor,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6.0),
                        Icon(
                          trailingIcon,
                          size: 18.0,
                          color: effectiveDisabled
                              ? surfaces.mutedInk
                              : surfaces.secondaryInk,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4.0),
                    summaryBody,
                  ],
                );
              }

              return Row(
                children: <Widget>[
                  if (leadingIcon != null) ...<Widget>[
                    Icon(leadingIcon, size: 17.0, color: labelColor),
                    const SizedBox(width: 6.0),
                  ],
                  Flexible(
                    flex: 4,
                    child: BalancedCjkLabel(
                      label,
                      style: TextStyle(
                        fontSize: 13.0,
                        fontWeight: FontWeight.w600,
                        height: 1.28,
                        color: labelColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10.0),
                  Expanded(
                    flex: 6,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: summaryBody,
                    ),
                  ),
                  const SizedBox(width: 4.0),
                  Icon(
                    trailingIcon,
                    size: 18.0,
                    color: effectiveDisabled
                        ? surfaces.mutedInk
                        : surfaces.secondaryInk,
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// 紧凑快捷触发胶囊（`>= 44×44pt`，带图标、当前状态摘要与展开小箭头 `▾`，适用于记账台底部二级属性栏）。
class FbQuickTriggerChip extends StatelessWidget {
  const FbQuickTriggerChip({
    required this.label,
    super.key,
    this.onTap,
    this.leadingIcon,
    this.active = false,
    this.showDropdownChevron = true,
    this.semanticCard,
    this.semanticsLabel,
  });

  final String label;
  final VoidCallback? onTap;
  final IconData? leadingIcon;
  final bool active;
  final bool showDropdownChevron;
  final SemanticColorCard? semanticCard;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final SemanticColorCard accent = semanticCard ?? semantic.focusBlue;

    final Color bg = active ? accent.tintSurface : surfaces.insetSurface;
    final Color fg = active ? accent.foreground : surfaces.primaryInk;
    final Color border = active ? accent.foreground : surfaces.inputBorder;

    return HigTouchTarget(
      onTap: onTap,
      selected: active,
      semanticsLabel: semanticsLabel ?? label,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12.0),
          border: Border.all(color: border),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 8.0),
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final double reservedWidth = (leadingIcon != null ? 20.0 : 0.0) +
                  (showDropdownChevron ? 18.0 : 0.0);
              final double maxTextW = constraints.maxWidth.isFinite
                  ? math.max(0.0, constraints.maxWidth - reservedWidth)
                  : double.infinity;
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (leadingIcon != null) ...<Widget>[
                    Icon(leadingIcon, size: 15.0, color: fg),
                    const SizedBox(width: 5.0),
                  ],
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: maxTextW),
                    child: BalancedCjkLabel(
                      label,
                      style: TextStyle(
                        fontSize: 12.0,
                        fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                        height: 1.25,
                        color: fg,
                      ),
                    ),
                  ),
                  if (showDropdownChevron) ...<Widget>[
                    const SizedBox(width: 2.0),
                    Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 15.0,
                      color: fg,
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// 局部自适应模态浮层容器辅助函数（严格遵守折痕隔离禁区与 58 色白名单，绝不侵入 `BusinessModalKind` 16/16 路由双射）。
Future<R?> showFbAdaptivePickerOverlay<R>({
  required BuildContext context,
  required WidgetBuilder builder,
  double mobileHeightFactor = 0.88,
}) {
  final ThemeData hostTheme = Theme.of(context);
  final double clampedFactor = mobileHeightFactor.clamp(0.45, 0.92);
  return showGeneralDialog<R>(
    context: context,
    barrierDismissible: true,
    barrierLabel: '关闭选择面板',
    barrierColor: HigColorTokens.oledCanvasDark.withValues(alpha: 0.42),
    transitionDuration: const Duration(milliseconds: 160),
    pageBuilder: (
      BuildContext dialogContext,
      Animation<double> animation,
      Animation<double> secondaryAnimation,
    ) {
      final MediaQueryData mq = MediaQuery.of(dialogContext);
      final PostureMetrics posture = PostureMetrics.fromMediaQuery(mq);
      final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
      final FortuneSurfacePalette surfaces = semantic.surfaces;
      final Size vp = posture.viewportSize;

      late final Rect hostBounds;
      late final Alignment alignment;
      late final BoxConstraints panelConstraints;
      late final BorderRadius borderRadius;

      switch (posture.layoutProfile) {
        case LayoutProfile.foldableDualScreen:
          final Rect rightWing = posture.secondaryPaneRect ?? (Offset.zero & vp);
          hostBounds = rightWing;
          alignment = Alignment.center;
          panelConstraints = BoxConstraints(
            maxWidth: math.min(400.0, math.max(240.0, rightWing.width - 20.0)),
            maxHeight: math.max(220.0, rightWing.height * clampedFactor),
          );
          borderRadius = BorderRadius.circular(20.0);

        case LayoutProfile.foldableTabletopHalfOpened:
          final Rect topHalf = posture.primaryPaneRect ?? (Offset.zero & vp);
          hostBounds = topHalf;
          alignment = Alignment.center;
          panelConstraints = BoxConstraints(
            maxWidth: math.min(460.0, math.max(240.0, topHalf.width - 20.0)),
            maxHeight: math.max(160.0, topHalf.height - 12.0),
          );
          borderRadius = BorderRadius.circular(18.0);

        case LayoutProfile.tabletDualPaneCompactRail:
        case LayoutProfile.tabletDualPaneExpandedTree:
        case LayoutProfile.tabletThreeColumnWorkspace:
          hostBounds = Offset.zero & vp;
          alignment = Alignment.center;
          panelConstraints = BoxConstraints(
            maxWidth: math.min(480.0, math.max(260.0, vp.width - 32.0)),
            maxHeight: math.min(
              660.0,
              math.max(240.0, vp.height * clampedFactor),
            ),
          );
          borderRadius = BorderRadius.circular(20.0);

        case LayoutProfile.phoneCompact:
          hostBounds = Offset.zero & vp;
          alignment = Alignment.bottomCenter;
          final double targetHeight = math.max(
            240.0,
            vp.height * clampedFactor - mq.viewInsets.bottom * 0.5,
          );
          panelConstraints = BoxConstraints(
            minWidth: vp.width,
            maxWidth: vp.width,
            maxHeight: math.min(vp.height * 0.92, targetHeight),
          );
          borderRadius = const BorderRadius.vertical(
            top: Radius.circular(22.0),
          );
      }

      return Theme(
        data: hostTheme,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            Positioned.fromRect(
              rect: hostBounds,
              child: Align(
                alignment: alignment,
                child: Padding(
                  padding: EdgeInsets.only(
                    bottom: posture.layoutProfile == LayoutProfile.phoneCompact
                        ? mq.viewInsets.bottom
                        : 0.0,
                  ),
                  child: ConstrainedBox(
                    key: const ValueKey<String>('fb_adaptive_picker_sheet_card'),
                    constraints: panelConstraints,
                    child: Material(
                      type: MaterialType.transparency,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: surfaces.sheetNeutral,
                          borderRadius: borderRadius,
                          border: Border.all(color: surfaces.cardDivider),
                        ),
                        child: ClipRRect(
                          borderRadius: borderRadius,
                          child: builder(dialogContext),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

/// 通用可搜索分组/列表底部选择面板（支持单选点选即回填、多选「清空」+「完成 (N)」、分组小标题与空结果提示）。
class FbSearchablePickerSheet<T> extends StatefulWidget {
  const FbSearchablePickerSheet({
    required this.title,
    required this.options,
    super.key,
    this.multiSelect = false,
    this.initialSelectedValue,
    this.initialSelectedValues = const <Never>{},
    this.allowClearSingle = false,
    this.clearSingleLabel = '不限 / 未选择',
    this.searchHintText = '搜索名称或编码...',
    this.emptyResultText = '未找到匹配项',
  });

  final String title;
  final List<FbPickerOption<T>> options;
  final bool multiSelect;
  final T? initialSelectedValue;
  final Set<T> initialSelectedValues;
  final bool allowClearSingle;
  final String clearSingleLabel;
  final String searchHintText;
  final String emptyResultText;

  /// 统一打开单选/多选可搜索面板便捷入口，返回 `Set<T>?`（关闭或取消返回 `null`）。
  static Future<Set<T>?> show<T>({
    required BuildContext context,
    required String title,
    required List<FbPickerOption<T>> options,
    String searchHint = '搜索名称或编码...',
    Set<T> initialSelected = const <Never>{},
    bool multiSelect = false,
    bool allowClearSingle = false,
    String clearSingleLabel = '不限 / 清除已选',
    Key Function(T value)? optionKeyBuilder,
    ValueChanged<T>? onSingleSelected,
    ValueChanged<Set<T>>? onMultiConfirmed,
  }) async {
    final List<FbPickerOption<T>> resolvedOptions = optionKeyBuilder == null
        ? options
        : <FbPickerOption<T>>[
            for (final FbPickerOption<T> opt in options)
              opt.withFallbackKey(optionKeyBuilder(opt.value)),
          ];
    final bool effectiveMulti = multiSelect || onMultiConfirmed != null;
    if (effectiveMulti) {
      final Set<T>? pickedMulti = await showMulti<T>(
        context: context,
        title: title,
        options: resolvedOptions,
        initialSelectedValues: initialSelected,
        searchHintText: searchHint,
      );
      if (pickedMulti != null) {
        onMultiConfirmed?.call(pickedMulti);
      }
      return pickedMulti;
    }
    bool wasCleared = false;
    final FbPickerOption<T>? picked = await showSingle<T>(
      context: context,
      title: title,
      options: resolvedOptions,
      initialSelectedValue:
          initialSelected.isEmpty ? null : initialSelected.first,
      searchHintText: searchHint,
      allowClear: allowClearSingle,
      clearLabel: clearSingleLabel,
      onCleared: () {
        wasCleared = true;
      },
    );
    if (wasCleared) {
      return <T>{};
    }
    if (picked == null) {
      return null;
    }
    onSingleSelected?.call(picked.value);
    return <T>{picked.value};
  }

  /// 打开单选可搜索面板：返回用户选中的 `FbPickerOption<T>?`（点击遮罩或关闭返回 `null`；若启用清除单选则通过回调处理）。
  static Future<FbPickerOption<T>?> showSingle<T>({
    required BuildContext context,
    required String title,
    required List<FbPickerOption<T>> options,
    T? initialSelectedValue,
    String searchHintText = '搜索名称或编码...',
    String emptyResultText = '未找到匹配项',
    bool allowClear = false,
    String clearLabel = '不限 / 清除已选',
    VoidCallback? onCleared,
  }) async {
    final _SinglePickOutcome<T>? outcome =
        await showFbAdaptivePickerOverlay<_SinglePickOutcome<T>>(
      context: context,
      builder: (BuildContext ctx) => FbSearchablePickerSheet<T>(
        title: title,
        options: options,
        initialSelectedValue: initialSelectedValue,
        searchHintText: searchHintText,
        emptyResultText: emptyResultText,
        allowClearSingle: allowClear,
        clearSingleLabel: clearLabel,
      ),
    );
    if (outcome == null) {
      return null;
    }
    if (outcome.cleared) {
      onCleared?.call();
      return null;
    }
    return outcome.option;
  }

  /// 打开多选可搜索面板：点击「完成 (N)」返回新的 `Set<T>`，点击关闭或背景遮罩返回 `null`（不改动原状态）。
  static Future<Set<T>?> showMulti<T>({
    required BuildContext context,
    required String title,
    required List<FbPickerOption<T>> options,
    required Set<T> initialSelectedValues,
    String searchHintText = '搜索名称...',
    String emptyResultText = '未找到匹配项',
  }) {
    return showFbAdaptivePickerOverlay<Set<T>>(
      context: context,
      builder: (BuildContext ctx) => FbSearchablePickerSheet<T>(
        title: title,
        options: options,
        multiSelect: true,
        initialSelectedValues: initialSelectedValues,
        searchHintText: searchHintText,
        emptyResultText: emptyResultText,
      ),
    );
  }

  @override
  State<FbSearchablePickerSheet<T>> createState() =>
      _FbSearchablePickerSheetState<T>();
}

class _SinglePickOutcome<T> {
  const _SinglePickOutcome({this.option, this.cleared = false});

  final FbPickerOption<T>? option;
  final bool cleared;
}

class _FbSearchablePickerSheetState<T>
    extends State<FbSearchablePickerSheet<T>> {
  final TextEditingController _searchCtrl = TextEditingController();
  late Set<T> _workingMultiSelected;

  @override
  void initState() {
    super.initState();
    _workingMultiSelected = Set<T>.from(widget.initialSelectedValues);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    const HigTextStyles textStyles = HigTextStyles();
    final String normalizedQuery = _searchCtrl.text.trim().toLowerCase();

    final List<FbPickerOption<T>> filtered = widget.options
        .where((FbPickerOption<T> opt) => opt.matchesQuery(normalizedQuery))
        .toList(growable: false);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // 顶部常驻标题与动作栏
        Padding(
          padding: const EdgeInsets.fromLTRB(16.0, 12.0, 12.0, 8.0),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8.0,
            runSpacing: 6.0,
            children: <Widget>[
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 120.0),
                child: BalancedCjkLabel(
                  widget.title,
                  style: textStyles.cardTitle(color: surfaces.primaryInk),
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (widget.multiSelect) ...<Widget>[
                    HigButton(
                      key: const ValueKey<String>('fb_picker_multi_clear_btn'),
                      label: '清空',
                      variant: HigButtonVariant.secondary,
                      onPressed: _workingMultiSelected.isEmpty
                          ? null
                          : () => setState(() => _workingMultiSelected.clear()),
                    ),
                    const SizedBox(width: 8.0),
                    HigButton(
                      key: const ValueKey<String>('fb_picker_multi_done_btn'),
                      label: '完成 (${_workingMultiSelected.length})',
                      onPressed: () => Navigator.of(context).pop(
                        Set<T>.from(_workingMultiSelected),
                      ),
                    ),
                    const SizedBox(width: 6.0),
                  ],
                  HigTouchTarget(
                    key: const ValueKey<String>('fb_picker_close_btn'),
                    semanticsLabel: '关闭选择面板',
                    onTap: () => Navigator.of(context).pop(),
                    child: Center(
                      child: Icon(
                        Icons.close_rounded,
                        size: 22.0,
                        color: surfaces.secondaryInk,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        // 即时搜索框（独立整行保证 >= 120pt 宽度与 hintMaxLines >= 2，对齐 G-M1-05）
        Padding(
          padding: const EdgeInsets.fromLTRB(16.0, 0.0, 16.0, 10.0),
          child: Row(
            children: <Widget>[
              Expanded(
                child: TextField(
                  key: const ValueKey<String>('fb_picker_search_textfield'),
                  controller: _searchCtrl,
                  onChanged: (_) => setState(() {}),
                  style: TextStyle(fontSize: 14.0, color: surfaces.primaryInk),
                  decoration: InputDecoration(
                    hintText: widget.searchHintText,
                    hintMaxLines: 2,
                    isDense: true,
                    filled: true,
                    fillColor: surfaces.insetSurface,
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      size: 18.0,
                      color: surfaces.mutedInk,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12.0,
                      vertical: 11.0,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12.0),
                      borderSide: BorderSide(color: surfaces.inputBorder),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12.0),
                      borderSide: BorderSide(color: surfaces.inputBorder),
                    ),
                  ),
                ),
              ),
              if (_searchCtrl.text.isNotEmpty) ...<Widget>[
                const SizedBox(width: 8.0),
                HigIconButton(
                  key: const ValueKey<String>('fb_picker_search_clear_btn'),
                  icon: Icons.close_rounded,
                  semanticsLabel: '清空搜索词',
                  onPressed: () {
                    _searchCtrl.clear();
                    setState(() {});
                  },
                ),
              ],
            ],
          ),
        ),

        DecoratedBox(
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: surfaces.cardDivider)),
          ),
          child: const SizedBox(height: 1.0),
        ),

        // 选项列表主体
        Flexible(
          child: filtered.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: BalancedCjkLabel(
                      widget.emptyResultText,
                      textAlign: TextAlign.center,
                      style: textStyles.bodyPrimary(color: surfaces.mutedInk),
                    ),
                  ),
                )
              : ListView.builder(
                  key: const ValueKey<String>('fb_picker_options_listview'),
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(12.0, 8.0, 12.0, 20.0),
                  itemCount: filtered.length +
                      (!widget.multiSelect && widget.allowClearSingle ? 1 : 0),
                  itemBuilder: (BuildContext context, int rawIndex) {
                    if (!widget.multiSelect &&
                        widget.allowClearSingle &&
                        rawIndex == 0) {
                      final bool noneSelected =
                          widget.initialSelectedValue == null;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 6.0),
                        child: _buildClearOptionTile(
                          context: context,
                          semantic: semantic,
                          surfaces: surfaces,
                          selected: noneSelected,
                        ),
                      );
                    }

                    final int index =
                        (!widget.multiSelect && widget.allowClearSingle)
                            ? rawIndex - 1
                            : rawIndex;
                    final FbPickerOption<T> item = filtered[index];
                    final String? prevGroup =
                        index > 0 ? filtered[index - 1].groupLabel : null;
                    final bool showGroupHeader = item.groupLabel != null &&
                        item.groupLabel!.trim().isNotEmpty &&
                        item.groupLabel != prevGroup;

                    final bool isSelected = widget.multiSelect
                        ? _workingMultiSelected.contains(item.value)
                        : widget.initialSelectedValue == item.value;

                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        if (showGroupHeader)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(
                              6.0,
                              10.0,
                              6.0,
                              4.0,
                            ),
                            child: BalancedCjkLabel(
                              item.groupLabel!,
                              style: TextStyle(
                                fontSize: 11.0,
                                fontWeight: FontWeight.w700,
                                color: surfaces.mutedInk,
                              ),
                            ),
                          ),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4.0),
                          child: _buildOptionTile(
                            context: context,
                            semantic: semantic,
                            surfaces: surfaces,
                            item: item,
                            selected: isSelected,
                          ),
                        ),
                      ],
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildClearOptionTile({
    required BuildContext context,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required bool selected,
  }) {
    return HigTouchTarget(
      key: const ValueKey<String>('fb_picker_clear_single_option'),
      selected: selected,
      semanticsLabel: widget.clearSingleLabel,
      onTap: () => Navigator.of(context).pop(
        _SinglePickOutcome<T>(cleared: true),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: selected
              ? semantic.focusBlue.tintSurface
              : surfaces.cardPrimary,
          borderRadius: BorderRadius.circular(12.0),
          border: Border.all(
            color: selected
                ? semantic.focusBlue.foreground
                : surfaces.cardDivider,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
          child: Row(
            children: <Widget>[
              Expanded(
                child: BalancedCjkLabel(
                  widget.clearSingleLabel,
                  style: TextStyle(
                    fontSize: 14.0,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected
                        ? semantic.focusBlue.foreground
                        : surfaces.secondaryInk,
                  ),
                ),
              ),
              if (selected)
                Icon(
                  Icons.check_circle_rounded,
                  size: 18.0,
                  color: semantic.focusBlue.foreground,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOptionTile({
    required BuildContext context,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required FbPickerOption<T> item,
    required bool selected,
  }) {
    final Color bg = !item.enabled
        ? surfaces.disabledContainer
        : (selected ? semantic.focusBlue.tintSurface : surfaces.cardPrimary);
    final Color fg = !item.enabled
        ? surfaces.disabledForeground
        : (selected ? semantic.focusBlue.foreground : surfaces.primaryInk);
    final Color border = selected
        ? semantic.focusBlue.foreground
        : surfaces.cardDivider;

    return HigTouchTarget(
      key: item.optionKey,
      selected: selected,
      semanticsLabel: item.semanticsLabel ?? item.label,
      onTap: !item.enabled
          ? null
          : () {
              if (widget.multiSelect) {
                setState(() {
                  if (_workingMultiSelected.contains(item.value)) {
                    _workingMultiSelected.remove(item.value);
                  } else {
                    _workingMultiSelected.add(item.value);
                  }
                });
              } else {
                Navigator.of(context).pop(
                  _SinglePickOutcome<T>(option: item),
                );
              }
            },
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12.0),
          border: Border.all(color: border),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
          child: Row(
            children: <Widget>[
              if (item.leadingIcon != null) ...<Widget>[
                Icon(item.leadingIcon, size: 18.0, color: fg),
                const SizedBox(width: 8.0),
              ],
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    BalancedCjkLabel(
                      item.label,
                      style: TextStyle(
                        fontSize: 14.0,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w600,
                        height: 1.28,
                        color: fg,
                      ),
                    ),
                    if (item.subtitleWidget != null) ...<Widget>[
                      const SizedBox(height: 3.0),
                      item.subtitleWidget!,
                    ] else if (item.subtitle != null &&
                        item.subtitle!.trim().isNotEmpty) ...<Widget>[
                      const SizedBox(height: 2.0),
                      BalancedCjkLabel(
                        item.subtitle!,
                        style: TextStyle(
                          fontSize: 11.5,
                          height: 1.25,
                          color: surfaces.mutedInk,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (item.trailingWidget != null) ...<Widget>[
                const SizedBox(width: 8.0),
                item.trailingWidget!,
              ] else if (item.trailingBadgeText != null &&
                  item.trailingBadgeText!.trim().isNotEmpty) ...<Widget>[
                const SizedBox(width: 8.0),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: surfaces.insetSurface,
                    borderRadius: BorderRadius.circular(8.0),
                    border: Border.all(color: surfaces.cardDivider),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7.0,
                      vertical: 3.0,
                    ),
                    child: BalancedCjkLabel(
                      item.trailingBadgeText!,
                      style: TextStyle(
                        fontSize: 11.0,
                        fontWeight: FontWeight.w600,
                        color: surfaces.secondaryInk,
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 8.0),
              Icon(
                widget.multiSelect
                    ? (selected
                        ? Icons.check_box_rounded
                        : Icons.check_box_outline_blank_rounded)
                    : (selected
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded),
                size: 18.0,
                color: selected
                    ? semantic.focusBlue.foreground
                    : surfaces.mutedInk,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 可搜索三级树单选/多选底部选择面板（`UI-P4` 真·三级分类双栏交互升级）：
/// - 分类双栏模式（`useSplitRootRail = true`）：
///   * 左栏（宽约 `108pt`）：浅灰沉静底色栏，选中项为纯白卡片面 + 左侧 `3pt` 品牌主色细竖条 + 加粗主色文字（零粗蓝框）；
///   * 右栏：顶部首行提供低调清爽的 `选择「<一级名>」全部` 直选入口；下方所有二级分类默认处于收起态（仅当初始已选中某三级子项时自动展开对应二级节点定位）；
///   * 二级无三级子项：整行点击即选中该二级分类并关闭；
///   * 二级含三级子项：左中主体区域（旋转箭头 `▸ / ▾` + 二级名称 + 柔和子项数量微标）点击原地平滑展开/收起三级子分类；右侧独立 `>= 44×44pt` 单选圆圈热区点击直接选中该二级分类本身并关闭；展开的三级子分类带清晰缩进与纵向树导轨细线，点击即选并关闭；
///   * `>= 2.0x ~ 3.0x` 极限大字号或超窄容器下，左栏自动转为顶部横向无框一级滑轨防挤压；
/// - 折叠树模式（`useSplitRootRail = false`，如标签多选、所属上级选择）：清晰三级缩进折叠树 + 多选态顶部已选胶囊快删条；
/// - 搜索态：即时拍平检索全量一/二/三级节点并清晰展示 `一级 / 二级 / 三级` 完整路径，点击即选。
class FbHierarchicalPickerSheet<T> extends StatefulWidget {
  const FbHierarchicalPickerSheet({
    required this.title,
    required this.roots,
    super.key,
    this.multiSelect = false,
    this.useSplitRootRail = false,
    this.initialSelectedValue,
    this.initialSelectedValues = const <Never>{},
    this.rootSentinelOption,
    this.searchHintText = '搜索分类名称...',
    this.emptyResultText = '未找到匹配节点',
  });

  final String title;
  final List<FbTreePickerNode<T>> roots;
  final bool multiSelect;
  final bool useSplitRootRail;
  final T? initialSelectedValue;
  final Set<T> initialSelectedValues;

  /// 可选顶层特殊单选项（例如父级选择器的 `无（作为一级分类）` -> `value = -1`）。
  final FbPickerOption<T>? rootSentinelOption;
  final String searchHintText;
  final String emptyResultText;

  /// 统一打开三级树单选/多选面板便捷入口，返回 `Set<T>?`（关闭或取消返回 `null`）。
  static Future<Set<T>?> show<T>({
    required BuildContext context,
    required String title,
    required List<FbTreePickerNode<T>> roots,
    String searchHint = '搜索分类名称...',
    Set<T> initialSelected = const <Never>{},
    bool multiSelect = false,
    bool useSplitFirstLevelRail = false,
    bool useSplitRailOnTwoPlusLevels = false,
    FbPickerOption<T>? rootSentinelOption,
    Key Function(T value)? optionKeyBuilder,
    ValueChanged<T>? onSingleSelected,
    ValueChanged<Set<T>>? onMultiConfirmed,
  }) async {
    final List<FbTreePickerNode<T>> resolvedRoots = optionKeyBuilder == null
        ? roots
        : <FbTreePickerNode<T>>[
            for (final FbTreePickerNode<T> r in roots)
              r.withRecursiveKeyBuilder(optionKeyBuilder),
          ];
    final bool effectiveSplit =
        useSplitFirstLevelRail || useSplitRailOnTwoPlusLevels;
    final bool effectiveMulti = multiSelect || onMultiConfirmed != null;
    if (effectiveMulti) {
      final Set<T>? pickedMulti = await showMulti<T>(
        context: context,
        title: title,
        roots: resolvedRoots,
        initialSelectedValues: initialSelected,
        useSplitRootRail: effectiveSplit,
        searchHintText: searchHint,
      );
      if (pickedMulti != null) {
        onMultiConfirmed?.call(pickedMulti);
      }
      return pickedMulti;
    }
    final T? picked = await showSingle<T>(
      context: context,
      title: title,
      roots: resolvedRoots,
      initialSelectedValue:
          initialSelected.isEmpty ? null : initialSelected.first,
      useSplitRootRail: effectiveSplit,
      rootSentinelOption: rootSentinelOption,
      searchHintText: searchHint,
    );
    if (picked == null) {
      return null;
    }
    onSingleSelected?.call(picked);
    return <T>{picked};
  }

  /// 打开三级树单选面板。
  static Future<T?> showSingle<T>({
    required BuildContext context,
    required String title,
    required List<FbTreePickerNode<T>> roots,
    T? initialSelectedValue,
    bool useSplitRootRail = false,
    FbPickerOption<T>? rootSentinelOption,
    String searchHintText = '搜索分类名称...',
    String emptyResultText = '未找到匹配节点',
  }) async {
    final _TreeSinglePickOutcome<T>? outcome =
        await showFbAdaptivePickerOverlay<_TreeSinglePickOutcome<T>>(
      context: context,
      builder: (BuildContext ctx) => FbHierarchicalPickerSheet<T>(
        title: title,
        roots: roots,
        useSplitRootRail: useSplitRootRail,
        initialSelectedValue: initialSelectedValue,
        rootSentinelOption: rootSentinelOption,
        searchHintText: searchHintText,
        emptyResultText: emptyResultText,
      ),
    );
    return outcome?.value;
  }

  /// 打开三级树多选面板（点击「完成 (N)」返回 `Set<T>`，关闭返回 `null`）。
  static Future<Set<T>?> showMulti<T>({
    required BuildContext context,
    required String title,
    required List<FbTreePickerNode<T>> roots,
    required Set<T> initialSelectedValues,
    bool useSplitRootRail = false,
    String searchHintText = '搜索标签名称...',
    String emptyResultText = '未找到匹配标签',
  }) {
    return showFbAdaptivePickerOverlay<Set<T>>(
      context: context,
      builder: (BuildContext ctx) => FbHierarchicalPickerSheet<T>(
        title: title,
        roots: roots,
        multiSelect: true,
        useSplitRootRail: useSplitRootRail,
        initialSelectedValues: initialSelectedValues,
        searchHintText: searchHintText,
        emptyResultText: emptyResultText,
      ),
    );
  }

  @override
  State<FbHierarchicalPickerSheet<T>> createState() =>
      _FbHierarchicalPickerSheetState<T>();
}

class _TreeSinglePickOutcome<T> {
  const _TreeSinglePickOutcome(this.value);

  final T value;
}

class _FlattenedTreeEntry<T> {
  const _FlattenedTreeEntry({
    required this.node,
    required this.depth,
    required this.breadcrumb,
    required this.parentBreadcrumb,
  });

  final FbTreePickerNode<T> node;
  final int depth;
  final String breadcrumb;
  final String parentBreadcrumb;
}

class _FbHierarchicalPickerSheetState<T>
    extends State<FbHierarchicalPickerSheet<T>> {
  final TextEditingController _searchCtrl = TextEditingController();
  late Set<T> _workingMultiSelected;
  late Set<T> _expandedNodes;
  late Set<T> _expandedSplitL2Nodes;
  int _activeRootIndex = 0;

  late List<_FlattenedTreeEntry<T>> _allFlattenedEntries;
  late Map<T, String> _labelByValue;

  @override
  void initState() {
    super.initState();
    _workingMultiSelected = Set<T>.from(widget.initialSelectedValues);
    _expandedNodes = <T>{};
    _expandedSplitL2Nodes = <T>{};
    _rebuildIndex();
    _initializeDefaultExpansionAndActiveRoot();
  }

  @override
  void didUpdateWidget(covariant FbHierarchicalPickerSheet<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.roots != widget.roots) {
      _rebuildIndex();
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _rebuildIndex() {
    final List<_FlattenedTreeEntry<T>> entries = <_FlattenedTreeEntry<T>>[];
    final Map<T, String> labels = <T, String>{};

    void walk(FbTreePickerNode<T> node, int depth, List<String> ancestors) {
      final String parentPath = ancestors.join(' / ');
      final List<String> nextPath = <String>[...ancestors, node.label];
      final String fullPath = nextPath.join(' / ');
      labels[node.value] = node.label;
      entries.add(
        _FlattenedTreeEntry<T>(
          node: node,
          depth: depth,
          breadcrumb: fullPath,
          parentBreadcrumb: parentPath,
        ),
      );
      for (final FbTreePickerNode<T> child in node.children) {
        walk(child, depth + 1, nextPath);
      }
    }

    for (final FbTreePickerNode<T> root in widget.roots) {
      walk(root, 0, const <String>[]);
    }
    _allFlattenedEntries = entries;
    _labelByValue = labels;
  }

  void _initializeDefaultExpansionAndActiveRoot() {
    for (int i = 0; i < widget.roots.length; i++) {
      final FbTreePickerNode<T> r = widget.roots[i];
      if (r.children.isNotEmpty) {
        _expandedNodes.add(r.value);
      }
      if (_subtreeContainsTarget(r)) {
        _activeRootIndex = i;
        _expandSubtreePath(r);
        // 双栏分类模式：所有二级默认收起；仅当初始选中项恰好是某个二级节点下的三级子项时，自动展开该二级节点定位
        for (final FbTreePickerNode<T> l2 in r.children) {
          if (l2.children.any(_subtreeContainsTarget)) {
            _expandedSplitL2Nodes.add(l2.value);
          }
        }
      }
    }
  }

  bool _isValueSelected(T value) {
    return widget.multiSelect
        ? _workingMultiSelected.contains(value)
        : widget.initialSelectedValue == value;
  }

  bool _subtreeContainsTarget(FbTreePickerNode<T> node) {
    if (_isValueSelected(node.value)) {
      return true;
    }
    for (final FbTreePickerNode<T> c in node.children) {
      if (_subtreeContainsTarget(c)) {
        return true;
      }
    }
    return false;
  }

  bool _expandSubtreePath(FbTreePickerNode<T> node) {
    bool hit = _isValueSelected(node.value);
    for (final FbTreePickerNode<T> c in node.children) {
      if (_expandSubtreePath(c)) {
        hit = true;
      }
    }
    if (hit && node.children.isNotEmpty) {
      _expandedNodes.add(node.value);
    }
    return hit;
  }

  void _handleSelectValue(T value) {
    if (widget.multiSelect) {
      setState(() {
        if (_workingMultiSelected.contains(value)) {
          _workingMultiSelected.remove(value);
        } else {
          _workingMultiSelected.add(value);
        }
      });
    } else {
      Navigator.of(context).pop(_TreeSinglePickOutcome<T>(value));
    }
  }

  void _selectActiveRoot(int index) {
    setState(() {
      _activeRootIndex = index;
      // 切换或点击左栏一级分类时，右侧所有二级分类默认处于收起态
      _expandedSplitL2Nodes.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    const HigTextStyles textStyles = HigTextStyles();
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final double scaleFactor = scaler is HigTypographyScale
        ? scaler.scaleFactor
        : (scaler.scale(10.0) / 10.0);
    final bool expandedScale = scaler is HigTypographyScale
        ? scaler.isExpandedAccessibilityLayout
        : scaleFactor >= 1.35;
    final bool extremeScale2x = scaleFactor >= 2.0;
    final String normalizedQuery = _searchCtrl.text.trim().toLowerCase();

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // 顶部干净标题栏 + 右上角无框 `×`
        Padding(
          padding: const EdgeInsets.fromLTRB(16.0, 10.0, 8.0, 6.0),
          child: (!widget.multiSelect)
              ? Row(
                  children: <Widget>[
                    Expanded(
                      child: BalancedCjkLabel(
                        widget.title,
                        style: textStyles.cardTitle(color: surfaces.primaryInk),
                      ),
                    ),
                    HigTouchTarget(
                      key: const ValueKey<String>('fb_tree_picker_close_btn'),
                      semanticsLabel: '关闭选择面板',
                      onTap: () => Navigator.of(context).pop(),
                      child: Center(
                        child: Icon(
                          Icons.close_rounded,
                          size: 22.0,
                          color: surfaces.secondaryInk,
                        ),
                      ),
                    ),
                  ],
                )
              : Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8.0,
                  runSpacing: 6.0,
                  children: <Widget>[
                    ConstrainedBox(
                      constraints: const BoxConstraints(minWidth: 120.0),
                      child: BalancedCjkLabel(
                        widget.title,
                        style: textStyles.cardTitle(color: surfaces.primaryInk),
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        HigButton(
                          key: const ValueKey<String>(
                            'fb_tree_picker_multi_clear_btn',
                          ),
                          label: '清空',
                          variant: HigButtonVariant.secondary,
                          onPressed: _workingMultiSelected.isEmpty
                              ? null
                              : () =>
                                  setState(() => _workingMultiSelected.clear()),
                        ),
                        const SizedBox(width: 8.0),
                        HigButton(
                          key: const ValueKey<String>(
                            'fb_tree_picker_multi_done_btn',
                          ),
                          label: '完成 (${_workingMultiSelected.length})',
                          onPressed: () => Navigator.of(context).pop(
                            Set<T>.from(_workingMultiSelected),
                          ),
                        ),
                        const SizedBox(width: 4.0),
                        HigTouchTarget(
                          key: const ValueKey<String>(
                            'fb_tree_picker_close_btn',
                          ),
                          semanticsLabel: '关闭选择面板',
                          onTap: () => Navigator.of(context).pop(),
                          child: Center(
                            child: Icon(
                              Icons.close_rounded,
                              size: 22.0,
                              color: surfaces.secondaryInk,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
        ),

        // 即时搜索框（独立整行保证 >= 120pt 宽度与 hintMaxLines >= 2）
        Padding(
          padding: const EdgeInsets.fromLTRB(16.0, 0.0, 16.0, 10.0),
          child: Row(
            children: <Widget>[
              Expanded(
                child: TextField(
                  key: const ValueKey<String>(
                    'fb_tree_picker_search_textfield',
                  ),
                  controller: _searchCtrl,
                  onChanged: (_) => setState(() {}),
                  style: TextStyle(fontSize: 14.0, color: surfaces.primaryInk),
                  decoration: InputDecoration(
                    hintText: widget.searchHintText,
                    hintMaxLines: 2,
                    isDense: true,
                    filled: true,
                    fillColor: surfaces.insetSurface,
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      size: 18.0,
                      color: surfaces.mutedInk,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12.0,
                      vertical: 10.0,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10.0),
                      borderSide: BorderSide(color: surfaces.cardDivider),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10.0),
                      borderSide: BorderSide(color: surfaces.cardDivider),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10.0),
                      borderSide: BorderSide(
                        color: semantic.focusBlue.foreground,
                      ),
                    ),
                  ),
                ),
              ),
              if (_searchCtrl.text.isNotEmpty) ...<Widget>[
                const SizedBox(width: 6.0),
                HigTouchTarget(
                  key: const ValueKey<String>(
                    'fb_tree_picker_search_clear_btn',
                  ),
                  semanticsLabel: '清空搜索词',
                  onTap: () {
                    _searchCtrl.clear();
                    setState(() {});
                  },
                  child: Center(
                    child: Icon(
                      Icons.cancel_rounded,
                      size: 18.0,
                      color: surfaces.mutedInk,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),

        // 多选态顶部已选摘要快删条
        if (widget.multiSelect && _workingMultiSelected.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16.0, 0.0, 16.0, 8.0),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _workingMultiSelected.map((T val) {
                  final String chipText = _labelByValue[val] ?? '$val';
                  return Padding(
                    padding: const EdgeInsets.only(right: 6.0),
                    child: HigTouchTarget(
                      semanticsLabel: '移除已选 $chipText',
                      onTap: () =>
                          setState(() => _workingMultiSelected.remove(val)),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: surfaces.insetSurface,
                          borderRadius: BorderRadius.circular(10.0),
                          border: Border.all(color: surfaces.cardDivider),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10.0,
                            vertical: 6.0,
                          ),
                          child: Center(
                            child: BalancedCjkLabel(
                              '$chipText ×',
                              style: TextStyle(
                                fontSize: 12.0,
                                fontWeight: FontWeight.w600,
                                color: surfaces.primaryInk,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(growable: false),
              ),
            ),
          ),

        DecoratedBox(
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: surfaces.cardDivider)),
          ),
          child: const SizedBox(height: 1.0),
        ),

        // 主体视图
        Flexible(
          child: normalizedQuery.isNotEmpty
              ? _buildFlattenedSearchResults(
                  semantic: semantic,
                  surfaces: surfaces,
                  normalizedQuery: normalizedQuery,
                )
              : (widget.useSplitRootRail && widget.roots.isNotEmpty
                  ? _buildSplitRootRailBody(
                      semantic: semantic,
                      surfaces: surfaces,
                      expandedScale: expandedScale,
                      extremeScale2x: extremeScale2x,
                    )
                  : _buildCollapsibleTreeBody(
                      semantic: semantic,
                      surfaces: surfaces,
                      expandedScale: expandedScale,
                    )),
        ),
      ],
    );
  }

  Widget _buildFlattenedSearchResults({
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required String normalizedQuery,
  }) {
    final List<_FlattenedTreeEntry<T>> matches = _allFlattenedEntries
        .where((_FlattenedTreeEntry<T> entry) {
          if (entry.breadcrumb.toLowerCase().contains(normalizedQuery)) {
            return true;
          }
          if (entry.node.breadcrumb != null &&
              entry.node.breadcrumb!.toLowerCase().contains(normalizedQuery)) {
            return true;
          }
          for (final String kw in entry.node.searchKeywords) {
            if (kw.toLowerCase().contains(normalizedQuery)) {
              return true;
            }
          }
          return false;
        })
        .toList(growable: false);

    if (matches.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: BalancedCjkLabel(
            widget.emptyResultText,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14.0, color: surfaces.mutedInk),
          ),
        ),
      );
    }

    return ColoredBox(
      color: surfaces.cardPrimary,
      child: ListView.separated(
        key: const ValueKey<String>('fb_tree_picker_search_results_list'),
        shrinkWrap: true,
        padding: const EdgeInsets.symmetric(vertical: 4.0),
        itemCount: matches.length,
        separatorBuilder: (BuildContext context, int index) => Padding(
          padding: const EdgeInsets.only(left: 16.0),
          child: ColoredBox(
            color: surfaces.cardDivider,
            child: const SizedBox(height: 1.0),
          ),
        ),
        itemBuilder: (BuildContext context, int index) {
          final _FlattenedTreeEntry<T> entry = matches[index];
          final bool isSelected = _isValueSelected(entry.node.value);
          return _buildCleanSearchRow(
            semantic: semantic,
            surfaces: surfaces,
            node: entry.node,
            fullPathTitle: entry.breadcrumb,
            subtitle: entry.node.subtitle,
            selected: isSelected,
          );
        },
      ),
    );
  }

  Widget _buildCleanSearchRow({
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required FbTreePickerNode<T> node,
    required String fullPathTitle,
    required String? subtitle,
    required bool selected,
  }) {
    final Color fg = !node.selectable
        ? surfaces.disabledForeground
        : (selected ? semantic.focusBlue.foreground : surfaces.primaryInk);
    return HigTouchTarget(
      key: node.nodeKey,
      selected: selected,
      semanticsLabel: fullPathTitle,
      minHeight: 48.0,
      onTap: node.selectable ? () => _handleSelectValue(node.value) : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 11.0),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  BalancedCjkLabel(
                    fullPathTitle,
                    style: TextStyle(
                      fontSize: 14.0,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      height: 1.28,
                      color: fg,
                    ),
                  ),
                  if (subtitle != null && subtitle.trim().isNotEmpty) ...<
                      Widget>[
                    const SizedBox(height: 2.0),
                    BalancedCjkLabel(
                      subtitle,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: surfaces.mutedInk,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8.0),
            Icon(
              widget.multiSelect
                  ? (selected
                      ? Icons.check_box_rounded
                      : Icons.check_box_outline_blank_rounded)
                  : (selected
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded),
              size: 19.0,
              color: selected
                  ? semantic.focusBlue.foreground
                  : surfaces.mutedInk,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSplitRootRailBody({
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required bool expandedScale,
    required bool extremeScale2x,
  }) {
    final int safeIndex = _activeRootIndex.clamp(0, widget.roots.length - 1);
    final FbTreePickerNode<T> activeRoot = widget.roots[safeIndex];
    final bool isRootDirectSelected = _isValueSelected(activeRoot.value);

    final List<Widget> rightRows = <Widget>[
      // 右栏首行：低调清爽直接选当前一级大类入口（无拗口「（直接选此大类） N」）
      if (activeRoot.selectable) ...<Widget>[
        HigTouchTarget(
          key: activeRoot.nodeKey ??
              ValueKey<String>('fb_tree_l1_direct_${activeRoot.value}'),
          selected: isRootDirectSelected,
          minHeight: 48.0,
          semanticsLabel: '选择「${activeRoot.label}」全部',
          onTap: () => _handleSelectValue(activeRoot.value),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 14.0,
              vertical: 11.0,
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: BalancedCjkLabel(
                    '选择「${activeRoot.label}」全部',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: isRootDirectSelected
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: isRootDirectSelected
                          ? semantic.focusBlue.foreground
                          : surfaces.secondaryInk,
                    ),
                  ),
                ),
                const SizedBox(width: 8.0),
                Icon(
                  widget.multiSelect
                      ? (isRootDirectSelected
                          ? Icons.check_box_rounded
                          : Icons.check_box_outline_blank_rounded)
                      : (isRootDirectSelected
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded),
                  size: 19.0,
                  color: isRootDirectSelected
                      ? semantic.focusBlue.foreground
                      : surfaces.mutedInk,
                ),
              ],
            ),
          ),
        ),
        if (activeRoot.children.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(left: 14.0),
            child: ColoredBox(
              color: surfaces.cardDivider,
              child: const SizedBox(height: 1.0, width: double.infinity),
            ),
          ),
      ],
    ];

    for (int i = 0; i < activeRoot.children.length; i++) {
      final FbTreePickerNode<T> l2 = activeRoot.children[i];
      final bool isL2Selected = _isValueSelected(l2.value);
      final bool hasL3 = l2.children.isNotEmpty;
      final bool isL2Expanded = _expandedSplitL2Nodes.contains(l2.value);
      final bool hasSelectedL3 =
          hasL3 && l2.children.any((FbTreePickerNode<T> c) => _isValueSelected(c.value));

      if (!hasL3) {
        // 二级无三级子项：点击整行直接选中该二级分类并关闭
        rightRows.add(
          HigTouchTarget(
            key: l2.nodeKey ?? ValueKey<String>('fb_tree_l2_row_${l2.value}'),
            selected: isL2Selected,
            minHeight: 48.0,
            semanticsLabel: l2.label,
            onTap: l2.selectable ? () => _handleSelectValue(l2.value) : null,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14.0, 11.0, 14.0, 11.0),
              child: Row(
                children: <Widget>[
                  const SizedBox(width: 20.0),
                  Expanded(
                    child: BalancedCjkLabel(
                      l2.label,
                      style: TextStyle(
                        fontSize: 14.0,
                        fontWeight:
                            isL2Selected ? FontWeight.w700 : FontWeight.w500,
                        color: isL2Selected
                            ? semantic.focusBlue.foreground
                            : surfaces.primaryInk,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8.0),
                  Icon(
                    widget.multiSelect
                        ? (isL2Selected
                            ? Icons.check_box_rounded
                            : Icons.check_box_outline_blank_rounded)
                        : (isL2Selected
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded),
                    size: 19.0,
                    color: isL2Selected
                        ? semantic.focusBlue.foreground
                        : surfaces.mutedInk,
                  ),
                ],
              ),
            ),
          ),
        );
      } else {
        // 二级含三级子项：左中主体原地展开/收起三级子项，右侧独立 >=44x44pt 单选区直接选中二级本身
        rightRows.add(
          Row(
            children: <Widget>[
              Expanded(
                child: HigTouchTarget(
                  key: ValueKey<String>('fb_tree_l2_toggle_${l2.value}'),
                  minHeight: 48.0,
                  semanticsLabel:
                      '${isL2Expanded ? "收起" : "展开"}${l2.label}子分类（共${l2.children.length}项）',
                  onTap: () {
                    setState(() {
                      if (isL2Expanded) {
                        _expandedSplitL2Nodes.remove(l2.value);
                      } else {
                        _expandedSplitL2Nodes.add(l2.value);
                      }
                    });
                  },
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(10.0, 11.0, 6.0, 11.0),
                    child: Row(
                      children: <Widget>[
                        Icon(
                          isL2Expanded
                              ? Icons.keyboard_arrow_down_rounded
                              : Icons.chevron_right_rounded,
                          size: 20.0,
                          color: surfaces.secondaryInk,
                        ),
                        const SizedBox(width: 4.0),
                        Flexible(
                          child: BalancedCjkLabel(
                            l2.label,
                            style: TextStyle(
                              fontSize: 14.0,
                              fontWeight: (isL2Selected || hasSelectedL3)
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                              color: (isL2Selected || hasSelectedL3)
                                  ? semantic.focusBlue.foreground
                                  : surfaces.primaryInk,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6.0),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: surfaces.insetSurface,
                            borderRadius: BorderRadius.circular(6.0),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6.0,
                              vertical: 2.0,
                            ),
                            child: Text(
                              '${l2.children.length}',
                              style: TextStyle(
                                fontSize: 11.0,
                                fontWeight: FontWeight.w600,
                                color: surfaces.mutedInk,
                                fontFeatures:
                                    HigTextStyles.tabularFigureFeatures,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              HigTouchTarget(
                key: l2.nodeKey ??
                    ValueKey<String>('fb_tree_l2_select_${l2.value}'),
                minWidth: 48.0,
                minHeight: 48.0,
                selected: isL2Selected,
                semanticsLabel: '直接选择二级分类 ${l2.label}',
                onTap:
                    l2.selectable ? () => _handleSelectValue(l2.value) : null,
                child: Center(
                  child: Icon(
                    widget.multiSelect
                        ? (isL2Selected
                            ? Icons.check_box_rounded
                            : Icons.check_box_outline_blank_rounded)
                        : (isL2Selected
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded),
                    size: 19.0,
                    color: isL2Selected
                        ? semantic.focusBlue.foreground
                        : surfaces.mutedInk,
                  ),
                ),
              ),
            ],
          ),
        );

        if (isL2Expanded) {
          rightRows.add(
            Padding(
              padding: EdgeInsets.only(
                left: expandedScale ? 14.0 : 22.0,
                bottom: 4.0,
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border(
                    left: BorderSide(
                      color: surfaces.cardDivider,
                      width: 1.5,
                    ),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    for (int j = 0; j < l2.children.length; j++) ...<Widget>[
                      if (j > 0)
                        Padding(
                          padding: const EdgeInsets.only(left: 14.0),
                          child: ColoredBox(
                            color: surfaces.cardDivider,
                            child: const SizedBox(
                              height: 1.0,
                              width: double.infinity,
                            ),
                          ),
                        ),
                      _buildSplitL3Row(
                        l3: l2.children[j],
                        semantic: semantic,
                        surfaces: surfaces,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        }
      }

      if (i < activeRoot.children.length - 1) {
        rightRows.add(
          Padding(
            padding: const EdgeInsets.only(left: 14.0),
            child: ColoredBox(
              color: surfaces.cardDivider,
              child: const SizedBox(height: 1.0, width: double.infinity),
            ),
          ),
        );
      }
    }

    final Widget rightList = ColoredBox(
      color: surfaces.cardPrimary,
      child: ListView(
        key: const ValueKey<String>('fb_tree_picker_split_right_list'),
        shrinkWrap: true,
        padding: const EdgeInsets.only(top: 2.0, bottom: 20.0),
        children: rightRows,
      ),
    );

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool useTopHorizontalRail = extremeScale2x ||
            (constraints.maxWidth.isFinite && constraints.maxWidth < 300.0);

        if (useTopHorizontalRail) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              DecoratedBox(
                decoration: BoxDecoration(
                  color: surfaces.insetSurface,
                  border: Border(
                    bottom: BorderSide(color: surfaces.cardDivider),
                  ),
                ),
                child: SingleChildScrollView(
                  key: const ValueKey<String>(
                    'fb_tree_picker_top_horizontal_rail',
                  ),
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 8.0),
                  child: Row(
                    children: <Widget>[
                      for (int i = 0; i < widget.roots.length; i++)
                        _buildTopHorizontalL1Tab(
                          root: widget.roots[i],
                          active: i == safeIndex,
                          onTap: () => _selectActiveRoot(i),
                          semantic: semantic,
                          surfaces: surfaces,
                        ),
                    ],
                  ),
                ),
              ),
              Flexible(child: rightList),
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SizedBox(
              width: 108.0,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: surfaces.insetSurface,
                  border: Border(
                    right: BorderSide(color: surfaces.cardDivider),
                  ),
                ),
                child: ListView.builder(
                  key: const ValueKey<String>('fb_tree_picker_left_root_rail'),
                  padding: const EdgeInsets.symmetric(vertical: 6.0),
                  itemCount: widget.roots.length,
                  itemBuilder: (BuildContext context, int i) {
                    final FbTreePickerNode<T> root = widget.roots[i];
                    final bool active = i == safeIndex;
                    return HigTouchTarget(
                      key: ValueKey<String>('fb_tree_l1_rail_${root.value}'),
                      selected: active,
                      minHeight: 48.0,
                      semanticsLabel: root.label,
                      onTap: () => _selectActiveRoot(i),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: active
                              ? surfaces.cardPrimary
                              : HigColorTokens.transparent,
                        ),
                        child: Row(
                          children: <Widget>[
                            Container(
                              width: 3.0,
                              height: 20.0,
                              decoration: BoxDecoration(
                                color: active
                                    ? semantic.focusBlue.solidFill
                                    : HigColorTokens.transparent,
                                borderRadius: const BorderRadius.horizontal(
                                  right: Radius.circular(3.0),
                                ),
                              ),
                            ),
                            const SizedBox(width: 9.0),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(
                                  right: 8.0,
                                  top: 10.0,
                                  bottom: 10.0,
                                ),
                                child: BalancedCjkLabel(
                                  root.label,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: active
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: active
                                        ? semantic.focusBlue.foreground
                                        : surfaces.secondaryInk,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            Expanded(child: rightList),
          ],
        );
      },
    );
  }

  Widget _buildTopHorizontalL1Tab({
    required FbTreePickerNode<T> root,
    required bool active,
    required VoidCallback onTap,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    return HigTouchTarget(
      key: ValueKey<String>('fb_tree_l1_rail_${root.value}'),
      selected: active,
      minHeight: 46.0,
      semanticsLabel: root.label,
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: active
                  ? semantic.focusBlue.solidFill
                  : HigColorTokens.transparent,
              width: 2.5,
            ),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
          child: Center(
            child: BalancedCjkLabel(
              root.label,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: active
                    ? semantic.focusBlue.foreground
                    : surfaces.secondaryInk,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSplitL3Row({
    required FbTreePickerNode<T> l3,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    final bool isSelected = _isValueSelected(l3.value);
    return HigTouchTarget(
      key: l3.nodeKey ?? ValueKey<String>('fb_tree_l3_row_${l3.value}'),
      selected: isSelected,
      semanticsLabel: l3.label,
      onTap: l3.selectable ? () => _handleSelectValue(l3.value) : null,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14.0, 10.0, 14.0, 10.0),
        child: Row(
          children: <Widget>[
            Expanded(
              child: BalancedCjkLabel(
                l3.label,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected
                      ? semantic.focusBlue.foreground
                      : surfaces.primaryInk,
                ),
              ),
            ),
            const SizedBox(width: 8.0),
            Icon(
              widget.multiSelect
                  ? (isSelected
                      ? Icons.check_box_rounded
                      : Icons.check_box_outline_blank_rounded)
                  : (isSelected
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded),
              size: 18.0,
              color: isSelected
                  ? semantic.focusBlue.foreground
                  : surfaces.mutedInk,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCollapsibleTreeBody({
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required bool expandedScale,
  }) {
    final List<Widget> rows = <Widget>[];

    if (!widget.multiSelect && widget.rootSentinelOption != null) {
      final FbPickerOption<T> sentinel = widget.rootSentinelOption!;
      final bool isSentinelSelected =
          widget.initialSelectedValue == sentinel.value;
      rows.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 8.0),
          child: HigTouchTarget(
            key: sentinel.optionKey ??
                const ValueKey<String>('fb_tree_picker_root_sentinel_option'),
            selected: isSentinelSelected,
            semanticsLabel: sentinel.label,
            onTap: () => _handleSelectValue(sentinel.value),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: isSentinelSelected
                    ? semantic.focusBlue.tintSurface
                    : surfaces.cardPrimary,
                borderRadius: BorderRadius.circular(12.0),
                border: Border.all(
                  color: isSentinelSelected
                      ? semantic.focusBlue.foreground
                      : surfaces.cardDivider,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12.0,
                  vertical: 10.0,
                ),
                child: Row(
                  children: <Widget>[
                    Icon(
                      Icons.account_tree_outlined,
                      size: 18.0,
                      color: isSentinelSelected
                          ? semantic.focusBlue.foreground
                          : surfaces.secondaryInk,
                    ),
                    const SizedBox(width: 8.0),
                    Expanded(
                      child: BalancedCjkLabel(
                        sentinel.label,
                        style: TextStyle(
                          fontSize: 14.0,
                          fontWeight: isSentinelSelected
                              ? FontWeight.w700
                              : FontWeight.w600,
                          color: isSentinelSelected
                              ? semantic.focusBlue.foreground
                              : surfaces.primaryInk,
                        ),
                      ),
                    ),
                    if (isSentinelSelected)
                      Icon(
                        Icons.check_circle_rounded,
                        size: 18.0,
                        color: semantic.focusBlue.foreground,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    void appendVisibleNodes(FbTreePickerNode<T> node, int depth) {
      final bool hasChildren = node.children.isNotEmpty;
      final bool isExpanded = _expandedNodes.contains(node.value);
      final bool isSelected = _isValueSelected(node.value);
      final double indent =
          depth * (expandedScale ? 10.0 : 18.0).clamp(0.0, 36.0);

      rows.add(
        Padding(
          padding: EdgeInsets.only(left: indent, bottom: 5.0),
          child: Row(
            children: <Widget>[
              if (hasChildren) ...<Widget>[
                HigTouchTarget(
                  semanticsLabel:
                      isExpanded ? '收起 ${node.label}' : '展开 ${node.label}',
                  onTap: () {
                    setState(() {
                      if (isExpanded) {
                        _expandedNodes.remove(node.value);
                      } else {
                        _expandedNodes.add(node.value);
                      }
                    });
                  },
                  child: Center(
                    child: Icon(
                      isExpanded
                          ? Icons.keyboard_arrow_down_rounded
                          : Icons.chevron_right_rounded,
                      size: 20.0,
                      color: surfaces.secondaryInk,
                    ),
                  ),
                ),
                const SizedBox(width: 4.0),
              ] else if (depth > 0) ...<Widget>[
                SizedBox(
                  width: 14.0,
                  child: Center(
                    child: Container(
                      width: 6.0,
                      height: 1.5,
                      color: surfaces.cardDivider,
                    ),
                  ),
                ),
              ],
              Expanded(
                child: _buildTreeSelectableTile(
                  semantic: semantic,
                  surfaces: surfaces,
                  node: node,
                  displayTitle: node.label,
                  subtitle: node.subtitle,
                  selected: isSelected,
                ),
              ),
            ],
          ),
        ),
      );

      if (hasChildren && isExpanded) {
        for (final FbTreePickerNode<T> child in node.children) {
          appendVisibleNodes(child, depth + 1);
        }
      }
    }

    for (final FbTreePickerNode<T> root in widget.roots) {
      appendVisibleNodes(root, 0);
    }

    if (rows.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: BalancedCjkLabel(
            widget.emptyResultText,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14.0, color: surfaces.mutedInk),
          ),
        ),
      );
    }

    return ListView(
      key: const ValueKey<String>('fb_tree_picker_collapsible_list'),
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(12.0, 8.0, 12.0, 20.0),
      children: rows,
    );
  }

  Widget _buildTreeSelectableTile({
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required FbTreePickerNode<T> node,
    required String displayTitle,
    required String? subtitle,
    required bool selected,
  }) {
    final Color bg = !node.selectable
        ? surfaces.disabledContainer
        : (selected ? semantic.focusBlue.tintSurface : surfaces.cardPrimary);
    final Color fg = !node.selectable
        ? surfaces.disabledForeground
        : (selected ? semantic.focusBlue.foreground : surfaces.primaryInk);
    final Color border = selected
        ? semantic.focusBlue.foreground
        : surfaces.cardDivider;

    return HigTouchTarget(
      key: node.nodeKey,
      selected: selected,
      semanticsLabel: displayTitle,
      onTap: node.selectable ? () => _handleSelectValue(node.value) : null,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12.0),
          border: Border.all(color: border),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
          child: Row(
            children: <Widget>[
              if (node.leadingIcon != null) ...<Widget>[
                Icon(node.leadingIcon, size: 17.0, color: fg),
                const SizedBox(width: 8.0),
              ],
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    BalancedCjkLabel(
                      displayTitle,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w600,
                        height: 1.28,
                        color: fg,
                      ),
                    ),
                    if (subtitle != null && subtitle.trim().isNotEmpty) ...<
                        Widget>[
                      const SizedBox(height: 2.0),
                      BalancedCjkLabel(
                        subtitle,
                        style: TextStyle(
                          fontSize: 11.0,
                          color: surfaces.mutedInk,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (node.children.isNotEmpty) ...<Widget>[
                const SizedBox(width: 6.0),
                BalancedCjkLabel(
                  '${node.children.length}',
                  style: TextStyle(
                    fontSize: 11.0,
                    fontWeight: FontWeight.w600,
                    color: surfaces.mutedInk,
                  ),
                ),
              ],
              const SizedBox(width: 8.0),
              Icon(
                widget.multiSelect
                    ? (selected
                        ? Icons.check_box_rounded
                        : Icons.check_box_outline_blank_rounded)
                    : (selected
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded),
                size: 18.0,
                color: selected
                    ? semantic.focusBlue.foreground
                    : surfaces.mutedInk,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
