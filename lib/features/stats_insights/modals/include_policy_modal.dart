import 'package:flutter/material.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

/// 专属业务弹窗 `#16 include_policy`（服务端统计口径契约与 `getDisplayConfig` 默认显隐配置说明 · 对齐《卷 B-02 §6.2 & §6.4 #16》）。
///
/// 真实拉取并解码：
/// 1. `GET /fortune/include/getIncludePolicy`（`IncludePolicyVo`：`excludeTransferFromExpense`, `excludeLoanFromExpense`, `includeUnconfirmed`）；
/// 2. `GET /fortune/include/getDisplayConfig`（`sys.account.display` 全局默认显隐 `"true"` / `"false"` 字符串）。
class IncludePolicyModal extends StatefulWidget {
  const IncludePolicyModal({
    required this.payload,
    super.key,
  });

  final IncludePolicyModalPayload payload;

  @override
  State<IncludePolicyModal> createState() => _IncludePolicyModalState();
}

class _IncludePolicyModalState extends State<IncludePolicyModal> {
  late bool _isLoading;
  late IncludePolicySnapshotDto _snapshot;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _isLoading = widget.payload.initialLoading;
    _snapshot =
        widget.payload.initialSnapshot ?? IncludePolicySnapshotDto.defaultContract;
    if (!_isLoading && widget.payload.onLoadPolicySnapshot != null) {
      _loadRemotePolicy();
    }
  }

  Future<void> _loadRemotePolicy() async {
    final Future<IncludePolicySnapshotDto> Function()? loader =
        widget.payload.onLoadPolicySnapshot;
    if (loader == null) {
      return;
    }
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final IncludePolicySnapshotDto fetched = await loader();
      if (!mounted) {
        return;
      }
      setState(() {
        _isLoading = false;
        _snapshot = fetched;
      });
    } on Object catch (e) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isLoading = false;
        _errorMessage = switch (e) {
          final FortuneBusinessException ex =>
            '读取统计口径失败：${ex.message}',
          final RbacPermissionDeniedException ex => ex.message,
          _ => '读取统计口径失败：$e',
        };
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;

    return DecoratedBox(
      key: const ValueKey<String>('modal_include_policy_root'),
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(14.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            BalancedCjkLabel(
              context.t('stats_insights.s_9ef60051'),
              style: TextStyle(
                fontSize: 14.0,
                fontWeight: FontWeight.w700,
                color: surfaces.primaryInk,
              ),
            ),
            const SizedBox(height: 6.0),
            DecoratedBox(
              key: const ValueKey<String>('include_policy_gentle_guidance_box'),
              decoration: BoxDecoration(
                color: semantic.focusBlue.tintSurface,
                borderRadius: BorderRadius.circular(10.0),
              ),
              child: Padding(
                padding: const EdgeInsets.all(10.0),
                child: Text(
                  context.t('stats_insights.s_688159c0'),
                  style: TextStyle(
                    fontSize: 12.0,
                    height: 1.4,
                    fontWeight: FontWeight.w500,
                    color: semantic.focusBlue.foreground,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12.0),

            if (_errorMessage != null) ...<Widget>[
              DecoratedBox(
                decoration: BoxDecoration(
                  color: semantic.dangerCrimson.tintSurface,
                  borderRadius: BorderRadius.circular(10.0),
                  border: Border.all(color: semantic.dangerCrimson.foreground),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(10.0),
                  child: Text(
                    context.trMsg(_errorMessage!),
                    style: TextStyle(
                      fontSize: 12.0,
                      fontWeight: FontWeight.w600,
                      color: semantic.dangerCrimson.foreground,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10.0),
            ],

            if (_isLoading)
              DecoratedBox(
                key: const ValueKey<String>('include_policy_loading_skeleton'),
                decoration: BoxDecoration(
                  color: surfaces.insetSurface,
                  borderRadius: BorderRadius.circular(12.0),
                  border: Border.all(color: surfaces.cardDivider),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14.0),
                  child: Text(
                    context.t('stats_insights.s_f0891d85'),
                    style: TextStyle(fontSize: 13.0, color: surfaces.mutedInk),
                  ),
                ),
              )
            else ...<Widget>[
              _buildRuleItemCard(
                itemKey: const ValueKey<String>(
                  'include_rule_exclude_transfer',
                ),
                title: context.t('stats_insights.s_f8974eb0'),
                statusText:
                    _snapshot.excludeTransferFromExpense ? context.t('stats_insights.s_adc85dc0') : context.t('stats_insights.s_e1155874'),
                description: context.t('stats_insights.s_f4c42e5e'),
                activeCard: _snapshot.excludeTransferFromExpense
                    ? semantic.systemSuccessTeal
                    : semantic.pendingAmber,
                surfaces: surfaces,
              ),
              const SizedBox(height: 8.0),
              _buildRuleItemCard(
                itemKey: const ValueKey<String>('include_rule_exclude_loan'),
                title: context.t('stats_insights.s_1bd49ca3'),
                statusText:
                    _snapshot.excludeLoanFromExpense ? context.t('stats_insights.s_adc85dc0') : context.t('stats_insights.s_e1155874'),
                description: context.t('stats_insights.s_add0b25f'),
                activeCard: _snapshot.excludeLoanFromExpense
                    ? semantic.systemSuccessTeal
                    : semantic.pendingAmber,
                surfaces: surfaces,
              ),
              const SizedBox(height: 8.0),
              _buildRuleItemCard(
                itemKey: const ValueKey<String>(
                  'include_rule_include_unconfirmed',
                ),
                title: context.t('stats_insights.s_8615517c'),
                statusText: _snapshot.includeUnconfirmed
                    ? context.t('bills.s_03a8314c')
                    : context.t('stats_insights.s_99588c29'),
                description: context.t('stats_insights.s_9e5045e8'),
                activeCard: _snapshot.includeUnconfirmed
                    ? semantic.pendingAmber
                    : semantic.focusBlue,
                surfaces: surfaces,
              ),
              const SizedBox(height: 8.0),
              _buildRuleItemCard(
                itemKey: const ValueKey<String>('include_rule_display_config'),
                title: context.t('stats_insights.s_9cfe15b4'),
                statusText: _snapshot.isAccountDisplayDefaultEnabled
                    ? context.t('stats_insights.s_28318660')
                    : context.t('stats_insights.s_cc0462c8'),
                description: context.t('stats_insights.s_b4db962c'),
                activeCard: _snapshot.isAccountDisplayDefaultEnabled
                    ? semantic.orderIndigo
                    : semantic.neutralGraphite,
                surfaces: surfaces,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRuleItemCard({
    required Key itemKey,
    required String title,
    required String statusText,
    required String description,
    required SemanticColorCard activeCard,
    required FortuneSurfacePalette surfaces,
  }) {
    return DecoratedBox(
      key: itemKey,
      decoration: BoxDecoration(
        color: surfaces.subtleRowSurface,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Wrap(
              spacing: 8.0,
              runSpacing: 4.0,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13.0,
                    fontWeight: FontWeight.w700,
                    color: surfaces.primaryInk,
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: activeCard.tintSurface,
                    borderRadius: BorderRadius.circular(8.0),
                    border: Border.all(color: activeCard.foreground),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8.0,
                      vertical: 2.0,
                    ),
                    child: Text(
                      statusText,
                      style: TextStyle(
                        fontSize: 11.0,
                        fontWeight: FontWeight.w600,
                        color: activeCard.foreground,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4.0),
            Text(
              description,
              style: TextStyle(fontSize: 12.0, color: surfaces.secondaryInk),
            ),
          ],
        ),
      ),
    );
  }
}
