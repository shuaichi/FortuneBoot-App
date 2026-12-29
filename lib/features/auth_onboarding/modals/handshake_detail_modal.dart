import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

/// 专属业务弹窗 `#1 handshake_detail` · 「首次连接安全确认」（`UI-P6A` 去运维黑话果味重塑 + `UI-P10` 内置扫码核验 + 100% 严守 `G-M1-04` 64 位 SHA-256 强比对门禁）：
///
/// 【工程约束 / 防误报】
/// 1. 严禁绕过 256-bit 64 位十六进制 SHA-256 摘要比对直接盲信或仅凭 8 位短码授信！
///    用户扫码、输入或点击「粘贴服务器安全指纹」后，实时经 `TlsPinOutOfBandParser` 强校验完整 64-hex 或 `fortuneboot-pin://` 串，
///    仅当 64 位指纹解析合法且与当前握手探针提取证书摘要完全一致（且配对码 host:port 与当前弹窗一致，防跨服串绑）时才授信连接；
/// 2. 将 `SHA-256(cert.der)`、`2048 位公钥` 与 `openssl s_client` 命令行帮助默认折叠进底部「如何查看服务器指纹 ›」手风琴中，
///    且命令示例动态替换为当前服务器真实 `host:port`，绝不写死 `127.0.0.1:8443`。
class HandshakeDetailModal extends StatefulWidget {
  const HandshakeDetailModal({
    required this.payload,
    super.key,
  });

  final HandshakeDetailModalPayload payload;

  @override
  State<HandshakeDetailModal> createState() => _HandshakeDetailModalState();
}

class _HandshakeDetailModalState extends State<HandshakeDetailModal> {
  late final TextEditingController _pinInputCtrl;
  bool _isSubmittingPin = false;
  bool _isScanningQr = false;
  bool _showQrImageFallbackBtn = false;
  bool _isFlushingOutbox = false;
  bool _showFingerprintHelp = false;
  String? _pinError;
  String? _actionNotice;
  late int _pendingRevocationCount;

  @override
  void initState() {
    super.initState();
    _pinInputCtrl = TextEditingController()..addListener(_onPinInputChanged);
    _pendingRevocationCount = widget.payload.pendingRevocationCount;
  }

  void _onPinInputChanged() {
    if (!mounted) {
      return;
    }
    setState(() {
      _pinError = null;
      _actionNotice = null;
    });
  }

  @override
  void dispose() {
    _pinInputCtrl
      ..removeListener(_onPinInputChanged)
      ..clear()
      ..dispose();
    super.dispose();
  }

  ({String hostPort, String hostOnly, int port}) _resolveDynamicEndpointHostPort() {
    final ServerOriginKey? origin = widget.payload.origin;
    if (origin != null && origin.normalizedHost.trim().isNotEmpty) {
      return (
        hostPort: '${origin.normalizedHost}:${origin.effectivePort}',
        hostOnly: origin.normalizedHost,
        port: origin.effectivePort,
      );
    }
    final String raw = widget.payload.rawEndpointUrl.trim();
    if (raw.isNotEmpty) {
      final Uri? uri = Uri.tryParse(
        raw.contains('://') ? raw : 'https://$raw',
      );
      if (uri != null && uri.host.trim().isNotEmpty) {
        final int port =
            uri.hasPort ? uri.port : (uri.scheme == 'http' ? 80 : 443);
        return (
          hostPort: '${uri.host}:$port',
          hostOnly: uri.host,
          port: port,
        );
      }
    }
    return (
      hostPort: 'your-server.example.com:443',
      hostOnly: 'your-server.example.com',
      port: 443,
    );
  }

  /// 校验配对码中若包含服务器主机/端口，是否与当前安全确认弹窗的目标主机/端口一致（严防跨服串绑）。
  String? _validateSameServerHostOrReturnError(
    BuildContext context,
    ParsedTlsPinPairingCode parsed,
  ) {
    final String? qrHost = parsed.host?.trim().toLowerCase();
    if (qrHost == null || qrHost.isEmpty) {
      return null;
    }
    final ({String hostPort, String hostOnly, int port}) current =
        _resolveDynamicEndpointHostPort();
    if (current.hostOnly == 'your-server.example.com') {
      return null;
    }
    final int qrPort = parsed.port ?? 443;
    final String qrHostPort = '$qrHost:$qrPort';
    final String currentHostPort =
        '${current.hostOnly.toLowerCase()}:${current.port}';
    if (qrHostPort != currentHostPort) {
      return context.t(
        'auth_onboarding.qr_scan_host_mismatch',
        <String, Object?>{
          'p0': qrHostPort,
          'p1': currentHostPort,
        },
      );
    }
    return null;
  }

  ({
    ParsedTlsPinPairingCode? parsed,
    String? liveFormatError,
    bool matchesProbeCert,
  }) _evaluateLivePinState(BuildContext context, String? probeSha256) {
    final String raw = _pinInputCtrl.text.trim();
    if (raw.isEmpty) {
      return (parsed: null, liveFormatError: null, matchesProbeCert: false);
    }
    try {
      final ParsedTlsPinPairingCode parsed =
          const TlsPinOutOfBandParser().parse(raw);
      final String? hostMismatchErr =
          _validateSameServerHostOrReturnError(context, parsed);
      if (hostMismatchErr != null) {
        return (
          parsed: parsed,
          liveFormatError: hostMismatchErr,
          matchesProbeCert: false,
        );
      }
      if (probeSha256 != null &&
          parsed.sha256Fingerprint.toLowerCase() !=
              probeSha256.trim().toLowerCase()) {
        return (
          parsed: parsed,
          liveFormatError: context.t('auth_onboarding.s_39ceb16c'),
          matchesProbeCert: false,
        );
      }
      return (parsed: parsed, liveFormatError: null, matchesProbeCert: true);
    } on InvalidTlsPinFormatException catch (e) {
      return (
        parsed: null,
        liveFormatError: context.trMsg(e.message),
        matchesProbeCert: false,
      );
    }
  }

  Future<void> _handleScanQrPin({bool useImageFallback = false}) async {
    if (_isSubmittingPin || _isScanningQr) {
      return;
    }
    setState(() {
      _isScanningQr = true;
      _pinError = null;
      _actionNotice = null;
    });

    QrScanResult result;
    try {
      if (useImageFallback && widget.payload.onPickQrImageFallback != null) {
        result = await widget.payload.onPickQrImageFallback!();
      } else if (widget.payload.onScanQrCode != null) {
        result = await widget.payload.onScanQrCode!();
      } else {
        result = await const MethodChannelQrScannerAdapter().scanQrFromCamera();
      }
    } on Object catch (e) {
      result = QrScanResult.failed('$e');
    }

    if (!mounted) {
      return;
    }
    setState(() => _isScanningQr = false);

    switch (result.status) {
      case QrScanOutcomeStatus.cancelled:
        return;
      case QrScanOutcomeStatus.unsupportedCameraFallback:
        if (!useImageFallback && widget.payload.onPickQrImageFallback != null) {
          setState(() => _showQrImageFallbackBtn = true);
          await _handleScanQrPin(useImageFallback: true);
          return;
        }
        setState(() {
          _showQrImageFallbackBtn =
              widget.payload.onPickQrImageFallback != null;
          _pinError = context.t('auth_onboarding.qr_scan_camera_unsupported');
        });
        return;
      case QrScanOutcomeStatus.permissionDenied:
        setState(() {
          _showQrImageFallbackBtn =
              widget.payload.onPickQrImageFallback != null;
          _pinError = context.t('auth_onboarding.qr_scan_permission_denied');
        });
        return;
      case QrScanOutcomeStatus.noQrFound:
        setState(() {
          _pinError = context.t('auth_onboarding.qr_scan_no_qr_found');
        });
        return;
      case QrScanOutcomeStatus.failed:
        setState(() {
          _pinError = context.t(
            'auth_onboarding.qr_scan_failed',
            <String, Object?>{'p0': result.errorMessage ?? ''},
          );
        });
        return;
      case QrScanOutcomeStatus.decoded:
        final String scanned = (result.rawValue ?? '').trim();
        if (scanned.isEmpty) {
          return;
        }
        final ParsedTlsPinPairingCode parsed;
        try {
          parsed = const TlsPinOutOfBandParser().parse(scanned);
        } on InvalidTlsPinFormatException catch (e) {
          setState(() => _pinError = context.trMsg(e.message));
          return;
        }

        final String? hostMismatch =
            _validateSameServerHostOrReturnError(context, parsed);
        if (hostMismatch != null) {
          setState(() => _pinError = hostMismatch);
          return;
        }

        _pinInputCtrl.text = scanned;
        _pinInputCtrl.selection =
            TextSelection.collapsed(offset: scanned.length);

        final String? probeSha256 =
            widget.payload.stage0Probe?.sha256Fingerprint ??
                widget.payload.pinnedSha256Fingerprint;
        if (probeSha256 != null &&
            parsed.sha256Fingerprint.toLowerCase() !=
                probeSha256.trim().toLowerCase()) {
          setState(() {
            _pinError = context.t('auth_onboarding.s_3990ad75');
          });
          return;
        }

        await _handleCommitPin();
    }
  }

  Future<void> _handlePasteFromClipboard() async {
    final ClipboardData? clip = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted) {
      return;
    }
    final String pasted = (clip?.text ?? '').trim();
    if (pasted.isEmpty) {
      setState(() {
        _pinError = context.t('auth_onboarding.s_9ae07bed');
      });
      return;
    }
    _pinInputCtrl.text = pasted;
    _pinInputCtrl.selection = TextSelection.collapsed(offset: pasted.length);
  }

  Future<void> _handleCommitPin() async {
    final String rawInput = _pinInputCtrl.text.trim();
    setState(() {
      _pinError = null;
      _actionNotice = null;
    });

    // 前置执行 TlsPinOutOfBandParser 强校验（100% 硬拒 8 位短码独立授信！）
    final ParsedTlsPinPairingCode parsed;
    try {
      parsed = const TlsPinOutOfBandParser().parse(rawInput);
    } on InvalidTlsPinFormatException catch (e) {
      setState(() => _pinError = context.trMsg(e.message));
      return;
    }

    final String? hostMismatch =
        _validateSameServerHostOrReturnError(context, parsed);
    if (hostMismatch != null) {
      setState(() => _pinError = hostMismatch);
      return;
    }

    final String? probeSha256 = widget.payload.stage0Probe?.sha256Fingerprint ??
        widget.payload.pinnedSha256Fingerprint;
    if (probeSha256 != null &&
        parsed.sha256Fingerprint.toLowerCase() !=
            probeSha256.trim().toLowerCase()) {
      setState(() {
        _pinError = context.t('auth_onboarding.s_3990ad75');
      });
      return;
    }

    final Future<void> Function(String)? callback =
        widget.payload.onCommit64HexPin;
    if (callback == null) {
      setState(() {
        _actionNotice = context.t('auth_onboarding.s_cdbd5b7e');
      });
      return;
    }

    setState(() => _isSubmittingPin = true);
    try {
      await callback(rawInput);
      if (mounted) {
        setState(() {
          _isSubmittingPin = false;
          _actionNotice = context.t('auth_onboarding.s_486252fb');
        });
      }
    } on InvalidTlsPinFormatException catch (e) {
      if (mounted) {
        setState(() {
          _isSubmittingPin = false;
          _pinError = context.trMsg(e.message);
        });
      }
    } on TlsPinMismatchException {
      if (mounted) {
        setState(() {
          _isSubmittingPin = false;
          _pinError = context.t('auth_onboarding.s_3990ad75');
        });
      }
    } on Object catch (e) {
      if (mounted) {
        setState(() {
          _isSubmittingPin = false;
          _pinError = context.t(
            'auth_onboarding.s_44de4912',
            <String, Object?>{'p0': e},
          );
        });
      }
    }
  }

  Future<void> _handleFlushOutbox() async {
    final Future<int> Function()? flushFn =
        widget.payload.onFlushRevocationOutbox;
    if (flushFn == null || _isFlushingOutbox) {
      return;
    }
    setState(() => _isFlushingOutbox = true);
    try {
      final int remaining = await flushFn();
      if (mounted) {
        setState(() {
          _isFlushingOutbox = false;
          _pendingRevocationCount = remaining;
          _actionNotice = remaining == 0
              ? context.t('auth_onboarding.s_d79a35c0')
              : context.t(
                  'auth_onboarding.s_adccccd0',
                  <String, Object?>{'p0': remaining},
                );
        });
      }
    } on Object catch (e) {
      if (mounted) {
        setState(() {
          _isFlushingOutbox = false;
          _pinError = context.t(
            'auth_onboarding.s_33f3666e',
            <String, Object?>{'p0': e},
          );
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    const HigTextStyles textStyles = HigTextStyles();
    final HandshakeDetailModalPayload p = widget.payload;

    final String? effectiveSha256 =
        p.stage0Probe?.sha256Fingerprint ?? p.pinnedSha256Fingerprint;
    final String? serverOob8Suffix = effectiveSha256 == null
        ? null
        : const Sha256Fingerprint().extractReadOnlyOob8Suffix(effectiveSha256);

    final ({
      ParsedTlsPinPairingCode? parsed,
      String? liveFormatError,
      bool matchesProbeCert,
    }) livePin = _evaluateLivePinState(context, effectiveSha256);

    final String? inputOob8Suffix = livePin.parsed == null
        ? null
        : const Sha256Fingerprint().extractReadOnlyOob8Suffix(
            livePin.parsed!.sha256Fingerprint,
          );
    final bool canTrustAndConnect = !_isSubmittingPin &&
        !_isScanningQr &&
        livePin.parsed != null &&
        livePin.matchesProbeCert;
    final String? displayError = _pinError ?? livePin.liveFormatError;

    final ({String hostPort, String hostOnly, int port}) dynamicHost =
        _resolveDynamicEndpointHostPort();
    final SemanticColorCard guardCard =
        p.guardPassed ? semantic.systemSuccessTeal : semantic.dangerCrimson;

    return Column(
      key: const ValueKey<String>('modal_handshake_detail_root'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // 1. 通俗人话安全说明与服务器地址概览
        DecoratedBox(
          decoration: BoxDecoration(
            color: p.guardPassed
                ? semantic.focusBlue.tintSurface
                : guardCard.tintSurface,
            borderRadius: BorderRadius.circular(16.0),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Icon(
                      p.guardPassed
                          ? Icons.verified_user_rounded
                          : Icons.gpp_bad_outlined,
                      size: 18.0,
                      color: p.guardPassed
                          ? semantic.focusBlue.foreground
                          : guardCard.foreground,
                    ),
                    const SizedBox(width: 8.0),
                    Expanded(
                      child: BalancedCjkLabel(
                        p.guardPassed
                            ? context.t('auth_onboarding.s_0055425a')
                            : context.t('auth_onboarding.s_e3003d09'),
                        style: TextStyle(
                          fontSize: 14.0,
                          fontWeight: FontWeight.w700,
                          color: p.guardPassed
                              ? semantic.focusBlue.foreground
                              : guardCard.foreground,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6.0),
                Text(
                  context.t('auth_onboarding.s_2529bd10'),
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.4,
                    color: surfaces.primaryInk,
                  ),
                ),
                const SizedBox(height: 6.0),
                Text(
                  context.t(
                    'auth_onboarding.s_01dfb7ec',
                    <String, Object?>{
                      'p0': p.rawEndpointUrl.isEmpty
                          ? dynamicHost.hostPort
                          : p.rawEndpointUrl,
                      'p1': p.apiPrefix.isEmpty ? '' : '（前缀 ${p.apiPrefix}）',
                      'p2': p.apiPrefix.isEmpty
                          ? ''
                          : ' (prefix ${p.apiPrefix})',
                    },
                  ),
                  style: TextStyle(
                    fontSize: 12.0,
                    color: surfaces.secondaryInk,
                  ),
                ),
                if (serverOob8Suffix != null) ...<Widget>[
                  const SizedBox(height: 4.0),
                  Text(
                    context.t(
                      'auth_onboarding.s_b78fef51',
                      <String, Object?>{'p0': serverOob8Suffix},
                    ),
                    key: const ValueKey<String>('handshake_detail_oob8_text'),
                    style: TextStyle(
                      fontSize: 12.0,
                      fontWeight: FontWeight.w600,
                      color: semantic.focusBlue.foreground,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12.0),

        // 2. 【UI-P10 入口 B】醒目主色高亮「扫码核验安全指纹」按钮 + 「粘贴服务器安全指纹」按钮 + 无框分组输入框
        HigButton(
          key: const ValueKey<String>('handshake_scan_qr_pin_btn'),
          label: context.t('auth_onboarding.qr_scan_verify_pin_btn'),
          leadingIcon: Icons.qr_code_scanner_rounded,
          expandFullWidth: true,
          onPressed: (_isSubmittingPin || _isScanningQr)
              ? null
              : () => _handleScanQrPin(),
        ),
        if (_showQrImageFallbackBtn &&
            widget.payload.onPickQrImageFallback != null) ...<Widget>[
          const SizedBox(height: 8.0),
          HigButton(
            key: const ValueKey<String>('handshake_pick_qr_image_btn'),
            label: context.t('auth_onboarding.qr_scan_pick_image_fallback_btn'),
            leadingIcon: Icons.photo_library_outlined,
            variant: HigButtonVariant.secondary,
            expandFullWidth: true,
            onPressed: (_isSubmittingPin || _isScanningQr)
                ? null
                : () => _handleScanQrPin(useImageFallback: true),
          ),
        ],
        const SizedBox(height: 8.0),
        HigButton(
          key: const ValueKey<String>('handshake_paste_clipboard_pin_btn'),
          label: context.t('auth_onboarding.s_87cf0b92'),
          variant: HigButtonVariant.secondary,
          expandFullWidth: true,
          onPressed: (_isSubmittingPin || _isScanningQr)
              ? null
              : _handlePasteFromClipboard,
        ),
        const SizedBox(height: 10.0),
        HigGroupedSectionCard(
          backgroundColor: surfaces.insetSurface,
          squircleRadius: 20.0,
          child: HigCupertinoTextFieldRow(
            textFieldKey: const ValueKey<String>('handshake_pin_input_field'),
            controller: _pinInputCtrl,
            label: context.t('auth_onboarding.s_beda2e85'),
            hintText: context.t('auth_onboarding.s_352309c9'),
            autocorrect: false,
            enableSuggestions: false,
            enabled: !_isSubmittingPin && !_isScanningQr,
          ),
        ),
        if (inputOob8Suffix != null && livePin.matchesProbeCert) ...<Widget>[
          const SizedBox(height: 8.0),
          DecoratedBox(
            key: const ValueKey<String>('handshake_pin_verified_preview_box'),
            decoration: BoxDecoration(
              color: semantic.systemSuccessTeal.tintSurface,
              borderRadius: BorderRadius.circular(12.0),
            ),
            child: Padding(
              padding: const EdgeInsets.all(10.0),
              child: Text(
                context.t(
                  'auth_onboarding.s_aaa6571f',
                  <String, Object?>{'p0': inputOob8Suffix},
                ),
                style: TextStyle(
                  fontSize: 12.0,
                  fontWeight: FontWeight.w600,
                  color: semantic.systemSuccessTeal.foreground,
                ),
              ),
            ),
          ),
        ],
        if (displayError != null) ...<Widget>[
          const SizedBox(height: 8.0),
          DecoratedBox(
            key: const ValueKey<String>('handshake_pin_error_banner'),
            decoration: BoxDecoration(
              color: semantic.dangerCrimson.tintSurface,
              borderRadius: BorderRadius.circular(12.0),
            ),
            child: Padding(
              padding: const EdgeInsets.all(10.0),
              child: Text(
                displayError,
                style: TextStyle(
                  fontSize: 12.0,
                  fontWeight: FontWeight.w600,
                  color: semantic.dangerCrimson.foreground,
                ),
              ),
            ),
          ),
        ],
        if (_actionNotice != null) ...<Widget>[
          const SizedBox(height: 8.0),
          DecoratedBox(
            decoration: BoxDecoration(
              color: semantic.systemSuccessTeal.tintSurface,
              borderRadius: BorderRadius.circular(12.0),
            ),
            child: Padding(
              padding: const EdgeInsets.all(10.0),
              child: Text(
                _actionNotice!,
                style: TextStyle(
                  fontSize: 12.0,
                  fontWeight: FontWeight.w600,
                  color: semantic.systemSuccessTeal.foreground,
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 12.0),
        HigButton(
          key: const ValueKey<String>('handshake_commit_pin_btn'),
          label: _isSubmittingPin
              ? context.t('auth_onboarding.s_7d787a20')
              : context.t('auth_onboarding.s_6cb085a7'),
          isBlindHighFrequency: true,
          expandFullWidth: true,
          onPressed: canTrustAndConnect ? _handleCommitPin : null,
        ),

        if (_pendingRevocationCount > 0) ...<Widget>[
          const SizedBox(height: 12.0),
          DecoratedBox(
            key: const ValueKey<String>('handshake_revocation_outbox_card'),
            decoration: BoxDecoration(
              color: semantic.pendingAmber.tintSurface,
              borderRadius: BorderRadius.circular(14.0),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  BalancedCjkLabel(
                    context.t(
                      'auth_onboarding.s_a3cd4851',
                      <String, Object?>{'p0': _pendingRevocationCount},
                    ),
                    style: textStyles.bodyPrimary(
                      color: semantic.pendingAmber.foreground,
                    ),
                  ),
                  if (p.onFlushRevocationOutbox != null) ...<Widget>[
                    const SizedBox(height: 8.0),
                    HigButton(
                      key: const ValueKey<String>('handshake_flush_outbox_btn'),
                      label: _isFlushingOutbox
                          ? context.t('auth_onboarding.s_85bd9488')
                          : context.t('auth_onboarding.s_bcfda337'),
                      variant: HigButtonVariant.secondary,
                      onPressed: _isFlushingOutbox ? null : _handleFlushOutbox,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],

        const SizedBox(height: 12.0),

        // 3. 默认折叠的「如何查看服务器指纹 ›」技术详情与动态 host:port 命令帮助
        HigGroupedSectionCard(
          backgroundColor: surfaces.insetSurface,
          squircleRadius: 20.0,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              HigCupertinoPressableRow(
                rowKey: const ValueKey<String>(
                  'handshake_toggle_fingerprint_help_btn',
                ),
                semanticsLabel: context.t('auth_onboarding.s_b02ac1c9'),
                onTap: () => setState(
                  () => _showFingerprintHelp = !_showFingerprintHelp,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14.0,
                    vertical: 12.0,
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        Icons.help_outline_rounded,
                        size: 17.0,
                        color: surfaces.secondaryInk,
                      ),
                      const SizedBox(width: 8.0),
                      Expanded(
                        child: BalancedCjkLabel(
                          context.t('auth_onboarding.s_264bc537'),
                          style: TextStyle(
                            fontSize: 13.0,
                            fontWeight: FontWeight.w600,
                            color: surfaces.secondaryInk,
                          ),
                        ),
                      ),
                      HigCupertinoChevron(expanded: _showFingerprintHelp),
                    ],
                  ),
                ),
              ),
              if (_showFingerprintHelp) ...<Widget>[
                const HigInsetHairline(
                  indent: HigCupertinoMetrics.plainRowHairlineIndent,
                ),
                Padding(
                  padding: const EdgeInsets.all(14.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Text(
                        context.t('auth_onboarding.s_f33c38f5'),
                        style: TextStyle(
                          fontSize: 12.0,
                          height: 1.38,
                          color: surfaces.primaryInk,
                        ),
                      ),
                      const SizedBox(height: 8.0),
                      Text(
                        context.t('auth_onboarding.s_2f3168dc'),
                        style: TextStyle(
                          fontSize: 12.0,
                          color: surfaces.secondaryInk,
                        ),
                      ),
                      const SizedBox(height: 4.0),
                      SelectableText(
                        'openssl s_client -connect ${dynamicHost.hostPort} -servername ${dynamicHost.hostOnly} </dev/null 2>/dev/null | openssl x509 -outform DER | openssl dgst -sha256',
                        key: const ValueKey<String>(
                          'handshake_dynamic_openssl_cmd_text',
                        ),
                        style: TextStyle(
                          fontSize: 11.5,
                          color: surfaces.mutedInk,
                        ),
                      ),
                      const SizedBox(height: 8.0),
                      Text(
                        effectiveSha256 != null
                            ? context.t(
                                'auth_onboarding.s_69aa9651',
                                <String, Object?>{'p0': effectiveSha256},
                              )
                            : context.t('auth_onboarding.s_14c9ec46'),
                        key: const ValueKey<String>(
                          'handshake_detail_sha256_text',
                        ),
                        style: TextStyle(
                          fontSize: 11.5,
                          color: surfaces.secondaryInk,
                        ),
                      ),
                      const SizedBox(height: 8.0),
                      _ProbeStepRow(
                        endpointLabel: context.t('auth_onboarding.s_2c0f86ad'),
                        status: p.apiVersionProbeStatus,
                        detail: p.stage1Snapshot == null
                            ? context.t('auth_onboarding.s_d2bf263a')
                            : 'v${p.stage1Snapshot!.apiVersion}',
                        semantic: semantic,
                        surfaces: surfaces,
                      ),
                      const SizedBox(height: 6.0),
                      _ProbeStepRow(
                        endpointLabel: context.t('auth_onboarding.s_7097c056'),
                        status: p.configProbeStatus,
                        detail: p.stage1Snapshot == null
                            ? context.t('auth_onboarding.s_d2bf263a')
                            : context.t(
                                'auth_onboarding.s_49012fcb',
                                <String, Object?>{
                                  'p0': p.stage1Snapshot!.isCaptchaOn
                                      ? '开启'
                                      : '关闭',
                                  'p1': p.stage1Snapshot!.serverTimezone,
                                  'p2': p.stage1Snapshot!.isCaptchaOn
                                      ? 'On'
                                      : 'Off',
                                },
                              ),
                        semantic: semantic,
                        surfaces: surfaces,
                      ),
                      const SizedBox(height: 6.0),
                      _ProbeStepRow(
                        endpointLabel: context.t('auth_onboarding.s_4e51b3c1'),
                        status: p.rsaKeyProbeStatus,
                        detail: (p.stage1Snapshot?.rsaPublicKeyBase64
                                    .isNotEmpty ??
                                false)
                            ? context.t('auth_onboarding.s_6a58ac8d')
                            : context.t('auth_onboarding.s_d2bf263a'),
                        semantic: semantic,
                        surfaces: surfaces,
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _ProbeStepRow extends StatelessWidget {
  const _ProbeStepRow({
    required this.endpointLabel,
    required this.status,
    required this.detail,
    required this.semantic,
    required this.surfaces,
  });

  final String endpointLabel;
  final HandshakeProbeStepStatus status;
  final String detail;
  final FortuneSemanticTheme semantic;
  final FortuneSurfacePalette surfaces;

  @override
  Widget build(BuildContext context) {
    final (String badgeText, Color fg, Color bg) = switch (status) {
      HandshakeProbeStepStatus.idle => (
          context.t('auth_onboarding.s_5866cc0d'),
          surfaces.mutedInk,
          surfaces.cardPrimary,
        ),
      HandshakeProbeStepStatus.running => (
          context.t('auth_onboarding.s_055708c3'),
          semantic.focusBlue.foreground,
          semantic.focusBlue.tintSurface,
        ),
      HandshakeProbeStepStatus.succeeded => (
          context.t('auth_onboarding.s_918f0572'),
          semantic.systemSuccessTeal.foreground,
          semantic.systemSuccessTeal.tintSurface,
        ),
      HandshakeProbeStepStatus.failed => (
          context.t('auth_onboarding.s_1dad4921'),
          semantic.dangerCrimson.foreground,
          semantic.dangerCrimson.tintSurface,
        ),
    };

    return DecoratedBox(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10.0),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 8.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              '$endpointLabel · [$badgeText]',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: fg,
              ),
            ),
            const SizedBox(height: 2.0),
            Text(
              detail,
              style: TextStyle(
                fontSize: 11.0,
                color: surfaces.secondaryInk,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
