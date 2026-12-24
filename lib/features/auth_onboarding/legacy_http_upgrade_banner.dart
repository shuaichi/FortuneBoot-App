import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart';
import 'package:fortuneboot/design_system/design_system.dart';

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
class LegacyHttpUpgradeBanner extends StatelessWidget {
  const LegacyHttpUpgradeBanner({
    required this.upgradeState,
    super.key,
    this.onStartHttpsPinningTap,
  });

  final LegacyHttpUpgradeRequiredState upgradeState;
  final VoidCallback? onStartHttpsPinningTap;

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;

    return DecoratedBox(
      key: const ValueKey<String>('legacy_http_upgrade_required_banner'),
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(14.0),
        border: Border.all(color: semantic.pendingAmber.foreground, width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            BalancedCjkLabel(
              '已拦截旧版明文 HTTP 节点连接',
              style: TextStyle(
                fontSize: 14.0,
                fontWeight: FontWeight.w700,
                color: semantic.pendingAmber.foreground,
              ),
            ),
            const SizedBox(height: 6.0),
            Text(
              '原地址 ${upgradeState.legacyHttpUrl} 未发送任何网络字节； '
              '请升级至 ${upgradeState.suggestedHttpsUrl} 并完成 256-bit 证书指纹核验。',
              style: TextStyle(
                fontSize: 12.0,
                height: 1.35,
                color: surfaces.secondaryInk,
              ),
            ),
            const SizedBox(height: 10.0),
            HigTouchTarget(
              key: const ValueKey<String>('legacy_http_upgrade_action_btn'),
              minWidth: HigTouchTargets.minBlindControlDimension,
              minHeight: HigTouchTargets.minBlindControlDimension,
              semanticsLabel: '升级至 HTTPS 并核验证书指纹',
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
                      '升级至 HTTPS 并核验证书指纹',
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
          ],
        ),
      ),
    );
  }
}
