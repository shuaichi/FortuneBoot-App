import 'package:flutter/material.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';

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
            '读取统计口径失败：${ex.message} (code=${ex.bizCode})',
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
              '服务端权威统计口径契约（IncludePolicyVo & sys.account.display）',
              style: TextStyle(
                fontSize: 14.0,
                fontWeight: FontWeight.w700,
                color: surfaces.primaryInk,
              ),
            ),
            const SizedBox(height: 6.0),
            Text(
              '以下规则由当前连接节点实时下发，保证净资产看板、收支日历与 30 维统计报表全端零分歧对齐。',
              style: TextStyle(fontSize: 12.0, color: surfaces.mutedInk),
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
                    _errorMessage!,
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
                    '正在同步 /fortune/include/getIncludePolicy 与 /getDisplayConfig...',
                    style: TextStyle(fontSize: 13.0, color: surfaces.mutedInk),
                  ),
                ),
              )
            else ...<Widget>[
              _buildRuleItemCard(
                itemKey: const ValueKey<String>(
                  'include_rule_exclude_transfer',
                ),
                title: '转账不计入收支（excludeTransferFromExpense）',
                statusText:
                    _snapshot.excludeTransferFromExpense ? '已生效 (true)' : '未排除 (false)',
                description: '账户间内部划转仅平移资产位置，不虚增当期总支出与总收入。',
                activeCard: _snapshot.excludeTransferFromExpense
                    ? semantic.systemSuccessTeal
                    : semantic.pendingAmber,
                surfaces: surfaces,
              ),
              const SizedBox(height: 8.0),
              _buildRuleItemCard(
                itemKey: const ValueKey<String>('include_rule_exclude_loan'),
                title: '借贷本金不计入常规收支（excludeLoanFromExpense）',
                statusText:
                    _snapshot.excludeLoanFromExpense ? '已生效 (true)' : '未排除 (false)',
                description: '借入、借出、还款与收款归入债权债务本金变动，仅利息费用计入损益收支。',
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
                title: '未确认单据计入统计（includeUnconfirmed）',
                statusText: _snapshot.includeUnconfirmed
                    ? '计入 (true)'
                    : '仅统计已确认流水 (false)',
                description: '控制 confirm=false 的预约/待核对流水是否纳入收支趋势与分类占比汇总。',
                activeCard: _snapshot.includeUnconfirmed
                    ? semantic.pendingAmber
                    : semantic.focusBlue,
                surfaces: surfaces,
              ),
              const SizedBox(height: 8.0),
              _buildRuleItemCard(
                itemKey: const ValueKey<String>('include_rule_display_config'),
                title: '全局资产默认显隐参数（sys.account.display）',
                statusText:
                    '服务端原始值 "${_snapshot.displayConfigRawString}" · ${_snapshot.isAccountDisplayDefaultEnabled ? '默认展示' : '默认折叠隐藏'}',
                description: '源自 GET /fortune/include/getDisplayConfig，决定首次进入资产看板时的默认展开策略。',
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
