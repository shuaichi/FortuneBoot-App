import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fortuneboot/core/security/amount_mask_cubit.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/settings_diagnostics/data/audit_logs_models_and_service.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

/// 专属业务弹窗 `#14 log_detail`（单条登录日志 / 操作日志完整详情弹窗 · 对齐《卷 B-02 §6.4 #14》）：
/// - 完整展示请求 URL、HTTP 方法、Java `calledMethod`、操作人/IP/归属地、入参 `operationParam` 与响应摘要 `operationResult` / 错误栈；
/// - 全字段采用纵向堆叠软换行布局，在 `1.0x ~ 3.0x` AX5 极限字阶与 `360pt` 窄屏下自动折行、**零横向像素溢出**；
/// - 当 `AmountMaskCubit.hideAmounts == true` 时，`operationParam` 与 `operationResult` 自动通过 `maskAuditJson` 递归脱敏财务数值。
class AuditLogDetailModal extends StatelessWidget {
  const AuditLogDetailModal({
    required this.payload,
    super.key,
  });

  final AuditLogDetailModalPayload payload;

  /// 为缺少空白分隔符的超长连续 URL / Java 类方法签名 / 紧凑 JSON 注入零宽可折行点（`\u200B`），
  /// 确保在 `3.0x` 极限大字阶与 `360pt` 窄屏下 100% 平滑折行、0 横向像素越界。
  static String _softBreakableLongToken(String raw) {
    if (raw.length <= 24) {
      return raw;
    }
    return raw
        .replaceAll('/', '/\u200B')
        .replaceAll('.', '.\u200B')
        .replaceAll(',', ',\u200B')
        .replaceAll('&', '&\u200B')
        .replaceAll('?', '?\u200B')
        .replaceAll(':', ':\u200B')
        .replaceAll('_', '_\u200B');
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final SemanticColorCard statusCard =
        payload.isSuccess ? semantic.systemSuccessTeal : semantic.dangerCrimson;

    return BlocBuilder<AmountMaskCubit, AmountMaskState>(
      builder: (BuildContext context, AmountMaskState maskState) {
        final String maskedParam = payload.operationParam.isEmpty
            ? ''
            : (maskState.masker
                    .maskAuditJson(payload.operationParam)
                    ?.toString() ??
                payload.operationParam);
        final String maskedResult = payload.operationResult.isEmpty
            ? ''
            : (maskState.masker
                    .maskAuditJson(payload.operationResult)
                    ?.toString() ??
                payload.operationResult);

        return Column(
          key: const ValueKey<String>('modal_log_detail_root'),
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            // 1. 顶部状态摘要卡
            DecoratedBox(
              decoration: BoxDecoration(
                color: statusCard.tintSurface,
                borderRadius: BorderRadius.circular(12.0),
                border: Border.all(color: statusCard.foreground),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    BalancedCjkLabel(
                      '${context.trMsg(payload.title)} · [${context.trMsg(payload.statusLabel)}]',
                      style: TextStyle(
                        fontSize: 14.0,
                        fontWeight: FontWeight.w700,
                        color: statusCard.foreground,
                      ),
                    ),
                    const SizedBox(height: 4.0),
                    Text(
                      context.t('settings_diagnostics.s_1b963802', <String, Object?>{'p0': payload.recordIdText, 'p1': payload.timestampText.isEmpty ? "未记录" : payload.timestampText, 'p2': payload.timestampText.isEmpty ? "Not recorded" : payload.timestampText}),
                      softWrap: true,
                      style: TextStyle(
                        fontSize: 12.0,
                        color: surfaces.primaryInk,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10.0),

            // 2. 操作人、IP 与归属地
            _DetailFieldBlock(
              fieldKey: const ValueKey<String>('log_detail_operator_block'),
              label: context.t('settings_diagnostics.s_64fecf56'),
              value: <String>[
                if (payload.username.isNotEmpty) context.t('settings_diagnostics.s_08c0872d', <String, Object?>{'p0': payload.username}),
                if (payload.userIdText.isNotEmpty) 'UID ${payload.userIdText}',
                if (payload.operatorTypeStr.isNotEmpty) context.trMsg(payload.operatorTypeStr),
                if (payload.ipAddress.isNotEmpty) 'IP ${payload.ipAddress}',
                if (payload.location.isNotEmpty) context.trMsg(payload.location),
              ].join(' · '),
              surfaces: surfaces,
            ),

            // 3. 请求路由与 HTTP 方法
            if (payload.requestUrl.isNotEmpty ||
                payload.httpMethod.isNotEmpty) ...<Widget>[
              const SizedBox(height: 8.0),
              _DetailFieldBlock(
                fieldKey: const ValueKey<String>('log_detail_url_block'),
                label: context.t('settings_diagnostics.s_112518ba'),
                value: _softBreakableLongToken(
                  '${payload.httpMethod.isEmpty ? "HTTP" : payload.httpMethod} ${payload.requestUrl}',
                ),
                surfaces: surfaces,
              ),
            ],

            // 4. Java 调用方法签名或终端环境
            if (payload.calledMethod.isNotEmpty) ...<Widget>[
              const SizedBox(height: 8.0),
              _DetailFieldBlock(
                fieldKey:
                    const ValueKey<String>('log_detail_called_method_block'),
                label: context.t('settings_diagnostics.s_2e8daae7'),
                value: _softBreakableLongToken(payload.calledMethod),
                surfaces: surfaces,
              ),
            ],
            if (payload.category == AuditLogDetailCategory.loginLog ||
                payload.browser.isNotEmpty ||
                payload.operationSystem.isNotEmpty) ...<Widget>[
              const SizedBox(height: 8.0),
              _DetailFieldBlock(
                fieldKey: const ValueKey<String>('log_detail_ua_block'),
                label: context.t('settings_diagnostics.s_7710d33e'),
                value: context.trMsg(
                  LoginLogDto.formatFriendlyDeviceSummary(
                    payload.operationSystem,
                    payload.browser,
                  ),
                ),
                surfaces: surfaces,
              ),
            ],

            // 5. 请求入参 operationParam
            if (maskedParam.isNotEmpty) ...<Widget>[
              const SizedBox(height: 8.0),
              _DetailFieldBlock(
                fieldKey: const ValueKey<String>('log_detail_param_block'),
                label: context.t('settings_diagnostics.s_761a108c'),
                value: _softBreakableLongToken(maskedParam),
                surfaces: surfaces,
              ),
            ],

            // 6. 响应摘要 operationResult / msg
            if (maskedResult.isNotEmpty) ...<Widget>[
              const SizedBox(height: 8.0),
              _DetailFieldBlock(
                fieldKey: const ValueKey<String>('log_detail_result_block'),
                label: context.t('settings_diagnostics.s_0c48f884'),
                value: _softBreakableLongToken(maskedResult),
                surfaces: surfaces,
              ),
            ],

            // 7. 异常错误栈 errorStack
            if (payload.errorStack.isNotEmpty) ...<Widget>[
              const SizedBox(height: 8.0),
              DecoratedBox(
                key: const ValueKey<String>('log_detail_error_stack_block'),
                decoration: BoxDecoration(
                  color: semantic.dangerCrimson.tintSurface,
                  borderRadius: BorderRadius.circular(12.0),
                  border: Border.all(color: semantic.dangerCrimson.foreground),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(10.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        context.t('settings_diagnostics.s_4ae1f5af'),
                        style: TextStyle(
                          fontSize: 12.0,
                          fontWeight: FontWeight.w700,
                          color: semantic.dangerCrimson.foreground,
                        ),
                      ),
                      const SizedBox(height: 4.0),
                      Text(
                        _softBreakableLongToken(payload.errorStack),
                        softWrap: true,
                        style: TextStyle(
                          fontSize: 12.0,
                          height: 1.35,
                          color: semantic.dangerCrimson.foreground,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _DetailFieldBlock extends StatelessWidget {
  const _DetailFieldBlock({
    required this.fieldKey,
    required this.label,
    required this.value,
    required this.surfaces,
  });

  final Key fieldKey;
  final String label;
  final String value;
  final FortuneSurfacePalette surfaces;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      key: fieldKey,
      decoration: BoxDecoration(
        color: surfaces.insetSurface,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              label,
              softWrap: true,
              style: TextStyle(
                fontSize: 11.0,
                fontWeight: FontWeight.w700,
                color: surfaces.mutedInk,
              ),
            ),
            const SizedBox(height: 4.0),
            Text(
              value.isEmpty ? context.t('quick_add.s_91220052') : context.trMsg(value),
              softWrap: true,
              style: TextStyle(
                fontSize: 12.0,
                height: 1.35,
                color: surfaces.primaryInk,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
