import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

/// 专属业务弹窗 `#1 handshake_detail` · 「首次连接安全确认」（`UI-P6A` 去运维黑话果味重塑 + 100% 严守 `G-M1-04` 64 位 SHA-256 强比对门禁）：
///
/// 【工程约束 / 防误报】
/// 1. 严禁绕过 256-bit 64 位十六进制 SHA-256 摘要比对直接盲信或仅凭 8 位短码授信！
///    用户输入或点击「粘贴服务器安全指纹」后，实时经 `TlsPinOutOfBandParser` 强校验完整 64-hex 或 `fortuneboot-pin://` 串，
///    仅当 64 位指纹解析合法且与当前握手探针提取证书摘要完全一致（或离线预置钉扎态）时才点亮「信任并连接」；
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

  ({String hostPort, String hostOnly}) _resolveDynamicEndpointHostPort() {
    final ServerOriginKey? origin = widget.payload.origin;
    if (origin != null && origin.normalizedHost.trim().isNotEmpty) {
      return (
        hostPort: '${origin.normalizedHost}:${origin.effectivePort}',
        hostOnly: origin.normalizedHost,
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
        );
      }
    }
    return (
      hostPort: 'your-server.example.com:443',
      hostOnly: 'your-server.example.com',
    );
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
      if (probeSha256 != null &&
          parsed.sha256Fingerprint.toLowerCase() !=
              probeSha256.trim().toLowerCase()) {
        return (
          parsed: parsed,
          liveFormatError: context.tr(
            '填写的安全指纹与该服务器当前证书不一致，请重新核对',
            'The entered fingerprint does not match the server certificate.',
          ),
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

  Future<void> _handlePasteFromClipboard() async {
    final ClipboardData? clip = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted) {
      return;
    }
    final String pasted = (clip?.text ?? '').trim();
    if (pasted.isEmpty) {
      setState(() {
        _pinError = context.tr(
          '剪贴板中暂无可粘贴的安全指纹内容',
          'Clipboard is empty.',
        );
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

    final String? probeSha256 = widget.payload.stage0Probe?.sha256Fingerprint ??
        widget.payload.pinnedSha256Fingerprint;
    if (probeSha256 != null &&
        parsed.sha256Fingerprint.toLowerCase() !=
            probeSha256.trim().toLowerCase()) {
      setState(() {
        _pinError = context.tr(
          '填写的安全指纹与服务器实际证书不一致，请重新核对',
          'Fingerprint does not match the server certificate.',
        );
      });
      return;
    }

    final Future<void> Function(String)? callback =
        widget.payload.onCommit64HexPin;
    if (callback == null) {
      setState(() {
        _actionNotice = context.tr('安全指纹核对通过', 'Fingerprint verified');
      });
      return;
    }

    setState(() => _isSubmittingPin = true);
    try {
      await callback(rawInput);
      if (mounted) {
        setState(() {
          _isSubmittingPin = false;
          _actionNotice = context.tr(
            '安全指纹核对通过，已信任并连接此服务器',
            'Fingerprint verified. Server trusted and connected.',
          );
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
          _pinError = context.tr(
            '填写的安全指纹与服务器实际证书不一致，请重新核对',
            'Fingerprint does not match the server certificate.',
          );
        });
      }
    } on Object catch (e) {
      if (mounted) {
        setState(() {
          _isSubmittingPin = false;
          _pinError = context.tr(
            '安全指纹保存失败：$e',
            'Failed to save fingerprint: $e',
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
              ? context.tr(
                  '历史登录会话退出状态已全部同步完成',
                  'All pending sign-out revocations synced.',
                )
              : context.tr(
                  '已尝试同步，剩余 $remaining 条待联网后自动同步',
                  'Sync attempted; $remaining pending item(s) will sync when online.',
                );
        });
      }
    } on Object catch (e) {
      if (mounted) {
        setState(() {
          _isFlushingOutbox = false;
          _pinError = context.tr(
            '历史会话退出同步暂未完成：$e',
            'Pending sign-out sync incomplete: $e',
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
        livePin.parsed != null &&
        livePin.matchesProbeCert;
    final String? displayError = _pinError ?? livePin.liveFormatError;

    final ({String hostPort, String hostOnly}) dynamicHost =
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
                            ? context.tr('首次连接安全确认', 'First-Time Security Verification')
                            : context.tr('已拦截未加密连接', 'Unencrypted Connection Blocked'),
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
                  context.tr(
                    '该私有服务器使用自签名加密证书，请核对服务器启动日志中的安全指纹以防连接被篡改。',
                    'This private server uses a self-signed TLS certificate. Verify its SHA-256 fingerprint from your server startup logs.',
                  ),
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.4,
                    color: surfaces.primaryInk,
                  ),
                ),
                const SizedBox(height: 6.0),
                Text(
                  context.tr(
                    '服务器：${p.rawEndpointUrl.isEmpty ? dynamicHost.hostPort : p.rawEndpointUrl}${p.apiPrefix.isEmpty ? "" : "（前缀 ${p.apiPrefix}）"}',
                    'Server: ${p.rawEndpointUrl.isEmpty ? dynamicHost.hostPort : p.rawEndpointUrl}${p.apiPrefix.isEmpty ? "" : " (prefix ${p.apiPrefix})"}',
                  ),
                  style: TextStyle(
                    fontSize: 12.0,
                    color: surfaces.secondaryInk,
                  ),
                ),
                if (serverOob8Suffix != null) ...<Widget>[
                  const SizedBox(height: 4.0),
                  Text(
                    context.tr(
                      '当前服务器证书末尾 8 位核对码：$serverOob8Suffix',
                      'Certificate last-8 verification code: $serverOob8Suffix',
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

        // 2. 快捷粘贴安全指纹按钮 + 无框分组输入框 + 实时核对反馈
        HigButton(
          key: const ValueKey<String>('handshake_paste_clipboard_pin_btn'),
          label: context.tr('粘贴服务器安全指纹', 'Paste Server Fingerprint'),
          variant: HigButtonVariant.secondary,
          expandFullWidth: true,
          onPressed: _isSubmittingPin ? null : _handlePasteFromClipboard,
        ),
        const SizedBox(height: 10.0),
        HigGroupedSectionCard(
          backgroundColor: surfaces.insetSurface,
          squircleRadius: 20.0,
          child: HigCupertinoTextFieldRow(
            textFieldKey: const ValueKey<String>('handshake_pin_input_field'),
            controller: _pinInputCtrl,
            label: context.tr('安全指纹', 'Fingerprint'),
            hintText: context.tr(
              '粘贴完整 64 位安全指纹或配对链接',
              'Paste full 64-char SHA-256 hex or pairing URI',
            ),
            autocorrect: false,
            enableSuggestions: false,
            enabled: !_isSubmittingPin,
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
                context.tr(
                  '指纹核验匹配 · 末尾 8 位核对码：$inputOob8Suffix',
                  'Fingerprint matched · Last 8 chars: $inputOob8Suffix',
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
              ? context.tr('正在信任并连接…', 'Trusting & Connecting…')
              : context.tr('信任并连接', 'Trust & Connect'),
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
                    context.tr(
                      '历史登录退出同步（待同步 $_pendingRevocationCount 条）',
                      'Pending Sign-Out Sync ($_pendingRevocationCount)',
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
                          ? context.tr('正在同步退出状态', 'Syncing Sign-Out…')
                          : context.tr('立即同步退出状态', 'Sync Sign-Out Now'),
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
                semanticsLabel: context.tr(
                  '如何查看服务器指纹',
                  'How to find server fingerprint',
                ),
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
                          context.tr('如何查看服务器指纹', 'How to Find Server Fingerprint'),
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
                        context.tr(
                          '方式一：查看好记服务端容器启动日志输出的 64 位安全指纹或配对串。',
                          'Option 1: Check the 64-character fingerprint or pairing URI printed in FortuneBoot server startup logs.',
                        ),
                        style: TextStyle(
                          fontSize: 12.0,
                          height: 1.38,
                          color: surfaces.primaryInk,
                        ),
                      ),
                      const SizedBox(height: 8.0),
                      Text(
                        context.tr(
                          '方式二：在终端运行以下命令读取当前服务器证书指纹：',
                          'Option 2: Run the command below in your terminal to inspect the certificate digest:',
                        ),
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
                            ? context.tr(
                                '当前探测证书 SHA-256(cert.der): $effectiveSha256',
                                'Detected Certificate SHA-256(cert.der): $effectiveSha256',
                              )
                            : context.tr(
                                '当前为公共受信任证书，或尚未发起首次连接探测',
                                'Publicly trusted CA certificate, or initial probe not run yet',
                              ),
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
                        endpointLabel: context.tr(
                          '1. 服务端版本兼容检测（>= 1.8.1）',
                          '1. Server API Compatibility (>= 1.8.1)',
                        ),
                        status: p.apiVersionProbeStatus,
                        detail: p.stage1Snapshot == null
                            ? context.tr('待探测', 'Pending')
                            : 'v${p.stage1Snapshot!.apiVersion}',
                        semantic: semantic,
                        surfaces: surfaces,
                      ),
                      const SizedBox(height: 6.0),
                      _ProbeStepRow(
                        endpointLabel: context.tr(
                          '2. 登录验证、注册开关与时区配置',
                          '2. Auth Config, Registration & Timezone',
                        ),
                        status: p.configProbeStatus,
                        detail: p.stage1Snapshot == null
                            ? context.tr('待探测', 'Pending')
                            : context.tr(
                                '图形验证码：${p.stage1Snapshot!.isCaptchaOn ? "开启" : "关闭"} · 时区：${p.stage1Snapshot!.serverTimezone}',
                                'Captcha: ${p.stage1Snapshot!.isCaptchaOn ? "On" : "Off"} · Timezone: ${p.stage1Snapshot!.serverTimezone}',
                              ),
                        semantic: semantic,
                        surfaces: surfaces,
                      ),
                      const SizedBox(height: 6.0),
                      _ProbeStepRow(
                        endpointLabel: context.tr(
                          '3. 登录密码加密公钥（2048 位）',
                          '3. Password Encryption Key (RSA 2048-bit)',
                        ),
                        status: p.rsaKeyProbeStatus,
                        detail: (p.stage1Snapshot?.rsaPublicKeyBase64
                                    .isNotEmpty ??
                                false)
                            ? context.tr('已就绪', 'Ready')
                            : context.tr('待探测', 'Pending'),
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
          context.tr('待执行', 'Idle'),
          surfaces.mutedInk,
          surfaces.cardPrimary,
        ),
      HandshakeProbeStepStatus.running => (
          context.tr('探测中', 'Probing'),
          semantic.focusBlue.foreground,
          semantic.focusBlue.tintSurface,
        ),
      HandshakeProbeStepStatus.succeeded => (
          context.tr('通过', 'Passed'),
          semantic.systemSuccessTeal.foreground,
          semantic.systemSuccessTeal.tintSurface,
        ),
      HandshakeProbeStepStatus.failed => (
          context.tr('失败', 'Failed'),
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
