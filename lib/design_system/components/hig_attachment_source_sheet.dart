import 'package:flutter/material.dart';
import 'package:fortuneboot/design_system/components/fb_searchable_pickers.dart';
import 'package:fortuneboot/design_system/components/hig_cupertino_grouped.dart';
import 'package:fortuneboot/design_system/theme/fortune_semantic_theme.dart';
import 'package:fortuneboot/design_system/typography/balanced_cjk_label.dart';

/// 附件来源分流枚举：手机系统相册图片 vs 本地文档（PDF / 电子发票 / 表格 / 归档）。
enum HigAttachmentSourceChoice {
  galleryImages,
  localDocuments,
}

/// Apple HIG 附件来源分流底部操作菜单（供「记一笔」与「归物管理」复用，L4A 零业务耦合）。
class HigAttachmentSourceSheet extends StatelessWidget {
  const HigAttachmentSourceSheet({
    required this.title,
    required this.galleryTitle,
    required this.gallerySubtitle,
    required this.documentTitle,
    required this.documentSubtitle,
    required this.cancelLabel,
    super.key,
  });

  final String title;
  final String galleryTitle;
  final String gallerySubtitle;
  final String documentTitle;
  final String documentSubtitle;
  final String cancelLabel;

  static Future<HigAttachmentSourceChoice?> show({
    required BuildContext context,
    required String title,
    required String galleryTitle,
    required String gallerySubtitle,
    required String documentTitle,
    required String documentSubtitle,
    required String cancelLabel,
  }) {
    return showFbAdaptivePickerOverlay<HigAttachmentSourceChoice>(
      context: context,
      builder: (BuildContext sheetCtx) {
        return HigAttachmentSourceSheet(
          title: title,
          galleryTitle: galleryTitle,
          gallerySubtitle: gallerySubtitle,
          documentTitle: documentTitle,
          documentSubtitle: documentSubtitle,
          cancelLabel: cancelLabel,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;

    return SingleChildScrollView(
      key: const ValueKey<String>('hig_attachment_source_sheet'),
      padding: const EdgeInsets.fromLTRB(16.0, 12.0, 16.0, 20.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: BalancedCjkLabel(
                  title,
                  style: TextStyle(
                    fontSize: 16.0,
                    fontWeight: FontWeight.w700,
                    color: surfaces.primaryInk,
                  ),
                ),
              ),
              HigSheetCloseButton(
                buttonKey: const ValueKey<String>(
                  'attachment_source_close_btn',
                ),
                semanticsLabel: cancelLabel,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const SizedBox(height: 12.0),
          HigGroupedSectionCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                HigCupertinoPressableRow(
                  rowKey: const ValueKey<String>(
                    'attachment_source_pick_gallery_btn',
                  ),
                  minHeight: 58.0,
                  semanticsLabel: galleryTitle,
                  onTap: () => Navigator.of(context).pop(
                    HigAttachmentSourceChoice.galleryImages,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16.0,
                      vertical: 12.0,
                    ),
                    child: Row(
                      children: <Widget>[
                        const HigSquircleIconBadge(
                          icon: Icons.photo_library_rounded,
                        ),
                        const SizedBox(width: 12.0),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              BalancedCjkLabel(
                                galleryTitle,
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w600,
                                  color: surfaces.primaryInk,
                                ),
                              ),
                              const SizedBox(height: 2.0),
                              Text(
                                gallerySubtitle,
                                style: TextStyle(
                                  fontSize: 12.0,
                                  color: surfaces.secondaryInk,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8.0),
                        const HigCupertinoChevron(),
                      ],
                    ),
                  ),
                ),
                const HigInsetHairline(),
                HigCupertinoPressableRow(
                  rowKey: const ValueKey<String>(
                    'attachment_source_pick_document_btn',
                  ),
                  minHeight: 58.0,
                  semanticsLabel: documentTitle,
                  onTap: () => Navigator.of(context).pop(
                    HigAttachmentSourceChoice.localDocuments,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16.0,
                      vertical: 12.0,
                    ),
                    child: Row(
                      children: <Widget>[
                        const HigSquircleIconBadge(
                          icon: Icons.insert_drive_file_rounded,
                          tone: HigBadgeTone.orderIndigo,
                        ),
                        const SizedBox(width: 12.0),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              BalancedCjkLabel(
                                documentTitle,
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w600,
                                  color: surfaces.primaryInk,
                                ),
                              ),
                              const SizedBox(height: 2.0),
                              Text(
                                documentSubtitle,
                                style: TextStyle(
                                  fontSize: 12.0,
                                  color: surfaces.secondaryInk,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8.0),
                        const HigCupertinoChevron(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10.0),
          HigGroupedSectionCard(
            child: HigCupertinoPressableRow(
              rowKey: const ValueKey<String>('attachment_source_cancel_btn'),
              minHeight: 48.0,
              semanticsLabel: cancelLabel,
              onTap: () => Navigator.of(context).pop(),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 12.0,
                  ),
                  child: Text(
                    cancelLabel,
                    style: TextStyle(
                      fontSize: 15.0,
                      fontWeight: FontWeight.w600,
                      color: surfaces.secondaryInk,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
