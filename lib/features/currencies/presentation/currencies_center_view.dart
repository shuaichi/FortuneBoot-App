import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fortuneboot/core/security/amount_mask_cubit.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/currencies/application/currencies_cubit.dart';
import 'package:fortuneboot/features/currencies/data/currencies_models_and_service.dart';

/// View 5.3 全球汇率查询与超管刷新中心（严格对齐《卷 B-02 §2.1 / §6.1 / §6.5 #4》与门禁 `G-M2-01`、`G-M2-04`）：
/// - `POST /fortune/currency/refresh` 仅在 `OrthogonalRbacAuthorizer.canRefreshGlobalCurrencyRates == true`（持 `*:*:*`）时可点，
///   非 `*:*:*` 用户（即便在当前分组为 `OWNER = 1`）按钮呈 58 色白名单不透明禁用灰态并展示权限提示；
/// - `AmountMaskCubit.hideAmounts == true` 时，每一行的正向汇率与反向参考比值（含 `Semantics` 无障碍标签）
///   100% 遮蔽为 `1 USD 兑 •••• CNY` 与 `•••• (反向 ••••)`，零原值数值泄漏！
class CurrenciesCenterView extends StatefulWidget {
  const CurrenciesCenterView({
    required this.cubit,
    super.key,
  });

  final CurrenciesCubit cubit;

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

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    const HigTextStyles textStyles = HigTextStyles();

    return BlocBuilder<ActiveScopeCubit, ActiveScopeState>(
      builder: (BuildContext context, ActiveScopeState scopeState) {
        final OrthogonalRbacAuthorizer authorizer = scopeState.authorizer;
        final bool canRefresh = authorizer.canRefreshGlobalCurrencyRates;

        return BlocBuilder<CurrenciesCubit, CurrenciesCenterState>(
          bloc: widget.cubit,
          builder: (BuildContext context, CurrenciesCenterState fxState) {
            final List<FortuneCurrencyVo> visibleRates = fxState.filteredRates;

            final double textScale =
                MediaQuery.textScalerOf(context).scale(10.0) / 10.0;
            final double bottomSafePad =
                32.0 + (textScale > 1.0 ? (textScale - 1.0) * 36.0 : 0.0);
            return SingleChildScrollView(
              key: const ValueKey<String>('view_5_3_currencies_center_scroll'),
              padding: EdgeInsets.fromLTRB(16.0, 16.0, 16.0, bottomSafePad),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  // 1. 顶部标题与 *:*:* 超管刷新按钮卡
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: surfaces.cardPrimary,
                      borderRadius: BorderRadius.circular(20.0),
                      border: Border.all(color: surfaces.cardDivider),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          BalancedCjkLabel(
                            '全球参考汇率中心',
                            style: textStyles.cardTitle(
                              color: surfaces.primaryInk,
                            ),
                          ),
                          const SizedBox(height: 6.0),
                          Text(
                            '基准币种：${fxState.baseCurrency} · 支持切换基准与目标币检索',
                            style: TextStyle(
                              fontSize: 12.0,
                              color: surfaces.secondaryInk,
                            ),
                          ),
                          const SizedBox(height: 12.0),
                          HigButton(
                            key: const ValueKey<String>(
                              'fx_refresh_global_rates_btn',
                            ),
                            label: fxState.isRefreshing
                                ? '正在同步上游汇率'
                                : '手动刷新全局汇率',
                            isBlindHighFrequency: true,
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
                                  vertical: 8.0,
                                ),
                                child: Text(
                                  '参考汇率每日自动更新；手动实时同步仅限服务器管理员',
                                  style: TextStyle(
                                    fontSize: 12.0,
                                    fontWeight: FontWeight.w600,
                                    color: surfaces.disabledForeground,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12.0),

                  // 2. 基准币种切换胶囊组与目标币种搜索框
                  Wrap(
                    key: const ValueKey<String>('fx_base_currency_chips_wrap'),
                    spacing: 8.0,
                    runSpacing: 8.0,
                    children: CurrenciesCenterState.commonBaseCurrencies
                        .map(
                          (String code) => HigActionChip(
                            key: ValueKey<String>('fx_base_chip_$code'),
                            label: '基准 $code',
                            selected: fxState.baseCurrency == code,
                            onTap: () => widget.cubit.switchBaseCurrency(code),
                          ),
                        )
                        .toList(growable: false),
                  ),
                  const SizedBox(height: 12.0),
                  TextField(
                    key: const ValueKey<String>('fx_target_search_field'),
                    controller: _searchCtrl,
                    onChanged: widget.cubit.updateSearchKeyword,
                    style: TextStyle(fontSize: 14.0, color: surfaces.primaryInk),
                    decoration: InputDecoration(
                      labelText: '搜索目标币种代码',
                      hintText: '输入币种代码过滤，例如 CNY、EUR、HKD',
                      hintMaxLines: 2,
                      filled: true,
                      fillColor: surfaces.insetSurface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12.0),
                        borderSide: BorderSide(color: surfaces.inputBorder),
                      ),
                    ),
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
                          fxState.statusMessage ??
                              '手动刷新触发 60 秒 3 次限流冷却，请稍候重试',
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
                      key: const ValueKey<String>('fx_route_unavailable_banner'),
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
                              fxState.statusMessage ??
                                  '在线汇率服务暂时不可用',
                              style: TextStyle(
                                fontSize: 12.0,
                                fontWeight: FontWeight.w600,
                                color: semantic.dangerCrimson.foreground,
                              ),
                            ),
                            const SizedBox(height: 8.0),
                            HigButton(
                              key: const ValueKey<String>('fx_retry_load_btn'),
                              label: '重新加载汇率表',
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
                          fxState.statusMessage!,
                          style: TextStyle(
                            fontSize: 12.0,
                            fontWeight: FontWeight.w600,
                            color: semantic.focusBlue.foreground,
                          ),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12.0),

                  // 4. 正反向高精度汇率列表（100% 接入 AmountMaskCubit 双遮蔽）
                  if (fxState.isLoading)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20.0),
                      child: Text(
                        '正在拉取全球参考汇率...',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13.0,
                          color: surfaces.mutedInk,
                        ),
                      ),
                    )
                  else if (visibleRates.isEmpty)
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: surfaces.cardPrimary,
                        borderRadius: BorderRadius.circular(20.0),
                        border: Border.all(color: surfaces.cardDivider),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Text(
                          '暂无匹配的汇率记录',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13.0,
                            color: surfaces.mutedInk,
                          ),
                        ),
                      ),
                    )
                  else
                    for (final FortuneCurrencyVo item in visibleRates)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10.0),
                        child: _CurrencyRateRowCard(
                          item: item,
                          semantic: semantic,
                          surfaces: surfaces,
                        ),
                      ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _CurrencyRateRowCard extends StatelessWidget {
  const _CurrencyRateRowCard({
    required this.item,
    required this.semantic,
    required this.surfaces,
  });

  final FortuneCurrencyVo item;
  final FortuneSemanticTheme semantic;
  final FortuneSurfacePalette surfaces;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AmountMaskCubit, AmountMaskState>(
      builder: (BuildContext context, AmountMaskState maskState) {
        final bool hidden = maskState.hideAmounts;
        final String forwardEquationText = hidden
            ? '1 ${item.baseCurrency} 兑 ${AmountPrivacyMasker.maskedToken} ${item.currencyName}'
            : '1 ${item.baseCurrency} 兑 ${item.formattedForwardRate4} ${item.currencyName}';
        final String forwardSemantics = maskState.masker.formatSemanticsLabel(
          visibleLabel: forwardEquationText,
        );

        return DecoratedBox(
          key: ValueKey<String>(
            'fx_rate_row_${item.baseCurrency}_${item.currencyName}',
          ),
          decoration: BoxDecoration(
            color: surfaces.cardPrimary,
            borderRadius: BorderRadius.circular(20.0),
            border: Border.all(color: surfaces.cardDivider),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '${item.baseCurrency} / ${item.currencyName}',
                  style: TextStyle(
                    fontSize: 14.0,
                    fontWeight: FontWeight.w700,
                    color: surfaces.primaryInk,
                  ),
                ),
                const SizedBox(height: 6.0),
                Semantics(
                  label: forwardSemantics,
                  excludeSemantics: true,
                  child: Text(
                    forwardEquationText,
                    key: ValueKey<String>(
                      'fx_forward_eq_${item.currencyName}',
                    ),
                    style: TextStyle(
                      fontSize: 14.0,
                      fontWeight: FontWeight.w600,
                      color: semantic.focusBlue.foreground,
                      fontFeatures: HigTextStyles.tabularFigureFeatures,
                    ),
                  ),
                ),
                const SizedBox(height: 4.0),
                SensitiveRateText.forwardReverse(
                  key: ValueKey<String>('fx_pair_rate_${item.currencyName}'),
                  forwardRate: item.rate,
                  reverseRate: item.reverseRate,
                  style: TextStyle(
                    fontSize: 12.0,
                    color: surfaces.secondaryInk,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
