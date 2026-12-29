import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

/// 历史遗留明文 `http://` 节点被零字节硬阻断后生成的 HTTPS + 256-bit 钉扎升级引导状态。
@immutable
class LegacyHttpUpgradeRequiredState extends Equatable {
  const LegacyHttpUpgradeRequiredState({
    required this.legacyHttpUrl,
    required this.host,
    required this.legacyPort,
    required this.suggestedHttpsUrl,
    this.hasPendingJwt = false,
    this.cachedUsername,
  });

  final String legacyHttpUrl;
  final String host;
  final String legacyPort;
  final String suggestedHttpsUrl;
  final bool hasPendingJwt;
  final String? cachedUsername;

  @override
  List<Object?> get props => <Object?>[
        legacyHttpUrl,
        host,
        legacyPort,
        suggestedHttpsUrl,
        hasPendingJwt,
        cachedUsername,
      ];
}

/// `L2 (auth_onboarding)` 历史明文 `http://` 节点一键切换 `https://<host>:8443` 钉扎升级提示卡。
///
/// 【UI-P9A 修复 / 防误报】由于该横幅可挂载在 `MaterialApp.router(builder: ...)` 顶层叠层（位于 `Navigator/Scaffold` 之上），
/// 组件内部显式包裹 `Material(type: MaterialType.transparency)`，彻底根除缺失 `Material` 祖先导致的黄色双下划线；
/// 同时右上角内置 `>= 44x44pt` 独立关闭热区（`legacy_http_upgrade_dismiss_btn`），支持用户一键永久忽略旧地址提示。
class LegacyHttpUpgradeBanner extends StatelessWidget {
  const LegacyHttpUpgradeBanner({
    required this.upgradeState,
    super.key,
    this.onStartHttpsPinningTap,
    this.onDismissTap,
  });

  final LegacyHttpUpgradeRequiredState upgradeState;
  final VoidCallback? onStartHttpsPinningTap;
  final VoidCallback? onDismissTap;

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;

    return Material(
      type: MaterialType.transparency,
      child: DecoratedBox(
        key: const ValueKey<String>('legacy_http_upgrade_required_banner'),
        decoration: BoxDecoration(
          color: surfaces.cardPrimary,
          borderRadius: BorderRadius.circular(14.0),
          border: Border.all(
            color: semantic.pendingAmber.foreground,
            width: 1.5,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14.0, 10.0, 8.0, 14.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: BalancedCjkLabel(
                      context.t('auth_onboarding.s_d27c8a36'),
                      style: TextStyle(
                        fontSize: 14.0,
                        fontWeight: FontWeight.w700,
                        color: semantic.pendingAmber.foreground,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4.0),
                  HigTouchTarget(
                    key: const ValueKey<String>(
                      'legacy_http_upgrade_dismiss_btn',
                    ),
                    semanticsLabel: context.t('auth_onboarding.s_8ffcd491'),
                    onTap: onDismissTap ?? () {},
                    child: Center(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: surfaces.insetSurface,
                          shape: BoxShape.circle,
                        ),
                        child: SizedBox(
                          width: 28.0,
                          height: 28.0,
                          child: Icon(
                            Icons.close_rounded,
                            size: 16.0,
                            color: surfaces.secondaryInk,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(right: 6.0),
                child: Text(
                  context.t('auth_onboarding.s_750ce52b', <String, Object?>{'p0': upgradeState.legacyHttpUrl, 'p1': upgradeState.suggestedHttpsUrl}),
                  style: TextStyle(
                    fontSize: 12.0,
                    height: 1.35,
                    color: surfaces.secondaryInk,
                  ),
                ),
              ),
              const SizedBox(height: 10.0),
              Padding(
                padding: const EdgeInsets.only(right: 6.0),
                child: HigTouchTarget(
                  key: const ValueKey<String>('legacy_http_upgrade_action_btn'),
                  minWidth: HigTouchTargets.minBlindControlDimension,
                  minHeight: HigTouchTargets.minBlindControlDimension,
                  semanticsLabel: context.t('auth_onboarding.s_ac542497'),
                  onTap: onStartHttpsPinningTap ?? () {},
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: semantic.focusBlue.solidFill,
                      borderRadius: BorderRadius.circular(10.0),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12.0,
                        vertical: 10.0,
                      ),
                      child: Center(
                        child: BalancedCjkLabel(
                          context.t('auth_onboarding.s_ac542497'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13.0,
                            fontWeight: FontWeight.w700,
                            color: semantic.focusBlue.onSolidForeground,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
