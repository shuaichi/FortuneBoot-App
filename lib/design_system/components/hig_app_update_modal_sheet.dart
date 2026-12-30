import 'dart:async';

import 'package:flutter/material.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/components/hig_adaptive_modal.dart';
import 'package:fortuneboot/design_system/components/hig_cupertino_grouped.dart';
import 'package:fortuneboot/design_system/layout/posture_metrics.dart';
import 'package:fortuneboot/design_system/theme/fortune_semantic_theme.dart';
import 'package:fortuneboot/design_system/typography/balanced_cjk_label.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

/// Apple HIG 应用内版本更新面板（`UI-P12` · 承载双源更新摘要、Android 流式下载进度与 SHA-256 校验安装、iOS 直跳 App Store 及强制更新锁定）。
class HigAppUpdateModalSheet extends StatelessWidget {
  const HigAppUpdateModalSheet({
    required this.posture,
    required this.controller,
    super.key,
  });

  final PostureMetrics posture;
  final AppUpdateController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext ctx, Widget? _) {
        final AppReleaseManifest? manifest = controller.manifest;
        if (!controller.isModalVisible || manifest == null) {
          return const SizedBox.shrink();
        }
        final bool forceUpdate = controller.isForceUpdate;
        final String sheetTitle = forceUpdate
            ? ctx.t('app.updater_sheet_force_title')
            : ctx.t('app.updater_sheet_title');

        return HigAdaptiveModal(
          key: const ValueKey<String>('hig_app_update_modal_sheet'),
          posture: posture,
          title: sheetTitle,
          dismissible: !forceUpdate,
          wideDialogMaxWidth: 420.0,
          onClose: () {
            unawaited(controller.closeUpdateModal());
          },
          child: HigAppUpdateModalBody(controller: controller),
        );
      },
    );
  }
}

/// 应用内版本更新面板内容主体（可独立挂载于单测或内嵌于 `HigAdaptiveModal`）。
class HigAppUpdateModalBody extends StatelessWidget {
  const HigAppUpdateModalBody({
    required this.controller,
    super.key,
  });

  final AppUpdateController controller;

  static String formatMegabytes(int bytes) {
    if (bytes <= 0) {
      return '0.0 MB';
    }
    final double mb = bytes / (1024.0 * 1024.0);
    if (mb < 0.1) {
      final double kb = bytes / 1024.0;
      return '${kb.toStringAsFixed(1)} KB';
    }
    return '${mb.toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext ctx, Widget? _) {
        final AppReleaseManifest? manifest = controller.manifest;
        if (manifest == null) {
          return const SizedBox.shrink();
        }
        final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(ctx);
        final FortuneSurfacePalette surfaces = semantic.surfaces;
        final String langCode = Localizations.localeOf(ctx).languageCode;
        final String releaseNotes = manifest.releaseNotesForLocale(langCode);
        final int? packageBytes = controller.totalBytes;
        final bool forceUpdate = controller.isForceUpdate;
        final String? minReqVersion = manifest.minRequiredVersion;
        final AppUpdateDownloadPhase phase = controller.downloadPhase;
        final bool isBusyDownload =
            phase == AppUpdateDownloadPhase.downloading ||
            phase == AppUpdateDownloadPhase.verifyingSha256;

        final String sourceLabel =
            manifest.source == AppUpdateSourceKind.officialJson
                ? ctx.t('app.updater_source_official')
                : ctx.t('app.updater_source_github');

        return Column(
          key: const ValueKey<String>('hig_app_update_modal_body'),
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            // 1. 版本号对比、发布时间与包大小概览卡
            HigGroupedSectionCard(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        HigSquircleIconBadge(
                          icon: forceUpdate
                              ? Icons.security_update_warning_rounded
                              : Icons.system_update_rounded,
                          tone: forceUpdate
                              ? HigBadgeTone.pendingAmber
                              : HigBadgeTone.focusBlue,
                        ),
                        const SizedBox(width: 12.0),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                ctx.t(
                                  'app.updater_version_transition',
                                  <String, Object?>{
                                    'current': controller.localVersion,
                                    'latest': manifest.latestVersion,
                                  },
                                ),
                                key: const ValueKey<String>(
                                  'hig_app_update_version_transition',
                                ),
                                style: TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: const <FontFeature>[
                                    FontFeature.tabularFigures(),
                                  ],
                                  color: surfaces.primaryInk,
                                ),
                              ),
                              const SizedBox(height: 4.0),
                              DecoratedBox(
                                decoration: BoxDecoration(
                                  color: semantic.focusBlue.tintSurface,
                                  borderRadius: BorderRadius.circular(8.0),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8.0,
                                    vertical: 2.0,
                                  ),
                                  child: Text(
                                    sourceLabel,
                                    key: const ValueKey<String>(
                                      'hig_app_update_source_badge',
                                    ),
                                    style: TextStyle(
                                      fontSize: 11.0,
                                      fontWeight: FontWeight.w600,
                                      color: semantic.focusBlue.foreground,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (manifest.releaseDate.isNotEmpty ||
                        (packageBytes != null && packageBytes > 0)) ...<Widget>[
                      const SizedBox(height: 12.0),
                      Wrap(
                        spacing: 12.0,
                        runSpacing: 4.0,
                        children: <Widget>[
                          if (manifest.releaseDate.isNotEmpty)
                            Text(
                              ctx.t(
                                'app.updater_meta_release_date',
                                <String, Object?>{'date': manifest.releaseDate},
                              ),
                              key: const ValueKey<String>(
                                'hig_app_update_release_date_text',
                              ),
                              style: TextStyle(
                                fontSize: 12.0,
                                fontFeatures: const <FontFeature>[
                                  FontFeature.tabularFigures(),
                                ],
                                color: surfaces.secondaryInk,
                              ),
                            ),
                          if (packageBytes != null && packageBytes > 0)
                            Text(
                              ctx.t(
                                'app.updater_meta_package_size',
                                <String, Object?>{
                                  'size': formatMegabytes(packageBytes),
                                },
                              ),
                              key: const ValueKey<String>(
                                'hig_app_update_package_size_text',
                              ),
                              style: TextStyle(
                                fontSize: 12.0,
                                fontFeatures: const <FontFeature>[
                                  FontFeature.tabularFigures(),
                                ],
                                color: surfaces.secondaryInk,
                              ),
                            ),
                        ],
                      ),
                    ],
                    if (forceUpdate && minReqVersion != null) ...<Widget>[
                      const SizedBox(height: 12.0),
                      DecoratedBox(
                        key: const ValueKey<String>(
                          'hig_app_update_force_banner',
                        ),
                        decoration: BoxDecoration(
                          color: semantic.pendingAmber.tintSurface,
                          borderRadius: BorderRadius.circular(12.0),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(10.0),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Icon(
                                Icons.shield_rounded,
                                size: 16.0,
                                color: semantic.pendingAmber.foreground,
                              ),
                              const SizedBox(width: 8.0),
                              Expanded(
                                child: Text(
                                  ctx.t(
                                    'app.updater_force_banner',
                                    <String, Object?>{
                                      'minVersion': minReqVersion,
                                    },
                                  ),
                                  style: TextStyle(
                                    fontSize: 12.0,
                                    height: 1.38,
                                    fontWeight: FontWeight.w600,
                                    color: semantic.pendingAmber.foreground,
                                  ),
                                ),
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

            // 2. 更新日志正文卡
            HigGroupedSectionHeader(ctx.t('app.updater_notes_header')),
            HigGroupedSectionCard(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  releaseNotes.isEmpty
                      ? ctx.t('app.updater_notes_empty')
                      : releaseNotes,
                  key: const ValueKey<String>('hig_app_update_release_notes'),
                  style: TextStyle(
                    fontSize: 13.0,
                    height: 1.48,
                    color: surfaces.primaryInk,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 14.0),

            // 3. 错误告警条（如 SHA-256 防篡改拦截、网络异常、非 HTTPS 链接阻断）
            if (controller.failureKind != null) ...<Widget>[
              DecoratedBox(
                key: const ValueKey<String>('hig_app_update_error_banner'),
                decoration: BoxDecoration(
                  color: semantic.dangerCrimson.tintSurface,
                  borderRadius: BorderRadius.circular(14.0),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Icon(
                        Icons.error_outline_rounded,
                        size: 18.0,
                        color: semantic.dangerCrimson.foreground,
                      ),
                      const SizedBox(width: 8.0),
                      Expanded(
                        child: Text(
                          _localizedFailureMessage(
                            ctx,
                            controller.failureKind!,
                          ),
                          style: TextStyle(
                            fontSize: 12.5,
                            height: 1.38,
                            fontWeight: FontWeight.w600,
                            color: semantic.dangerCrimson.foreground,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12.0),
            ],

            // 4. 平台专属升级闭环交互区（Android 流式下载校验安装 / iOS App Store / 鸿蒙与桌面端官方下载页）
            _buildPlatformPrimarySection(
              context: ctx,
              manifest: manifest,
              semantic: semantic,
              surfaces: surfaces,
            ),

            // 5. 非强制更新辅助操作（「稍后再说」24h 静默 & 「跳过此版本」）
            if (!forceUpdate && !isBusyDownload) ...<Widget>[
              const SizedBox(height: 10.0),
              HigGroupedSectionCard(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    HigCupertinoPressableRow(
                      rowKey: const ValueKey<String>(
                        'hig_app_update_snooze_btn',
                      ),
                      minHeight: 46.0,
                      semanticsLabel: ctx.t('app.updater_cta_snooze_later'),
                      onTap: () {
                        unawaited(controller.snoozeFor24Hours());
                      },
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14.0,
                            vertical: 10.0,
                          ),
                          child: BalancedCjkLabel(
                            ctx.t('app.updater_cta_snooze_later'),
                            style: TextStyle(
                              fontSize: 14.0,
                              fontWeight: FontWeight.w600,
                              color: surfaces.primaryInk,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const HigInsetHairline(indent: 16.0),
                    HigCupertinoPressableRow(
                      rowKey: const ValueKey<String>(
                        'hig_app_update_skip_btn',
                      ),
                      minHeight: 46.0,
                      semanticsLabel: ctx.t('app.updater_cta_skip_version'),
                      onTap: () {
                        unawaited(controller.skipAvailableVersion());
                      },
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14.0,
                            vertical: 10.0,
                          ),
                          child: BalancedCjkLabel(
                            ctx.t('app.updater_cta_skip_version'),
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w500,
                              color: surfaces.mutedInk,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _buildPlatformPrimarySection({
    required BuildContext context,
    required AppReleaseManifest manifest,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    final bool hasAndroidDirectApk = controller.isAndroidPlatform &&
        manifest.androidApkUrl != null &&
        manifest.androidApkUrl!.trim().isNotEmpty;

    if (hasAndroidDirectApk) {
      return _buildAndroidInAppDownloadSection(
        context: context,
        semantic: semantic,
        surfaces: surfaces,
      );
    }

    if (controller.isIosPlatform) {
      return _buildPrimaryFilledActionButton(
        key: const ValueKey<String>('hig_app_update_primary_cta_btn'),
        icon: Icons.open_in_new_rounded,
        label: context.t('app.updater_cta_ios_store'),
        semantic: semantic,
        onTap: () {
          unawaited(controller.launchIosAppStoreOrFallback());
        },
      );
    }

    return _buildPrimaryFilledActionButton(
      key: const ValueKey<String>('hig_app_update_primary_cta_btn'),
      icon: Icons.language_rounded,
      label: context.t('app.updater_cta_web_download'),
      semantic: semantic,
      onTap: () {
        unawaited(controller.launchOfficialWebsiteDownload());
      },
    );
  }

  Widget _buildAndroidInAppDownloadSection({
    required BuildContext context,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    final AppUpdateDownloadPhase phase = controller.downloadPhase;

    if (phase == AppUpdateDownloadPhase.downloading ||
        phase == AppUpdateDownloadPhase.verifyingSha256) {
      final double? progress = controller.downloadProgress;
      final int? total = controller.totalBytes;
      final String downloadedText = formatMegabytes(controller.downloadedBytes);
      final String statusLabel;
      if (phase == AppUpdateDownloadPhase.verifyingSha256) {
        statusLabel = context.t('app.updater_progress_verifying');
      } else if (progress != null && total != null && total > 0) {
        final int percent = (progress * 100.0).round().clamp(0, 100);
        statusLabel = context.t(
          'app.updater_progress_downloading_known',
          <String, Object?>{
            'percent': '$percent',
            'downloaded': downloadedText,
            'total': formatMegabytes(total),
          },
        );
      } else {
        statusLabel = context.t(
          'app.updater_progress_downloading_unknown',
          <String, Object?>{'downloaded': downloadedText},
        );
      }

      return HigGroupedSectionCard(
        key: const ValueKey<String>('hig_app_update_progress_card'),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              ClipRRect(
                borderRadius: const BorderRadius.all(Radius.circular(6.0)),
                child: LinearProgressIndicator(
                  key: const ValueKey<String>('hig_app_update_progress_bar'),
                  value: phase == AppUpdateDownloadPhase.verifyingSha256
                      ? null
                      : progress,
                  minHeight: 8.0,
                  backgroundColor: surfaces.insetSurface,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    semantic.focusBlue.foreground,
                  ),
                ),
              ),
              const SizedBox(height: 10.0),
              Text(
                statusLabel,
                key: const ValueKey<String>('hig_app_update_progress_label'),
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  fontFeatures: const <FontFeature>[
                    FontFeature.tabularFigures(),
                  ],
                  color: surfaces.primaryInk,
                ),
              ),
              if (phase == AppUpdateDownloadPhase.downloading) ...<Widget>[
                const SizedBox(height: 12.0),
                HigCupertinoPressableRow(
                  rowKey: const ValueKey<String>(
                    'hig_app_update_cancel_download_btn',
                  ),
                  restingColor: semantic.dangerCrimson.tintSurface,
                  borderRadius: BorderRadius.circular(13.0),
                  semanticsLabel: context.t('app.updater_cta_cancel_download'),
                  onTap: () {
                    unawaited(controller.cancelDownload());
                  },
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12.0,
                        vertical: 10.0,
                      ),
                      child: BalancedCjkLabel(
                        context.t('app.updater_cta_cancel_download'),
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: semantic.dangerCrimson.foreground,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }

    if (phase == AppUpdateDownloadPhase.readyToInstall) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          DecoratedBox(
            key: const ValueKey<String>('hig_app_update_verified_banner'),
            decoration: BoxDecoration(
              color: semantic.systemSuccessTeal.tintSurface,
              borderRadius: BorderRadius.circular(14.0),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(
                    Icons.verified_rounded,
                    size: 18.0,
                    color: semantic.systemSuccessTeal.foreground,
                  ),
                  const SizedBox(width: 8.0),
                  Expanded(
                    child: Text(
                      context.t('app.updater_ready_verified_hint'),
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.38,
                        fontWeight: FontWeight.w600,
                        color: semantic.systemSuccessTeal.foreground,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12.0),
          _buildPrimaryFilledActionButton(
            key: const ValueKey<String>('hig_app_update_reinstall_btn'),
            icon: Icons.install_mobile_rounded,
            label: context.t('app.updater_cta_android_reinstall'),
            semantic: semantic,
            onTap: () {
              unawaited(controller.relaunchAndroidInstall());
            },
          ),
        ],
      );
    }

    final String buttonLabel = phase == AppUpdateDownloadPhase.failed
        ? context.t('app.updater_cta_android_retry')
        : context.t('app.updater_cta_android_download');

    return _buildPrimaryFilledActionButton(
      key: const ValueKey<String>('hig_app_update_primary_cta_btn'),
      icon: Icons.download_rounded,
      label: buttonLabel,
      semantic: semantic,
      onTap: () {
        unawaited(controller.startAndroidDownloadAndInstall());
      },
    );
  }

  Widget _buildPrimaryFilledActionButton({
    required Key key,
    required IconData icon,
    required String label,
    required FortuneSemanticTheme semantic,
    required VoidCallback onTap,
  }) {
    final Color onSolid = semantic.focusBlue.onSolidForeground;
    return HigCupertinoPressableRow(
      rowKey: key,
      minHeight: 50.0,
      restingColor: semantic.focusBlue.solidFill,
      borderRadius: BorderRadius.circular(15.0),
      semanticsLabel: label,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                icon,
                size: 18.0,
                color: onSolid,
              ),
              const SizedBox(width: 8.0),
              Flexible(
                child: BalancedCjkLabel(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15.0,
                    fontWeight: FontWeight.w700,
                    color: onSolid,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _localizedFailureMessage(
    BuildContext context,
    AppUpdateFailureKind kind,
  ) {
    return switch (kind) {
      AppUpdateFailureKind.sha256Mismatch =>
        context.t('app.updater_err_sha256_mismatch'),
      AppUpdateFailureKind.insecureEndpointBlocked =>
        context.t('app.updater_err_insecure_url'),
      AppUpdateFailureKind.installLaunchFailed =>
        context.t('app.updater_err_install_launch'),
      AppUpdateFailureKind.externalStoreLaunchFailed =>
        context.t('app.updater_err_store_launch'),
      AppUpdateFailureKind.checkNetworkFailed =>
        context.t('app.updater_check_failed_toast'),
      AppUpdateFailureKind.missingAndroidApkUrl ||
      AppUpdateFailureKind.downloadIoFailed =>
        context.t('app.updater_err_download_failed'),
    };
  }
}
