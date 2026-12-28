import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

/// 归物与流水票据/铭牌 `FortuneFileVo` 附件加载服务（对齐《卷 B-02 §5 第三段》3 个附件查询端点）。
class GoodsAttachmentsApiService {
  GoodsAttachmentsApiService({
    required FortuneApiClient? Function() apiClientProvider,
  }) : _apiClientProvider = apiClientProvider;

  final FortuneApiClient? Function() _apiClientProvider;

  FortuneApiClient _requireClient() {
    final FortuneApiClient? client = _apiClientProvider();
    if (client == null) {
      throw const UnauthenticatedSessionException('当前尚未连接服务器，请先完成登录连接');
    }
    return client;
  }

  /// `GET /fortune/goods/keeper/{bookId}/{keeperId}/files`
  Future<List<FortuneFileVo>> getGoodsKeeperFilesByBookAndKeeper({
    required int bookId,
    required int keeperId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/goods/keeper/$bookId/$keeperId/files',
    );
    _ensureOk(resp, '读取归物附件列表失败');
    return _decodeFileList(resp.data);
  }

  /// `GET /fortune/goods/keeper/file/{keeperId}/getByGoodsKeeperId`
  Future<List<FortuneFileVo>> getFilesByGoodsKeeperId({
    required int keeperId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/goods/keeper/file/$keeperId/getByGoodsKeeperId',
    );
    _ensureOk(resp, '按归物 ID 查询附件失败');
    return _decodeFileList(resp.data);
  }

  /// `GET /fortune/bill/file/{billId}/getByBillId`
  Future<List<FortuneFileVo>> getFilesByBillId({
    required int billId,
    required OrthogonalRbacAuthorizer authorizer,
    GroupRole? targetGroupRole,
  }) async {
    authorizer.requireBookVisitor(targetGroupRole: targetGroupRole);
    final FortuneApiResponse<Object?> resp = await _requireClient().getJson(
      '/fortune/bill/file/$billId/getByBillId',
    );
    _ensureOk(resp, '按账单 ID 查询票据附件失败');
    return _decodeFileList(resp.data);
  }

  static void _ensureOk(FortuneApiResponse<Object?> resp, String fallback) {
    if (resp.code != FortuneBizCodes.success) {
      throw FortuneBusinessException(
        bizCode: resp.code,
        message: resp.message.trim().isNotEmpty ? resp.message.trim() : fallback,
      );
    }
  }

  static List<FortuneFileVo> _decodeFileList(Object? raw) {
    if (raw is! Iterable) {
      return const <FortuneFileVo>[];
    }
    final List<FortuneFileVo> out = <FortuneFileVo>[];
    for (final Object? item in raw) {
      if (item is Map) {
        out.add(
          FortuneFileVo.fromJson(
            item.map(
              (Object? k, Object? v) =>
                  MapEntry<String, Object?>(k.toString(), v),
            ),
          ),
        );
      }
    }
    return out;
  }
}

/// 专属业务弹窗 `#12 goods_lightbox`（归物与流水 `FortuneFileVo` JSON+Base64 票据/铭牌全屏翻页灯箱 · 对齐《卷 B-02 §5 & §6.4 #12》）。
///
/// 【工程约束 / 防误报】
/// 1. 服务端返回 `ResponseDTO<List<FortuneFileVo>>`（`fileData` 为 Base64 编码字节串），非裸二进制流；
/// 2. 栅格图像经 `FortuneFileVo.tryDecodeBytes()` + `Image.memory(errorBuilder: ...)` 双重守护：损坏 Base64 或损坏图像头均优雅渲染 58 色降级占位卡，绝不闪退；
/// 3. `application/pdf` 附件渲染专属文档元信息卡片（文件名、MIME、体积）并提供原生预览/导出入口；
/// 4. 灯箱关联的参考单价/金额统一通过 `SensitiveAmountText` 渲染，`hideAmounts == true` 时视觉与 `Semantics` 100% 掩码。
class GoodsLightboxModal extends StatefulWidget {
  const GoodsLightboxModal({
    required this.payload,
    super.key,
  });

  final GoodsLightboxModalPayload payload;

  @override
  State<GoodsLightboxModal> createState() => _GoodsLightboxModalState();
}

class _GoodsLightboxModalState extends State<GoodsLightboxModal> {
  late List<FortuneFileVo> _files;
  late int _currentIndex;
  bool _isLoading = false;
  String? _statusMessage;
  bool _isStatusError = false;

  @override
  void initState() {
    super.initState();
    _files = List<FortuneFileVo>.from(widget.payload.initialFiles);
    _currentIndex = _files.isEmpty
        ? 0
        : widget.payload.initialIndex.clamp(0, _files.length - 1);
    _loadRemoteFilesIfNeeded();
  }

  Future<void> _loadRemoteFilesIfNeeded() async {
    final Future<List<FortuneFileVo>> Function()? loader =
        widget.payload.onLoadAttachmentFiles;
    if (loader == null) {
      return;
    }
    setState(() {
      _isLoading = true;
      _statusMessage = null;
    });
    try {
      final List<FortuneFileVo> loaded = await loader();
      if (!mounted) {
        return;
      }
      setState(() {
        _isLoading = false;
        _files = loaded;
        _currentIndex = _files.isEmpty
            ? 0
            : widget.payload.initialIndex.clamp(0, _files.length - 1);
      });
    } on Object catch (e) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isLoading = false;
        _isStatusError = true;
        _statusMessage = switch (e) {
          final FortuneBusinessException ex =>
            '附件加载失败：${ex.message}',
          final RbacPermissionDeniedException ex => ex.message,
          _ => '附件加载失败：$e',
        };
      });
    }
  }

  void _stepPage(int delta) {
    if (_files.isEmpty) {
      return;
    }
    final int next = (_currentIndex + delta).clamp(0, _files.length - 1);
    if (next != _currentIndex) {
      setState(() {
        _currentIndex = next;
        _statusMessage = null;
      });
    }
  }

  Future<void> _handleExportPdf(FortuneFileVo file, Uint8List? bytes) async {
    await _handleExportDocumentAttachment(
      file,
      bytes,
      kindLabel: context.tr('PDF 文档', 'PDF Document'),
    );
  }

  Future<void> _handleExportDocumentAttachment(
    FortuneFileVo file,
    Uint8List? bytes, {
    String? kindLabel,
  }) async {
    final String label = kindLabel ?? context.tr('${file.badgeShortCode} 附件', '${file.badgeShortCode} Attachment');
    if (bytes == null) {
      setState(() {
        _isStatusError = true;
        _statusMessage = context.tr('$label内容损坏，无法打开预览', '$label is corrupted and cannot be previewed');
      });
      return;
    }
    final Future<void> Function(FortuneFileVo, Uint8List)? fn =
        widget.payload.onExportPdfOrAttachment;
    if (fn == null) {
      setState(() {
        _isStatusError = false;
        _statusMessage =
            context.tr('已准备 $label「${file.originalName}」（${file.formattedSizeText}）', 'Prepared $label "${file.originalName}" (${file.formattedSizeText})');
      });
      return;
    }
    try {
      await fn(file, bytes);
      if (mounted) {
        setState(() {
          _isStatusError = false;
          _statusMessage = context.tr('已唤起系统文档导出/预览：${file.originalName}', 'Opened system preview/export: ${file.originalName}');
        });
      }
    } on Object catch (e) {
      if (mounted) {
        setState(() {
          _isStatusError = true;
          _statusMessage = context.tr('导出 $label 失败：$e', 'Failed to export $label: $e');
        });
      }
    }
  }

  Future<void> _handleSaveImage(FortuneFileVo file, Uint8List? bytes) async {
    if (bytes == null) {
      setState(() {
        _isStatusError = true;
        _statusMessage = context.tr('图片附件内容损坏，无法保存至相册', 'Corrupted image cannot be saved');
      });
      return;
    }
    final Future<void> Function(FortuneFileVo, Uint8List)? fn =
        widget.payload.onSaveDecodedImage;
    if (fn == null) {
      setState(() {
        _isStatusError = false;
        _statusMessage = context.tr('已校验图像字节（${bytes.length} B）', 'Verified image bytes (${bytes.length} B)');
      });
      return;
    }
    try {
      await fn(file, bytes);
      if (mounted) {
        setState(() {
          _isStatusError = false;
          _statusMessage = context.tr('已保存票据图像：${file.originalName}', 'Saved receipt image: ${file.originalName}');
        });
      }
    } on Object catch (e) {
      if (mounted) {
        setState(() {
          _isStatusError = true;
          _statusMessage = context.tr('保存图像失败：$e', 'Failed to save image: $e');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final DecimalMoney? refAmount = widget.payload.referenceAmount;

    return DecoratedBox(
      key: const ValueKey<String>('modal_goods_lightbox_root'),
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
            // 标题摘要与关联金额（受 AmountMaskCubit 全局掩码保护！）
            Wrap(
              spacing: 10.0,
              runSpacing: 6.0,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                BalancedCjkLabel(
                  widget.payload.subjectTitle,
                  style: TextStyle(
                    fontSize: 15.0,
                    fontWeight: FontWeight.w700,
                    color: surfaces.primaryInk,
                  ),
                ),
                if (refAmount != null)
                  DecoratedBox(
                    key: const ValueKey<String>(
                      'goods_lightbox_reference_amount_badge',
                    ),
                    decoration: BoxDecoration(
                      color: semantic.orderIndigo.tintSurface,
                      borderRadius: BorderRadius.circular(8.0),
                      border: Border.all(color: semantic.orderIndigo.foreground),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8.0,
                        vertical: 4.0,
                      ),
                      child: SensitiveAmountText(
                        money: refAmount,
                        currencyPrefix: widget.payload.currencyPrefix,
                        tone: AmountSemanticTone.orderIndigo,
                        style: const TextStyle(fontSize: 13.0),
                      ),
                    ),
                  ),
                if (_files.isNotEmpty)
                  Text(
                    context.tr('第 ${_currentIndex + 1} / ${_files.length} 件附件', 'Attachment ${_currentIndex + 1} of ${_files.length}'),
                    key: const ValueKey<String>('goods_lightbox_page_indicator'),
                    style: TextStyle(
                      fontSize: 12.0,
                      fontWeight: FontWeight.w600,
                      color: surfaces.mutedInk,
                    ),
                  ),
              ],
            ),

            if (_statusMessage != null) ...<Widget>[
              const SizedBox(height: 10.0),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: (_isStatusError
                          ? semantic.dangerCrimson
                          : semantic.systemSuccessTeal)
                      .tintSurface,
                  borderRadius: BorderRadius.circular(10.0),
                  border: Border.all(
                    color: (_isStatusError
                            ? semantic.dangerCrimson
                            : semantic.systemSuccessTeal)
                        .foreground,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(10.0),
                  child: Text(
                    context.trMsg(_statusMessage!),
                    style: TextStyle(
                      fontSize: 12.0,
                      fontWeight: FontWeight.w600,
                      color: (_isStatusError
                              ? semantic.dangerCrimson
                              : semantic.systemSuccessTeal)
                          .foreground,
                    ),
                  ),
                ),
              ),
            ],

            const SizedBox(height: 12.0),
            if (_isLoading)
              _buildStaticSkeletonCard(surfaces)
            else if (_files.isEmpty)
              _buildEmptyAttachmentsCard(surfaces)
            else
              _buildActiveAttachmentStage(
                file: _files[_currentIndex],
                semantic: semantic,
                surfaces: surfaces,
              ),

            if (_files.length > 1) ...<Widget>[
              const SizedBox(height: 12.0),
              Wrap(
                spacing: 8.0,
                runSpacing: 8.0,
                children: <Widget>[
                  HigButton(
                    key: const ValueKey<String>('goods_lightbox_prev_btn'),
                    label: context.tr('上一张', 'Previous'),
                    variant: HigButtonVariant.secondary,
                    onPressed: _currentIndex > 0 ? () => _stepPage(-1) : null,
                  ),
                  HigButton(
                    key: const ValueKey<String>('goods_lightbox_next_btn'),
                    label: context.tr('下一张', 'Next'),
                    variant: HigButtonVariant.secondary,
                    onPressed: _currentIndex < _files.length - 1
                        ? () => _stepPage(1)
                        : null,
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  SemanticColorCard _resolveFileBadgeSemantic(
    FortuneAttachmentFileKind kind,
    FortuneSemanticTheme semantic,
  ) {
    return switch (kind) {
      FortuneAttachmentFileKind.pdf => semantic.dangerCrimson,
      FortuneAttachmentFileKind.archive => semantic.orderIndigo,
      FortuneAttachmentFileKind.spreadsheet => semantic.systemSuccessTeal,
      FortuneAttachmentFileKind.document => semantic.focusBlue,
      FortuneAttachmentFileKind.image ||
      FortuneAttachmentFileKind.genericFile =>
        semantic.focusBlue,
    };
  }

  Widget _buildActiveAttachmentStage({
    required FortuneFileVo file,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    final Uint8List? decodedBytes = file.tryDecodeBytes();

    if (file.isPdf) {
      final SemanticColorCard badgeTone = semantic.dangerCrimson;
      return DecoratedBox(
        key: ValueKey<String>('goods_lightbox_pdf_card_${file.fileId}'),
        decoration: BoxDecoration(
          color: surfaces.insetSurface,
          borderRadius: BorderRadius.circular(14.0),
          border: Border.all(color: surfaces.cardDivider),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    width: 36.0,
                    height: 36.0,
                    decoration: BoxDecoration(
                      color: badgeTone.tintSurface,
                      borderRadius: BorderRadius.circular(10.0),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      'PDF',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: badgeTone.foreground,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12.0),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        BalancedCjkLabel(
                          context.tr('PDF 票据文档：${file.originalName}', 'PDF Receipt: ${file.originalName}'),
                          maxLines: 2,
                          style: TextStyle(
                            fontSize: 14.0,
                            fontWeight: FontWeight.w700,
                            color: surfaces.primaryInk,
                          ),
                        ),
                        const SizedBox(height: 3.0),
                        Text(
                          context.tr(
                            '类型：${file.contentType} · 大小：${file.formattedSizeText}${decodedBytes == null ? ' · 文件内容暂不可用' : ' · 已就绪'}',
                            'Type: ${file.contentType} · Size: ${file.formattedSizeText}${decodedBytes == null ? ' · Unavailable' : ' · Ready'}',
                          ),
                          style: TextStyle(
                            fontSize: 12.0,
                            color: surfaces.secondaryInk,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12.0),
              HigButton(
                key: const ValueKey<String>('goods_lightbox_export_pdf_btn'),
                label: context.tr('系统预览或导出 PDF', 'Preview or Export PDF'),
                expandFullWidth: true,
                onPressed: decodedBytes == null
                    ? null
                    : () => _handleExportPdf(file, decodedBytes),
              ),
            ],
          ),
        ),
      );
    }

    // 【工程约束 / 防误报】规格 2：对 ZIP/RAR/7Z/XLSX/CSV/DOCX/TXT 等任意非光栅图像附件，
    // 绝不送入 Image.memory 光栅解码导致异常或丢弃，统一以 Apple Files 风格文件卡片展示并支持导出。
    if (!file.isRasterImage) {
      final SemanticColorCard badgeTone = _resolveFileBadgeSemantic(
        file.fileKind,
        semantic,
      );
      return DecoratedBox(
        key: ValueKey<String>('goods_lightbox_file_card_${file.fileId}'),
        decoration: BoxDecoration(
          color: surfaces.insetSurface,
          borderRadius: BorderRadius.circular(14.0),
          border: Border.all(color: surfaces.cardDivider),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    width: 36.0,
                    height: 36.0,
                    decoration: BoxDecoration(
                      color: badgeTone.tintSurface,
                      borderRadius: BorderRadius.circular(10.0),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      file.badgeShortCode,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: badgeTone.foreground,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12.0),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        BalancedCjkLabel(
                          file.originalName,
                          maxLines: 2,
                          style: TextStyle(
                            fontSize: 14.0,
                            fontWeight: FontWeight.w700,
                            color: surfaces.primaryInk,
                          ),
                        ),
                        const SizedBox(height: 3.0),
                        Text(
                          context.tr(
                            '${file.badgeShortCode} 附件 · ${file.formattedSizeText}${decodedBytes == null ? ' · 文件内容暂不可用' : ' · 已就绪'}',
                            '${file.badgeShortCode} Attachment · ${file.formattedSizeText}${decodedBytes == null ? ' · Unavailable' : ' · Ready'}',
                          ),
                          style: TextStyle(
                            fontSize: 12.0,
                            color: surfaces.secondaryInk,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12.0),
              HigButton(
                key: ValueKey<String>(
                  'goods_lightbox_export_file_btn_${file.fileId}',
                ),
                label: context.tr('系统预览或导出附件', 'Preview or Export Attachment'),
                expandFullWidth: true,
                onPressed: decodedBytes == null
                    ? null
                    : () => _handleExportDocumentAttachment(file, decodedBytes),
              ),
            ],
          ),
        ),
      );
    }

    if (decodedBytes == null) {
      return _buildCorruptedAttachmentFallbackCard(
        file: file,
        reason: context.tr('附件文件内容无法解析，已显示安全占位提示', 'Attachment bytes could not be parsed; showing safe placeholder'),
        semantic: semantic,
        surfaces: surfaces,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: 160.0,
            maxHeight: 280.0,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: surfaces.insetSurface,
              borderRadius: BorderRadius.circular(14.0),
              border: Border.all(color: surfaces.cardDivider),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(13.0),
              child: InteractiveViewer(
                key: ValueKey<String>(
                  'goods_lightbox_interactive_viewer_${file.fileId}',
                ),
                minScale: 1.0,
                maxScale: 4.0,
                child: Center(
                  child: Image.memory(
                    decodedBytes,
                    fit: BoxFit.contain,
                    errorBuilder: (
                      BuildContext ctx,
                      Object err,
                      StackTrace? stack,
                    ) {
                      return Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: _buildCorruptedAttachmentFallbackCard(
                          file: file,
                          reason: context.tr('图像帧解码失败，已安全降级展示文件元信息', 'Image frame decoding failed; showing file metadata'),
                          semantic: semantic,
                          surfaces: surfaces,
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10.0),
        Wrap(
          spacing: 8.0,
          runSpacing: 6.0,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            Text(
              '${file.originalName} · ${file.contentType} · ${file.formattedSizeText}',
              style: TextStyle(fontSize: 12.0, color: surfaces.mutedInk),
            ),
            HigActionChip(
              key: const ValueKey<String>('goods_lightbox_save_image_chip'),
              label: context.tr('保存原图', 'Save Original'),
              onTap: () => _handleSaveImage(file, decodedBytes),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCorruptedAttachmentFallbackCard({
    required FortuneFileVo file,
    required String reason,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    return DecoratedBox(
      key: ValueKey<String>('goods_lightbox_corrupted_fallback_${file.fileId}'),
      decoration: BoxDecoration(
        color: semantic.pendingAmber.tintSurface,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: semantic.pendingAmber.foreground),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            BalancedCjkLabel(
              context.tr('附件预览降级：${file.originalName}', 'Attachment Fallback: ${file.originalName}'),
              style: TextStyle(
                fontSize: 14.0,
                fontWeight: FontWeight.w700,
                color: semantic.pendingAmber.foreground,
              ),
            ),
            const SizedBox(height: 6.0),
            Text(
              context.tr('$reason（格式：${file.contentType} · 大小：${file.formattedSizeText}）', '$reason (Format: ${file.contentType} · Size: ${file.formattedSizeText})'),
              style: TextStyle(fontSize: 12.0, color: surfaces.primaryInk),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStaticSkeletonCard(FortuneSurfacePalette surfaces) {
    return DecoratedBox(
      key: const ValueKey<String>('goods_lightbox_loading_skeleton'),
      decoration: BoxDecoration(
        color: surfaces.insetSurface,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18.0),
        child: Text(
          context.tr('正在加载票据与照片附件...', 'Loading receipts & photo attachments...'),
          style: TextStyle(fontSize: 13.0, color: surfaces.mutedInk),
        ),
      ),
    );
  }

  Widget _buildEmptyAttachmentsCard(FortuneSurfacePalette surfaces) {
    return DecoratedBox(
      key: const ValueKey<String>('goods_lightbox_empty_state'),
      decoration: BoxDecoration(
        color: surfaces.insetSurface,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18.0),
        child: Text(
          context.tr('当前归物或账单尚未绑定票据或文档附件（支持图片、PDF、ZIP 与常见表格文档格式）。', 'No receipt or document attachments linked yet (supports images, PDF, ZIP, and spreadsheets).'),
          style: TextStyle(fontSize: 13.0, color: surfaces.mutedInk),
        ),
      ),
    );
  }
}
