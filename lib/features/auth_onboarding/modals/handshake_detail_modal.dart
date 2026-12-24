import 'package:flutter/material.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';

/// 专属业务弹窗 `#1 handshake_detail`（对齐《卷 B-02 §3.1 & §6.4 #1》）：
/// - 展示当前节点 URL、`apiPrefix` 与 `HttpsOnlyEndpointGuard` 传输门禁判定；
/// - 展示 Stage 0 提取的完整 64 位 SHA-256 证书指纹与只读尾 8 位 `TLS-OOB-8` 视觉复核码；
/// - 提供 `fortuneboot-pin://` 配对链接 / 完整 64-hex 指纹粘贴框（100% 硬拒绝 8 位短码独立授信）；
/// - 展示 Stage 1 四步匿名探针逐项状态（`/getApiVersion`、`/getConfig`、`/getIcp`、`/getRsaPublicKey`）；
/// - 展示 `ServerRevocationOutboxStore` 待补发 `/logout` 隔离槽实时状态。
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
  String? _pinError;
  String? _actionNotice;
  late int _pendingRevocationCount;

  @override
  void initState() {
    super.initState();
    _pinInputCtrl = TextEditingController();
    _pendingRevocationCount = widget.payload.pendingRevocationCount;
  }

  @override
  void dispose() {
    _pinInputCtrl.clear();
    _pinInputCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleCommitPin() async {
    final String rawInput = _pinInputCtrl.text.trim();
    setState(() {
      _pinError = null;
      _actionNotice = null;
    });

    // 前置执行 TlsPinOutOfBandParser 强校验（100% 硬拒 8 位 TLS-OOB-8 短码！）
    try {
      const TlsPinOutOfBandParser().parse(rawInput);
    } on InvalidTlsPinFormatException catch (e) {
      setState(() => _pinError = e.message);
      return;
    }

    final Future<void> Function(String)? callback =
        widget.payload.onCommit64HexPin;
    if (callback == null) {
      setState(() {
        _actionNotice = '256-bit 完整 64 位证书指纹格式校验通过';
      });
      return;
    }

    setState(() => _isSubmittingPin = true);
    try {
      await callback(rawInput);
      if (mounted) {
        setState(() {
          _isSubmittingPin = false;
          _actionNotice = '256-bit 证书指纹核验并落盘钉扎成功';
        });
      }
    } on InvalidTlsPinFormatException catch (e) {
      if (mounted) {
        setState(() {
          _isSubmittingPin = false;
          _pinError = e.message;
        });
      }
    } on TlsPinMismatchException catch (e) {
      if (mounted) {
        setState(() {
          _isSubmittingPin = false;
          _pinError = '粘贴指纹与对端实测证书不匹配 (${e.securityCode})';
        });
      }
    } on Object catch (e) {
      if (mounted) {
        setState(() {
          _isSubmittingPin = false;
          _pinError = '证书钉扎失败: $e';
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
              ? '待注销旧票队列已全部确证撤销清空'
              : '重放已执行，剩余 $remaining 条待网络恢复后继续重放';
        });
      }
    } on Object catch (e) {
      if (mounted) {
        setState(() {
          _isFlushingOutbox = false;
          _pinError = '补发 /logout 暂未完成: $e';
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
    final String? oob8Suffix = effectiveSha256 == null
        ? null
        : const Sha256Fingerprint().extractReadOnlyOob8Suffix(effectiveSha256);

    final SemanticColorCard guardCard =
        p.guardPassed ? semantic.systemSuccessTeal : semantic.dangerCrimson;

    return Column(
      key: const ValueKey<String>('modal_handshake_detail_root'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // 1. 节点地址与 HttpsOnlyEndpointGuard 判定徽章
        DecoratedBox(
          decoration: BoxDecoration(
            color: guardCard.tintSurface,
            borderRadius: BorderRadius.circular(12.0),
            border: Border.all(color: guardCard.foreground),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                BalancedCjkLabel(
                  p.guardPassed
                      ? 'HttpsOnlyEndpointGuard · 受认证 HTTPS 通过'
                      : 'HttpsOnlyEndpointGuard · 传输安全硬阻断',
                  style: textStyles.bodyPrimary(color: guardCard.foreground),
                ),
                const SizedBox(height: 4.0),
                Text(
                  '节点地址：${p.rawEndpointUrl.isEmpty ? "未配置" : p.rawEndpointUrl}'
                  '${p.apiPrefix.isEmpty ? " (根路径)" : " (前缀 ${p.apiPrefix})"}',
                  style: TextStyle(
                    fontSize: 12.0,
                    color: surfaces.primaryInk,
                  ),
                ),
                const SizedBox(height: 2.0),
                Text(
                  p.guardMessage,
                  style: TextStyle(
                    fontSize: 12.0,
                    color: guardCard.foreground,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12.0),

        // 2. Stage 0 256-bit SHA-256 指纹与尾 8 位 TLS-OOB-8 视觉复核区
        DecoratedBox(
          decoration: BoxDecoration(
            color: surfaces.cardPrimary,
            borderRadius: BorderRadius.circular(12.0),
            border: Border.all(color: surfaces.cardDivider),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                BalancedCjkLabel(
                  'Stage 0 · 256-bit 证书指纹与带外钉扎',
                  style: textStyles.bodyPrimary(color: surfaces.primaryInk),
                ),
                const SizedBox(height: 6.0),
                Text(
                  effectiveSha256 != null
                      ? 'SHA-256(cert.der): $effectiveSha256'
                      : '尚未采集到自签证书摘要（公信 CA 节点或尚未触发 Stage 0 握手）',
                  key: const ValueKey<String>('handshake_detail_sha256_text'),
                  style: TextStyle(
                    fontSize: 12.0,
                    color: surfaces.secondaryInk,
                  ),
                ),
                if (oob8Suffix != null) ...<Widget>[
                  const SizedBox(height: 4.0),
                  Text(
                    '只读视觉复核尾码 TLS-OOB-8：$oob8Suffix（仅供粘贴完整 64 位指纹后肉眼复核，严禁仅凭 8 位短码授信）',
                    key: const ValueKey<String>('handshake_detail_oob8_text'),
                    style: TextStyle(
                      fontSize: 12.0,
                      fontWeight: FontWeight.w600,
                      color: semantic.focusBlue.foreground,
                    ),
                  ),
                ],
                const SizedBox(height: 6.0),
                Text(
                  '旧节点提取命令：openssl s_client -connect 127.0.0.1:8443 -servername localhost </dev/null 2>/dev/null | openssl x509 -outform DER | openssl dgst -sha256',
                  style: TextStyle(
                    fontSize: 11.0,
                    color: surfaces.mutedInk,
                  ),
                ),
                const SizedBox(height: 10.0),
                TextField(
                  key: const ValueKey<String>('handshake_pin_input_field'),
                  controller: _pinInputCtrl,
                  autocorrect: false,
                  enableSuggestions: false,
                  style: TextStyle(fontSize: 13.0, color: surfaces.primaryInk),
                  decoration: InputDecoration(
                    labelText: '完整 64 位 SHA-256 指纹或 fortuneboot-pin:// 配对链接',
                    hintText: '粘贴 64 位十六进制指纹（拒绝 8 位短码）',
                    hintMaxLines: 2,
                    filled: true,
                    fillColor: surfaces.insetSurface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12.0),
                      borderSide: BorderSide(color: surfaces.inputBorder),
                    ),
                  ),
                ),
                if (_pinError != null) ...<Widget>[
                  const SizedBox(height: 8.0),
                  DecoratedBox(
                    key: const ValueKey<String>('handshake_pin_error_banner'),
                    decoration: BoxDecoration(
                      color: semantic.dangerCrimson.tintSurface,
                      borderRadius: BorderRadius.circular(10.0),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Text(
                        _pinError!,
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
                      borderRadius: BorderRadius.circular(10.0),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(8.0),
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
                const SizedBox(height: 10.0),
                HigButton(
                  key: const ValueKey<String>('handshake_commit_pin_btn'),
                  label: _isSubmittingPin ? '正在核验钉扎' : '核验 256-bit 指纹并钉扎',
                  expandFullWidth: true,
                  onPressed: _isSubmittingPin ? null : _handleCommitPin,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12.0),

        // 3. Stage 1 四步匿名探针逐项状态
        DecoratedBox(
          decoration: BoxDecoration(
            color: surfaces.cardPrimary,
            borderRadius: BorderRadius.circular(12.0),
            border: Border.all(color: surfaces.cardDivider),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                BalancedCjkLabel(
                  'Stage 1 · 四步匿名探针逐项诊断',
                  style: textStyles.bodyPrimary(color: surfaces.primaryInk),
                ),
                const SizedBox(height: 8.0),
                _ProbeStepRow(
                  endpointLabel: '1. GET /getApiVersion (>= 1.8.1)',
                  status: p.apiVersionProbeStatus,
                  detail: p.stage1Snapshot == null
                      ? '待探测'
                      : 'v${p.stage1Snapshot!.apiVersion}',
                  semantic: semantic,
                  surfaces: surfaces,
                ),
                const SizedBox(height: 6.0),
                _ProbeStepRow(
                  endpointLabel: '2. GET /getConfig (验证码/注册/M0-S2/时区)',
                  status: p.configProbeStatus,
                  detail: p.stage1Snapshot == null
                      ? '待探测'
                      : 'captcha=${p.stage1Snapshot!.isCaptchaOn}, '
                          'rsaRegPwd=${p.stage1Snapshot!.passwordRsaTransportSupported}, '
                          'tz=${p.stage1Snapshot!.serverTimezone}',
                  semantic: semantic,
                  surfaces: surfaces,
                ),
                const SizedBox(height: 6.0),
                _ProbeStepRow(
                  endpointLabel: '3. GET /getIcp (备案标识)',
                  status: p.icpProbeStatus,
                  detail: p.stage1Snapshot == null
                      ? '待探测'
                      : (p.stage1Snapshot!.icpRecordText.isEmpty
                          ? '无备案文本'
                          : p.stage1Snapshot!.icpRecordText),
                  semantic: semantic,
                  surfaces: surfaces,
                ),
                const SizedBox(height: 6.0),
                _ProbeStepRow(
                  endpointLabel: '4. GET /getRsaPublicKey (2048-bit 公钥)',
                  status: p.rsaKeyProbeStatus,
                  detail: (p.stage1Snapshot?.rsaPublicKeyBase64.isNotEmpty ??
                          false)
                      ? '已装载 (${p.stage1Snapshot!.rsaPublicKeyBase64.length} chars)'
                      : '待探测',
                  semantic: semantic,
                  surfaces: surfaces,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12.0),

        // 4. ServerRevocationOutboxStore 待补发 /logout 队列实时状态
        DecoratedBox(
          key: const ValueKey<String>('handshake_revocation_outbox_card'),
          decoration: BoxDecoration(
            color: _pendingRevocationCount > 0
                ? semantic.pendingAmber.tintSurface
                : semantic.systemSuccessTeal.tintSurface,
            borderRadius: BorderRadius.circular(12.0),
            border: Border.all(
              color: _pendingRevocationCount > 0
                  ? semantic.pendingAmber.foreground
                  : semantic.systemSuccessTeal.foreground,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                BalancedCjkLabel(
                  'ServerRevocationOutboxStore · 待补发 /logout 队列',
                  style: textStyles.bodyPrimary(
                    color: _pendingRevocationCount > 0
                        ? semantic.pendingAmber.foreground
                        : semantic.systemSuccessTeal.foreground,
                  ),
                ),
                const SizedBox(height: 4.0),
                Text(
                  _pendingRevocationCount == 0
                      ? '当前隔离待注销队列：0 条（全部历史会话已确证清零）'
                      : '当前隔离待注销队列：$_pendingRevocationCount 条旧票等待 POST /logout 确证销毁',
                  style: TextStyle(
                    fontSize: 12.0,
                    color: surfaces.primaryInk,
                  ),
                ),
                if (_pendingRevocationCount > 0 &&
                    p.onFlushRevocationOutbox != null) ...<Widget>[
                  const SizedBox(height: 8.0),
                  HigButton(
                    key: const ValueKey<String>('handshake_flush_outbox_btn'),
                    label: _isFlushingOutbox ? '正在补发注销' : '立即补发待注销队列',
                    variant: HigButtonVariant.secondary,
                    onPressed: _isFlushingOutbox ? null : _handleFlushOutbox,
                  ),
                ],
              ],
            ),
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
          '待执行',
          surfaces.mutedInk,
          surfaces.insetSurface,
        ),
      HandshakeProbeStepStatus.running => (
          '探测中',
          semantic.focusBlue.foreground,
          semantic.focusBlue.tintSurface,
        ),
      HandshakeProbeStepStatus.succeeded => (
          '通过',
          semantic.systemSuccessTeal.foreground,
          semantic.systemSuccessTeal.tintSurface,
        ),
      HandshakeProbeStepStatus.failed => (
          '失败',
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
                fontSize: 12.0,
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
