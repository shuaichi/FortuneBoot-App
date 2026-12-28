import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart';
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
              context.tr(
                '检测到旧版非加密连接，请升级为 HTTPS 安全连接',
                'Unencrypted HTTP Detected — Please Upgrade to HTTPS',
              ),
              style: TextStyle(
                fontSize: 14.0,
                fontWeight: FontWeight.w700,
                color: semantic.pendingAmber.foreground,
              ),
            ),
            const SizedBox(height: 6.0),
            Text(
              context.tr(
                '为保护账本隐私，好记已停止连接旧地址 ${upgradeState.legacyHttpUrl}，请切换至 ${upgradeState.suggestedHttpsUrl} 并核对服务器证书指纹。',
                'To protect your ledger privacy, FortuneBoot blocked ${upgradeState.legacyHttpUrl}. Switch to ${upgradeState.suggestedHttpsUrl} and verify the server fingerprint.',
              ),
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
              semanticsLabel: context.tr(
                '升级至 HTTPS 并核验证书指纹',
                'Upgrade to HTTPS & Verify Fingerprint',
              ),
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
                      context.tr(
                        '升级至 HTTPS 并核验证书指纹',
                        'Upgrade to HTTPS & Verify Fingerprint',
                      ),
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
