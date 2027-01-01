import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/cupertino.dart' show CupertinoActivityIndicator;
import 'package:flutter/material.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/groups_books/groups_books.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

/// 五维快捷记账动作枚举（复刻卷 A `renderRadialContextMenu` L5671-5677）。
enum QuickAddOrbShortcutAction {
  expense,
  income,
  transfer,
  orderEntry,
  balanceAdjust,
}

/// 手机紧凑态与折叠双屏左翼悬浮毛玻璃导航坞（复刻卷 A `renderFloatingDock` L5607-5659 & `renderFoldableDuoViewport` L5139-5153）。
class HigFloatingGlassDock extends StatelessWidget {
  const HigFloatingGlassDock({
    required this.selectedNavIndex,
    required this.onSelectNav,
    required this.hasUnconfirmedBills,
    required this.hasPendingAssetReview,
    required this.includeActionOrb,
    required this.isVisitorReadOnly,
    required this.leftHandedMode,
    required this.onOrbTap,
    required this.onOrbLongPressOrSecondaryTap,
    required this.navLabels,
    super.key,
  }) : assert(navLabels.length == 4);

  final int selectedNavIndex;
  final ValueChanged<int> onSelectNav;
  final bool hasUnconfirmedBills;
  final bool hasPendingAssetReview;
  final bool includeActionOrb;
  final bool isVisitorReadOnly;
  final bool leftHandedMode;
  final VoidCallback onOrbTap;
  final VoidCallback onOrbLongPressOrSecondaryTap;
  final List<String> navLabels;

  static const List<IconData> _navIcons = <IconData>[
    Icons.auto_awesome_outlined,
    Icons.receipt_long_outlined,
    Icons.account_balance_wallet_outlined,
    Icons.pie_chart_outline,
  ];

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final bool isDark = semantic.brightness == Brightness.dark;

    final Color glassFill = isDark
        ? surfaces.cardPrimary.withValues(alpha: 0.90)
        : surfaces.sheetNeutral.withValues(alpha: 0.92);
    final Color glassBorder = isDark
        ? HigColorTokens.cardPrimaryLight.withValues(alpha: 0.14)
        : surfaces.inputBorder.withValues(alpha: 0.72);

    final Widget tabCapsule = Expanded(
      child: ClipRRect(
        key: const ValueKey<String>('hig_floating_glass_tab_capsule'),
        borderRadius: BorderRadius.circular(999.0),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24.0, sigmaY: 24.0),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: glassFill,
              borderRadius: BorderRadius.circular(999.0),
              border: Border.all(color: glassBorder),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: HigColorTokens.oledCanvasDark
                      .withValues(alpha: isDark ? 0.48 : 0.12),
                  blurRadius: 20.0,
                  offset: const Offset(0.0, 8.0),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(4.0),
              child: Row(
                children: <Widget>[
                  for (int i = 0; i < 4; i++)
                    Expanded(
                      child: HigPrimaryNavItem(
                        key: ValueKey<String>('primary_nav_slot_$i'),
                        icon: _navIcons[i],
                        label: navLabels[i],
                        selected: selectedNavIndex == i,
                        capsulePillShape: true,
                        showPendingAmberDot: (i == 1 && hasUnconfirmedBills) ||
                            (i == 2 && hasPendingAssetReview),
                        amberDotKey: i == 1
                            ? const ValueKey<String>(
                                'nav_bills_pending_amber_dot',
                              )
                            : (i == 2
                                ? const ValueKey<String>(
                                    'nav_assets_pending_amber_dot',
                                  )
                                : null),
                        onTap: () => onSelectNav(i),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (!includeActionOrb) {
      return Row(
        key: const ValueKey<String>('shell_bottom_nav_bar'),
        children: <Widget>[tabCapsule],
      );
    }

    final Widget orb = HigThumbFab(
      key: const ValueKey<String>('shell_mobile_thumb_fab'),
      isReadOnlyLocked: isVisitorReadOnly,
      onTap: onOrbTap,
      onLongPress:
          isVisitorReadOnly ? null : onOrbLongPressOrSecondaryTap,
      onSecondaryTap:
          isVisitorReadOnly ? null : onOrbLongPressOrSecondaryTap,
    );

    return Row(
      key: const ValueKey<String>('shell_bottom_nav_bar'),
      children: leftHandedMode
          ? <Widget>[
              orb,
              const SizedBox(width: 10.0),
              tabCapsule,
            ]
          : <Widget>[
              tabCapsule,
              const SizedBox(width: 10.0),
              orb,
            ],
    );
  }
}

/// 长按 `52×52pt` 极速记账球 `420ms` 或鼠标右键唤起的五维快捷记账气泡菜单（复刻卷 A `renderRadialContextMenu` L5661-5693）。
class HigQuickActionMenuOverlay extends StatelessWidget {
  const HigQuickActionMenuOverlay({
    required this.leftHandedMode,
    required this.bottomOffset,
    required this.onDismiss,
    required this.onSelectAction,
    super.key,
  });

  final bool leftHandedMode;
  final double bottomOffset;
  final VoidCallback onDismiss;
  final ValueChanged<QuickAddOrbShortcutAction> onSelectAction;

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final bool isDark = semantic.brightness == Brightness.dark;

    final Color glassFill = isDark
        ? surfaces.cardPrimary.withValues(alpha: 0.95)
        : surfaces.sheetNeutral.withValues(alpha: 0.96);
    final Color glassBorder = isDark
        ? HigColorTokens.cardPrimaryLight.withValues(alpha: 0.16)
        : surfaces.inputBorder.withValues(alpha: 0.75);

    final List<({
      Key key,
      QuickAddOrbShortcutAction action,
      String title,
      String subtitle,
      IconData icon,
      Color iconColor,
    })> entries = <({
      Key key,
      QuickAddOrbShortcutAction action,
      String title,
      String subtitle,
      IconData icon,
      Color iconColor,
    })>[
      (
        key: const ValueKey<String>('quick_action_menu_expense'),
        action: QuickAddOrbShortcutAction.expense,
        title: context.t('app.s_09b5ce18'),
        subtitle: context.t('app.s_88b23dcb'),
        icon: Icons.remove_circle_outline,
        iconColor: semantic.negativeOutflow.foreground,
      ),
      (
        key: const ValueKey<String>('quick_action_menu_income'),
        action: QuickAddOrbShortcutAction.income,
        title: context.t('app.s_c6aa9c08'),
        subtitle: context.t('app.s_7d14b9ea'),
        icon: Icons.add_circle_outline,
        iconColor: semantic.positiveInflow.foreground,
      ),
      (
        key: const ValueKey<String>('quick_action_menu_transfer'),
        action: QuickAddOrbShortcutAction.transfer,
        title: context.t('app.s_b104f6d4'),
        subtitle: context.t('app.s_c24af79a'),
        icon: Icons.swap_horiz,
        iconColor: semantic.transferPurple.foreground,
      ),
      (
        key: const ValueKey<String>('quick_action_menu_order'),
        action: QuickAddOrbShortcutAction.orderEntry,
        title: context.t('app.s_f8dd3cc5'),
        subtitle: context.t('app.s_8f3be34b'),
        icon: Icons.assignment_outlined,
        iconColor: semantic.orderIndigo.foreground,
      ),
      (
        key: const ValueKey<String>('quick_action_menu_adjust'),
        action: QuickAddOrbShortcutAction.balanceAdjust,
        title: context.t('app.s_140bb567'),
        subtitle: context.t('app.s_5543bcfe'),
        icon: Icons.tune,
        iconColor: semantic.focusBlue.foreground,
      ),
    ];

    return Stack(
      key: const ValueKey<String>('floating_quick_action_menu'),
      fit: StackFit.expand,
      children: <Widget>[
        GestureDetector(
          key: const ValueKey<String>('floating_quick_action_scrim'),
          behavior: HitTestBehavior.opaque,
          onTap: onDismiss,
          child: ColoredBox(
            color: HigColorTokens.oledCanvasDark.withValues(alpha: 0.24),
          ),
        ),
        Positioned(
          left: 16.0,
          right: 16.0,
          bottom: bottomOffset,
          child: Align(
            alignment:
                leftHandedMode ? Alignment.bottomLeft : Alignment.bottomRight,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 268.0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24.0),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 24.0, sigmaY: 24.0),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: glassFill,
                      borderRadius: BorderRadius.circular(24.0),
                      border: Border.all(color: glassBorder),
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: HigColorTokens.oledCanvasDark
                              .withValues(alpha: isDark ? 0.56 : 0.18),
                          blurRadius: 24.0,
                          offset: const Offset(0.0, 10.0),
                        ),
                      ],
                    ),
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          for (int i = 0; i < entries.length; i++) ...<Widget>[
                            if (i > 0)
                              SizedBox(
                                height: 1.0,
                                child: ColoredBox(color: surfaces.cardDivider),
                              ),
                            HigTouchTarget(
                              key: entries[i].key,
                              semanticsLabel: entries[i].title,
                              onTap: () => onSelectAction(entries[i].action),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14.0,
                                  vertical: 10.0,
                                ),
                                child: Row(
                                  children: <Widget>[
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: <Widget>[
                                          BalancedCjkLabel(
                                            entries[i].title,
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w700,
                                              height: 1.25,
                                              color: surfaces.primaryInk,
                                            ),
                                          ),
                                          const SizedBox(height: 2.0),
                                          BalancedCjkLabel(
                                            entries[i].subtitle,
                                            style: TextStyle(
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w500,
                                              height: 1.22,
                                              color: surfaces.mutedInk,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 10.0),
                                    Icon(
                                      entries[i].icon,
                                      size: 18.0,
                                      color: entries[i].iconColor,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// 平板窄分屏（`600..713pt`）`72pt` 紧凑图标导轨（复刻卷 A `renderIpadSidebarHTML(true)` L5501-5518）。
///
/// 【工程约束 / 防误报】严格保持精确 7 枚 `>= 48×48pt` `HigTouchTarget` 子项：
/// 顶部蓝色 `+` 记账方钮 (1) + 中部 5 枚一级导航项 `总览 / 流水 / 资产 / 洞察 / 节点` (5) + 底部账本快切按钮 (1) = 7。
class HigCompact72IconRail extends StatelessWidget {
  const HigCompact72IconRail({
    required this.selectedNavIndex,
    required this.isDiagnosticsNodeSelected,
    required this.hasUnconfirmedBills,
    required this.hasPendingAssetReview,
    required this.onQuickAddTap,
    required this.onSelectPrimaryNav,
    required this.onSelectNodeDiagnostics,
    required this.onOpenBookSwitcher,
    required this.navLabels,
    super.key,
  }) : assert(navLabels.length == 4);

  final int selectedNavIndex;
  final bool isDiagnosticsNodeSelected;
  final bool hasUnconfirmedBills;
  final bool hasPendingAssetReview;
  final VoidCallback onQuickAddTap;
  final ValueChanged<int> onSelectPrimaryNav;
  final VoidCallback onSelectNodeDiagnostics;
  final VoidCallback onOpenBookSwitcher;
  final List<String> navLabels;

  static const List<IconData> _icons = <IconData>[
    Icons.auto_awesome_outlined,
    Icons.receipt_long_outlined,
    Icons.account_balance_wallet_outlined,
    Icons.pie_chart_outline,
  ];

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;

    return DecoratedBox(
      key: const ValueKey<String>('shell_compact_72_rail'),
      decoration: BoxDecoration(
        color: surfaces.elevatedBarSurface,
        border: Border(right: BorderSide(color: surfaces.cardDivider)),
      ),
      child: Builder(
        builder: (BuildContext context) {
          final MediaQueryData mq = MediaQuery.of(context);
          final double topSafe = HigSafeAreaMetrics.topInsetFrom(mq);
          final double bottomSafe = HigSafeAreaMetrics.bottomInsetFrom(mq);
          final double leftSafe = HigSafeAreaMetrics.leftInsetFrom(mq);
          return Padding(
            padding: EdgeInsets.fromLTRB(leftSafe, topSafe, 0.0, bottomSafe),
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12.0,
                    vertical: 10.0,
                  ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (constraints.maxHeight - 20.0).clamp(0.0, 2000.0),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        HigIconButton(
                          key: const ValueKey<String>(
                            'compact_rail_quick_add_btn',
                          ),
                          icon: Icons.add,
                          semanticsLabel: context.t('app.s_d83c94a4'),
                          minDimension:
                              HigTouchTargets.minBlindControlDimension,
                          selected: true,
                          backgroundColor: semantic.focusBlue.solidFill,
                          foregroundColor: semantic.focusBlue.onSolidForeground,
                          onPressed: onQuickAddTap,
                        ),
                        const SizedBox(height: 8.0),
                        for (int i = 0; i < 4; i++) ...<Widget>[
                          HigPrimaryNavItem(
                            key: ValueKey<String>('compact_rail_nav_$i'),
                            icon: _icons[i],
                            label: navLabels[i],
                            selected: !isDiagnosticsNodeSelected &&
                                selectedNavIndex == i,
                            compactIconOnly: true,
                            showCompactLabelAtStandardScale: true,
                            showPendingAmberDot:
                                (i == 1 && hasUnconfirmedBills) ||
                                    (i == 2 && hasPendingAssetReview),
                            onTap: () => onSelectPrimaryNav(i),
                          ),
                          const SizedBox(height: 6.0),
                        ],
                        HigPrimaryNavItem(
                          key: const ValueKey<String>('compact_rail_nav_4'),
                          icon: Icons.language_outlined,
                          label: context.t('app.s_ce5522eb'),
                          selected: isDiagnosticsNodeSelected,
                          compactIconOnly: true,
                          showCompactLabelAtStandardScale: true,
                          onTap: onSelectNodeDiagnostics,
                        ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 10.0),
                      child: HigIconButton(
                        key: const ValueKey<String>(
                          'compact_rail_book_switcher_btn',
                        ),
                        icon: Icons.menu_book_outlined,
                        semanticsLabel: context.t('app.s_ca09b183'),
                        minDimension: HigTouchTargets.minBlindControlDimension,
                        backgroundColor: surfaces.cardPrimary,
                        borderColor: surfaces.inputBorder,
                        onPressed: onOpenBookSwitcher,
                      ),
                    ),
                  ],
                ),
              ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

/// 平板与桌面宽屏（`>= 714pt`）左侧 `214pt` Apple iPadOS 完整侧边栏（复刻卷 A `renderIpadSidebarHTML(false)` L5521-5566）。
class HigIpad214Sidebar extends StatelessWidget {
  const HigIpad214Sidebar({
    required this.selectedNavIndex,
    required this.isServerConnectionSelected,
    required this.unconfirmedBillCount,
    required this.hasPendingAssetReview,
    required this.isVisitorReadOnly,
    required this.groups,
    required this.booksForSelectedGroup,
    required this.activeGroupId,
    required this.activeBookId,
    required this.fallbackGroupName,
    required this.fallbackBookName,
    required this.fallbackRoleLabel,
    required this.onQuickAddTap,
    required this.onSelectPrimaryNav,
    required this.onSelectServerConnection,
    required this.onSelectGroup,
    required this.onSelectBook,
    required this.onOpenRecurringBills,
    required this.onOpenIncludePolicy,
    required this.onOpenSettingsHub,
    super.key,
  });

  final int selectedNavIndex;
  final bool isServerConnectionSelected;
  final int unconfirmedBillCount;
  final bool hasPendingAssetReview;
  final bool isVisitorReadOnly;
  final List<FortuneGroupDetailVo> groups;
  final List<FortuneBookDetailVo> booksForSelectedGroup;
  final int? activeGroupId;
  final int? activeBookId;
  final String fallbackGroupName;
  final String fallbackBookName;
  final String fallbackRoleLabel;
  final VoidCallback onQuickAddTap;
  final ValueChanged<int> onSelectPrimaryNav;
  final VoidCallback onSelectServerConnection;
  final ValueChanged<FortuneGroupDetailVo> onSelectGroup;
  final ValueChanged<FortuneBookDetailVo> onSelectBook;
  final VoidCallback onOpenRecurringBills;
  final VoidCallback onOpenIncludePolicy;
  final VoidCallback onOpenSettingsHub;

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final bool expandedScale = scaler is HigTypographyScale
        ? scaler.isExpandedAccessibilityLayout
        : (scaler.scale(10.0) / 10.0) >= 1.35;

    final Widget brandLabel = BalancedCjkLabel(
      context.t('app.s_032709c2'),
      style: TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
        height: 1.25,
        color: surfaces.headlineInk,
      ),
    );

    final Widget quickAddBtn = HigTouchTarget(
      key: const ValueKey<String>('sidebar_quick_add_btn'),
      semanticsLabel: isVisitorReadOnly ? context.t('app.s_6bea1f6f') : context.t('app.s_d83c94a4'),
      onTap: onQuickAddTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: isVisitorReadOnly
              ? surfaces.insetSurface
              : semantic.focusBlue.solidFill,
          borderRadius: BorderRadius.circular(10.0),
          border: isVisitorReadOnly
              ? Border.all(color: surfaces.inputBorder)
              : null,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 8.0),
          child: Center(
            child: BalancedCjkLabel(
              isVisitorReadOnly ? context.t('app.s_203d4193') : context.t('app.s_a9db1ed1'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11.0,
                fontWeight: FontWeight.w700,
                height: 1.2,
                color: isVisitorReadOnly
                    ? surfaces.mutedInk
                    : semantic.focusBlue.onSolidForeground,
              ),
            ),
          ),
        ),
      ),
    );

    return DecoratedBox(
      key: const ValueKey<String>('shell_expanded_214_sidebar'),
      decoration: BoxDecoration(
        color: surfaces.elevatedBarSurface,
        border: Border(right: BorderSide(color: surfaces.cardDivider)),
      ),
      child: Builder(
        builder: (BuildContext context) {
          final MediaQueryData mq = MediaQuery.of(context);
          final double topSafe = HigSafeAreaMetrics.topInsetFrom(mq);
          final double bottomSafe = HigSafeAreaMetrics.bottomInsetFrom(mq);
          final double leftSafe = HigSafeAreaMetrics.leftInsetFrom(mq);
          return Padding(
            padding: EdgeInsets.fromLTRB(leftSafe, topSafe, 0.0, bottomSafe),
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(12.0, 10.0, 12.0, 10.0),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (constraints.maxHeight - 20.0).clamp(0.0, 2400.0),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        if (expandedScale) ...<Widget>[
                          Padding(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 4.0),
                            child: brandLabel,
                          ),
                          const SizedBox(height: 6.0),
                          quickAddBtn,
                        ] else
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.only(left: 4.0),
                                  child: brandLabel,
                                ),
                              ),
                              const SizedBox(width: 6.0),
                              quickAddBtn,
                            ],
                          ),
                        const SizedBox(height: 12.0),
                        HigPrimaryNavItem(
                          key: const ValueKey<String>('sidebar_tree_nav_0'),
                          icon: Icons.auto_awesome_outlined,
                          label: context.t('app.s_f99df9e3'),
                          selected: !isServerConnectionSelected &&
                              selectedNavIndex == 0,
                          horizontalSidebarLayout: true,
                          onTap: () => onSelectPrimaryNav(0),
                        ),
                        const SizedBox(height: 4.0),
                        HigPrimaryNavItem(
                          key: const ValueKey<String>('sidebar_tree_nav_1'),
                          icon: Icons.receipt_long_outlined,
                          label: context.t('app.s_a63e05a5'),
                          selected: !isServerConnectionSelected &&
                              selectedNavIndex == 1,
                          horizontalSidebarLayout: true,
                          badgeText: unconfirmedBillCount > 0
                              ? '$unconfirmedBillCount'
                              : null,
                          badgeKey: const ValueKey<String>(
                            'sidebar_bills_unconfirmed_badge',
                          ),
                          onTap: () => onSelectPrimaryNav(1),
                        ),
                        const SizedBox(height: 4.0),
                        HigPrimaryNavItem(
                          key: const ValueKey<String>('sidebar_tree_nav_2'),
                          icon: Icons.account_balance_wallet_outlined,
                          label: context.t('app.s_1ae081ca'),
                          selected: !isServerConnectionSelected &&
                              selectedNavIndex == 2,
                          horizontalSidebarLayout: true,
                          badgeText: hasPendingAssetReview ? context.t('app.s_20707051') : null,
                          badgeKey: const ValueKey<String>(
                            'sidebar_assets_review_badge',
                          ),
                          onTap: () => onSelectPrimaryNav(2),
                        ),
                        const SizedBox(height: 4.0),
                        HigPrimaryNavItem(
                          key: const ValueKey<String>('sidebar_tree_nav_3'),
                          icon: Icons.pie_chart_outline,
                          label: context.t('app.s_fb4b3a0a'),
                          selected: !isServerConnectionSelected &&
                              selectedNavIndex == 3,
                          horizontalSidebarLayout: true,
                          onTap: () => onSelectPrimaryNav(3),
                        ),
                        const SizedBox(height: 4.0),
                        HigPrimaryNavItem(
                          key: const ValueKey<String>('sidebar_tree_nav_4'),
                          icon: Icons.language_outlined,
                          label: context.t('app.s_02548019'),
                          selected: isServerConnectionSelected,
                          horizontalSidebarLayout: true,
                          onTap: onSelectServerConnection,
                        ),
                        const SizedBox(height: 12.0),
                        SizedBox(
                          height: 1.0,
                          child: ColoredBox(color: surfaces.cardDivider),
                        ),
                        const SizedBox(height: 10.0),
                        _buildGroupBookDirectTree(
                          context: context,
                          semantic: semantic,
                          surfaces: surfaces,
                          expandedScale: expandedScale,
                        ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 12.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          SizedBox(
                            height: 1.0,
                            child: ColoredBox(color: surfaces.cardDivider),
                          ),
                          const SizedBox(height: 6.0),
                          if (expandedScale)
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: <Widget>[
                                _buildFooterLink(
                                  key: const ValueKey<String>(
                                    'sidebar_footer_recurring_btn',
                                  ),
                                  label: context.t('app.s_825eb060'),
                                  surfaces: surfaces,
                                  onTap: onOpenRecurringBills,
                                  alignStart: true,
                                ),
                                _buildFooterLink(
                                  key: const ValueKey<String>(
                                    'sidebar_footer_policy_btn',
                                  ),
                                  label: context.t('app.s_670f70bd'),
                                  surfaces: surfaces,
                                  onTap: onOpenIncludePolicy,
                                  alignStart: true,
                                ),
                                _buildFooterLink(
                                  key: const ValueKey<String>(
                                    'sidebar_footer_settings_btn',
                                  ),
                                  label: context.t('app.s_6f8c49b7'),
                                  surfaces: surfaces,
                                  onTap: onOpenSettingsHub,
                                  alignStart: true,
                                ),
                              ],
                            )
                          else
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: <Widget>[
                                _buildFooterLink(
                                  key: const ValueKey<String>(
                                    'sidebar_footer_recurring_btn',
                                  ),
                                  label: context.t('app.s_825eb060'),
                                  surfaces: surfaces,
                                  onTap: onOpenRecurringBills,
                                ),
                                _buildFooterLink(
                                  key: const ValueKey<String>(
                                    'sidebar_footer_policy_btn',
                                  ),
                                  label: context.t('app.s_670f70bd'),
                                  surfaces: surfaces,
                                  onTap: onOpenIncludePolicy,
                                ),
                                _buildFooterLink(
                                  key: const ValueKey<String>(
                                    'sidebar_footer_settings_btn',
                                  ),
                                  label: context.t('app.s_6f8c49b7'),
                                  surfaces: surfaces,
                                  onTap: onOpenSettingsHub,
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildGroupBookDirectTree({
    required BuildContext context,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required bool expandedScale,
  }) {
    final List<FortuneGroupDetailVo> enabledGroups = groups
        .where((FortuneGroupDetailVo g) => g.enable)
        .toList(growable: false);

    return Column(
      key: const ValueKey<String>('sidebar_group_book_tree'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6.0),
          child: Wrap(
            spacing: 3.0,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              BalancedCjkLabel(
                context.t('app.s_86fbe0c7'),
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                  color: surfaces.mutedInk,
                ),
              ),
              HigCupertinoChevron(
                size: 10.5,
                color: surfaces.mutedInk,
              ),
              BalancedCjkLabel(
                context.t('app.s_6d981701'),
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                  color: surfaces.mutedInk,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6.0),
        if (enabledGroups.isEmpty) ...<Widget>[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6.0),
            child: BalancedCjkLabel(
              '$fallbackGroupName · $fallbackRoleLabel',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                height: 1.25,
                color: surfaces.mutedInk,
              ),
            ),
          ),
          const SizedBox(height: 4.0),
          _buildSidebarBookButton(
            key: const ValueKey<String>('sidebar_tree_book_fallback'),
            bookTitle: fallbackBookName,
            selected: true,
            semantic: semantic,
            surfaces: surfaces,
            onTap: () {},
          ),
        ] else
          for (final FortuneGroupDetailVo grp in enabledGroups) ...<Widget>[
            _buildGroupHeaderRow(
              context: context,
              group: grp,
              isSelectedGroup: activeGroupId == grp.groupId,
              surfaces: surfaces,
              expandedScale: expandedScale,
            ),
            if (activeGroupId == grp.groupId &&
                booksForSelectedGroup.isNotEmpty) ...<Widget>[
              for (final FortuneBookDetailVo bk in booksForSelectedGroup
                  .where((FortuneBookDetailVo b) => b.enable && !b.recycleBin))
                Padding(
                  padding: const EdgeInsets.only(top: 3.0),
                  child: _buildSidebarBookButton(
                    key: ValueKey<String>('sidebar_tree_book_${bk.bookId}'),
                    bookTitle: bk.bookName,
                    selected: activeBookId == bk.bookId,
                    semantic: semantic,
                    surfaces: surfaces,
                    onTap: () => onSelectBook(bk),
                  ),
                ),
            ] else if (grp.defaultBookName.isNotEmpty) ...<Widget>[
              Padding(
                padding: const EdgeInsets.only(top: 3.0),
                child: _buildSidebarBookButton(
                  key: ValueKey<String>(
                    'sidebar_tree_group_default_${grp.groupId}',
                  ),
                  bookTitle: grp.defaultBookName,
                  selected: activeGroupId == grp.groupId,
                  semantic: semantic,
                  surfaces: surfaces,
                  onTap: () => onSelectGroup(grp),
                ),
              ),
            ],
            const SizedBox(height: 6.0),
          ],
      ],
    );
  }

  Widget _buildGroupHeaderRow({
    required BuildContext context,
    required FortuneGroupDetailVo group,
    required bool isSelectedGroup,
    required FortuneSurfacePalette surfaces,
    required bool expandedScale,
  }) {
    final String roleText = group.roleType?.labelForLocale(context.languageCode) ??
        (context.isEn ? 'Member' : (group.roleTypeDesc.isNotEmpty ? group.roleTypeDesc : '成员'));
    return HigTouchTarget(
      key: ValueKey<String>('sidebar_tree_group_${group.groupId}'),
      semanticsLabel: '${group.groupName} $roleText',
      selected: isSelectedGroup,
      onTap: () => onSelectGroup(group),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 6.0),
        child: expandedScale
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  BalancedCjkLabel(
                    group.groupName,
                    style: TextStyle(
                      fontSize: 11.0,
                      fontWeight: FontWeight.w700,
                      height: 1.25,
                      color: isSelectedGroup
                          ? surfaces.primaryInk
                          : surfaces.mutedInk,
                    ),
                  ),
                  BalancedCjkLabel(
                    roleText,
                    style: TextStyle(
                      fontSize: 10.0,
                      fontWeight: FontWeight.w600,
                      height: 1.2,
                      color: surfaces.mutedInk,
                    ),
                  ),
                ],
              )
            : Row(
                children: <Widget>[
                  Expanded(
                    child: BalancedCjkLabel(
                      group.groupName,
                      style: TextStyle(
                        fontSize: 11.0,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                        color: isSelectedGroup
                            ? surfaces.primaryInk
                            : surfaces.mutedInk,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4.0),
                  BalancedCjkLabel(
                    roleText,
                    style: TextStyle(
                      fontSize: 10.0,
                      fontWeight: FontWeight.w600,
                      height: 1.2,
                      color: surfaces.mutedInk,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildSidebarBookButton({
    required Key key,
    required String bookTitle,
    required bool selected,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required VoidCallback onTap,
  }) {
    final Color bg =
        selected ? semantic.focusBlue.solidFill : HigColorTokens.transparent;
    final Color fg = selected
        ? semantic.focusBlue.onSolidForeground
        : surfaces.secondaryInk;

    return HigTouchTarget(
      key: key,
      selected: selected,
      semanticsLabel: bookTitle,
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(10.0),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 10.0),
          child: Row(
            children: <Widget>[
              HigCupertinoChevron(
                size: 11.5,
                color: fg,
              ),
              const SizedBox(width: 4.0),
              Expanded(
                child: BalancedCjkLabel(
                  bookTitle,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    height: 1.25,
                    color: fg,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFooterLink({
    required Key key,
    required String label,
    required FortuneSurfacePalette surfaces,
    required VoidCallback onTap,
    bool alignStart = false,
  }) {
    return HigTouchTarget(
      key: key,
      semanticsLabel: label,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 8.0),
        child: Align(
          alignment: alignStart ? Alignment.centerLeft : Alignment.center,
          widthFactor: alignStart ? null : 1.0,
          child: BalancedCjkLabel(
            label,
            style: TextStyle(
              fontSize: 11.0,
              fontWeight: FontWeight.w600,
              height: 1.2,
              color: surfaces.mutedInk,
            ),
          ),
        ),
      ),
    );
  }
}

/// 统一主舞台极简两行顶栏（1:1 复刻卷 A `renderHigHeader` L2924-2968，彻底消灭顶栏成排功能药丸）。
class HigPageHeader extends StatelessWidget {
  const HigPageHeader({
    required this.largeTitle,
    required this.groupName,
    required this.bookName,
    required this.groupRole,
    required this.monthStartDay,
    required this.baseCurrency,
    required this.hideAmounts,
    required this.avatarInitial,
    required this.hideBookPill,
    this.avatarUrl = '',
    required this.onTapScopePill,
    required this.onToggleHideAmounts,
    required this.onTapAvatarSettings,
    super.key,
    this.showSlideOverButton = false,
    this.onTapSlideOverButton,
    this.showRightPaneCollapseToggle = false,
    this.isRightPaneCollapsed = false,
    this.onToggleRightPaneCollapse,
    this.isSecondarySubView = false,
    this.onBackFromSubView,
    this.subViewBackLabelOverride,
    this.subViewBackSemanticsOverride,
    this.subViewTrailingAction,
    this.insightsTrailingTools,
    this.hostTopPadding = 0.0,
  });

  final String largeTitle;
  final String groupName;
  final String bookName;
  final GroupRole? groupRole;
  final int monthStartDay;
  final String baseCurrency;
  final bool hideAmounts;
  final String avatarInitial;
  final String avatarUrl;

  /// 在 iPad `214pt` 侧边栏已展示账本树时为 `true`，顶栏作用域自动退化为无边框副标题文本，不重复套胶囊。
  final bool hideBookPill;
  final VoidCallback onTapScopePill;
  final VoidCallback onToggleHideAmounts;
  final VoidCallback onTapAvatarSettings;

  final bool showSlideOverButton;
  final VoidCallback? onTapSlideOverButton;
  final bool showRightPaneCollapseToggle;
  final bool isRightPaneCollapsed;
  final VoidCallback? onToggleRightPaneCollapse;

  final bool isSecondarySubView;
  final VoidCallback? onBackFromSubView;
  final String? subViewBackLabelOverride;
  final String? subViewBackSemanticsOverride;
  final Widget? subViewTrailingAction;
  final Widget? insightsTrailingTools;

  /// 外层滚动容器已施加的顶部内边距（如 `12pt` / `16pt`）；当存在灵动岛/状态栏安全区（`topSafe > 0`）时，
  /// 自动补齐差额至 `topSafe + 6.0`，而 `topSafe == 0` 时保持 0 额外偏移。
  final double hostTopPadding;

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final bool isDark = semantic.brightness == Brightness.dark;
    final MediaQueryData mq = MediaQuery.of(context);
    final double topSafeInset = HigSafeAreaMetrics.topInsetFrom(mq);
    final double leftSafeInset = HigSafeAreaMetrics.leftInsetFrom(mq);
    final double rightSafeInset = HigSafeAreaMetrics.rightInsetFrom(mq);
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final bool expandedScale = scaler is HigTypographyScale
        ? scaler.isExpandedAccessibilityLayout
        : (scaler.scale(10.0) / 10.0) >= 1.35;

    // 【UI-P6A 规格 2.1】全局二级子页统一采用单层沉浸式 iOS 毛玻璃导航顶栏：
    // 隐藏主舞台顶栏 [分组·账本 ⌄] [👁️] [头像]（杜绝双层叠罗汉与设置内再点头像无限套娃），
    // 仅渲染 左侧 >=44×44pt 「‹ 返回」+ 居中页面标题 + 右侧按需单个主操作或 ⋯。
    if (isSecondarySubView && onBackFromSubView != null) {
      final Color navGlassFill =
          surfaces.elevatedBarSurface.withValues(alpha: 0.92);
      final Color navHairline = surfaces.cardDivider;

      final String resolvedBackLabel =
          (subViewBackLabelOverride != null &&
                  subViewBackLabelOverride!.trim().isNotEmpty)
              ? subViewBackLabelOverride!.trim()
              : context.t('app.s_dae8bf43');
      final String resolvedBackSemantics =
          (subViewBackSemanticsOverride != null &&
                  subViewBackSemanticsOverride!.trim().isNotEmpty)
              ? subViewBackSemanticsOverride!.trim()
              : context.t('app.s_85151b38');
      final Widget backBtn = HigTouchTarget(
        key: const ValueKey<String>('hig_header_subview_back_btn'),
        semanticsLabel: resolvedBackSemantics,
        onTap: onBackFromSubView,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 8.0),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                Icons.chevron_left_rounded,
                size: 22.0,
                color: semantic.focusBlue.foreground,
              ),
              BalancedCjkLabel(
                resolvedBackLabel,
                style: TextStyle(
                  fontSize: 15.0,
                  fontWeight: FontWeight.w600,
                  height: 1.2,
                  color: semantic.focusBlue.foreground,
                ),
              ),
            ],
          ),
        ),
      );

      final Widget titleLabel = BalancedCjkLabel(
        largeTitle,
        key: const ValueKey<String>('hig_header_large_title'),
        textAlign: expandedScale ? TextAlign.start : TextAlign.center,
        maxLines: expandedScale ? 2 : 1,
        style: TextStyle(
          fontSize: 16.5,
          fontWeight: FontWeight.w700,
          height: 1.22,
          color: surfaces.headlineInk,
        ),
      );

      return ClipRect(
        key: const ValueKey<String>('hig_page_header'),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24.0, sigmaY: 24.0),
          child: DecoratedBox(
            key: const ValueKey<String>('hig_secondary_cupertino_nav_bar'),
            decoration: BoxDecoration(
              color: navGlassFill,
              border: Border(
                bottom: BorderSide(
                  color: navHairline,
                  width: HigCupertinoMetrics.hairlineThickness,
                ),
              ),
            ),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                8.0 + leftSafeInset,
                topSafeInset > 0.0 ? topSafeInset + 6.0 : 4.0,
                8.0 + rightSafeInset,
                4.0,
              ),
              child: expandedScale
                    ? Wrap(
                        spacing: 8.0,
                        runSpacing: 4.0,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        alignment: WrapAlignment.spaceBetween,
                        children: <Widget>[
                          backBtn,
                          titleLabel,
                          ?subViewTrailingAction,
                        ],
                      )
                    : Row(
                        children: <Widget>[
                          backBtn,
                          Expanded(
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 6.0),
                              child: titleLabel,
                            ),
                          ),
                          if (subViewTrailingAction != null)
                            subViewTrailingAction!
                          else
                            const SizedBox(width: 56.0),
                        ],
                      ),
            ),
          ),
        ),
      );
    }

    final Color pillBg = surfaces.cardPrimary;
    final Color pillBorder = isDark
        ? HigColorTokens.cardPrimaryLight.withValues(alpha: 0.15)
        : surfaces.inputBorder.withValues(alpha: 0.75);

    final Widget? roleBadge = _buildRoleBadge(
      context: context,
      role: groupRole,
      semantic: semantic,
      surfaces: surfaces,
      isDark: isDark,
    );

    final Widget leftScopeElement = hideBookPill
        ? Padding(
            key: const ValueKey<String>('hig_header_scope_inline_text'),
            padding: const EdgeInsets.symmetric(vertical: 6.0),
            child: Wrap(
              spacing: 6.0,
              runSpacing: 4.0,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                BalancedCjkLabel(
                  '$groupName · $bookName',
                  style: TextStyle(
                    fontSize: 12.0,
                    fontWeight: FontWeight.w600,
                    height: 1.25,
                    color: surfaces.mutedInk,
                  ),
                ),
                ?roleBadge,
              ],
            ),
          )
        : HigTouchTarget(
            key: const ValueKey<String>('hig_header_scope_pill'),
            semanticsLabel: context.t('app.s_c8844b73', <String, Object?>{'p0': groupName, 'p1': bookName}),
            onTap: onTapScopePill,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: expandedScale ? double.infinity : 268.0,
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: pillBg,
                  borderRadius:
                      BorderRadius.circular(expandedScale ? 16.0 : 999.0),
                  border: Border.all(color: pillBorder),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11.0,
                    vertical: 8.0,
                  ),
                  child: Row(
                    mainAxisSize:
                        expandedScale ? MainAxisSize.max : MainAxisSize.min,
                    children: <Widget>[
                      SizedBox(
                        width: 8.0,
                        height: 8.0,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: semantic.focusBlue.solidFill,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6.0),
                      Flexible(
                        child: BalancedCjkLabel(
                          '$groupName · $bookName',
                          maxLines: expandedScale ? 3 : 1,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            height: 1.25,
                            color: surfaces.primaryInk,
                          ),
                        ),
                      ),
                      if (roleBadge != null && !expandedScale) ...<Widget>[
                        const SizedBox(width: 5.0),
                        roleBadge,
                      ],
                      const SizedBox(width: 4.0),
                      Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 16.0,
                        color: surfaces.mutedInk,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );

    final Widget rightControlsRow = Wrap(
      spacing: 6.0,
      runSpacing: 6.0,
      crossAxisAlignment: WrapCrossAlignment.center,
      alignment: WrapAlignment.end,
      children: <Widget>[
        if (showSlideOverButton && onTapSlideOverButton != null)
          HigTouchTarget(
            key: const ValueKey<String>('hig_header_slide_over_btn'),
            semanticsLabel: context.t('app.s_5a45c058'),
            onTap: onTapSlideOverButton,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: semantic.focusBlue.solidFill,
                borderRadius: BorderRadius.circular(999.0),
              ),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      Icons.calculate_outlined,
                      size: 15.0,
                      color: semantic.focusBlue.onSolidForeground,
                    ),
                    const SizedBox(width: 4.0),
                    BalancedCjkLabel(
                      context.t('app.s_5a45c058'),
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                        color: semantic.focusBlue.onSolidForeground,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (showRightPaneCollapseToggle && onToggleRightPaneCollapse != null)
          HigTouchTarget(
            key: const ValueKey<String>('hig_header_right_pane_toggle_btn'),
            semanticsLabel: isRightPaneCollapsed ? context.t('app.s_482f17db') : context.t('app.s_73976e51'),
            onTap: onToggleRightPaneCollapse,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: pillBg,
                borderRadius: BorderRadius.circular(999.0),
                border: Border.all(color: pillBorder),
              ),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 11.0, vertical: 8.0),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      isRightPaneCollapsed
                          ? Icons.view_sidebar_outlined
                          : Icons.vertical_split_outlined,
                      size: 15.0,
                      color: semantic.focusBlue.foreground,
                    ),
                    const SizedBox(width: 4.0),
                    BalancedCjkLabel(
                      isRightPaneCollapsed ? context.t('app.s_482f17db') : context.t('app.s_73976e51'),
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        height: 1.2,
                        color: surfaces.primaryInk,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        HigIconButton(
          key: const ValueKey<String>('hig_header_eye_toggle_btn'),
          icon: hideAmounts
              ? Icons.visibility_off_outlined
              : Icons.visibility_outlined,
          semanticsLabel: hideAmounts ? context.t('app.s_8817d369') : context.t('app.s_67756457'),
          circular: true,
          backgroundColor: pillBg,
          borderColor: pillBorder,
          onPressed: onToggleHideAmounts,
        ),
        HigTouchTarget(
          key: const ValueKey<String>('hig_header_avatar_settings_btn'),
          semanticsLabel: context.t('app.s_8342c4bf'),
          onTap: onTapAvatarSettings,
          child: SizedBox(
            width: HigTouchTargets.minInteractiveDimension,
            height: HigTouchTargets.minInteractiveDimension,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: semantic.focusBlue.solidFill,
                shape: BoxShape.circle,
              ),
              child: avatarUrl.isEmpty
                  ? Center(
                      child: Text(
                        avatarInitial,
                        style: TextStyle(
                          fontSize: 13.0,
                          fontWeight: FontWeight.w700,
                          height: 1.0,
                          color: semantic.focusBlue.onSolidForeground,
                        ),
                      ),
                    )
                  : ClipOval(
                      child: Image.network(
                        avatarUrl,
                        key: const ValueKey<String>(
                          'hig_header_avatar_network_image',
                        ),
                        width: HigTouchTargets.minInteractiveDimension,
                        height: HigTouchTargets.minInteractiveDimension,
                        fit: BoxFit.cover,
                        errorBuilder: (
                          BuildContext _,
                          Object _,
                          StackTrace? _,
                        ) {
                          return Center(
                            child: Text(
                              avatarInitial,
                              style: TextStyle(
                                fontSize: 13.0,
                                fontWeight: FontWeight.w700,
                                height: 1.0,
                                color: semantic.focusBlue.onSolidForeground,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
            ),
          ),
        ),
      ],
    );

    final double extraTopSafe = topSafeInset > 0.0
        ? math.max(0.0, topSafeInset + 6.0 - hostTopPadding)
        : 0.0;

    return Column(
      key: const ValueKey<String>('hig_page_header'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (extraTopSafe > 0.0) SizedBox(height: extraTopSafe),
        if (expandedScale) ...<Widget>[
          leftScopeElement,
          const SizedBox(height: 6.0),
          Align(
            alignment: Alignment.centerRight,
            child: rightControlsRow,
          ),
        ] else
          Row(
            children: <Widget>[
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: leftScopeElement,
                ),
              ),
              const SizedBox(width: 8.0),
              rightControlsRow,
            ],
          ),
        const SizedBox(height: 8.0),
        if (isSecondarySubView && onBackFromSubView != null)
          Wrap(
            spacing: 8.0,
            runSpacing: 6.0,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              HigTouchTarget(
                key: const ValueKey<String>('hig_header_subview_back_btn'),
                semanticsLabel: (subViewBackSemanticsOverride != null &&
                        subViewBackSemanticsOverride!.trim().isNotEmpty)
                    ? subViewBackSemanticsOverride!.trim()
                    : context.t('app.s_85151b38'),
                onTap: onBackFromSubView,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: pillBg,
                    borderRadius: BorderRadius.circular(12.0),
                    border: Border.all(color: pillBorder),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10.0,
                      vertical: 8.0,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          Icons.chevron_left_rounded,
                          size: 18.0,
                          color: semantic.focusBlue.foreground,
                        ),
                        const SizedBox(width: 2.0),
                        BalancedCjkLabel(
                          (subViewBackLabelOverride != null &&
                                  subViewBackLabelOverride!.trim().isNotEmpty)
                              ? subViewBackLabelOverride!.trim()
                              : context.t('app.s_dae8bf43'),
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            height: 1.2,
                            color: semantic.focusBlue.foreground,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              BalancedCjkLabel(
                largeTitle,
                key: const ValueKey<String>('hig_header_large_title'),
                style: TextStyle(
                  fontSize: 20.0,
                  fontWeight: FontWeight.w700,
                  height: 1.22,
                  color: surfaces.headlineInk,
                ),
              ),
            ],
          )
        else
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12.0,
            runSpacing: 6.0,
            children: <Widget>[
              BalancedCjkLabel(
                largeTitle,
                key: const ValueKey<String>('hig_header_large_title'),
                style: TextStyle(
                  fontSize: 22.0,
                  fontWeight: FontWeight.w700,
                  height: 1.20,
                  letterSpacing: -0.3,
                  color: surfaces.headlineInk,
                ),
              ),
              if (insightsTrailingTools != null)
                insightsTrailingTools!
              else
                BalancedCjkLabel(
                  context.t('app.s_68af2007', <String, Object?>{'p0': monthStartDay, 'p1': baseCurrency}),
                  key: const ValueKey<String>('hig_header_billing_caption'),
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    height: 1.25,
                    color: surfaces.mutedInk,
                    fontFeatures: HigTextStyles.tabularFigureFeatures,
                  ),
                ),
            ],
          ),
      ],
    );
  }

  Widget? _buildRoleBadge({
    required BuildContext context,
    required GroupRole? role,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required bool isDark,
  }) {
    if (role == GroupRole.visitor) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: surfaces.insetSurface,
          borderRadius: BorderRadius.circular(999.0),
          border: Border.all(color: surfaces.inputBorder),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 2.0),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(Icons.lock_outline, size: 11.0, color: surfaces.mutedInk),
              const SizedBox(width: 2.0),
              Text(
                context.t('app.s_203d4193'),
                style: TextStyle(
                  fontSize: 10.0,
                  fontWeight: FontWeight.w700,
                  height: 1.15,
                  color: surfaces.mutedInk,
                ),
              ),
            ],
          ),
        ),
      );
    }
    if (role == GroupRole.actor) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: isDark ? surfaces.sheetNeutral : surfaces.cardPrimary,
          borderRadius: BorderRadius.circular(999.0),
          border: Border.all(color: semantic.focusBlue.foreground),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 2.0),
          child: Text(
            context.t('app.s_f87c7788'),
            style: TextStyle(
              fontSize: 10.0,
              fontWeight: FontWeight.w700,
              height: 1.15,
              color: semantic.focusBlue.foreground,
            ),
          ),
        ),
      );
    }
    return null;
  }
}

/// 顶栏作用域胶囊唤起的「分组与账本快切面板」（`UI-P8` 跨分组一键切换 + 任意分组账本展开直选闭环）。
class HigBookSwitcherModalBody extends StatefulWidget {
  const HigBookSwitcherModalBody({
    required this.groups,
    required this.activeBooks,
    required this.activeGroupId,
    required this.activeBookId,
    required this.fallbackGroupName,
    required this.fallbackBookName,
    required this.fallbackCurrency,
    required this.fallbackRoleLabel,
    required this.onSelectGroup,
    required this.onSelectBook,
    required this.onOpenGroupsBooksGovernance,
    super.key,
    this.booksByGroupId = const <int, List<FortuneBookDetailVo>>{},
    this.loadingGroupBookIds = const <int>{},
    this.switchingGroupId,
    this.isLoadingGroups = false,
    this.errorMessage,
    this.onRetryLoadGroups,
    this.onExpandGroupBooks,
    this.onSelectBookInGroup,
  });

  final List<FortuneGroupDetailVo> groups;
  final List<FortuneBookDetailVo> activeBooks;
  final int? activeGroupId;
  final int? activeBookId;
  final String fallbackGroupName;
  final String fallbackBookName;
  final String fallbackCurrency;
  final String fallbackRoleLabel;
  final ValueChanged<FortuneGroupDetailVo> onSelectGroup;
  final ValueChanged<FortuneBookDetailVo> onSelectBook;
  final VoidCallback onOpenGroupsBooksGovernance;

  final Map<int, List<FortuneBookDetailVo>> booksByGroupId;
  final Set<int> loadingGroupBookIds;
  final int? switchingGroupId;
  final bool isLoadingGroups;
  final String? errorMessage;
  final VoidCallback? onRetryLoadGroups;
  final ValueChanged<FortuneGroupDetailVo>? onExpandGroupBooks;
  final void Function(FortuneGroupDetailVo group, FortuneBookDetailVo book)?
      onSelectBookInGroup;

  @override
  State<HigBookSwitcherModalBody> createState() =>
      _HigBookSwitcherModalBodyState();
}

class _HigBookSwitcherModalBodyState extends State<HigBookSwitcherModalBody> {
  final Set<int> _expandedGroupIds = <int>{};

  void _toggleExpandGroup(FortuneGroupDetailVo group) {
    final bool willExpand = !_expandedGroupIds.contains(group.groupId);
    setState(() {
      if (willExpand) {
        _expandedGroupIds.add(group.groupId);
      } else {
        _expandedGroupIds.remove(group.groupId);
      }
    });
    if (willExpand) {
      widget.onExpandGroupBooks?.call(group);
    }
  }

  List<FortuneBookDetailVo> _resolveBooksForGroup(FortuneGroupDetailVo g) {
    final List<FortuneBookDetailVo>? cached = widget.booksByGroupId[g.groupId];
    final List<FortuneBookDetailVo> source =
        (cached != null && cached.isNotEmpty)
            ? cached
            : (widget.activeGroupId == g.groupId
                ? widget.activeBooks
                : const <FortuneBookDetailVo>[]);
    return source
        .where((FortuneBookDetailVo bk) => !bk.recycleBin)
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final List<FortuneGroupDetailVo> enabledGroups = widget.groups
        .where((FortuneGroupDetailVo g) => g.enable)
        .toList(growable: false);

    return Column(
      key: const ValueKey<String>('hig_book_switcher_sheet'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        BalancedCjkLabel(
          context.t('app.s_90b43d55'),
          style: TextStyle(
            fontSize: 12.0,
            height: 1.35,
            color: surfaces.mutedInk,
          ),
        ),
        if (widget.isLoadingGroups) ...<Widget>[
          const SizedBox(height: 10.0),
          DecoratedBox(
            key: const ValueKey<String>('book_switcher_loading_groups_bar'),
            decoration: BoxDecoration(
              color: surfaces.subtleRowSurface,
              borderRadius: BorderRadius.circular(12.0),
            ),
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12.0, vertical: 9.0),
              child: Row(
                children: <Widget>[
                  const CupertinoActivityIndicator(radius: 8.5),
                  const SizedBox(width: 8.0),
                  Expanded(
                    child: Text(
                      context.t('app.s_b415f79c'),
                      style: TextStyle(
                        fontSize: 12.0,
                        color: surfaces.secondaryInk,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        if (widget.errorMessage != null &&
            widget.errorMessage!.trim().isNotEmpty) ...<Widget>[
          const SizedBox(height: 10.0),
          DecoratedBox(
            key: const ValueKey<String>('book_switcher_error_banner'),
            decoration: BoxDecoration(
              color: semantic.pendingAmber.tintSurface,
              borderRadius: BorderRadius.circular(12.0),
            ),
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12.0, vertical: 9.0),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      context.t('app.s_2de6bca0'),
                      style: TextStyle(
                        fontSize: 12.0,
                        fontWeight: FontWeight.w600,
                        color: semantic.pendingAmber.foreground,
                      ),
                    ),
                  ),
                  if (widget.onRetryLoadGroups != null)
                    HigTouchTarget(
                      key: const ValueKey<String>('book_switcher_retry_btn'),
                      semanticsLabel: context.t('app.s_2cd6945d'),
                      onTap: widget.onRetryLoadGroups,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8.0,
                          vertical: 4.0,
                        ),
                        child: Text(
                          context.t('app.s_2cd6945d'),
                          style: TextStyle(
                            fontSize: 12.0,
                            fontWeight: FontWeight.w700,
                            color: semantic.pendingAmber.foreground,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 12.0),
        if (enabledGroups.isEmpty) ...<Widget>[
          BalancedCjkLabel(
            context.t('app.s_aaaf0222', <String, Object?>{'p0': widget.fallbackGroupName, 'p1': widget.fallbackRoleLabel, 'p2': widget.fallbackCurrency}),
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: surfaces.mutedInk,
            ),
          ),
          const SizedBox(height: 6.0),
          DecoratedBox(
            decoration: BoxDecoration(
              color: semantic.focusBlue.solidFill,
              borderRadius: BorderRadius.circular(14.0),
            ),
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14.0, vertical: 12.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Expanded(
                    child: BalancedCjkLabel(
                      widget.fallbackBookName,
                      style: TextStyle(
                        fontSize: 13.0,
                        fontWeight: FontWeight.w700,
                        color: semantic.focusBlue.onSolidForeground,
                      ),
                    ),
                  ),
                  BalancedCjkLabel(
                    context.t('app.s_8dd73b7a'),
                    style: TextStyle(
                      fontSize: 12.0,
                      fontWeight: FontWeight.w700,
                      color: semantic.focusBlue.onSolidForeground,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ] else
          for (final FortuneGroupDetailVo g in enabledGroups) ...<Widget>[
            Builder(
              builder: (BuildContext context) {
                final bool isActiveGroup = widget.activeGroupId == g.groupId;
                final bool isSwitchingThis =
                    widget.switchingGroupId == g.groupId;
                final bool isLoadingBooksThis =
                    widget.loadingGroupBookIds.contains(g.groupId);
                final bool isExpanded =
                    isActiveGroup || _expandedGroupIds.contains(g.groupId);
                final List<FortuneBookDetailVo> groupBooks =
                    _resolveBooksForGroup(g);
                final String roleLabel =
                    g.roleType?.labelForLocale(context.languageCode) ??
                        context.t('app.s_ddb02644');
                final String cleanCurrency =
                    FbCurrencyDisplayHelper.extractCleanIsoCode(
                  g.defaultCurrency,
                );

                return Padding(
                  padding: const EdgeInsets.only(bottom: 10.0),
                  child: HigGroupedSectionCard(
                    squircleRadius: 18.0,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: HigCupertinoPressableRow(
                                rowKey: ValueKey<String>(
                                  'book_switcher_group_${g.groupId}',
                                ),
                                minHeight: 50.0,
                                semanticsLabel: context.t('app.s_7d1362c1', <String, Object?>{'p0': g.groupName, 'p1': roleLabel, 'p2': cleanCurrency}),
                                onTap: isSwitchingThis
                                    ? null
                                    : () => widget.onSelectGroup(g),
                                child: Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    14.0,
                                    10.0,
                                    8.0,
                                    10.0,
                                  ),
                                  child: Row(
                                    children: <Widget>[
                                      HigSquircleIconBadge(
                                        icon: isActiveGroup
                                            ? Icons.folder_special_rounded
                                            : Icons.folder_outlined,
                                        tone: isActiveGroup
                                            ? HigBadgeTone.focusBlue
                                            : HigBadgeTone.neutralSlate,
                                      ),
                                      const SizedBox(width: 11.0),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          mainAxisSize: MainAxisSize.min,
                                          children: <Widget>[
                                            BalancedCjkLabel(
                                              g.groupName,
                                              style: TextStyle(
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w700,
                                                color: isActiveGroup
                                                    ? semantic
                                                        .focusBlue.foreground
                                                    : surfaces.primaryInk,
                                              ),
                                            ),
                                            const SizedBox(height: 2.0),
                                            BalancedCjkLabel(
                                              context.t('app.s_daaf18c3', <String, Object?>{'p0': roleLabel, 'p1': cleanCurrency}),
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w500,
                                                color: surfaces.mutedInk,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 6.0),
                                      if (isSwitchingThis || isLoadingBooksThis)
                                        Padding(
                                          key: ValueKey<String>(
                                            'book_switcher_group_loading_${g.groupId}',
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 4.0,
                                          ),
                                          child:
                                              const CupertinoActivityIndicator(
                                            radius: 8.5,
                                          ),
                                        )
                                      else if (isActiveGroup)
                                        Icon(
                                          Icons.check_rounded,
                                          key: ValueKey<String>(
                                            'book_switcher_group_check_${g.groupId}',
                                          ),
                                          size: 20.0,
                                          color: semantic.focusBlue.foreground,
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            if (!isActiveGroup &&
                                widget.onExpandGroupBooks != null)
                              HigTouchTarget(
                                key: ValueKey<String>(
                                  'book_switcher_expand_group_${g.groupId}',
                                ),
                                semanticsLabel: isExpanded
                                    ? context.t('app.s_6e572fbf', <String, Object?>{'p0': g.groupName})
                                    : context.t('app.s_baeb9433', <String, Object?>{'p0': g.groupName}),
                                onTap: () => _toggleExpandGroup(g),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10.0,
                                  ),
                                  child: Icon(
                                    isExpanded
                                        ? Icons.keyboard_arrow_up_rounded
                                        : Icons.keyboard_arrow_down_rounded,
                                    size: 20.0,
                                    color: surfaces.secondaryInk,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        if (isExpanded && groupBooks.isNotEmpty) ...<Widget>[
                          const HigInsetHairline(),
                          Padding(
                            padding:
                                const EdgeInsets.fromLTRB(12.0, 8.0, 12.0, 10.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: <Widget>[
                                for (int bi = 0;
                                    bi < groupBooks.length;
                                    bi++) ...<Widget>[
                                  if (bi > 0) const SizedBox(height: 6.0),
                                  _buildBookOptionRow(
                                    context: context,
                                    key: ValueKey<String>(
                                      'book_switcher_book_${groupBooks[bi].bookId}',
                                    ),
                                    title: groupBooks[bi].enable
                                        ? groupBooks[bi].bookName
                                        : context.t('app.s_3675841c', <String, Object?>{'p0': groupBooks[bi].bookName}),
                                    enabled: groupBooks[bi].enable &&
                                        !isSwitchingThis,
                                    isActive: isActiveGroup &&
                                        widget.activeBookId ==
                                            groupBooks[bi].bookId,
                                    semantic: semantic,
                                    surfaces: surfaces,
                                    onTap: () {
                                      final FortuneBookDetailVo b =
                                          groupBooks[bi];
                                      if (widget.onSelectBookInGroup != null) {
                                        widget.onSelectBookInGroup!(g, b);
                                      } else {
                                        widget.onSelectBook(b);
                                      }
                                    },
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ] else if (!isActiveGroup &&
                            g.defaultBookName.isNotEmpty) ...<Widget>[
                          const HigInsetHairline(),
                          Padding(
                            padding:
                                const EdgeInsets.fromLTRB(12.0, 8.0, 12.0, 10.0),
                            child: _buildBookOptionRow(
                              context: context,
                              key: ValueKey<String>(
                                'book_switcher_group_default_${g.groupId}',
                              ),
                              title: g.defaultBookName,
                              enabled: !isSwitchingThis,
                              isActive: false,
                              semantic: semantic,
                              surfaces: surfaces,
                              onTap: () => widget.onSelectGroup(g),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        const SizedBox(height: 4.0),
        HigButton(
          key: const ValueKey<String>('book_switcher_open_governance_btn'),
          label:
              context.t('app.s_4d34abd4'),
          variant: HigButtonVariant.secondary,
          expandFullWidth: true,
          onPressed: widget.onOpenGroupsBooksGovernance,
        ),
      ],
    );
  }

  Widget _buildBookOptionRow({
    required BuildContext context,
    required Key key,
    required String title,
    required bool enabled,
    required bool isActive,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required VoidCallback onTap,
  }) {
    final Color bg = !enabled
        ? surfaces.disabledContainer
        : (isActive ? semantic.focusBlue.solidFill : surfaces.insetSurface);
    final Color fg = !enabled
        ? surfaces.disabledForeground
        : (isActive
            ? semantic.focusBlue.onSolidForeground
            : surfaces.primaryInk);

    return HigCupertinoPressableRow(
      rowKey: key,
      borderRadius: BorderRadius.circular(13.0),
      semanticsLabel: title,
      onTap: enabled ? onTap : null,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(13.0),
          border: isActive ? null : Border.all(color: surfaces.cardDivider),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 11.0),
          child: Row(
            children: <Widget>[
              Expanded(
                child: BalancedCjkLabel(
                  title,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: fg,
                  ),
                ),
              ),
              if (isActive)
                BalancedCjkLabel(
                  context.t('app.s_8dd73b7a'),
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: fg,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 顶栏右上角头像唤起的 Apple Settings 分组列表式管理中心（收敛全部二级子页入口 · `UI-P5` 超椭圆无框白卡岛 + 28×28 彩底徽章 + 56pt 缩进 0.5pt 细线）。
class HigSettingsHubModalBody extends StatelessWidget {
  const HigSettingsHubModalBody({
    required this.userDisplayName,
    required this.roleSummaryLabel,
    required this.onOpenGroupsBooks,
    required this.onOpenDictionaries,
    required this.onOpenCurrencies,
    required this.onOpenRecurringBills,
    required this.onOpenImportExport,
    required this.onOpenUserProfile,
    required this.onOpenGlobalPreferences,
    required this.onOpenPasswordChange,
    required this.onOpenDiagnosticsAudit,
    this.currentServerHostLabel = '',
    this.activeSessionCount = 1,
    this.currentClientVersionLabel = AppReleaseVersion.defaultName,
    this.availableUpdateVersionLabel,
    this.isCheckingForUpdate = false,
    this.onCheckForUpdate,
    this.onTapAccountSwitcher,
    this.onSafeLogout,
    super.key,
  });

  final String userDisplayName;
  final String roleSummaryLabel;
  final String currentServerHostLabel;
  final int activeSessionCount;
  final String currentClientVersionLabel;
  final String? availableUpdateVersionLabel;
  final bool isCheckingForUpdate;
  final VoidCallback? onCheckForUpdate;
  final VoidCallback? onTapAccountSwitcher;
  final VoidCallback onOpenGroupsBooks;
  final VoidCallback onOpenDictionaries;
  final VoidCallback onOpenCurrencies;
  final VoidCallback onOpenRecurringBills;
  final VoidCallback onOpenImportExport;
  final VoidCallback onOpenUserProfile;
  final VoidCallback onOpenGlobalPreferences;
  final VoidCallback onOpenPasswordChange;
  final VoidCallback onOpenDiagnosticsAudit;
  final VoidCallback? onSafeLogout;

  static String _sanitizeCompactUsername(String raw) {
    String clean = raw.trim();
    for (final String prefix in const <String>[
      '当前账号：',
      '当前账号:',
      'Account: ',
      'Account:',
    ]) {
      if (clean.startsWith(prefix)) {
        clean = clean.substring(prefix.length).trim();
      }
    }
    return clean;
  }

  static String _sanitizeCompactRoleBadge(String raw) {
    String clean = raw.trim();
    for (final String prefix in const <String>[
      '当前分组角色：',
      '当前分组角色:',
      'Role: ',
      'Role:',
    ]) {
      if (clean.startsWith(prefix)) {
        clean = clean.substring(prefix.length).trim();
      }
    }
    final int fullParenIdx = clean.indexOf('（');
    if (fullParenIdx > 0) {
      clean = clean.substring(0, fullParenIdx).trim();
    }
    final int halfParenIdx = clean.indexOf('(');
    if (halfParenIdx > 0) {
      clean = clean.substring(0, halfParenIdx).trim();
    }
    return clean;
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;

    return Column(
      key: const ValueKey<String>('hig_settings_hub_sheet'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Builder(
          builder: (BuildContext context) {
            final String pureUsername = _sanitizeCompactUsername(
              userDisplayName,
            );
            final String compactRole = _sanitizeCompactRoleBadge(
              roleSummaryLabel,
            );
            final String hostText = currentServerHostLabel.trim();

            return HigGroupedSectionCard(
              key: const ValueKey<String>('settings_hub_top_account_card'),
              child: HigCupertinoPressableRow(
                rowKey: const ValueKey<String>(
                  'settings_hub_account_switcher_btn',
                ),
                minHeight: 62.0,
                semanticsLabel:
                    '$pureUsername $compactRole ${context.t('app.account_card_switch_short')}',
                onTap: onTapAccountSwitcher,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14.0,
                    vertical: 11.0,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      // 第 1 行：左侧 36×36pt 安全徽章 | 中间纯用户名 + 紧凑角色小胶囊 | 右侧紧凑切换胶囊
                      Row(
                        children: <Widget>[
                          const HigSquircleIconBadge(
                            icon: Icons.verified_user_rounded,
                            dimension: 36.0,
                            iconSize: 18.5,
                            squircleRadius: 11.0,
                          ),
                          const SizedBox(width: 12.0),
                          Expanded(
                            child: LayoutBuilder(
                              builder: (
                                BuildContext context,
                                BoxConstraints midConstraints,
                              ) {
                                final double maxRolePillWidth = math.max(
                                  48.0,
                                  midConstraints.maxWidth * 0.44,
                                );
                                return Row(
                                  children: <Widget>[
                                    Flexible(
                                      child: Text(
                                        pureUsername,
                                        key: const ValueKey<String>(
                                          'settings_hub_account_username_text',
                                        ),
                                        maxLines: 1,
                                        softWrap: false,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 15.0,
                                          fontWeight: FontWeight.w700,
                                          height: 1.2,
                                          color: surfaces.primaryInk,
                                        ),
                                      ),
                                    ),
                                    if (compactRole.isNotEmpty) ...<Widget>[
                                      const SizedBox(width: 6.0),
                                      ConstrainedBox(
                                        constraints: BoxConstraints(
                                          maxWidth: maxRolePillWidth,
                                        ),
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          alignment: Alignment.centerLeft,
                                          child: DecoratedBox(
                                            key: const ValueKey<String>(
                                              'settings_hub_account_role_pill',
                                            ),
                                            decoration: BoxDecoration(
                                              color: semantic
                                                  .systemSuccessTeal.tintSurface,
                                              borderRadius:
                                                  BorderRadius.circular(999.0),
                                            ),
                                            child: Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 7.5,
                                                vertical: 2.0,
                                              ),
                                              child: Text(
                                                compactRole,
                                                maxLines: 1,
                                                softWrap: false,
                                                style: TextStyle(
                                                  fontSize: 11.0,
                                                  fontWeight: FontWeight.w700,
                                                  height: 1.15,
                                                  color: semantic
                                                      .systemSuccessTeal
                                                      .foreground,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                );
                              },
                            ),
                          ),
                          if (onTapAccountSwitcher != null) ...<Widget>[
                            const SizedBox(width: 8.0),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 96.0),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerRight,
                                child: DecoratedBox(
                                  key: const ValueKey<String>(
                                    'settings_hub_switch_capsule',
                                  ),
                                  decoration: BoxDecoration(
                                    color: semantic.focusBlue.tintSurface,
                                    borderRadius: BorderRadius.circular(999.0),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8.5,
                                      vertical: 4.0,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: <Widget>[
                                        if (activeSessionCount >= 2) ...<Widget>[
                                          DecoratedBox(
                                            key: const ValueKey<String>(
                                              'settings_hub_session_count_badge',
                                            ),
                                            decoration: BoxDecoration(
                                              color:
                                                  semantic.focusBlue.foreground,
                                              borderRadius:
                                                  BorderRadius.circular(999.0),
                                            ),
                                            child: Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 5.5,
                                                vertical: 1.0,
                                              ),
                                              child: Text(
                                                '$activeSessionCount',
                                                maxLines: 1,
                                                softWrap: false,
                                                style: TextStyle(
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.w800,
                                                  height: 1.1,
                                                  color: surfaces.cardPrimary,
                                                ),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 4.5),
                                        ],
                                        Text(
                                          context.t(
                                            'app.account_card_switch_short',
                                          ),
                                          maxLines: 1,
                                          softWrap: false,
                                          style: TextStyle(
                                            fontSize: 12.0,
                                            fontWeight: FontWeight.w700,
                                            height: 1.15,
                                            color:
                                                semantic.focusBlue.foreground,
                                          ),
                                        ),
                                        const SizedBox(width: 2.0),
                                        Icon(
                                          Icons.chevron_right_rounded,
                                          size: 16.0,
                                          color: semantic.focusBlue.foreground,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      // 第 2 行：缩进 48pt 严格对齐用户名左轴线，横跨中右全宽单行省略展示服务器域名端口
                      if (hostText.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 4.0),
                        Padding(
                          padding: const EdgeInsets.only(left: 48.0),
                          child: Text(
                            hostText,
                            key: const ValueKey<String>(
                              'settings_hub_current_server_host_text',
                            ),
                            maxLines: 1,
                            softWrap: false,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              height: 1.2,
                              color: surfaces.secondaryInk,
                              fontFeatures:
                                  HigTextStyles.tabularFigureFeatures,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        ),
        HigGroupedSectionHeader(context.t('app.s_c61abe35')),
        _buildGroupedCard(
          tiles: <Widget>[
            _buildSettingsTile(
              key: const ValueKey<String>('top_open_groups_books_chip'),
              icon: Icons.folder_copy_rounded,
              tone: HigBadgeTone.focusBlue,
              title: context.t('app.s_b54e5921'),
              subtitle: context.t('app.s_1216684d'),
              surfaces: surfaces,
              onTap: onOpenGroupsBooks,
            ),
            _buildSettingsTile(
              key: const ValueKey<String>('top_open_dictionaries_chip'),
              icon: Icons.grid_view_rounded,
              tone: HigBadgeTone.orderIndigo,
              title: context.t('app.s_86077e4c'),
              subtitle: context.t('app.s_e51cc0af'),
              surfaces: surfaces,
              onTap: onOpenDictionaries,
            ),
            _buildSettingsTile(
              key: const ValueKey<String>('top_open_currencies_center_chip'),
              icon: Icons.currency_exchange_rounded,
              tone: HigBadgeTone.successTeal,
              title: context.t('app.s_e1be6c6c'),
              subtitle: context.t('app.s_304df12e'),
              surfaces: surfaces,
              onTap: onOpenCurrencies,
            ),
          ],
        ),
        HigGroupedSectionHeader(context.t('app.s_fa2fee10')),
        _buildGroupedCard(
          tiles: <Widget>[
            _buildSettingsTile(
              key: const ValueKey<String>('top_open_recurring_bills_chip'),
              icon: Icons.event_repeat_rounded,
              tone: HigBadgeTone.transferPurple,
              title: context.t('app.s_eb1b7c21'),
              subtitle: context.t('app.s_98de7f1d'),
              surfaces: surfaces,
              onTap: onOpenRecurringBills,
            ),
            _buildSettingsTile(
              key: const ValueKey<String>('top_open_import_export_center_chip'),
              icon: Icons.import_export_rounded,
              tone: HigBadgeTone.focusBlue,
              title: context.t('app.s_311ade29'),
              subtitle: context.t('app.s_10482074'),
              surfaces: surfaces,
              onTap: onOpenImportExport,
            ),
          ],
        ),
        HigGroupedSectionHeader(context.t('app.s_12209398')),
        _buildGroupedCard(
          tiles: <Widget>[
            _buildSettingsTile(
              key: const ValueKey<String>('top_open_user_profile_chip'),
              icon: Icons.person_rounded,
              tone: HigBadgeTone.focusBlue,
              title: context.t('app.s_5b35bb19'),
              subtitle: context.t('app.s_3f526ea6'),
              surfaces: surfaces,
              onTap: onOpenUserProfile,
            ),
            _buildSettingsTile(
              key: const ValueKey<String>('top_open_global_preferences_chip'),
              icon: Icons.tune_rounded,
              tone: HigBadgeTone.successTeal,
              title: context.t('app.s_e144a7bd'),
              subtitle: context.t('app.s_0778ac99'),
              surfaces: surfaces,
              onTap: onOpenGlobalPreferences,
            ),
            _buildSettingsTile(
              key: const ValueKey<String>('top_open_pwd_change_chip'),
              icon: Icons.lock_reset_rounded,
              tone: HigBadgeTone.pendingAmber,
              title: context.t('app.s_4953d298'),
              subtitle: context.t('app.s_338d3e2b'),
              surfaces: surfaces,
              onTap: onOpenPasswordChange,
            ),
            _buildSettingsTile(
              key: const ValueKey<String>('top_open_diagnostics_center_chip'),
              icon: Icons.dns_rounded,
              tone: HigBadgeTone.neutralSlate,
              title: context.t('app.s_2def595d'),
              subtitle: context.t('app.s_38229dd5'),
              surfaces: surfaces,
              onTap: onOpenDiagnosticsAudit,
            ),
          ],
        ),
        HigGroupedSectionHeader(context.t('app.updater_section_header')),
        _buildGroupedCard(
          tiles: <Widget>[
            _buildVersionUpdateTile(
              context: context,
              semantic: semantic,
              surfaces: surfaces,
            ),
          ],
        ),
        // 【UI-P7A 规格 5.2】设置中心最底部独立纯白超椭圆分组卡承载绯红居中「退出登录」（与上方分组保持 16pt 呼吸间距，点击触发二次确认）。
        const SizedBox(height: 16.0),
        HigGroupedSectionCard(
          key: const ValueKey<String>('settings_hub_safe_logout_card'),
          child: HigCupertinoPressableRow(
            rowKey: const ValueKey<String>('settings_hub_safe_logout_btn'),
            minHeight: 50.0,
            semanticsLabel: context.t('app.s_8aa69de9'),
            onTap: () => _confirmAndTriggerSafeLogout(
              context: context,
              semantic: semantic,
              surfaces: surfaces,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 12.0,
              ),
              child: Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      Icons.logout_rounded,
                      size: 18.0,
                      color: semantic.dangerCrimson.foreground,
                    ),
                    const SizedBox(width: 8.0),
                    BalancedCjkLabel(
                      context.t('app.s_8aa69de9'),
                      style: TextStyle(
                        fontSize: 15.0,
                        fontWeight: FontWeight.w600,
                        color: semantic.dangerCrimson.foreground,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _confirmAndTriggerSafeLogout({
    required BuildContext context,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) async {
    final ThemeData hostTheme = Theme.of(context);
    final bool? confirmed = await showGeneralDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierLabel: context.t('app.s_60d53360'),
      barrierColor: HigColorTokens.oledCanvasDark.withValues(alpha: 0.42),
      transitionDuration: const Duration(milliseconds: 160),
      pageBuilder: (
        BuildContext dialogCtx,
        Animation<double> animation,
        Animation<double> secondaryAnimation,
      ) {
        return Theme(
          data: hostTheme,
          child: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28.0),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 332.0),
                  child: Material(
                    type: MaterialType.transparency,
                    child: HigGroupedSectionCard(
                      key: const ValueKey<String>(
                        'settings_hub_logout_confirm_dialog',
                      ),
                      squircleRadius: 22.0,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          20.0,
                          20.0,
                          20.0,
                          16.0,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            BalancedCjkLabel(
                              dialogCtx.t('app.s_c1dbef38'),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 16.0,
                                fontWeight: FontWeight.w700,
                                color: surfaces.primaryInk,
                              ),
                            ),
                            const SizedBox(height: 8.0),
                            BalancedCjkLabel(
                              dialogCtx.t('app.s_4d8281e7'),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12.5,
                                height: 1.4,
                                color: surfaces.secondaryInk,
                              ),
                            ),
                            const SizedBox(height: 18.0),
                            Row(
                              children: <Widget>[
                                Expanded(
                                  child: HigCupertinoPressableRow(
                                    rowKey: const ValueKey<String>(
                                      'settings_hub_logout_cancel_btn',
                                    ),
                                    minHeight: 46.0,
                                    restingColor: surfaces.insetSurface,
                                    borderRadius: BorderRadius.circular(13.0),
                                    semanticsLabel: dialogCtx.t('app.s_d94a8eaf'),
                                    onTap: () =>
                                        Navigator.of(dialogCtx).pop(false),
                                    child: Center(
                                      child: BalancedCjkLabel(
                                        dialogCtx.t('app.s_d94a8eaf'),
                                        style: TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w600,
                                          color: surfaces.primaryInk,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10.0),
                                Expanded(
                                  child: HigCupertinoPressableRow(
                                    rowKey: const ValueKey<String>(
                                      'settings_hub_logout_confirm_btn',
                                    ),
                                    minHeight: 46.0,
                                    restingColor:
                                        semantic.dangerCrimson.tintSurface,
                                    borderRadius: BorderRadius.circular(13.0),
                                    semanticsLabel: dialogCtx.t('app.s_2d5cc97e'),
                                    onTap: () =>
                                        Navigator.of(dialogCtx).pop(true),
                                    child: Center(
                                      child: BalancedCjkLabel(
                                        dialogCtx.t('app.s_8aa69de9'),
                                        style: TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w700,
                                          color:
                                              semantic.dangerCrimson.foreground,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
    if (confirmed == true) {
      onSafeLogout?.call();
    }
  }

  Widget _buildGroupedCard({
    required List<Widget> tiles,
  }) {
    return HigGroupedSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (int i = 0; i < tiles.length; i++) ...<Widget>[
            if (i > 0) const HigInsetHairline(),
            tiles[i],
          ],
        ],
      ),
    );
  }

  Widget _buildSettingsTile({
    required Key key,
    required IconData icon,
    required HigBadgeTone tone,
    required String title,
    required String subtitle,
    required FortuneSurfacePalette surfaces,
    required VoidCallback onTap,
  }) {
    return HigCupertinoPressableRow(
      rowKey: key,
      minHeight: 54.0,
      semanticsLabel: title,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16.0, 10.0, 14.0, 10.0),
        child: Row(
          children: <Widget>[
            HigSquircleIconBadge(icon: icon, tone: tone),
            const SizedBox(width: 12.0),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  BalancedCjkLabel(
                    title,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      height: 1.25,
                      color: surfaces.primaryInk,
                    ),
                  ),
                  const SizedBox(height: 2.0),
                  BalancedCjkLabel(
                    subtitle,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w400,
                      height: 1.22,
                      color: surfaces.mutedInk,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6.0),
            const HigCupertinoChevron(),
          ],
        ),
      ),
    );
  }

  Widget _buildVersionUpdateTile({
    required BuildContext context,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    final String cleanCurrent = currentClientVersionLabel.trim().isEmpty
        ? AppReleaseVersion.defaultName
        : currentClientVersionLabel.trim();
    final String currentDisplay = cleanCurrent.startsWith('v')
        ? cleanCurrent
        : 'v$cleanCurrent';
    final String rawAvailable = (availableUpdateVersionLabel ?? '').trim();
    final String cleanAvailable = rawAvailable.startsWith('v')
        ? rawAvailable.substring(1)
        : rawAvailable;
    final bool hasNewVersion = cleanAvailable.isNotEmpty;
    final String titleText = context.t('app.updater_check_row_title');

    return HigCupertinoPressableRow(
      rowKey: const ValueKey<String>('settings_hub_check_update_row'),
      minHeight: 54.0,
      semanticsLabel: '$titleText $currentDisplay',
      onTap: isCheckingForUpdate ? null : onCheckForUpdate,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16.0, 10.0, 14.0, 10.0),
        child: Row(
          children: <Widget>[
            HigSquircleIconBadge(
              icon: Icons.system_update_rounded,
              tone: hasNewVersion
                  ? HigBadgeTone.focusBlue
                  : HigBadgeTone.successTeal,
            ),
            const SizedBox(width: 12.0),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  BalancedCjkLabel(
                    titleText,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      height: 1.25,
                      color: surfaces.primaryInk,
                    ),
                  ),
                  const SizedBox(height: 2.0),
                  BalancedCjkLabel(
                    context.t('app.updater_check_row_subtitle'),
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w400,
                      height: 1.22,
                      color: surfaces.mutedInk,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8.0),
            Flexible(
              flex: 0,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 144.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    if (hasNewVersion) ...<Widget>[
                      DecoratedBox(
                        key: const ValueKey<String>(
                          'settings_hub_new_version_badge',
                        ),
                        decoration: BoxDecoration(
                          color: semantic.focusBlue.tintSurface,
                          borderRadius: BorderRadius.circular(10.0),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7.5,
                            vertical: 2.0,
                          ),
                          child: Text(
                            context.t(
                              'app.updater_new_version_badge',
                              <String, Object?>{'version': cleanAvailable},
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.0,
                              fontWeight: FontWeight.w700,
                              fontFeatures: const <FontFeature>[
                                FontFeature.tabularFigures(),
                              ],
                              color: semantic.focusBlue.foreground,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 2.0),
                    ] else if (isCheckingForUpdate) ...<Widget>[
                      Text(
                        context.t('app.updater_checking_badge'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.0,
                          fontWeight: FontWeight.w600,
                          color: semantic.focusBlue.foreground,
                        ),
                      ),
                      const SizedBox(height: 2.0),
                    ],
                    Text(
                      currentDisplay,
                      key: const ValueKey<String>(
                        'settings_hub_current_version_text',
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.0,
                        fontWeight: FontWeight.w600,
                        fontFeatures: const <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                        color: surfaces.mutedInk,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 4.0),
            const HigCupertinoChevron(),
          ],
        ),
      ),
    );
  }
}

/// 【UI-P10 规格 3】Apple HIG 风格多服务器 / 多账号保留登录态秒级快切抽屉面板（`切换账号与服务器`）。
class HigMultiSessionSwitcherModalBody extends StatelessWidget {
  const HigMultiSessionSwitcherModalBody({
    required this.sessions,
    required this.activeServerId,
    required this.activeUserId,
    required this.onSelectSession,
    required this.onRemoveInactiveSession,
    required this.onAddNewServerOrAccount,
    super.key,
  });

  final List<MultiSessionEntry> sessions;
  final String activeServerId;
  final int? activeUserId;
  final ValueChanged<MultiSessionEntry> onSelectSession;
  final ValueChanged<MultiSessionEntry> onRemoveInactiveSession;
  final VoidCallback onAddNewServerOrAccount;

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;

    return Column(
      key: const ValueKey<String>('hig_multi_session_switcher_sheet'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        HigGroupedSectionHeader(
          context.t('app.account_switcher_section_active'),
        ),
        HigGroupedSectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              for (int i = 0; i < sessions.length; i++) ...<Widget>[
                if (i > 0) const HigInsetHairline(),
                _buildSessionRow(
                  context: context,
                  entry: sessions[i],
                  isCurrent: sessions[i].serverId.trim().toLowerCase() ==
                          activeServerId.trim().toLowerCase() &&
                      sessions[i].userId == activeUserId,
                  semantic: semantic,
                  surfaces: surfaces,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14.0),
        HigGroupedSectionCard(
          child: HigCupertinoPressableRow(
            rowKey: const ValueKey<String>('multi_session_add_account_btn'),
            minHeight: 52.0,
            semanticsLabel: context.t('app.account_switcher_add_new_btn'),
            onTap: onAddNewServerOrAccount,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 12.0,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Icon(
                    Icons.add_circle_outline_rounded,
                    size: 19.0,
                    color: semantic.focusBlue.foreground,
                  ),
                  const SizedBox(width: 8.0),
                  Flexible(
                    child: BalancedCjkLabel(
                      context.t('app.account_switcher_add_new_btn'),
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: semantic.focusBlue.foreground,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSessionRow({
    required BuildContext context,
    required MultiSessionEntry entry,
    required bool isCurrent,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    final String primaryTitle =
        '${entry.displayName} · ${entry.serverHostDisplay}';
    final List<String> subParts = <String>[
      '${entry.serverOrigin}${entry.apiPathPrefix}',
      if (entry.groupName.trim().isNotEmpty) entry.groupName.trim(),
      if (entry.bookName.trim().isNotEmpty) entry.bookName.trim(),
    ];
    final String subtitleText = subParts.join(' · ');

    return Row(
      children: <Widget>[
        Expanded(
          child: HigCupertinoPressableRow(
            rowKey: ValueKey<String>('multi_session_row_${entry.profileId}'),
            minHeight: 60.0,
            semanticsLabel: primaryTitle,
            onTap: () => onSelectSession(entry),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                16.0,
                10.0,
                isCurrent ? 12.0 : 4.0,
                10.0,
              ),
              child: Row(
                children: <Widget>[
                  HigSquircleIconBadge(
                    icon: isCurrent
                        ? Icons.verified_user_rounded
                        : Icons.account_circle_rounded,
                    tone: isCurrent
                        ? HigBadgeTone.successTeal
                        : HigBadgeTone.focusBlue,
                  ),
                  const SizedBox(width: 12.0),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        BalancedCjkLabel(
                          primaryTitle,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: surfaces.primaryInk,
                          ),
                        ),
                        const SizedBox(height: 2.0),
                        Text(
                          subtitleText,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            height: 1.25,
                            color: surfaces.mutedInk,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isCurrent) ...<Widget>[
                    const SizedBox(width: 8.0),
                    DecoratedBox(
                      key: ValueKey<String>(
                        'multi_session_active_badge_${entry.profileId}',
                      ),
                      decoration: BoxDecoration(
                        color: semantic.systemSuccessTeal.tintSurface,
                        borderRadius: BorderRadius.circular(10.0),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8.0,
                          vertical: 4.0,
                        ),
                        child: BalancedCjkLabel(
                          context.t('app.account_switcher_current_badge'),
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: semantic.systemSuccessTeal.foreground,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        if (!isCurrent)
          Padding(
            padding: const EdgeInsets.only(right: 12.0),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                HigTouchTarget(
                  key: ValueKey<String>(
                    'multi_session_remove_btn_${entry.profileId}',
                  ),
                  semanticsLabel:
                      context.t('app.account_switcher_remove_tooltip'),
                  onTap: () => onRemoveInactiveSession(entry),
                  child: Icon(
                    Icons.remove_circle_outline_rounded,
                    size: 20.0,
                    color: surfaces.mutedInk,
                  ),
                ),
                const HigCupertinoChevron(),
              ],
            ),
          ),
      ],
    );
  }
}

/// iOS 原生级 1:1 物理跟手双层层叠视差返回过渡栈（`HigInteractiveCupertinoPopStack` · `UI-P13` 规格 4）：
///
/// - **双层实时层叠**：底层为目标返回画面（`originModal == settingsHub` 时渲染主舞台 + 还原滚动位置的展开态设置中心，否则渲染目标一级 Tab）；
///   非滑动静止期以 `Offstage` + `TickerMode(enabled: false)` 冻结性能开销，一旦手势右滑或点击左上角返回当帧立即唤醒可见；
/// - **实时 1:1 跟手与视差**：顶层二级页按手指位移 `dx` 实时 `Transform.translate(offset: Offset(dx, 0))` 并在左缘投射立体阴影；
///   底层按进度 `p = (dx / width).clamp(0.0, 1.0)` 从 `-0.28 * width` 线性视差滑入至 `0`，半透明暗色遮罩随 `p` 从 `0.20` 线性淡出至 `0.0`；
/// - **物理松手收尾**：`p >= 0.35` 或右甩速度 `vx >= 350 px/s` 时，以约 `220ms` `Curves.easeOutCubic` 顺滑滑出右边界并在动画结束帧原子提交路由 pop；
///   未达阈值松手弹性吸附回原位取消返回；点击左上角返回按钮同样播放该平滑撤出动画；`AppLock` 锁屏态硬阻断一切滑动返回。
class HigInteractiveCupertinoPopStack extends StatefulWidget {
  const HigInteractiveCupertinoPopStack({
    required this.child,
    required this.onCommitPop,
    this.underlayerBuilder,
    this.enabled = true,
    this.edgeZoneWidth = 44.0,
    this.topHeaderExclusionHeight = 56.0,
    this.onProgressChanged,
    super.key,
  });

  final Widget child;
  final WidgetBuilder? underlayerBuilder;
  final VoidCallback onCommitPop;
  final bool enabled;
  final double edgeZoneWidth;
  final double topHeaderExclusionHeight;
  final ValueChanged<double>? onProgressChanged;

  @override
  State<HigInteractiveCupertinoPopStack> createState() =>
      HigInteractiveCupertinoPopStackState();
}

class HigInteractiveCupertinoPopStackState
    extends State<HigInteractiveCupertinoPopStack>
    with SingleTickerProviderStateMixin {
  static const double _minDirectionRatio = 1.6;
  static const double _commitProgressThreshold = 0.35;
  static const double _minFlingDistance = 14.0;
  static const double _commitVelocityThreshold = 350.0;
  static const Duration _commitAnimMaxDuration = Duration(milliseconds: 220);
  static const Duration _cancelAnimDuration = Duration(milliseconds: 190);

  late final AnimationController _animController;
  Animation<double>? _dxAnimation;
  bool _animatingToCommit = false;

  Offset? _pointerStart;
  Offset? _pointerLatest;
  double _dragDx = 0.0;
  bool _isInteractiveDragging = false;
  bool _axisLockedVertical = false;
  double _lastKnownWidth = 390.0;

  double get currentDx => _dragDx;
  double get currentProgress => _lastKnownWidth > 1.0
      ? (_dragDx / _lastKnownWidth).clamp(0.0, 1.0)
      : 0.0;
  bool get isTransitionActive =>
      _isInteractiveDragging || _animController.isAnimating || _dragDx > 0.01;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: _commitAnimMaxDuration,
    )
      ..addListener(_onAnimTick)
      ..addStatusListener(_onAnimStatus);
  }

  @override
  void didUpdateWidget(covariant HigInteractiveCupertinoPopStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled && isTransitionActive && !_animatingToCommit) {
      _animController.stop();
      _dragDx = 0.0;
      _isInteractiveDragging = false;
    }
  }

  @override
  void dispose() {
    _animController
      ..removeListener(_onAnimTick)
      ..removeStatusListener(_onAnimStatus)
      ..dispose();
    super.dispose();
  }

  void _onAnimTick() {
    final Animation<double>? anim = _dxAnimation;
    if (anim == null || !mounted) {
      return;
    }
    setState(() {
      _dragDx = anim.value;
    });
    widget.onProgressChanged?.call(currentProgress);
  }

  void _onAnimStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || !mounted) {
      return;
    }
    final bool shouldCommit = _animatingToCommit;
    _animatingToCommit = false;
    _dxAnimation = null;
    setState(() {
      _dragDx = 0.0;
      _isInteractiveDragging = false;
    });
    widget.onProgressChanged?.call(0.0);
    if (shouldCommit) {
      widget.onCommitPop();
    }
  }

  bool _canTriggerBack(BuildContext context) {
    if (!widget.enabled || _animatingToCommit) {
      return false;
    }
    final ModalRoute<dynamic>? route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) {
      return false;
    }
    return true;
  }

  /// 点击左上角「‹ 设置」/「‹ 返回」按钮时触发的 ~220ms 1:1 视差平滑撤出动画。
  void animatePopOut() {
    if (_animatingToCommit) {
      return;
    }
    if (!mounted || _lastKnownWidth <= 1.0) {
      widget.onCommitPop();
      return;
    }
    _animController.stop();
    _isInteractiveDragging = false;
    _animatingToCommit = true;
    final double startDx = _dragDx.clamp(0.0, _lastKnownWidth);
    setState(() {
      _dragDx = startDx <= 0.0 ? 0.5 : startDx;
    });
    _dxAnimation = Tween<double>(
      begin: startDx,
      end: _lastKnownWidth,
    ).animate(
      CurvedAnimation(
        parent: _animController,
        curve: Curves.easeOutCubic,
      ),
    );
    _animController
      ..duration = _commitAnimMaxDuration
      ..forward(from: 0.0);
  }

  void _onDragStart(BuildContext context, DragStartDetails details) {
    if (!_canTriggerBack(context)) {
      return;
    }
    _animController.stop();
    _animatingToCommit = false;
    _pointerStart ??= details.globalPosition;
    _pointerLatest = details.globalPosition;
    _axisLockedVertical = false;
    _isInteractiveDragging = false;
  }

  void _onDragUpdate(BuildContext context, DragUpdateDetails details) {
    if (!_canTriggerBack(context) || _axisLockedVertical) {
      return;
    }
    _pointerLatest = details.globalPosition;
    final Offset? start = _pointerStart;
    final double deltaDx = details.primaryDelta ?? details.delta.dx;
    if (!_isInteractiveDragging) {
      final double totalDx =
          start != null ? (details.globalPosition.dx - start.dx) : deltaDx;
      final double absDy =
          start != null ? (details.globalPosition.dy - start.dy).abs() : 0.0;
      if (absDy > 12.0 && absDy > totalDx.abs()) {
        _axisLockedVertical = true;
        return;
      }
      if (totalDx <= 0.0 || (absDy > 2.0 && totalDx < _minDirectionRatio * absDy)) {
        return;
      }
      _isInteractiveDragging = true;
    }
    final double nextDx = (_dragDx + deltaDx).clamp(0.0, _lastKnownWidth);
    if ((nextDx - _dragDx).abs() > 0.01 && mounted) {
      setState(() {
        _dragDx = nextDx;
      });
      widget.onProgressChanged?.call(currentProgress);
    }
  }

  void _onDragEnd(BuildContext context, DragEndDetails details) {
    if (_animatingToCommit) {
      return;
    }
    if (!_canTriggerBack(context)) {
      _resetImmediate();
      return;
    }
    final Offset? start = _pointerStart;
    final Offset? end = _pointerLatest;
    final double spanDx =
        (start != null && end != null) ? (end.dx - start.dx) : _dragDx;
    final double absDy =
        (start != null && end != null) ? (end.dy - start.dy).abs() : 0.0;
    final double effectiveDx = math.max(_dragDx, spanDx).clamp(0.0, _lastKnownWidth);
    final double p = _lastKnownWidth > 1.0
        ? (effectiveDx / _lastKnownWidth).clamp(0.0, 1.0)
        : 0.0;
    final double vx = details.primaryVelocity ?? 0.0;

    final bool validDirection =
        effectiveDx > 0.0 && (absDy <= 4.0 || effectiveDx >= _minDirectionRatio * absDy * 0.75);
    final bool shouldCommit = validDirection &&
        (p >= _commitProgressThreshold ||
            (effectiveDx >= _minFlingDistance &&
                vx >= _commitVelocityThreshold));

    _pointerStart = null;
    _pointerLatest = null;
    _isInteractiveDragging = false;

    if (shouldCommit) {
      TelemetryCounterAccumulator.record(
        TelemetryEventKeys.gestureSecondaryEdgePop,
      );
      _animatingToCommit = true;
      final int ms = (220.0 * (1.0 - p * 0.45)).round().clamp(110, 220);
      _dxAnimation = Tween<double>(
        begin: effectiveDx,
        end: _lastKnownWidth,
      ).animate(
        CurvedAnimation(
          parent: _animController,
          curve: Curves.easeOutCubic,
        ),
      );
      _animController
        ..duration = Duration(milliseconds: ms)
        ..forward(from: 0.0);
      return;
    }

    if (_dragDx > 0.5) {
      _animatingToCommit = false;
      _dxAnimation = Tween<double>(
        begin: _dragDx,
        end: 0.0,
      ).animate(
        CurvedAnimation(
          parent: _animController,
          curve: Curves.easeOutCubic,
        ),
      );
      _animController
        ..duration = _cancelAnimDuration
        ..forward(from: 0.0);
    } else {
      _resetImmediate();
    }
  }

  void _onDragCancel() {
    if (_animatingToCommit) {
      return;
    }
    if (_dragDx > 0.5 && mounted) {
      _isInteractiveDragging = false;
      _animatingToCommit = false;
      _dxAnimation = Tween<double>(begin: _dragDx, end: 0.0).animate(
        CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic),
      );
      _animController
        ..duration = _cancelAnimDuration
        ..forward(from: 0.0);
    } else {
      _resetImmediate();
    }
  }

  void _resetImmediate() {
    _pointerStart = null;
    _pointerLatest = null;
    _axisLockedVertical = false;
    _isInteractiveDragging = false;
    if (_dragDx != 0.0 && mounted) {
      setState(() {
        _dragDx = 0.0;
      });
      widget.onProgressChanged?.call(0.0);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width = constraints.maxWidth.isFinite &&
                constraints.maxWidth > 1.0
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        _lastKnownWidth = width > 1.0 ? width : 390.0;
        final double dx = _dragDx.clamp(0.0, _lastKnownWidth);
        final double p = (_dragDx / _lastKnownWidth).clamp(0.0, 1.0);
        final bool active = isTransitionActive;
        final double parallaxDx = -0.28 * _lastKnownWidth * (1.0 - p);
        final double scrimAlpha = (0.20 * (1.0 - p)).clamp(0.0, 0.20);
        final double topSafe = HigSafeAreaMetrics.topInsetOf(context);

        // 【工程约束 / 防误报】二级页面内容体（顶栏 + 卡片流）自身仅局部卡片不透明，静止态依赖外层 Scaffold 画布底色；
        // 右滑交互返回激活期间（active == true）底层设置总览（underlayer）解除 Offstage，前景 DecoratedBox 必须承载
        // 当前品牌语义主题 groupedCanvas 不透明底色，否则卡片间隙与底部留白会直接透视出下层设置文字。
        // 同时严格保持 Transform.translate -> DecoratedBox -> widget.child 节点层级以兼容既有视差测试契约。
        final Color foregroundCanvasColor =
            FortuneSemanticTheme.of(context).surfaces.groupedCanvas;
        final Widget topForeground = Transform.translate(
          key: const ValueKey<String>('hig_pop_stack_top_page_translate'),
          offset: Offset(dx, 0.0),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: foregroundCanvasColor,
              boxShadow: dx > 0.5
                  ? <BoxShadow>[
                      BoxShadow(
                        color: HigColorTokens.oledCanvasDark.withValues(
                          alpha: (0.18 * (1.0 - p * 0.5)).clamp(0.0, 0.18),
                        ),
                        blurRadius: 20.0,
                        spreadRadius: -2.0,
                        offset: const Offset(-6.0, 0.0),
                      ),
                    ]
                  : null,
            ),
            child: widget.child,
          ),
        );

        final Widget dualStack = Stack(
          key: const ValueKey<String>('hig_interactive_cupertino_pop_stack'),
          fit: StackFit.expand,
          children: <Widget>[
            if (widget.underlayerBuilder != null)
              Offstage(
                key: const ValueKey<String>(
                  'hig_pop_stack_underlayer_offstage',
                ),
                offstage: !active,
                child: TickerMode(
                  enabled: active,
                  child: IgnorePointer(
                    child: Stack(
                      fit: StackFit.expand,
                      children: <Widget>[
                        Transform.translate(
                          key: const ValueKey<String>(
                            'hig_pop_stack_underlayer_parallax',
                          ),
                          offset: Offset(parallaxDx, 0.0),
                          child: active
                              ? widget.underlayerBuilder!(context)
                              : const SizedBox.shrink(),
                        ),
                        ColoredBox(
                          key: const ValueKey<String>(
                            'hig_pop_stack_underlayer_scrim',
                          ),
                          color: HigColorTokens.oledCanvasDark.withValues(
                            alpha: scrimAlpha,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            topForeground,
            if (widget.enabled)
              Positioned(
                key: const ValueKey<String>(
                  'hig_secondary_left_edge_swipe_zone',
                ),
                left: 0.0,
                top: topSafe + widget.topHeaderExclusionHeight,
                bottom: 0.0,
                width: widget.edgeZoneWidth,
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onHorizontalDragStart: (DragStartDetails d) =>
                      _onDragStart(context, d),
                  onHorizontalDragUpdate: (DragUpdateDetails d) =>
                      _onDragUpdate(context, d),
                  onHorizontalDragEnd: (DragEndDetails d) =>
                      _onDragEnd(context, d),
                  onHorizontalDragCancel: _onDragCancel,
                ),
              ),
          ],
        );

        return Listener(
          key: const ValueKey<String>('hig_secondary_swipe_back_wrapper'),
          behavior: HitTestBehavior.translucent,
          onPointerDown: widget.enabled
              ? (PointerDownEvent e) {
                  if (!_animatingToCommit) {
                    _pointerStart = e.position;
                    _pointerLatest = e.position;
                    _axisLockedVertical = false;
                  }
                }
              : null,
          onPointerMove: widget.enabled
              ? (PointerMoveEvent e) {
                  if (!_animatingToCommit) {
                    _pointerLatest = e.position;
                  }
                }
              : null,
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onHorizontalDragStart: widget.enabled
                ? (DragStartDetails d) => _onDragStart(context, d)
                : null,
            onHorizontalDragUpdate: widget.enabled
                ? (DragUpdateDetails d) => _onDragUpdate(context, d)
                : null,
            onHorizontalDragEnd: widget.enabled
                ? (DragEndDetails d) => _onDragEnd(context, d)
                : null,
            onHorizontalDragCancel: widget.enabled ? _onDragCancel : null,
            child: dualStack,
          ),
        );
      },
    );
  }
}

/// Apple HIG 二级子页面全域防冲突右滑返回包装器（`HigSecondarySwipeBackWrapper`）：
/// - 支持左侧 `0 ~ 44pt` 宽热区向右拖拽，以及页面任意未被内部水平组件（如 `HigSegmentedControl`、开关、横向滚动条）消费的空白区域向右滑动；
/// - 方向比约束 `|dx| > 1.8 * |dy|`，位移阈值 `dx >= 60pt` 或速度 `vx >= 320 px/s`；
/// - 当 `AppLock` 处于锁定态、或顶层存在活跃 `PopupRoute`/业务弹窗时自动禁用，零穿透风险。
class HigSecondarySwipeBackWrapper extends StatefulWidget {
  const HigSecondarySwipeBackWrapper({
    required this.child,
    required this.onSwipeBack,
    this.enabled = true,
    this.edgeZoneWidth = 44.0,
    this.topHeaderExclusionHeight = 56.0,
    super.key,
  });

  final Widget child;
  final VoidCallback onSwipeBack;
  final bool enabled;
  final double edgeZoneWidth;
  final double topHeaderExclusionHeight;

  @override
  State<HigSecondarySwipeBackWrapper> createState() =>
      _HigSecondarySwipeBackWrapperState();
}

class _HigSecondarySwipeBackWrapperState
    extends State<HigSecondarySwipeBackWrapper> {
  static const double _minDirectionRatio = 1.8;
  static const double _minTriggerDistance = 60.0;
  static const double _minFlingDistance = 18.0;
  static const double _minFlingVelocity = 320.0;

  Offset? _pointerStart;
  Offset? _pointerLatest;
  double _dragAccumulatedDx = 0.0;
  bool _dispatchedInCurrentGesture = false;

  bool _canTriggerBack(BuildContext context) {
    if (!widget.enabled) {
      return false;
    }
    final ModalRoute<dynamic>? route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) {
      return false;
    }
    return true;
  }

  void _resetTracking() {
    _dragAccumulatedDx = 0.0;
    _dispatchedInCurrentGesture = false;
  }

  void _onDragStart(DragStartDetails details) {
    _dragAccumulatedDx = 0.0;
    _dispatchedInCurrentGesture = false;
    _pointerStart ??= details.globalPosition;
    _pointerLatest = details.globalPosition;
  }

  void _onDragUpdate(DragUpdateDetails details) {
    _dragAccumulatedDx += details.primaryDelta ?? details.delta.dx;
    _pointerLatest = details.globalPosition;
  }

  void _onDragEnd(BuildContext context, DragEndDetails details) {
    if (_dispatchedInCurrentGesture || !_canTriggerBack(context)) {
      _resetTracking();
      return;
    }
    final Offset? start = _pointerStart;
    final Offset? end = _pointerLatest;
    final double totalDx =
        (start != null && end != null) ? (end.dx - start.dx) : _dragAccumulatedDx;
    final double absDy =
        (start != null && end != null) ? (end.dy - start.dy).abs() : 0.0;
    final double effectiveDx =
        totalDx > _dragAccumulatedDx ? totalDx : _dragAccumulatedDx;
    final double vx = details.primaryVelocity ?? 0.0;

    final bool passesDirectionRatio =
        effectiveDx > 0.0 && effectiveDx > (_minDirectionRatio * absDy);
    final bool passesThreshold = effectiveDx >= _minTriggerDistance ||
        (effectiveDx >= _minFlingDistance && vx >= _minFlingVelocity);

    if (passesDirectionRatio && passesThreshold) {
      _dispatchedInCurrentGesture = true;
      widget.onSwipeBack();
    }
    _resetTracking();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) {
      return widget.child;
    }
    final double topSafe = HigSafeAreaMetrics.topInsetOf(context);

    return Listener(
      key: const ValueKey<String>('hig_secondary_swipe_back_wrapper'),
      behavior: HitTestBehavior.translucent,
      onPointerDown: (PointerDownEvent e) {
        _pointerStart = e.position;
        _pointerLatest = e.position;
        _dispatchedInCurrentGesture = false;
      },
      onPointerMove: (PointerMoveEvent e) {
        _pointerLatest = e.position;
      },
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onHorizontalDragStart: _onDragStart,
        onHorizontalDragUpdate: _onDragUpdate,
        onHorizontalDragEnd: (DragEndDetails d) => _onDragEnd(context, d),
        onHorizontalDragCancel: _resetTracking,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            widget.child,
            Positioned(
              key: const ValueKey<String>('hig_secondary_left_edge_swipe_zone'),
              left: 0.0,
              top: topSafe + widget.topHeaderExclusionHeight,
              bottom: 0.0,
              width: widget.edgeZoneWidth,
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onHorizontalDragStart: _onDragStart,
                onHorizontalDragUpdate: _onDragUpdate,
                onHorizontalDragEnd: (DragEndDetails d) =>
                    _onDragEnd(context, d),
                onHorizontalDragCancel: _resetTracking,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
