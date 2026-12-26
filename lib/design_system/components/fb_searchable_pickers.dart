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
        ? const IconData(0xe3ae, fontFamily: 'MaterialIcons') // lock_outline
        : const IconData(
            0xe313,
            fontFamily: 'MaterialIcons',
          ); // keyboard_arrow_down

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
                      const IconData(0xe313, fontFamily: 'MaterialIcons'),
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
                  HigIconButton(
                    key: const ValueKey<String>('fb_picker_close_btn'),
                    icon: const IconData(0xe16a, fontFamily: 'MaterialIcons'),
                    semanticsLabel: '关闭选择面板',
                    onPressed: () => Navigator.of(context).pop(),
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
                      const IconData(0xe567, fontFamily: 'MaterialIcons'),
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
                  icon: const IconData(0xe16a, fontFamily: 'MaterialIcons'),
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
                  const IconData(0xe156, fontFamily: 'MaterialIcons'),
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
                        ? const IconData(0xe159, fontFamily: 'MaterialIcons')
                        : const IconData(0xe158, fontFamily: 'MaterialIcons'))
                    : (selected
                        ? const IconData(0xe156, fontFamily: 'MaterialIcons')
                        : const IconData(0xe15c, fontFamily: 'MaterialIcons')),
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

/// 可搜索三级树单选/多选底部选择面板：
/// - 分类模式（`useSplitRootRail = true`）：左侧一级父分类导航轨联动右侧二/三级子项，`>= 1.35x / 3.0x` 大字号自动退化为顶部横向一级轨防挤压；
/// - 折叠树模式（`useSplitRootRail = false`，如标签多选、所属上级选择）：清晰三级缩进折叠树 + 多选态顶部已选胶囊快删条；
/// - 搜索态：即时拍平展示完整层级面包屑路径（如 `饮食 / 早餐`），百级节点秒搜。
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
    this.searchHintText = '搜索名称或层级路径...',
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
    String searchHint = '搜索名称或层级路径...',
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
    String searchHintText = '搜索名称或层级路径...',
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
  int _activeRootIndex = 0;

  late List<_FlattenedTreeEntry<T>> _allFlattenedEntries;
  late Map<T, String> _labelByValue;

  @override
  void initState() {
    super.initState();
    _workingMultiSelected = Set<T>.from(widget.initialSelectedValues);
    _expandedNodes = <T>{};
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
      }
    }
  }

  bool _subtreeContainsTarget(FbTreePickerNode<T> node) {
    if (!widget.multiSelect && widget.initialSelectedValue == node.value) {
      return true;
    }
    if (widget.multiSelect && _workingMultiSelected.contains(node.value)) {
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
    bool hit = (!widget.multiSelect &&
            widget.initialSelectedValue == node.value) ||
        (widget.multiSelect && _workingMultiSelected.contains(node.value));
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

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    const HigTextStyles textStyles = HigTextStyles();
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final bool expandedScale = scaler is HigTypographyScale
        ? scaler.isExpandedAccessibilityLayout
        : (scaler.scale(10.0) / 10.0) >= 1.35;
    final String normalizedQuery = _searchCtrl.text.trim().toLowerCase();

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // 顶部标题与完成栏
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
                      key: const ValueKey<String>(
                        'fb_tree_picker_multi_clear_btn',
                      ),
                      label: '清空',
                      variant: HigButtonVariant.secondary,
                      onPressed: _workingMultiSelected.isEmpty
                          ? null
                          : () => setState(() => _workingMultiSelected.clear()),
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
                    const SizedBox(width: 6.0),
                  ],
                  HigIconButton(
                    key: const ValueKey<String>('fb_tree_picker_close_btn'),
                    icon: const IconData(0xe16a, fontFamily: 'MaterialIcons'),
                    semanticsLabel: '关闭选择面板',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ],
          ),
        ),

        // 即时搜索框（独立整行保证 >= 120pt 宽度与 hintMaxLines >= 2）
        Padding(
          padding: const EdgeInsets.fromLTRB(16.0, 0.0, 16.0, 8.0),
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
                      const IconData(0xe567, fontFamily: 'MaterialIcons'),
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
                  key: const ValueKey<String>(
                    'fb_tree_picker_search_clear_btn',
                  ),
                  icon: const IconData(0xe16a, fontFamily: 'MaterialIcons'),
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

        // 多选态顶部已选胶囊快删条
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
                    child: HigActionChip(
                      label: '$chipText ×',
                      selected: true,
                      onTap: () =>
                          setState(() => _workingMultiSelected.remove(val)),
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

    return ListView.builder(
      key: const ValueKey<String>('fb_tree_picker_search_results_list'),
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(12.0, 8.0, 12.0, 20.0),
      itemCount: matches.length,
      itemBuilder: (BuildContext context, int index) {
        final _FlattenedTreeEntry<T> entry = matches[index];
        final bool isSelected = widget.multiSelect
            ? _workingMultiSelected.contains(entry.node.value)
            : widget.initialSelectedValue == entry.node.value;
        return Padding(
          padding: const EdgeInsets.only(bottom: 6.0),
          child: _buildTreeSelectableTile(
            semantic: semantic,
            surfaces: surfaces,
            node: entry.node,
            displayTitle: entry.breadcrumb,
            subtitle: entry.node.subtitle,
            selected: isSelected,
          ),
        );
      },
    );
  }

  Widget _buildSplitRootRailBody({
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required bool expandedScale,
  }) {
    final int safeIndex = _activeRootIndex.clamp(0, widget.roots.length - 1);
    final FbTreePickerNode<T> activeRoot = widget.roots[safeIndex];

    // 收集当前一级节点自身及其二/三级子节点
    final List<_FlattenedTreeEntry<T>> rightEntries = <_FlattenedTreeEntry<T>>[];
    void collectRight(FbTreePickerNode<T> node, int depth, List<String> path) {
      final List<String> next = <String>[...path, node.label];
      rightEntries.add(
        _FlattenedTreeEntry<T>(
          node: node,
          depth: depth,
          breadcrumb: next.join(' / '),
          parentBreadcrumb: path.join(' / '),
        ),
      );
      for (final FbTreePickerNode<T> child in node.children) {
        collectRight(child, depth + 1, next);
      }
    }

    collectRight(activeRoot, 0, const <String>[]);

    final Widget rightList = ListView.builder(
      key: const ValueKey<String>('fb_tree_picker_split_right_list'),
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(12.0, 8.0, 12.0, 20.0),
      itemCount: rightEntries.length,
      itemBuilder: (BuildContext context, int index) {
        final _FlattenedTreeEntry<T> entry = rightEntries[index];
        final bool isSelected = widget.multiSelect
            ? _workingMultiSelected.contains(entry.node.value)
            : widget.initialSelectedValue == entry.node.value;
        final double indent = entry.depth == 0
            ? 0.0
            : (entry.depth == 1
                ? (expandedScale ? 8.0 : 14.0)
                : (expandedScale ? 16.0 : 28.0));
        return Padding(
          padding: EdgeInsets.only(left: indent, bottom: 6.0),
          child: _buildTreeSelectableTile(
            semantic: semantic,
            surfaces: surfaces,
            node: entry.node,
            displayTitle: entry.depth == 0
                ? '${entry.node.label}（直接选此大类）'
                : entry.node.label,
            subtitle:
                entry.depth >= 2 ? entry.parentBreadcrumb : entry.node.subtitle,
            selected: isSelected,
          ),
        );
      },
    );

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool useTopHorizontalRail = expandedScale ||
            (constraints.maxWidth.isFinite && constraints.maxWidth < 330.0);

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
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12.0,
                    vertical: 8.0,
                  ),
                  child: Row(
                    children: <Widget>[
                      for (int i = 0; i < widget.roots.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(right: 6.0),
                          child: HigActionChip(
                            label: widget.roots[i].label,
                            selected: i == safeIndex,
                            onTap: () => setState(() => _activeRootIndex = i),
                          ),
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
              width: 118.0,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: surfaces.insetSurface,
                  border: Border(
                    right: BorderSide(color: surfaces.cardDivider),
                  ),
                ),
                child: ListView.builder(
                  key: const ValueKey<String>('fb_tree_picker_left_root_rail'),
                  padding: const EdgeInsets.symmetric(
                    vertical: 8.0,
                    horizontal: 6.0,
                  ),
                  itemCount: widget.roots.length,
                  itemBuilder: (BuildContext context, int i) {
                    final FbTreePickerNode<T> root = widget.roots[i];
                    final bool active = i == safeIndex;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 4.0),
                      child: HigTouchTarget(
                        selected: active,
                        semanticsLabel: root.label,
                        onTap: () => setState(() => _activeRootIndex = i),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: active
                                ? semantic.focusBlue.tintSurface
                                : HigColorTokens.transparent,
                            borderRadius: BorderRadius.circular(10.0),
                            border: active
                                ? Border.all(
                                    color: semantic.focusBlue.foreground,
                                  )
                                : null,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8.0,
                              vertical: 10.0,
                            ),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: BalancedCjkLabel(
                                root.label,
                                style: TextStyle(
                                  fontSize: 13.0,
                                  fontWeight: active
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: active
                                      ? semantic.focusBlue.foreground
                                      : surfaces.primaryInk,
                                ),
                              ),
                            ),
                          ),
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
                      const IconData(0xe2a4, fontFamily: 'MaterialIcons'),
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
                        const IconData(0xe156, fontFamily: 'MaterialIcons'),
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
      final bool isSelected = widget.multiSelect
          ? _workingMultiSelected.contains(node.value)
          : widget.initialSelectedValue == node.value;
      final double indent =
          depth * (expandedScale ? 10.0 : 18.0).clamp(0.0, 36.0);

      rows.add(
        Padding(
          padding: EdgeInsets.only(left: indent, bottom: 5.0),
          child: Row(
            children: <Widget>[
              if (hasChildren) ...<Widget>[
                HigIconButton(
                  icon: isExpanded
                      ? const IconData(0xe313, fontFamily: 'MaterialIcons')
                      : const IconData(0xe315, fontFamily: 'MaterialIcons'),
                  semanticsLabel:
                      isExpanded ? '收起 ${node.label}' : '展开 ${node.label}',
                  onPressed: () {
                    setState(() {
                      if (isExpanded) {
                        _expandedNodes.remove(node.value);
                      } else {
                        _expandedNodes.add(node.value);
                      }
                    });
                  },
                ),
                const SizedBox(width: 6.0),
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
                        ? const IconData(0xe159, fontFamily: 'MaterialIcons')
                        : const IconData(0xe158, fontFamily: 'MaterialIcons'))
                    : (selected
                        ? const IconData(0xe156, fontFamily: 'MaterialIcons')
                        : const IconData(0xe15c, fontFamily: 'MaterialIcons')),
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
