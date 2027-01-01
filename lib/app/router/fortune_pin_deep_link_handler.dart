import 'package:flutter/cupertino.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/auth_onboarding/auth_onboarding.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

/// `fortuneboot-pin://pair?...` Deep Link 处理结果枚举。
enum FortunePinDeepLinkOutcome {
  ignoredNotPairingUri,
  blockedLocked,
  blockedInvalidOrUnsafe,
  cancelledByUser,
  pairedToLogin,
  noOnboardingCubit,
}

/// 统一处理三端系统扫码/外部唤起传入的 `fortuneboot-pin://pair?url=<https_url>&fp=<64hex>` 配对链接。
///
/// 【安全门禁】
/// 1. 严格经 `TlsPinOutOfBandParser` + `HttpsOnlyEndpointGuard` 双重校验（100% 硬阻断 `http://`、云元数据 SSRF 与 8 位短码）；
/// 2. 锁屏态（`appLockController.isLocked`）绝不绕过解锁遮罩；
/// 3. 已登录活跃账本会话时绝不静默切服，必须经用户显式弹窗确认后才切换配对。
class FortunePinDeepLinkHandler {
  const FortunePinDeepLinkHandler();

  static bool isPairingUri(Uri uri) =>
      uri.scheme.trim().toLowerCase() == TlsPinOutOfBandParser.pairingScheme;

  Future<FortunePinDeepLinkOutcome> handleIncomingUri({
    required Uri uri,
    required AppLockController appLockController,
    required ActiveScopeCubit activeScopeCubit,
    required AuthOnboardingCubit? authOnboardingCubit,
    required MaskedToastController toastController,
    BuildContext? dialogContext,
    Future<bool> Function(ParsedTlsPinPairingCode parsed)? confirmSwitchServer,
  }) async {
    if (!isPairingUri(uri)) {
      return FortunePinDeepLinkOutcome.ignoredNotPairingUri;
    }

    // 1. 锁屏态硬门禁：绝不绕过应用锁遮罩
    if (appLockController.state.isLocked) {
      toastController.show(
        '请先解锁应用后再处理服务器配对链接',
        severity: MaskedToastSeverity.warning,
      );
      return FortunePinDeepLinkOutcome.blockedLocked;
    }

    // 2. 静态格式与 SSRF/HTTPS 校验（零网络发包）
    final ParsedTlsPinPairingCode parsed;
    try {
      parsed = const TlsPinOutOfBandParser().parse(uri.toString());
    } on InvalidTlsPinFormatException catch (e) {
      toastController.show(
        e.message,
        severity: MaskedToastSeverity.danger,
      );
      return FortunePinDeepLinkOutcome.blockedInvalidOrUnsafe;
    }

    final String? resolvedUrl = parsed.resolvedHttpsUrl;
    if (resolvedUrl == null || resolvedUrl.isEmpty) {
      toastController.show(
        '配对链接缺少有效的 HTTPS 服务器地址',
        severity: MaskedToastSeverity.danger,
      );
      return FortunePinDeepLinkOutcome.blockedInvalidOrUnsafe;
    }

    // 3. 已登录态防静默切服门禁
    if (activeScopeCubit.state.snapshot.hasAuthenticatedSession) {
      bool confirmed = false;
      if (confirmSwitchServer != null) {
        confirmed = await confirmSwitchServer(parsed);
      } else if (dialogContext != null && dialogContext.mounted) {
        final String targetLabel = parsed.host ?? resolvedUrl;
        final String tail8 = parsed.readOnlyOob8Suffix;
        final bool? result = await showCupertinoDialog<bool>(
          context: dialogContext,
          builder: (BuildContext ctx) {
            return CupertinoAlertDialog(
              title: Text(
                ctx.t('app.s_a40cbe69'),
              ),
              content: Text(
                ctx.t('app.s_7610f28a', <String, Object?>{'p0': targetLabel, 'p1': tail8}),
              ),
              actions: <Widget>[
                CupertinoDialogAction(
                  onPressed: () => Navigator.of(ctx).pop(false),
                  child: Text(ctx.t('app.s_d94a8eaf')),
                ),
                CupertinoDialogAction(
                  isDestructiveAction: true,
                  onPressed: () => Navigator.of(ctx).pop(true),
                  child: Text(ctx.t('app.s_fc552d74')),
                ),
              ],
            );
          },
        );
        confirmed = result == true;
      }
      if (!confirmed) {
        return FortunePinDeepLinkOutcome.cancelledByUser;
      }
      if (authOnboardingCubit != null) {
        await authOnboardingCubit.beginAddAdditionalAccountFlow();
      }
    }

    if (authOnboardingCubit == null) {
      return FortunePinDeepLinkOutcome.noOnboardingCubit;
    }

    TelemetryCounterAccumulator.recordPairingMethod('DEEP_LINK');
    final bool ok = await authOnboardingCubit.applyPairingDeepLink(
      uri.toString(),
    );
    if (!ok) {
      final String? err = authOnboardingCubit.state.errorMessage;
      if (err != null && err.isNotEmpty) {
        toastController.show(err, severity: MaskedToastSeverity.danger);
      }
      return FortunePinDeepLinkOutcome.blockedInvalidOrUnsafe;
    }
    toastController.show(
      '已完成安全配对并核验证书指纹，请登录账号',
      severity: MaskedToastSeverity.success,
    );
    return FortunePinDeepLinkOutcome.pairedToLogin;
  }
}
