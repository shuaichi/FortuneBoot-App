import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fortuneboot/core/security/amount_mask_cubit.dart';
import 'package:fortuneboot/design_system/components/hig_touch_targets.dart';
import 'package:fortuneboot/design_system/layout/posture_metrics.dart';
import 'package:fortuneboot/design_system/theme/fortune_semantic_theme.dart';
import 'package:fortuneboot/design_system/typography/balanced_cjk_label.dart';

enum MaskedToastSeverity {
  info,
  success,
  warning,
  danger,
}

@immutable
class MaskedToastEntry extends Equatable {
  const MaskedToastEntry({
    required this.sequenceId,
    required this.rawMessage,
    required this.severity,
  });

  final int sequenceId;
  final String rawMessage;
  final MaskedToastSeverity severity;

  @override
  List<Object?> get props => <Object?>[sequenceId, rawMessage, severity];
}

/// 全局唯一受控动态 Toast 控制器（配合 `MaskedToastOverlay` 强制走 `AmountMaskCubit.maskToastMessage` 脱敏）。
class MaskedToastController extends ChangeNotifier {
  MaskedToastEntry? _current;
  int _counter = 0;

  MaskedToastEntry? get current => _current;

  void show(
    String rawMessage, {
    MaskedToastSeverity severity = MaskedToastSeverity.info,
  }) {
    _counter++;
    _current = MaskedToastEntry(
      sequenceId: _counter,
      rawMessage: rawMessage,
      severity: severity,
    );
    notifyListeners();
  }

  void dismiss() {
    if (_current == null) {
      return;
    }
    _current = null;
    notifyListeners();
  }
}

/// 折痕安全且响应式绑定 `AmountMaskCubit` 的顶层 Toast 浮层：
/// - `foldableDualScreen` 纵向折痕双屏：严格锚定右翼顶部（`0px` 跨越中轴 `24pt` 折痕禁区）；
/// - `foldableTabletopHalfOpened` 横向半折悬停：严格锚定上半屏顶部（`0px` 跨越横向 `24pt` 折痕禁区）。
///
/// 【工程约束 / 防误报】外层恒定返回 `Positioned`，空态仅在 `ListenableBuilder` 内返回 `SizedBox.shrink()`，
/// 杜绝在 `Stack` 中由非定位 `SizedBox.shrink()` 引发 `StackFit.loose` 整树尺寸坍缩为 `0×0`。
class MaskedToastOverlay extends StatelessWidget {
  const MaskedToastOverlay({
    required this.controller,
    required this.posture,
    super.key,
  });

  final MaskedToastController controller;
  final PostureMetrics posture;

  @override
  Widget build(BuildContext context) {
    double left = 16.0;
    const double right = 16.0;
    const double top = 12.0;

    if (posture.layoutProfile == LayoutProfile.foldableDualScreen &&
        posture.secondaryPaneRect != null) {
      left = posture.secondaryPaneRect!.left + 16.0;
    }

    return Positioned(
      key: const ValueKey<String>('masked_toast_positioned'),
      left: left,
      right: right,
      top: top,
      child: ListenableBuilder(
        listenable: controller,
        builder: (BuildContext context, _) {
          final MaskedToastEntry? entry = controller.current;
          if (entry == null) {
            return const IgnorePointer(child: SizedBox.shrink());
          }

          final FortuneSemanticTheme semantic =
              FortuneSemanticTheme.of(context);
          final SemanticColorCard card = _resolveCard(semantic, entry.severity);

          return Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420.0),
              child: BlocBuilder<AmountMaskCubit, AmountMaskState>(
                builder: (BuildContext context, AmountMaskState maskState) {
                  final String safeText =
                      maskState.masker.maskToastMessage(entry.rawMessage);

                  return Semantics(
                    liveRegion: true,
                    label: safeText,
                    child: DecoratedBox(
                      key: const ValueKey<String>('masked_toast_banner'),
                      decoration: BoxDecoration(
                        color: card.tintSurface,
                        borderRadius: BorderRadius.circular(14.0),
                        border: Border.all(color: card.foreground),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12.0,
                          vertical: 8.0,
                        ),
                        child: Row(
                          children: <Widget>[
                            Expanded(
                              child: ExcludeSemantics(
                                child: BalancedCjkLabel(
                                  safeText,
                                  style: TextStyle(
                                    fontSize: 13.0,
                                    fontWeight: FontWeight.w600,
                                    height: 1.32,
                                    color: card.foreground,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8.0),
                            HigIconButton(
                              icon: const IconData(
                                0xe16a,
                                fontFamily: 'MaterialIcons',
                              ),
                              semanticsLabel: '关闭提示',
                              onPressed: controller.dismiss,
                              foregroundColor: card.foreground,
                              backgroundColor: card.tintSurface,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }

  static SemanticColorCard _resolveCard(
    FortuneSemanticTheme semantic,
    MaskedToastSeverity severity,
  ) {
    switch (severity) {
      case MaskedToastSeverity.info:
        return semantic.focusBlue;
      case MaskedToastSeverity.success:
        return semantic.systemSuccessTeal;
      case MaskedToastSeverity.warning:
        return semantic.pendingAmber;
      case MaskedToastSeverity.danger:
        return semantic.dangerCrimson;
    }
  }
}
