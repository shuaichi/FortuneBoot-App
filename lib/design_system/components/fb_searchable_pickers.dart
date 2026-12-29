import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fortuneboot/design_system/components/hig_cupertino_grouped.dart';
import 'package:fortuneboot/design_system/components/hig_touch_targets.dart';
import 'package:fortuneboot/design_system/layout/posture_metrics.dart';
import 'package:fortuneboot/design_system/theme/fortune_semantic_theme.dart';
import 'package:fortuneboot/design_system/tokens/registered_hex_whitelist.dart';
import 'package:fortuneboot/design_system/typography/balanced_cjk_label.dart';
import 'package:fortuneboot/design_system/typography/hig_typography_scale.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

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
    this.leadingWidget,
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
  final Widget? leadingWidget;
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
      leadingWidget: leadingWidget,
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

/// Apple HIG 无框超椭圆紧凑表单触发行（`>= 44×44pt`，可选 `28×28pt` 超椭圆彩底图标徽章 + 标题，右侧已选摘要 + 纤细 `15pt` `›`）。
///
/// - 彻底清洗旧版厚重 `1px` `#CBD5E1` 实线灰外框，采用温润无框内嵌表面与 iOS 按压高亮反馈；
/// - 在 `>= 1.35x ~ 3.0x` 大字阶或极窄宽度下自动切换为上下两行堆叠布局，保障 `1.0x~3.0x` 零单字竖排与零溢出。
class FbPickerSummaryRow extends StatelessWidget {
  const FbPickerSummaryRow({
    required this.label,
    required this.summaryText,
    super.key,
    this.rowKey,
    this.onTap,
    this.leadingIcon,
    this.leadingWidget,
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
  final Widget? leadingWidget;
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
    final bool isDark = semantic.brightness == Brightness.dark;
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
        ? (isDark
            ? HigColorTokens.disabledZincDark
            : HigColorTokens.insetSlateLight)
        : (effectiveAccent != null
            ? effectiveAccent.tintSurface
            : surfaces.insetSurface);
    final Color labelColor =
        effectiveDisabled ? surfaces.mutedInk : surfaces.primaryInk;
    final Color valueColor = lockedReadOnly
        ? surfaces.secondaryInk
        : (!enabled
            ? surfaces.mutedInk
            : (effectivePlaceholder
                ? surfaces.placeholderInk
                : (effectiveAccent?.foreground ?? surfaces.secondaryInk)));

    final Widget trailingIndicator = lockedReadOnly
        ? Icon(
            Icons.lock_outline_rounded,
            size: 16.0,
            color: surfaces.mutedInk,
          )
        : HigCupertinoChevron(
            color: effectiveDisabled ? surfaces.mutedInk : null,
          );

    final Widget summaryBody = trailingSummaryWidget ??
        BalancedCjkLabel(
          summaryText,
          textAlign: expandedScale ? TextAlign.start : TextAlign.end,
          maxLines: expandedScale ? 3 : 2,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight:
                effectivePlaceholder ? FontWeight.w400 : FontWeight.w500,
            height: 1.28,
            color: valueColor,
          ),
        );

    return HigCupertinoPressableRow(
      rowKey: rowKey,
            onTap: interactive ? onTap : null,
      semanticsLabel: semanticsLabel ?? (context.isEn ? '$label: $summaryText' : '$label：$summaryText'),
      restingColor: bg,
      borderRadius: BorderRadius.circular(14.0),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 13.0, vertical: 10.0),
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final bool stackVertically = expandedScale ||
                (constraints.maxWidth.isFinite &&
                    constraints.maxWidth < 250.0);
            final Widget? resolvedLeading = leadingWidget ??
                (leadingIcon != null
                    ? HigSquircleIconBadge(
                        icon: leadingIcon!,
                        customCard: effectiveAccent ?? semantic.focusBlue,
                      )
                    : null);
            if (stackVertically) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      if (resolvedLeading != null) ...<Widget>[
                        resolvedLeading,
                        const SizedBox(width: 10.0),
                      ],
                      Expanded(
                        child: BalancedCjkLabel(
                          label,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                            height: 1.25,
                            color: labelColor,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6.0),
                      trailingIndicator,
                    ],
                  ),
                  const SizedBox(height: 4.0),
                  summaryBody,
                ],
              );
            }

            // 【P2-UI-02 防折行修复】按标题自然宽度收缩、最大允许 58% 行宽，确保 390pt 1.0x 下「每月账期起始日」等 7 字标题单行完整不折成两行。
            final double maxLabelWidth = constraints.maxWidth.isFinite
                ? constraints.maxWidth * 0.58
                : 200.0;
            return Row(
              children: <Widget>[
                if (resolvedLeading != null) ...<Widget>[
                  resolvedLeading,
                  const SizedBox(width: 10.0),
                ],
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxLabelWidth),
                  child: BalancedCjkLabel(
                    label,
                    style: TextStyle(
                      fontSize: 14.0,
                      fontWeight: FontWeight.w500,
                      height: 1.28,
                      color: labelColor,
                    ),
                  ),
                ),
                const SizedBox(width: 10.0),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: summaryBody,
                  ),
                ),
                const SizedBox(width: 6.0),
                trailingIndicator,
              ],
            );
          },
        ),
      ),
    );
  }
}

/// 紧凑快捷触发胶囊（`>= 44×44pt`，保留公开类型契约供二级页面兼容调用）。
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

    return HigCupertinoPressableRow(
      onTap: onTap,
      selected: active,
            semanticsLabel: semanticsLabel ?? label,
      restingColor: bg,
      borderRadius: BorderRadius.circular(12.0),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 11.0, vertical: 8.0),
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
                      fontWeight: active ? FontWeight.w600 : FontWeight.w500,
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
    );
  }
}

/// 局部自适应 Apple HIG 模态浮层容器辅助函数（画布采用 `#F2F2F7` / `#121214` 系统分组底，顶部 `26pt` 大圆角，严格遵守折痕隔离与 58 色白名单）。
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
    barrierLabel: context.t('design_system.s_888da166'),
    barrierColor: HigColorTokens.oledCanvasDark.withValues(alpha: 0.42),
    // 保持 180ms 原生跟手抽屉动效（同时严守 <= 200ms 路由退场窗口契约，避免异步 I/O 门禁单步 200ms pump 残留退场帧）。
    transitionDuration: const Duration(milliseconds: 180),
    transitionBuilder: (
      BuildContext ctx,
      Animation<double> animation,
      Animation<double> secondaryAnimation,
      Widget child,
    ) {
      final Animation<double> curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: child,
      );
    },
    pageBuilder: (
      BuildContext dialogContext,
      Animation<double> animation,
      Animation<double> secondaryAnimation,
    ) {
      final MediaQueryData mq = MediaQuery.of(dialogContext);
      final PostureMetrics posture = PostureMetrics.fromMediaQuery(mq);
      final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
      final bool isDark = semantic.brightness == Brightness.dark;
      final Size vp = posture.viewportSize;
      final Color sheetCanvas = isDark
          ? HigColorTokens.sheetNeutralDark
          : HigColorTokens.groupedCanvasLight;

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
          borderRadius = BorderRadius.circular(24.0);

        case LayoutProfile.foldableTabletopHalfOpened:
          final Rect topHalf = posture.primaryPaneRect ?? (Offset.zero & vp);
          hostBounds = topHalf;
          alignment = Alignment.center;
          panelConstraints = BoxConstraints(
            maxWidth: math.min(460.0, math.max(240.0, topHalf.width - 20.0)),
            maxHeight: math.max(160.0, topHalf.height - 12.0),
          );
          borderRadius = BorderRadius.circular(22.0);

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
          borderRadius = BorderRadius.circular(24.0);

        case LayoutProfile.phoneCompact:
          hostBounds = Offset.zero & vp;
          alignment = Alignment.bottomCenter;
          final double topSafe = HigSafeAreaMetrics.topInsetFrom(mq);
          final double maxSafeHeight = HigSafeAreaMetrics.cappedSheetHeight(
            viewportHeight: vp.height,
            topSafeInset: topSafe,
            desiredRatio: 0.92,
            minSheetHeight: 240.0,
          );
          final double targetHeight = math.max(
            240.0,
            vp.height * clampedFactor - mq.viewInsets.bottom * 0.5,
          );
          panelConstraints = BoxConstraints(
            minWidth: vp.width,
            maxWidth: vp.width,
            maxHeight: math.min(maxSafeHeight, targetHeight),
          );
          borderRadius = const BorderRadius.vertical(
            top: Radius.circular(26.0),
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
                          color: sheetCanvas,
                          borderRadius: borderRadius,
                          border: isDark
                              ? Border.all(
                                  color: HigColorTokens.borderSubtleDark,
                                  width: HigCupertinoMetrics.hairlineThickness,
                                )
                              : null,
                          boxShadow: <BoxShadow>[
                            BoxShadow(
                              color: HigColorTokens.oledCanvasDark
                                  .withValues(alpha: isDark ? 0.52 : 0.14),
                              blurRadius: 28.0,
                              offset: const Offset(0.0, -4.0),
                            ),
                          ],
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

/// 通用 Apple HIG 可搜索分组/列表底部选择面板（`UI-P5` 升级：磨砂毛玻璃顶栏 + 无框 `UISearchTextField` + 无框超椭圆白卡岛 + 零空心圆圈 `○`）。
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

class _OptionGroupSection<T> {
  const _OptionGroupSection({
    required this.groupLabel,
    required this.items,
  });

  final String? groupLabel;
  final List<FbPickerOption<T>> items;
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

  List<_OptionGroupSection<T>> _groupOptions(List<FbPickerOption<T>> filtered) {
    if (filtered.isEmpty) {
      return const <_OptionGroupSection<Never>>[];
    }
    final List<_OptionGroupSection<T>> sections = <_OptionGroupSection<T>>[];
    String? activeGroup;
    List<FbPickerOption<T>> bucket = <FbPickerOption<T>>[];

    for (final FbPickerOption<T> opt in filtered) {
      final String? g =
          (opt.groupLabel != null && opt.groupLabel!.trim().isNotEmpty)
              ? opt.groupLabel!.trim()
              : null;
      if (bucket.isEmpty) {
        activeGroup = g;
        bucket.add(opt);
      } else if (g == activeGroup) {
        bucket.add(opt);
      } else {
        sections.add(_OptionGroupSection<T>(groupLabel: activeGroup, items: bucket));
        activeGroup = g;
        bucket = <FbPickerOption<T>>[opt];
      }
    }
    if (bucket.isNotEmpty) {
      sections.add(_OptionGroupSection<T>(groupLabel: activeGroup, items: bucket));
    }
    return sections;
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
    final List<_OptionGroupSection<T>> groupedSections = _groupOptions(filtered);
    final bool isEn = context.isEn;
    final String resolvedSearchHint = isEn
        ? switch (widget.searchHintText) {
            '搜索名称或编码...' || '搜索名称...' || '搜索...' => 'Search...',
            _ => widget.searchHintText,
          }
        : widget.searchHintText;
    final String resolvedEmptyText = isEn
        ? switch (widget.emptyResultText) {
            '未找到匹配项' => 'No matching items',
            _ => widget.emptyResultText,
          }
        : widget.emptyResultText;
    final bool showClearCard = !widget.multiSelect && widget.allowClearSingle;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // 磨砂毛玻璃漫射顶栏 + 36×5pt 胶囊抓手 + 30×30pt 浅灰实心圆形 ✕ + UISearchTextField 无框内嵌搜索条
        HigVibrancySheetHeader(
          padding: const EdgeInsets.fromLTRB(16.0, 4.0, 10.0, 12.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Wrap(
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
                            'fb_picker_multi_clear_btn',
                          ),
                          label: context.t('design_system.s_c69ad09e'),
                          variant: HigButtonVariant.secondary,
                          onPressed: _workingMultiSelected.isEmpty
                              ? null
                              : () => setState(
                                    () => _workingMultiSelected.clear(),
                                  ),
                        ),
                        const SizedBox(width: 8.0),
                        HigButton(
                          key: const ValueKey<String>(
                            'fb_picker_multi_done_btn',
                          ),
                          label: context.t('design_system.s_489cad98', <String, Object?>{'p0': _workingMultiSelected.length}),
                          onPressed: () => Navigator.of(context).pop(
                            Set<T>.from(_workingMultiSelected),
                          ),
                        ),
                        const SizedBox(width: 4.0),
                      ],
                      HigSheetCloseButton(
                        buttonKey: const ValueKey<String>('fb_picker_close_btn'),
                        semanticsLabel: context.t('design_system.s_888da166'),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8.0),
              Padding(
                padding: const EdgeInsets.only(right: 6.0),
                child: HigCupertinoSearchField(
                  textFieldKey: const ValueKey<String>(
                    'fb_picker_search_textfield',
                  ),
                  clearButtonKey: const ValueKey<String>(
                    'fb_picker_search_clear_btn',
                  ),
                  controller: _searchCtrl,
                  hintText: resolvedSearchHint,
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ],
          ),
        ),

        // 选项分组纯白卡片列表（置于 #F2F2F7 / #121214 系统分组浅灰画布之上）
        Flexible(
          child: filtered.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: BalancedCjkLabel(
                      resolvedEmptyText,
                      textAlign: TextAlign.center,
                      style: textStyles.bodyPrimary(color: surfaces.mutedInk),
                    ),
                  ),
                )
              : ListView.builder(
                  key: const ValueKey<String>('fb_picker_options_listview'),
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(14.0, 12.0, 14.0, 24.0),
                  itemCount: groupedSections.length + (showClearCard ? 1 : 0),
                  itemBuilder: (BuildContext context, int sectionIdx) {
                    if (showClearCard && sectionIdx == 0) {
                      final bool noneSelected =
                          widget.initialSelectedValue == null;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12.0),
                        child: HigGroupedSectionCard(
                          child: _buildClearOptionTile(
                            context: context,
                            semantic: semantic,
                            surfaces: surfaces,
                            selected: noneSelected,
                          ),
                        ),
                      );
                    }

                    final _OptionGroupSection<T> section = groupedSections[
                        showClearCard ? sectionIdx - 1 : sectionIdx];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12.0),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          if (section.groupLabel != null)
                            HigGroupedSectionHeader(
                              section.groupLabel!,
                              padding: const EdgeInsets.fromLTRB(
                                10.0,
                                2.0,
                                10.0,
                                6.0,
                              ),
                            ),
                          HigGroupedSectionCard(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: <Widget>[
                                for (int i = 0;
                                    i < section.items.length;
                                    i++) ...<Widget>[
                                  if (i > 0)
                                    HigInsetHairline(
                                      indent: (section.items[i].leadingWidget !=
                                                  null ||
                                              section.items[i].leadingIcon !=
                                                  null)
                                          ? HigCupertinoMetrics
                                              .badgedRowHairlineIndent
                                          : HigCupertinoMetrics
                                              .plainRowHairlineIndent,
                                    ),
                                  _buildOptionTile(
                                    context: context,
                                    semantic: semantic,
                                    surfaces: surfaces,
                                    item: section.items[i],
                                    selected: widget.multiSelect
                                        ? _workingMultiSelected
                                            .contains(section.items[i].value)
                                        : widget.initialSelectedValue ==
                                            section.items[i].value,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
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
    return HigCupertinoPressableRow(
      rowKey: const ValueKey<String>('fb_picker_clear_single_option'),
      selected: selected,
      semanticsLabel: widget.clearSingleLabel,
      onTap: () => Navigator.of(context).pop(
        _SinglePickOutcome<T>(cleared: true),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
        child: Row(
          children: <Widget>[
            Expanded(
              child: BalancedCjkLabel(
                (context.isEn && (widget.clearSingleLabel == '不限 / 未选择' || widget.clearSingleLabel == '不限 / 清除已选')) ? 'All / Clear selection' : widget.clearSingleLabel,
                style: TextStyle(
                  fontSize: 14.0,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: selected
                      ? semantic.focusBlue.foreground
                      : surfaces.secondaryInk,
                ),
              ),
            ),
            if (selected)
              Icon(
                Icons.check_rounded,
                size: 20.0,
                color: semantic.focusBlue.foreground,
              ),
          ],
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
    final Color fg = !item.enabled
        ? surfaces.disabledForeground
        : (selected ? semantic.focusBlue.foreground : surfaces.primaryInk);

    return HigCupertinoPressableRow(
      rowKey: item.optionKey,
      selected: selected,
      semanticsLabel: item.semanticsLabel ?? item.label,
      restingColor:
          !item.enabled ? surfaces.disabledContainer : HigColorTokens.transparent,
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
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 11.0),
        child: Row(
          children: <Widget>[
            if (item.leadingWidget != null) ...<Widget>[
              item.leadingWidget!,
              const SizedBox(width: 12.0),
            ] else if (item.leadingIcon != null) ...<Widget>[
              HigSquircleIconBadge(
                icon: item.leadingIcon!,
                tone: selected
                    ? HigBadgeTone.focusBlue
                    : HigBadgeTone.neutralSlate,
              ),
              const SizedBox(width: 12.0),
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
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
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
                  borderRadius: BorderRadius.circular(7.0),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7.0,
                    vertical: 2.5,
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
            _buildCupertinoSelectionCheck(
              selected: selected,
              multiSelect: widget.multiSelect,
              semantic: semantic,
            ),
          ],
        ),
      ),
    );
  }
}

/// 统一的 Apple HIG 无空心圆圈选中指示器：
/// - 单选态：未选中干净留白（零沉闷空心圆圈 `○`），选中态展示清脆利落的苹果蓝无框对勾 `✓`；
/// - 多选态：未选中留白，选中态展示苹果蓝实心圆形对勾徽标 `✓`。
Widget _buildCupertinoSelectionCheck({
  required bool selected,
  required bool multiSelect,
  required FortuneSemanticTheme semantic,
}) {
  if (!selected) {
    return const SizedBox(width: 20.0, height: 20.0);
  }
  if (multiSelect) {
    return SizedBox(
      width: 21.0,
      height: 21.0,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: semantic.focusBlue.solidFill,
          shape: BoxShape.circle,
        ),
        child: Center(
          child: Icon(
            Icons.check_rounded,
            size: 14.5,
            color: semantic.focusBlue.onSolidForeground,
          ),
        ),
      ),
    );
  }
  return Icon(
    Icons.check_rounded,
    size: 20.0,
    color: semantic.focusBlue.foreground,
  );
}

/// Apple HIG 真果味双栏三级分类面板与折叠树选择器（`UI-P5` 升级）：
/// - 100% 保留 `UI-P4`「左一级导轨、右二级默认折叠、二级既可直接选中又可展开三级」的核心交互与组件 Key 契约；
/// - 磨砂毛玻璃顶栏 + `36×5pt` 胶囊抓手 + `30×30pt` 实心圆底 `✕` + 无描边 `UISearchTextField` 内嵌胶囊搜索条；
/// - 左栏（一级大类轨）：`#F2F2F7` / `#121214` 浅灰底上，选中项采用圆润无框纯白悬浮胶囊块（`#FFFFFF` / `#2C2C30` + 微浮影 + 品牌蓝加粗文字）；
/// - 右栏：置于一张干净无外框的纯白超椭圆分组卡（`#FFFFFF` / `#1C1C1E`）内，行间以缩进 `0.5pt` 极细线分隔，彻底消灭满屏空心圆圈 `○`；
/// - 含三级子项的二级分类行：左侧 `AnimatedRotation`（`200ms` `Curves.easeOutCubic`）纤细尖角 + 名称 + 数量微标，点击主体以 `AnimatedSize`（`220ms`）丝滑展开/收起三级子列表；右侧独立 `>= 48×48pt` 直选热区以轻量微勾标/苹果蓝实心对勾徽标呈现。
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

  /// 【UI-P7A 规格 4 硬契约】
  /// 全仓所有树形选择器（多选标签/分类树、双栏分类树、单栏上级节点树）100% 严格「默认全部收起，点哪个展开哪个」：
  /// - `_expandedNodes` 与 `_expandedSplitL2Nodes` 初始恒为空集；
  /// - 双栏模式仅将左侧活跃一级锚点定位到含当前选中项的一级大类，右侧所有含三级子项的二级分类仍严格默认收起。
  void _initializeDefaultExpansionAndActiveRoot() {
    _expandedNodes.clear();
    _expandedSplitL2Nodes.clear();
    for (int i = 0; i < widget.roots.length; i++) {
      if (_subtreeContainsTarget(widget.roots[i])) {
        _activeRootIndex = i;
        break;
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
    HapticFeedback.selectionClick();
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
    final bool isDark = semantic.brightness == Brightness.dark;
    const HigTextStyles textStyles = HigTextStyles();
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final double scaleFactor = scaler is HigTypographyScale
        ? scaler.scaleFactor
        : (scaler.scale(10.0) / 10.0);
    final bool expandedScale = scaler is HigTypographyScale
        ? scaler.isExpandedAccessibilityLayout
        : scaleFactor >= 1.35;
    final bool extremeScale2x = scaleFactor >= 2.0;
    final bool isEn = context.isEn;
    final String resolvedTreeSearchHint = isEn
        ? switch (widget.searchHintText) {
            '搜索分类名称...' => 'Search categories...',
            '搜索标签名称...' => 'Search tags...',
            '搜索名称或编码...' || '搜索名称...' || '搜索...' => 'Search...',
            _ => widget.searchHintText,
          }
        : widget.searchHintText;
    final String normalizedQuery = _searchCtrl.text.trim().toLowerCase();

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // 磨砂毛玻璃漫射顶栏 + 36×5pt 胶囊抓手 + 30×30pt 浅灰实心圆形 ✕ + UISearchTextField 无框内嵌搜索条
        HigVibrancySheetHeader(
          padding: const EdgeInsets.fromLTRB(16.0, 4.0, 10.0, 12.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (!widget.multiSelect)
                Row(
                  children: <Widget>[
                    Expanded(
                      child: BalancedCjkLabel(
                        widget.title,
                        style: textStyles.cardTitle(color: surfaces.primaryInk),
                      ),
                    ),
                    HigSheetCloseButton(
                      buttonKey: const ValueKey<String>(
                        'fb_tree_picker_close_btn',
                      ),
                      semanticsLabel: context.t('design_system.s_888da166'),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                )
              else
                Wrap(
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
                          label: context.t('design_system.s_c69ad09e'),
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
                          label: context.t('design_system.s_489cad98', <String, Object?>{'p0': _workingMultiSelected.length}),
                          onPressed: () => Navigator.of(context).pop(
                            Set<T>.from(_workingMultiSelected),
                          ),
                        ),
                        const SizedBox(width: 4.0),
                        HigSheetCloseButton(
                          buttonKey: const ValueKey<String>(
                            'fb_tree_picker_close_btn',
                          ),
                          semanticsLabel: context.t('design_system.s_888da166'),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ],
                    ),
                  ],
                ),
              const SizedBox(height: 8.0),
              Padding(
                padding: const EdgeInsets.only(right: 6.0),
                child: HigCupertinoSearchField(
                  textFieldKey: const ValueKey<String>(
                    'fb_tree_picker_search_textfield',
                  ),
                  clearButtonKey: const ValueKey<String>(
                    'fb_tree_picker_search_clear_btn',
                  ),
                  controller: _searchCtrl,
                  hintText: resolvedTreeSearchHint,
                  onChanged: (_) => setState(() {}),
                ),
              ),
              if (widget.multiSelect && _workingMultiSelected.isNotEmpty) ...<
                  Widget>[
                const SizedBox(height: 8.0),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _workingMultiSelected.map((T val) {
                      final String chipText = _labelByValue[val] ?? '$val';
                      return Padding(
                        padding: const EdgeInsets.only(right: 6.0),
                        child: HigCupertinoPressableRow(
                          semanticsLabel: context.t('design_system.s_e9e063e1', <String, Object?>{'p0': chipText}),
                          restingColor: semantic.focusBlue.tintSurface,
                          borderRadius: BorderRadius.circular(999.0),
                          onTap: () =>
                              setState(() => _workingMultiSelected.remove(val)),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11.0,
                              vertical: 6.0,
                            ),
                            child: Center(
                              child: BalancedCjkLabel(
                                '$chipText ×',
                                style: TextStyle(
                                  fontSize: 12.0,
                                  fontWeight: FontWeight.w600,
                                  color: semantic.focusBlue.foreground,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(growable: false),
                  ),
                ),
              ],
            ],
          ),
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
                      isDark: isDark,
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
            (context.isEn && (widget.emptyResultText == '未找到匹配节点' || widget.emptyResultText == '未找到匹配标签' || widget.emptyResultText == '未找到匹配项'))
                ? 'No matching items'
                : widget.emptyResultText,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14.0, color: surfaces.mutedInk),
          ),
        ),
      );
    }

    return SingleChildScrollView(
      key: const ValueKey<String>('fb_tree_picker_search_results_list'),
      padding: const EdgeInsets.fromLTRB(14.0, 12.0, 14.0, 24.0),
      child: HigGroupedSectionCard(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (int index = 0; index < matches.length; index++) ...<Widget>[
              if (index > 0)
                const HigInsetHairline(
                  indent: HigCupertinoMetrics.plainRowHairlineIndent,
                ),
              _buildCleanSearchRow(
                semantic: semantic,
                surfaces: surfaces,
                node: matches[index].node,
                fullPathTitle: matches[index].breadcrumb,
                subtitle: matches[index].node.subtitle,
                selected: _isValueSelected(matches[index].node.value),
              ),
            ],
          ],
        ),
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
    return HigCupertinoPressableRow(
      rowKey: node.nodeKey,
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
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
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
            _buildCupertinoSelectionCheck(
              selected: selected,
              multiSelect: widget.multiSelect,
              semantic: semantic,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSplitRootRailBody({
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required bool isDark,
    required bool expandedScale,
    required bool extremeScale2x,
  }) {
    final int safeIndex = _activeRootIndex.clamp(0, widget.roots.length - 1);
    final FbTreePickerNode<T> activeRoot = widget.roots[safeIndex];
    final bool isRootDirectSelected = _isValueSelected(activeRoot.value);

    final List<Widget> cardRows = <Widget>[];

    if (activeRoot.selectable) {
      cardRows.add(
        HigCupertinoPressableRow(
          rowKey: activeRoot.nodeKey ??
              ValueKey<String>('fb_tree_l1_direct_${activeRoot.value}'),
          selected: isRootDirectSelected,
          minHeight: 48.0,
          semanticsLabel: context.t('design_system.s_2be26612', <String, Object?>{'p0': activeRoot.label}),
          onTap: () => _handleSelectValue(activeRoot.value),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 14.0,
              vertical: 11.5,
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: BalancedCjkLabel(
                    context.t('design_system.s_2be26612', <String, Object?>{'p0': activeRoot.label}),
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: isRootDirectSelected
                          ? FontWeight.w600
                          : FontWeight.w500,
                      color: isRootDirectSelected
                          ? semantic.focusBlue.foreground
                          : surfaces.secondaryInk,
                    ),
                  ),
                ),
                const SizedBox(width: 8.0),
                _buildCupertinoSelectionCheck(
                  selected: isRootDirectSelected,
                  multiSelect: widget.multiSelect,
                  semantic: semantic,
                ),
              ],
            ),
          ),
        ),
      );
      if (activeRoot.children.isNotEmpty) {
        cardRows.add(const HigInsetHairline(indent: 14.0));
      }
    }

    for (int i = 0; i < activeRoot.children.length; i++) {
      final FbTreePickerNode<T> l2 = activeRoot.children[i];
      final bool isL2Selected = _isValueSelected(l2.value);
      final bool hasL3 = l2.children.isNotEmpty;
      final bool isL2Expanded = _expandedSplitL2Nodes.contains(l2.value);
      final bool hasSelectedL3 = hasL3 &&
          l2.children.any((FbTreePickerNode<T> c) => _isValueSelected(c.value));

      if (!hasL3) {
        // 二级无三级子项：点击整行直接选中该二级分类，未选中右侧干净留白，选中展示清脆苹果蓝 ✓
        cardRows.add(
          HigCupertinoPressableRow(
            rowKey:
                l2.nodeKey ?? ValueKey<String>('fb_tree_l2_row_${l2.value}'),
            selected: isL2Selected,
            minHeight: 48.0,
            semanticsLabel: l2.label,
            onTap: l2.selectable ? () => _handleSelectValue(l2.value) : null,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14.0, 11.5, 14.0, 11.5),
              child: Row(
                children: <Widget>[
                  const SizedBox(width: 19.0),
                  Expanded(
                    child: BalancedCjkLabel(
                      l2.label,
                      style: TextStyle(
                        fontSize: 14.0,
                        fontWeight:
                            isL2Selected ? FontWeight.w600 : FontWeight.w500,
                        color: isL2Selected
                            ? semantic.focusBlue.foreground
                            : surfaces.primaryInk,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8.0),
                  _buildCupertinoSelectionCheck(
                    selected: isL2Selected,
                    multiSelect: widget.multiSelect,
                    semantic: semantic,
                  ),
                ],
              ),
            ),
          ),
        );
      } else {
        // 二级含三级子项：左中主体 AnimatedRotation 箭头展开/收起三级，右侧独立 >=48x48pt 轻量直选热区（零空心圆圈 ○）
        cardRows.add(
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: HigCupertinoPressableRow(
                      rowKey: ValueKey<String>('fb_tree_l2_toggle_${l2.value}'),
                      minHeight: 48.0,
                      semanticsLabel: context.isEn
                          ? '${isL2Expanded ? "Collapse" : "Expand"} ${l2.label} (${l2.children.length} items)'
                          : '${isL2Expanded ? "收起" : "展开"}${l2.label}子分类（共${l2.children.length}项）',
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
                        padding:
                            const EdgeInsets.fromLTRB(12.0, 11.5, 6.0, 11.5),
                        child: Row(
                          children: <Widget>[
                            HigCupertinoChevron(
                              expanded: isL2Expanded,
                              size: 14.5,
                              color: (isL2Selected || hasSelectedL3)
                                  ? semantic.focusBlue.foreground
                                  : surfaces.secondaryInk,
                            ),
                            const SizedBox(width: 6.0),
                            Flexible(
                              child: BalancedCjkLabel(
                                l2.label,
                                style: TextStyle(
                                  fontSize: 14.0,
                                  fontWeight: (isL2Selected || hasSelectedL3)
                                      ? FontWeight.w600
                                      : FontWeight.w500,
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
                                borderRadius: BorderRadius.circular(999.0),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6.5,
                                  vertical: 1.5,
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
                  HigCupertinoPressableRow(
                    rowKey: l2.nodeKey ??
                        ValueKey<String>('fb_tree_l2_select_${l2.value}'),
                    minWidth: 48.0,
                    minHeight: 48.0,
                    selected: isL2Selected,
                    semanticsLabel: context.t('design_system.s_0ac08ab7', <String, Object?>{'p0': l2.label}),
                    onTap: l2.selectable
                        ? () => _handleSelectValue(l2.value)
                        : null,
                    child: Center(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        curve: Curves.easeOutCubic,
                        width: 24.0,
                        height: 24.0,
                        decoration: ShapeDecoration(
                          color: isL2Selected
                              ? semantic.focusBlue.solidFill
                              : (isDark
                                  ? HigColorTokens.insetSecondaryDark
                                  : HigColorTokens.insetSlateLight),
                          shape: ContinuousRectangleBorder(
                            borderRadius: BorderRadius.circular(14.0),
                          ),
                        ),
                        child: Center(
                          child: Icon(
                            Icons.check_rounded,
                            size: 14.5,
                            color: isL2Selected
                                ? semantic.focusBlue.onSolidForeground
                                : (isDark
                                    ? HigColorTokens.mutedSlateLight
                                    : HigColorTokens.inputSlateLight),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              // 三级子分类列表区：220ms Curves.easeOutCubic 平滑手风琴展开/收起，兼容 pumpAndSettle 零卡死
              ClipRect(
                child: AnimatedSize(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: !isL2Expanded
                      ? const SizedBox.shrink()
                      : DecoratedBox(
                          decoration: BoxDecoration(
                            color: isDark
                                ? HigColorTokens.insetSecondaryDark
                                    .withValues(alpha: 0.55)
                                : HigColorTokens.subtleRowLight,
                            border: Border(
                              top: BorderSide(
                                color: isDark
                                    ? HigColorTokens.insetSecondaryDark
                                    : HigColorTokens.cardDividerLight,
                                width: HigCupertinoMetrics.hairlineThickness,
                              ),
                            ),
                          ),
                          child: Padding(
                            padding: EdgeInsets.only(
                              left: expandedScale ? 14.0 : 22.0,
                            ),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                border: Border(
                                  left: BorderSide(
                                    color: isDark
                                        ? HigColorTokens.mutedSlateLight
                                        : HigColorTokens.cardDividerLight,
                                  ),
                                ),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: <Widget>[
                                  for (int j = 0;
                                      j < l2.children.length;
                                      j++) ...<Widget>[
                                    if (j > 0)
                                      const HigInsetHairline(indent: 14.0),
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
                        ),
                ),
              ),
            ],
          ),
        );
      }

      if (i < activeRoot.children.length - 1) {
        cardRows.add(const HigInsetHairline(indent: 14.0));
      }
    }

    final Widget rightList = ListView(
      key: const ValueKey<String>('fb_tree_picker_split_right_list'),
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(6.0, 10.0, 12.0, 24.0),
      children: <Widget>[
        HigGroupedSectionCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: cardRows,
          ),
        ),
      ],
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
              SingleChildScrollView(
                key: const ValueKey<String>(
                  'fb_tree_picker_top_horizontal_rail',
                ),
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(12.0, 8.0, 12.0, 4.0),
                child: Row(
                  children: <Widget>[
                    for (int i = 0; i < widget.roots.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(right: 6.0),
                        child: _buildTopHorizontalL1Tab(
                          root: widget.roots[i],
                          active: i == safeIndex,
                          isDark: isDark,
                          onTap: () => _selectActiveRoot(i),
                          semantic: semantic,
                          surfaces: surfaces,
                        ),
                      ),
                  ],
                ),
              ),
              Flexible(child: rightList),
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            // 左栏（一级分类轨）：浅灰分组画布 #F2F2F7 上悬浮圆润无框纯白胶囊块
            SizedBox(
              width: 112.0,
              child: ListView.builder(
                key: const ValueKey<String>('fb_tree_picker_left_root_rail'),
                padding: const EdgeInsets.fromLTRB(8.0, 10.0, 6.0, 20.0),
                itemCount: widget.roots.length,
                itemBuilder: (BuildContext context, int i) {
                  final FbTreePickerNode<T> root = widget.roots[i];
                  final bool active = i == safeIndex;
                  final Color activePillBg = isDark
                      ? HigColorTokens.keypadKeyDark
                      : HigColorTokens.cardPrimaryLight;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 4.0),
                    child: HigTouchTarget(
                      key: ValueKey<String>('fb_tree_l1_rail_${root.value}'),
                      selected: active,
                      minHeight: 46.0,
                      semanticsLabel: root.label,
                      onTap: () => _selectActiveRoot(i),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        curve: Curves.easeOutCubic,
                        decoration: ShapeDecoration(
                          color:
                              active ? activePillBg : HigColorTokens.transparent,
                          shape: ContinuousRectangleBorder(
                            borderRadius: BorderRadius.circular(20.0),
                          ),
                          shadows: active
                              ? <BoxShadow>[
                                  BoxShadow(
                                    color: HigColorTokens.primaryInkSlate
                                        .withValues(
                                      alpha: isDark ? 0.30 : 0.06,
                                    ),
                                    blurRadius: 8.0,
                                    offset: const Offset(0.0, 2.0),
                                  ),
                                ]
                              : null,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10.0,
                            vertical: 10.0,
                          ),
                          child: Center(
                            child: BalancedCjkLabel(
                              root.label,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight:
                                    active ? FontWeight.w600 : FontWeight.w500,
                                color: active
                                    ? semantic.focusBlue.foreground
                                    : surfaces.secondaryInk,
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
            Expanded(child: rightList),
          ],
        );
      },
    );
  }

  Widget _buildTopHorizontalL1Tab({
    required FbTreePickerNode<T> root,
    required bool active,
    required bool isDark,
    required VoidCallback onTap,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    final Color activeBg = isDark
        ? HigColorTokens.keypadKeyDark
        : HigColorTokens.cardPrimaryLight;

    return HigTouchTarget(
      key: ValueKey<String>('fb_tree_l1_rail_${root.value}'),
      selected: active,
      semanticsLabel: root.label,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: active ? activeBg : HigColorTokens.transparent,
          borderRadius: BorderRadius.circular(999.0),
          boxShadow: active && !isDark
              ? <BoxShadow>[
                  BoxShadow(
                    color:
                        HigColorTokens.primaryInkSlate.withValues(alpha: 0.06),
                    blurRadius: 6.0,
                    offset: const Offset(0.0, 1.5),
                  ),
                ]
              : null,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 8.0),
          child: Center(
            child: BalancedCjkLabel(
              root.label,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: active ? FontWeight.w600 : FontWeight.w500,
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
    return HigCupertinoPressableRow(
      rowKey: l3.nodeKey ?? ValueKey<String>('fb_tree_l3_row_${l3.value}'),
      selected: isSelected,
      minHeight: 46.0,
      semanticsLabel: l3.label,
      onTap: l3.selectable ? () => _handleSelectValue(l3.value) : null,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14.0, 10.5, 14.0, 10.5),
        child: Row(
          children: <Widget>[
            Expanded(
              child: BalancedCjkLabel(
                l3.label,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  color: isSelected
                      ? semantic.focusBlue.foreground
                      : surfaces.primaryInk,
                ),
              ),
            ),
            const SizedBox(width: 8.0),
            _buildCupertinoSelectionCheck(
              selected: isSelected,
              multiSelect: widget.multiSelect,
              semantic: semantic,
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
    final List<Widget> cardRows = <Widget>[];

    void appendCardRow(Widget row, {double hairlineIndent = 16.0}) {
      if (cardRows.isNotEmpty) {
        cardRows.add(HigInsetHairline(indent: hairlineIndent));
      }
      cardRows.add(row);
    }

    if (!widget.multiSelect && widget.rootSentinelOption != null) {
      final FbPickerOption<T> sentinel = widget.rootSentinelOption!;
      final bool isSentinelSelected =
          widget.initialSelectedValue == sentinel.value;
      appendCardRow(
        HigCupertinoPressableRow(
          rowKey: sentinel.optionKey ??
              const ValueKey<String>('fb_tree_picker_root_sentinel_option'),
          selected: isSentinelSelected,
          minHeight: 48.0,
          semanticsLabel: sentinel.label,
          onTap: () => _handleSelectValue(sentinel.value),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 11.5,
            ),
            child: Row(
              children: <Widget>[
                HigSquircleIconBadge(
                  icon: Icons.account_tree_outlined,
                  tone: isSentinelSelected
                      ? HigBadgeTone.focusBlue
                      : HigBadgeTone.neutralSlate,
                ),
                const SizedBox(width: 12.0),
                Expanded(
                  child: BalancedCjkLabel(
                    sentinel.label,
                    style: TextStyle(
                      fontSize: 14.0,
                      fontWeight:
                          isSentinelSelected ? FontWeight.w600 : FontWeight.w500,
                      color: isSentinelSelected
                          ? semantic.focusBlue.foreground
                          : surfaces.primaryInk,
                    ),
                  ),
                ),
                _buildCupertinoSelectionCheck(
                  selected: isSentinelSelected,
                  multiSelect: false,
                  semantic: semantic,
                ),
              ],
            ),
          ),
        ),
      );
    }

    final bool isDark = semantic.brightness == Brightness.dark;

    void appendVisibleNodes(FbTreePickerNode<T> node, int depth) {
      final bool hasChildren = node.children.isNotEmpty;
      final bool isExpanded = _expandedNodes.contains(node.value);
      final bool isSelected = _isValueSelected(node.value);
      final bool hasSelectedDescendant =
          hasChildren && node.children.any(_subtreeContainsTarget);
      final double indent =
          depth * (expandedScale ? 12.0 : 18.0).clamp(0.0, 36.0);

      if (!hasChildren) {
        appendCardRow(
          Padding(
            padding: EdgeInsets.only(left: indent + 16.0),
            child: _buildTreeSelectableTile(
              semantic: semantic,
              surfaces: surfaces,
              node: node,
              displayTitle: node.label,
              subtitle: node.subtitle,
              selected: isSelected,
            ),
          ),
          hairlineIndent: 16.0 + indent,
        );
      } else {
        // 父节点行：点击左中主体展开/收起子级（符合「点哪个一级节点展开哪个二级，点二级展开三级」直觉）；右侧独立 >=48x48pt 热区支持直选父节点本身
        appendCardRow(
          Padding(
            padding: EdgeInsets.only(left: indent),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: HigCupertinoPressableRow(
                    rowKey:
                        ValueKey<String>('fb_tree_node_toggle_${node.value}'),
                    minHeight: 48.0,
                    semanticsLabel: context.isEn
                        ? '${isExpanded ? "Collapse" : "Expand"} ${node.label} (${node.children.length} items)'
                        : '${isExpanded ? "收起" : "展开"} ${node.label}（共${node.children.length}项）',
                    onTap: () {
                      setState(() {
                        if (isExpanded) {
                          _expandedNodes.remove(node.value);
                        } else {
                          _expandedNodes.add(node.value);
                        }
                      });
                    },
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12.0, 10.5, 6.0, 10.5),
                      child: Row(
                        children: <Widget>[
                          HigCupertinoChevron(
                            expanded: isExpanded,
                            size: 14.5,
                            color: (isSelected || hasSelectedDescendant)
                                ? semantic.focusBlue.foreground
                                : surfaces.secondaryInk,
                          ),
                          const SizedBox(width: 8.0),
                          if (node.leadingIcon != null) ...<Widget>[
                            Icon(
                              node.leadingIcon,
                              size: 17.0,
                              color: (isSelected || hasSelectedDescendant)
                                  ? semantic.focusBlue.foreground
                                  : surfaces.primaryInk,
                            ),
                            const SizedBox(width: 8.0),
                          ],
                          Expanded(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                BalancedCjkLabel(
                                  node.label,
                                  style: TextStyle(
                                    fontSize: 14.0,
                                    fontWeight:
                                        (isSelected || hasSelectedDescendant)
                                            ? FontWeight.w600
                                            : FontWeight.w500,
                                    height: 1.28,
                                    color: (isSelected || hasSelectedDescendant)
                                        ? semantic.focusBlue.foreground
                                        : surfaces.primaryInk,
                                  ),
                                ),
                                if (node.subtitle != null &&
                                    node.subtitle!.trim().isNotEmpty) ...<
                                    Widget>[
                                  const SizedBox(height: 2.0),
                                  BalancedCjkLabel(
                                    node.subtitle!,
                                    style: TextStyle(
                                      fontSize: 11.0,
                                      color: surfaces.mutedInk,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 6.0),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: hasSelectedDescendant
                                  ? semantic.focusBlue.tintSurface
                                  : surfaces.insetSurface,
                              borderRadius: BorderRadius.circular(999.0),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6.5,
                                vertical: 1.5,
                              ),
                              child: Text(
                                '${node.children.length}',
                                style: TextStyle(
                                  fontSize: 11.0,
                                  fontWeight: FontWeight.w600,
                                  color: hasSelectedDescendant
                                      ? semantic.focusBlue.foreground
                                      : surfaces.mutedInk,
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
                if (node.selectable)
                  HigCupertinoPressableRow(
                    rowKey: node.nodeKey ??
                        ValueKey<String>('fb_tree_node_select_${node.value}'),
                    minWidth: 48.0,
                    minHeight: 48.0,
                    selected: isSelected,
                    semanticsLabel: context.t('design_system.s_d4e3da13', <String, Object?>{'p0': node.label}),
                    onTap: () => _handleSelectValue(node.value),
                    child: Center(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        curve: Curves.easeOutCubic,
                        width: 24.0,
                        height: 24.0,
                        decoration: ShapeDecoration(
                          color: isSelected
                              ? semantic.focusBlue.solidFill
                              : (isDark
                                  ? HigColorTokens.insetSecondaryDark
                                  : HigColorTokens.insetSlateLight),
                          shape: ContinuousRectangleBorder(
                            borderRadius: BorderRadius.circular(14.0),
                          ),
                        ),
                        child: Center(
                          child: Icon(
                            Icons.check_rounded,
                            size: 14.5,
                            color: isSelected
                                ? semantic.focusBlue.onSolidForeground
                                : (isDark
                                    ? HigColorTokens.mutedSlateLight
                                    : HigColorTokens.inputSlateLight),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          hairlineIndent: 16.0 + indent,
        );
      }

      if (hasChildren && isExpanded) {
        for (final FbTreePickerNode<T> child in node.children) {
          appendVisibleNodes(child, depth + 1);
        }
      }
    }

    for (final FbTreePickerNode<T> root in widget.roots) {
      appendVisibleNodes(root, 0);
    }

    if (cardRows.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: BalancedCjkLabel(
            (context.isEn && (widget.emptyResultText == '未找到匹配节点' || widget.emptyResultText == '未找到匹配标签' || widget.emptyResultText == '未找到匹配项'))
                ? 'No matching items'
                : widget.emptyResultText,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14.0, color: surfaces.mutedInk),
          ),
        ),
      );
    }

    return ListView(
      key: const ValueKey<String>('fb_tree_picker_collapsible_list'),
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(14.0, 12.0, 14.0, 24.0),
      children: <Widget>[
        HigGroupedSectionCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: cardRows,
          ),
        ),
      ],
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
    final Color fg = !node.selectable
        ? surfaces.disabledForeground
        : (selected ? semantic.focusBlue.foreground : surfaces.primaryInk);

    return HigCupertinoPressableRow(
      rowKey: node.nodeKey,
      selected: selected,
      minHeight: 48.0,
      semanticsLabel: displayTitle,
      onTap: node.selectable ? () => _handleSelectValue(node.value) : null,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4.0, 10.5, 16.0, 10.5),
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
                      fontSize: 14.0,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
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
              DecoratedBox(
                decoration: BoxDecoration(
                  color: surfaces.insetSurface,
                  borderRadius: BorderRadius.circular(999.0),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6.5,
                    vertical: 1.5,
                  ),
                  child: Text(
                    '${node.children.length}',
                    style: TextStyle(
                      fontSize: 11.0,
                      fontWeight: FontWeight.w600,
                      color: surfaces.mutedInk,
                      fontFeatures: HigTextStyles.tabularFigureFeatures,
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(width: 8.0),
            _buildCupertinoSelectionCheck(
              selected: selected,
              multiSelect: widget.multiSelect,
              semantic: semantic,
            ),
          ],
        ),
      ),
    );
  }
}
