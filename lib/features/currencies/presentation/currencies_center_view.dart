import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fortuneboot/core/security/amount_mask_cubit.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/currencies/application/currencies_cubit.dart';
import 'package:fortuneboot/features/currencies/data/currencies_models_and_service.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

/// View 5.3 全球汇率查询与超管刷新中心（`UI-P6B` Apple HIG 重塑 + 严守门禁 `G-M1-05`、`G-M2-01`、`G-M2-04`）：
/// 1. 智能本位币锚定：基准货币默认跟随当前活跃账本本位币（如 `CNY · 人民币`），点击基准行可切换任意基准币；
///    折算比值按国人直觉正向呈现（如 `1 USD = 7.2300 CNY`，附 `1 CNY = 0.1383 USD` 反向副标）；
/// 2. 首屏告别 `AED / AFN / ALL` 刷屏：首屏第一张分组白卡置顶「常用与账本关联币种」（当前分组/账本/账户已用币种 + 8 大高频外币），
///    下方第二张分组白卡再按字母序展示其余全球货币，配合 `HigCupertinoSearchField` 支持代码与中文名即时搜索；
/// 3. `POST /fortune/currency/refresh` 仅限 `*:*:*` 超管可点，且 `AmountMaskCubit.hideAmounts == true` 时正反向比值（含 `Semantics`）
///    100% 脱敏为 `••••`，零原值泄漏！
class CurrenciesCenterView extends StatefulWidget {
  const CurrenciesCenterView({
    required this.cubit,
    this.relatedCurrencyCodes = const <String>{},
    super.key,
  });

  final CurrenciesCubit cubit;

  /// 当前活跃分组/账本/账户在用的关联币种集合（由 L1 Shell 注入，零 L2 横向耦合）。
  final Set<String> relatedCurrencyCodes;

  @override
  State<CurrenciesCenterView> createState() => _CurrenciesCenterViewState();
}

class _CurrenciesCenterViewState extends State<CurrenciesCenterView> {
  late final TextEditingController _searchCtrl;

  @override
  void initState() {
    super.initState();
    _searchCtrl = TextEditingController(text: widget.cubit.state.searchKeyword);
    if (widget.cubit.state.allRates.isEmpty && !widget.cubit.state.isLoading) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted &&
            widget.cubit.state.allRates.isEmpty &&
            !widget.cubit.state.isLoading) {
          widget.cubit.loadRates();
        }
      });
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _openBaseCurrencyPicker({
    required BuildContext context,
    required CurrenciesCenterState fxState,
    required String activeBookBase,
  }) async {
    final Set<String> candidateSet = <String>{
      if (activeBookBase.isNotEmpty) activeBookBase,
      ...widget.relatedCurrencyCodes
          .map(FbCurrencyDisplayHelper.extractCleanIsoCode)
          .where((String s) => s.isNotEmpty),
      ...CurrenciesCenterState.pinnedCommonIsoCodes,
      ...FbCurrencyDisplayHelper.commonPriorityIsoCodes,
      for (final FortuneCurrencyVo vo in fxState.allRates)
        FbCurrencyDisplayHelper.extractCleanIsoCode(vo.currencyName),
    }..removeWhere((String s) => s.isEmpty);

    final List<String> orderedCodes = <String>[];
    for (final String p in <String>[
      if (activeBookBase.isNotEmpty) activeBookBase,
      ...CurrenciesCenterState.pinnedCommonIsoCodes,
      ...FbCurrencyDisplayHelper.commonPriorityIsoCodes,
    ]) {
      if (candidateSet.remove(p)) {
        orderedCodes.add(p);
      }
    }
    final List<String> rest = candidateSet.toList()..sort();
    orderedCodes.addAll(rest);

    final String lang = context.languageCode;
    final List<FbPickerOption<String>> options = <FbPickerOption<String>>[
      for (final String iso in orderedCodes)
        FbPickerOption<String>(
          value: iso,
          label: FbCurrencyDisplayHelper.formatDisplayLabel(
            rawCode: iso,
            languageCode: lang,
          ),
          subtitle: iso == activeBookBase
              ? context.tr('当前账本本位币', 'Active Book Base Currency')
              : null,
          searchKeywords: FbCurrencyDisplayHelper.buildSearchKeywords(
            rawCode: iso,
          ),
          optionKey: ValueKey<String>('fx_base_option_$iso'),
        ),
    ];

    final FbPickerOption<String>? picked =
        await FbSearchablePickerSheet.showSingle<String>(
      context: context,
      title: context.tr('选择基准货币', 'Select Base Currency'),
      options: options,
      initialSelectedValue:
          FbCurrencyDisplayHelper.extractCleanIsoCode(fxState.baseCurrency),
      searchHintText: context.tr(
        '搜索货币代码或中文名称（如 CNY、美元）',
        'Search currency code or name (e.g. USD, Euro)',
      ),
    );
    if (picked != null && mounted) {
      await widget.cubit.switchBaseCurrency(picked.value);
    }
  }

  ({
    List<FortuneCurrencyVo> pinnedCommon,
    List<FortuneCurrencyVo> otherGlobal,
  }) _partitionRates({
    required List<FortuneCurrencyVo> visibleRates,
    required String activeBaseIso,
    required Set<String> relatedIsos,
  }) {
    final List<String> priorityOrder = <String>[
      ...relatedIsos,
      ...CurrenciesCenterState.pinnedCommonIsoCodes,
    ];
    final Set<String> pinnedSet = priorityOrder.toSet();

    final List<FortuneCurrencyVo> pinned = <FortuneCurrencyVo>[];
    final List<FortuneCurrencyVo> others = <FortuneCurrencyVo>[];

    for (final FortuneCurrencyVo item in visibleRates) {
      final String targetIso =
          FbCurrencyDisplayHelper.extractCleanIsoCode(item.currencyName);
      final String itemBaseIso =
          FbCurrencyDisplayHelper.extractCleanIsoCode(item.baseCurrency);
      // 跳过 1 CNY = 1.0000 CNY 恒等行（保留跨基准测试桩数据）
      if (targetIso == activeBaseIso &&
          itemBaseIso == activeBaseIso &&
          item.rate == Decimal.one) {
        continue;
      }
      if (pinnedSet.contains(targetIso)) {
        pinned.add(item);
      } else {
        others.add(item);
      }
    }

    pinned.sort((FortuneCurrencyVo a, FortuneCurrencyVo b) {
      final String isoA =
          FbCurrencyDisplayHelper.extractCleanIsoCode(a.currencyName);
      final String isoB =
          FbCurrencyDisplayHelper.extractCleanIsoCode(b.currencyName);
      final int idxA = priorityOrder.indexOf(isoA);
      final int idxB = priorityOrder.indexOf(isoB);
      if (idxA != idxB) {
        return idxA.compareTo(idxB);
      }
      return isoA.compareTo(isoB);
    });

    others.sort((FortuneCurrencyVo a, FortuneCurrencyVo b) {
      final String isoA =
          FbCurrencyDisplayHelper.extractCleanIsoCode(a.currencyName);
      final String isoB =
          FbCurrencyDisplayHelper.extractCleanIsoCode(b.currencyName);
      return isoA.compareTo(isoB);
    });

    return (pinnedCommon: pinned, otherGlobal: others);
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;

    return BlocBuilder<ActiveScopeCubit, ActiveScopeState>(
      builder: (BuildContext context, ActiveScopeState scopeState) {
        final OrthogonalRbacAuthorizer authorizer = scopeState.authorizer;
        final bool canRefresh = authorizer.canRefreshGlobalCurrencyRates;
        final String activeBookBase = FbCurrencyDisplayHelper
            .extractCleanIsoCode(scopeState.snapshot.baseCurrency);
        final Set<String> relatedIsos = <String>{
          if (activeBookBase.isNotEmpty) activeBookBase,
          ...widget.relatedCurrencyCodes
              .map(FbCurrencyDisplayHelper.extractCleanIsoCode)
              .where((String s) => s.isNotEmpty),
        };

        return BlocBuilder<CurrenciesCubit, CurrenciesCenterState>(
          bloc: widget.cubit,
          builder: (BuildContext context, CurrenciesCenterState fxState) {
            final String activeBaseIso = FbCurrencyDisplayHelper
                .extractCleanIsoCode(fxState.baseCurrency);
            final String baseDisplayLabel =
                FbCurrencyDisplayHelper.formatDisplayLabel(
              rawCode: activeBaseIso,
              languageCode: context.languageCode,
            );
            final ({
              List<FortuneCurrencyVo> pinnedCommon,
              List<FortuneCurrencyVo> otherGlobal,
            }) groups = _partitionRates(
              visibleRates: fxState.filteredRates,
              activeBaseIso: activeBaseIso,
              relatedIsos: relatedIsos,
            );

            final TextScaler scaler = MediaQuery.textScalerOf(context);
            final double textScale = scaler.scale(10.0) / 10.0;
            final bool expandedScale = scaler is HigTypographyScale
                ? scaler.isExpandedAccessibilityLayout
                : textScale >= 1.35;
            final double bottomSafePad =
                36.0 + (textScale > 1.0 ? (textScale - 1.0) * 36.0 : 0.0);

            return SingleChildScrollView(
              key: const ValueKey<String>('view_5_3_currencies_center_scroll'),
              padding: EdgeInsets.fromLTRB(16.0, 12.0, 16.0, bottomSafePad),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  // 1. 顶部基准本位币锚定与超管刷新分组白卡
                  HigGroupedSectionCard(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        HigCupertinoPressableRow(
                          rowKey: const ValueKey<String>(
                            'fx_base_currency_anchor_row',
                          ),
                          semanticsLabel: context.tr(
                            '基准货币：$baseDisplayLabel，点击切换',
                            'Base Currency: $baseDisplayLabel, tap to switch',
                          ),
                          onTap: () => _openBaseCurrencyPicker(
                            context: context,
                            fxState: fxState,
                            activeBookBase: activeBookBase,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16.0,
                              vertical: 13.0,
                            ),
                            child: expandedScale
                                ? Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: <Widget>[
                                      Row(
                                        children: <Widget>[
                                          const HigSquircleIconBadge(
                                            icon:
                                                Icons.currency_exchange_rounded,
                                          ),
                                          const SizedBox(width: 12.0),
                                          Expanded(
                                            child: BalancedCjkLabel(
                                              context.tr('基准货币', 'Base Currency'),
                                              style: TextStyle(
                                                fontSize: 14.5,
                                                fontWeight: FontWeight.w600,
                                                color: surfaces.primaryInk,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 6.0),
                                          const HigCupertinoChevron(),
                                        ],
                                      ),
                                      const SizedBox(height: 6.0),
                                      Text(
                                        baseDisplayLabel,
                                        key: const ValueKey<String>(
                                          'fx_active_base_currency_label',
                                        ),
                                        style: TextStyle(
                                          fontSize: 14.0,
                                          fontWeight: FontWeight.w600,
                                          color: semantic.focusBlue.foreground,
                                        ),
                                      ),
                                      if (activeBookBase.isNotEmpty &&
                                          activeBaseIso == activeBookBase)
                                        Padding(
                                          padding:
                                              const EdgeInsets.only(top: 2.0),
                                          child: Text(
                                            context.tr('已自动跟随当前账本本位币', 'Synced with active ledger base currency'),
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              color: surfaces.mutedInk,
                                            ),
                                          ),
                                        ),
                                    ],
                                  )
                                : Row(
                                    children: <Widget>[
                                      const HigSquircleIconBadge(
                                        icon: Icons.currency_exchange_rounded,
                                      ),
                                      const SizedBox(width: 12.0),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: <Widget>[
                                            BalancedCjkLabel(
                                              context.tr('基准货币', 'Base Currency'),
                                              style: TextStyle(
                                                fontSize: 14.5,
                                                fontWeight: FontWeight.w600,
                                                color: surfaces.primaryInk,
                                              ),
                                            ),
                                            if (activeBookBase.isNotEmpty &&
                                                activeBaseIso == activeBookBase)
                                              Text(
                                                context.tr('已自动跟随当前账本本位币', 'Synced with active ledger base currency'),
                                                style: TextStyle(
                                                  fontSize: 11.5,
                                                  color: surfaces.mutedInk,
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8.0),
                                      Flexible(
                                        child: Text(
                                          baseDisplayLabel,
                                          key: const ValueKey<String>(
                                            'fx_active_base_currency_label',
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 14.0,
                                            fontWeight: FontWeight.w600,
                                            color:
                                                semantic.focusBlue.foreground,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 4.0),
                                      const HigCupertinoChevron(),
                                    ],
                                  ),
                          ),
                        ),
                        const HigInsetHairline(),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            16.0,
                            10.0,
                            16.0,
                            12.0,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              HigButton(
                                key: const ValueKey<String>(
                                  'fx_refresh_global_rates_btn',
                                ),
                                label: fxState.isRefreshing
                                    ? context.tr('正在同步最新汇率…', 'Syncing Exchange Rates…')
                                    : context.tr('手动同步最新汇率', 'Sync Latest Rates'),
                                variant: canRefresh
                                    ? HigButtonVariant.primary
                                    : HigButtonVariant.secondary,
                                expandFullWidth: true,
                                onPressed: (canRefresh && !fxState.isRefreshing)
                                    ? () => widget.cubit.refresh()
                                    : null,
                              ),
                              if (!canRefresh) ...<Widget>[
                                const SizedBox(height: 8.0),
                                DecoratedBox(
                                  key: const ValueKey<String>(
                                    'fx_refresh_rbac_locked_hint',
                                  ),
                                  decoration: BoxDecoration(
                                    color: surfaces.disabledContainer,
                                    borderRadius: BorderRadius.circular(10.0),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10.0,
                                      vertical: 7.0,
                                    ),
                                    child: Text(
                                      context.tr(
                                        '参考汇率每日自动更新；手动实时同步仅限服务器管理员',
                                        'Reference rates update daily; real-time sync requires Server Admin',
                                      ),
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w500,
                                        color: surfaces.disabledForeground,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12.0),

                  // 2. 双语即时搜索框
                  HigCupertinoSearchField(
                    textFieldKey:
                        const ValueKey<String>('fx_target_search_field'),
                    controller: _searchCtrl,
                    hintText: context.tr(
                      '搜索币种代码或中文名（如 美元、HKD、日元）',
                      'Search currency code or name (e.g. USD, HKD, Yen)',
                    ),
                    onChanged: widget.cubit.updateSearchKeyword,
                    onClear: () => widget.cubit.updateSearchKeyword(''),
                  ),

                  // 3. 60s/3次冷却提示或 fx_route_unavailable 原位降级横幅
                  if (fxState.statusKind ==
                      FxCenterStatusKind.rateLimitedCooldown) ...<Widget>[
                    const SizedBox(height: 12.0),
                    DecoratedBox(
                      key: const ValueKey<String>('fx_rate_limited_banner'),
                      decoration: BoxDecoration(
                        color: semantic.pendingAmber.tintSurface,
                        borderRadius: BorderRadius.circular(12.0),
                        border: Border.all(
                          color: semantic.pendingAmber.foreground,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Text(
                          context.trMsg(
                            fxState.statusMessage ??
                                '手动刷新触发 60 秒 3 次限流冷却，请稍候重试',
                          ),
                          style: TextStyle(
                            fontSize: 12.0,
                            fontWeight: FontWeight.w600,
                            color: semantic.pendingAmber.foreground,
                          ),
                        ),
                      ),
                    ),
                  ] else if (fxState.statusKind ==
                      FxCenterStatusKind.fxRouteUnavailable) ...<Widget>[
                    const SizedBox(height: 12.0),
                    DecoratedBox(
                      key: const ValueKey<String>(
                        'fx_route_unavailable_banner',
                      ),
                      decoration: BoxDecoration(
                        color: semantic.dangerCrimson.tintSurface,
                        borderRadius: BorderRadius.circular(12.0),
                        border: Border.all(
                          color: semantic.dangerCrimson.foreground,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            Text(
                              context.trMsg(
                                fxState.statusMessage ?? '在线汇率服务暂时不可用',
                              ),
                              style: TextStyle(
                                fontSize: 12.0,
                                fontWeight: FontWeight.w600,
                                color: semantic.dangerCrimson.foreground,
                              ),
                            ),
                            const SizedBox(height: 8.0),
                            HigButton(
                              key: const ValueKey<String>('fx_retry_load_btn'),
                              label: context.tr('重新加载汇率表', 'Reload Exchange Rates'),
                              variant: HigButtonVariant.secondary,
                              onPressed: widget.cubit.loadRates,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ] else if (fxState.statusMessage != null &&
                      fxState.statusMessage!.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 12.0),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: semantic.focusBlue.tintSurface,
                        borderRadius: BorderRadius.circular(12.0),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(10.0),
                        child: Text(
                          context.trMsg(fxState.statusMessage!),
                          style: TextStyle(
                            fontSize: 12.0,
                            fontWeight: FontWeight.w600,
                            color: semantic.focusBlue.foreground,
                          ),
                        ),
                      ),
                    ),
                  ],

                  // 4. 双组 Apple HIG 分组白卡（首屏置顶「常用与账本关联币种」 + 下方字母序「其他全球货币」）
                  if (fxState.isLoading)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24.0),
                      child: Text(
                        context.tr('正在拉取全球参考汇率…', 'Loading global exchange rates…'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13.0,
                          color: surfaces.mutedInk,
                        ),
                      ),
                    )
                  else if (groups.pinnedCommon.isEmpty &&
                      groups.otherGlobal.isEmpty) ...<Widget>[
                    const SizedBox(height: 12.0),
                    HigGroupedSectionCard(
                      child: Padding(
                        padding: const EdgeInsets.all(18.0),
                        child: Text(
                          context.tr('暂无匹配的货币记录', 'No matching currencies'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13.0,
                            color: surfaces.mutedInk,
                          ),
                        ),
                      ),
                    ),
                  ] else ...<Widget>[
                    if (groups.pinnedCommon.isNotEmpty) ...<Widget>[
                      HigGroupedSectionHeader(
                        context.tr('常用与账本关联币种', 'Pinned & Book Currencies'),
                      ),
                      HigGroupedSectionCard(
                        key: const ValueKey<String>(
                          'fx_pinned_common_currencies_card',
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            for (int i = 0;
                                i < groups.pinnedCommon.length;
                                i++) ...<Widget>[
                              if (i > 0)
                                const HigInsetHairline(
                                  indent:
                                      HigCupertinoMetrics.plainRowHairlineIndent,
                                ),
                              _CurrencyRateGroupedRow(
                                item: groups.pinnedCommon[i],
                                activeBaseIso: activeBaseIso,
                                isBookRelated: relatedIsos.contains(
                                  FbCurrencyDisplayHelper.extractCleanIsoCode(
                                    groups.pinnedCommon[i].currencyName,
                                  ),
                                ),
                                semantic: semantic,
                                surfaces: surfaces,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                    if (groups.otherGlobal.isNotEmpty) ...<Widget>[
                      HigGroupedSectionHeader(
                        context.tr('其他全球货币', 'Other Currencies'),
                      ),
                      HigGroupedSectionCard(
                        key: const ValueKey<String>(
                          'fx_other_global_currencies_card',
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            for (int i = 0;
                                i < groups.otherGlobal.length;
                                i++) ...<Widget>[
                              if (i > 0)
                                const HigInsetHairline(
                                  indent:
                                      HigCupertinoMetrics.plainRowHairlineIndent,
                                ),
                              _CurrencyRateGroupedRow(
                                item: groups.otherGlobal[i],
                                activeBaseIso: activeBaseIso,
                                isBookRelated: false,
                                semantic: semantic,
                                surfaces: surfaces,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _CurrencyRateGroupedRow extends StatelessWidget {
  const _CurrencyRateGroupedRow({
    required this.item,
    required this.activeBaseIso,
    required this.isBookRelated,
    required this.semantic,
    required this.surfaces,
  });

  final FortuneCurrencyVo item;
  final String activeBaseIso;
  final bool isBookRelated;
  final FortuneSemanticTheme semantic;
  final FortuneSurfacePalette surfaces;

  @override
  Widget build(BuildContext context) {
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final bool expandedScale = scaler is HigTypographyScale
        ? scaler.isExpandedAccessibilityLayout
        : (scaler.scale(10.0) / 10.0) >= 1.35;

    final String targetIso =
        FbCurrencyDisplayHelper.extractCleanIsoCode(item.currencyName);
    final String itemBaseIso =
        FbCurrencyDisplayHelper.extractCleanIsoCode(item.baseCurrency);
    final String displayLabel = FbCurrencyDisplayHelper.formatDisplayLabel(
      rawCode: targetIso,
      languageCode: context.languageCode,
    );

    return BlocBuilder<AmountMaskCubit, AmountMaskState>(
      builder: (BuildContext context, AmountMaskState maskState) {
        final bool hidden = maskState.hideAmounts;

        // 按国人直觉呈现「1 外币 = ? 基准本位币」（如基准 CNY 时展示 `1 USD = 7.2300 CNY`，副标 `1 CNY = 0.1383 USD`）
        final bool standardBaseMatch =
            itemBaseIso == activeBaseIso && targetIso != activeBaseIso;
        final String primaryEquationText = standardBaseMatch
            ? (hidden
                ? '1 $targetIso = ${AmountPrivacyMasker.maskedToken} $itemBaseIso'
                : '1 $targetIso = ${item.formattedReverseRate4} $itemBaseIso')
            : (hidden
                ? '1 $itemBaseIso = ${AmountPrivacyMasker.maskedToken} $targetIso'
                : '1 $itemBaseIso = ${item.formattedForwardRate4} $targetIso');
        final String invPrefix = context.tr('反向', 'Inverse');
        final String reverseSubtitleText = standardBaseMatch
            ? (hidden
                ? '$invPrefix 1 $itemBaseIso = ${AmountPrivacyMasker.maskedToken} $targetIso'
                : '$invPrefix 1 $itemBaseIso = ${item.formattedForwardRate4} $targetIso')
            : (hidden
                ? '$invPrefix 1 $targetIso = ${AmountPrivacyMasker.maskedToken} $itemBaseIso'
                : '$invPrefix 1 $targetIso = ${item.formattedReverseRate4} $itemBaseIso');

        final String sep = context.tr('，', ', ');
        final String rowSemantics = maskState.masker.formatSemanticsLabel(
          visibleLabel:
              '$displayLabel$sep$primaryEquationText$sep$reverseSubtitleText',
          english: context.isEn,
        );

        final Widget titleBlock = Wrap(
          spacing: 6.0,
          runSpacing: 4.0,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            BalancedCjkLabel(
              displayLabel,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
                color: surfaces.primaryInk,
              ),
            ),
            if (isBookRelated && targetIso != activeBaseIso)
              DecoratedBox(
                decoration: BoxDecoration(
                  color: semantic.focusBlue.tintSurface,
                  borderRadius: BorderRadius.circular(6.0),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6.0,
                    vertical: 2.0,
                  ),
                  child: Text(
                    context.tr('账本关联', 'In Book'),
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: semantic.focusBlue.foreground,
                    ),
                  ),
                ),
              ),
          ],
        );

        final Widget ratesBlock = Column(
          crossAxisAlignment:
              expandedScale ? CrossAxisAlignment.start : CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              primaryEquationText,
              key: ValueKey<String>('fx_forward_eq_${item.currencyName}'),
              style: TextStyle(
                fontSize: 14.0,
                fontWeight: FontWeight.w700,
                color: semantic.focusBlue.foreground,
                fontFeatures: HigTextStyles.tabularFigureFeatures,
              ),
            ),
            const SizedBox(height: 2.0),
            Text(
              reverseSubtitleText,
              key: ValueKey<String>('fx_pair_rate_${item.currencyName}'),
              style: TextStyle(
                fontSize: 11.5,
                color: surfaces.mutedInk,
                fontFeatures: HigTextStyles.tabularFigureFeatures,
              ),
            ),
          ],
        );

        return Semantics(
          key: ValueKey<String>(
            'fx_rate_row_${item.baseCurrency}_${item.currencyName}',
          ),
          label: rowSemantics,
          excludeSemantics: true,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 12.0,
            ),
            child: expandedScale
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      titleBlock,
                      const SizedBox(height: 4.0),
                      ratesBlock,
                    ],
                  )
                : Row(
                    children: <Widget>[
                      Expanded(child: titleBlock),
                      const SizedBox(width: 10.0),
                      ratesBlock,
                    ],
                  ),
          ),
        );
      },
    );
  }
}
