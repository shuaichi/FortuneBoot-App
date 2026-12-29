import 'dart:async';
import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fortuneboot/core/security/amount_mask_cubit.dart';
import 'package:fortuneboot/design_system/components/hig_touch_targets.dart';
import 'package:fortuneboot/design_system/layout/posture_metrics.dart';
import 'package:fortuneboot/design_system/theme/fortune_semantic_theme.dart';
import 'package:fortuneboot/design_system/typography/balanced_cjk_label.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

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
/// - 避开顶栏 `SafeArea + 54pt` 操作区，绝不遮盖左上角账本切换胶囊、小眼睛脱敏键与右上角设置头像；
/// - 运行时默认 3 秒自动消退，组件卸载时立即销毁定时器；
/// - `foldableDualScreen` 纵向折痕双屏：严格锚定右翼顶部（`0px` 跨越中轴 `24pt` 折痕禁区）；
/// - `foldableTabletopHalfOpened` 横向半折悬停：严格锚定上半屏顶部（`0px` 跨越横向 `24pt` 折痕禁区）。
class MaskedToastOverlay extends StatefulWidget {
  const MaskedToastOverlay({
    required this.controller,
    required this.posture,
    super.key,
    this.autoDismissDuration = const Duration(seconds: 3),
    this.enableAutoDismissInTests = false,
  });

  final MaskedToastController controller;
  final PostureMetrics posture;
  final Duration autoDismissDuration;
  final bool enableAutoDismissInTests;

  @override
  State<MaskedToastOverlay> createState() => _MaskedToastOverlayState();
}

class _MaskedToastOverlayState extends State<MaskedToastOverlay> {
  Timer? _autoDismissTimer;
  int? _scheduledSequenceId;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onControllerChanged);
    _syncAutoDismissTimer();
  }

  @override
  void didUpdateWidget(covariant MaskedToastOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onControllerChanged);
      widget.controller.addListener(_onControllerChanged);
    }
    _syncAutoDismissTimer();
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    _cancelTimer();
    super.dispose();
  }

  void _onControllerChanged() {
    _syncAutoDismissTimer();
  }

  void _cancelTimer() {
    _autoDismissTimer?.cancel();
    _autoDismissTimer = null;
    _scheduledSequenceId = null;
  }

  void _syncAutoDismissTimer() {
    final MaskedToastEntry? entry = widget.controller.current;
    if (entry == null) {
      _cancelTimer();
      return;
    }
    if (_scheduledSequenceId == entry.sequenceId) {
      return;
    }
    _cancelTimer();

    final bool inFlutterTestBinding = WidgetsBinding.instance.runtimeType
        .toString()
        .contains('TestWidgetsFlutterBinding');
    if (inFlutterTestBinding && !widget.enableAutoDismissInTests) {
      return;
    }

    final int seq = entry.sequenceId;
    _scheduledSequenceId = seq;
    _autoDismissTimer = Timer(widget.autoDismissDuration, () {
      if (!mounted) {
        return;
      }
      if (widget.controller.current?.sequenceId == seq) {
        widget.controller.dismiss();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    double left = 16.0;
    const double right = 16.0;
    final MediaQueryData mq = MediaQuery.of(context);
    final double safeTop = math.max(mq.padding.top, mq.viewPadding.top);
    // 半折态保持顶部紧凑间距确保 3.0x 下仍 100% 落于上半屏不越折痕；其余姿态下移避开 54pt 顶栏按钮区！
    final double top =
        widget.posture.layoutProfile == LayoutProfile.foldableTabletopHalfOpened
            ? math.max(10.0, safeTop + 8.0)
            : math.max(58.0, safeTop + 54.0);

    if (widget.posture.layoutProfile == LayoutProfile.foldableDualScreen &&
        widget.posture.secondaryPaneRect != null) {
      left = widget.posture.secondaryPaneRect!.left + 16.0;
    }

    return Positioned(
      key: const ValueKey<String>('masked_toast_positioned'),
      left: left,
      right: right,
      top: top,
      child: ListenableBuilder(
        listenable: widget.controller,
        builder: (BuildContext context, _) {
          final MaskedToastEntry? entry = widget.controller.current;
          if (entry == null) {
            return const IgnorePointer(child: SizedBox.shrink());
          }

          final FortuneSemanticTheme semantic =
              FortuneSemanticTheme.of(context);
          final SemanticColorCard card = _resolveCard(semantic, entry.severity);

          return Material(
            type: MaterialType.transparency,
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420.0),
                child: BlocBuilder<AmountMaskCubit, AmountMaskState>(
                  builder: (BuildContext context, AmountMaskState maskState) {
                    final String safeText = maskState.masker.maskToastMessage(
                      context.trMsg(entry.rawMessage),
                    );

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
                            vertical: 6.0,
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
                                icon: Icons.close_rounded,
                                semanticsLabel: context.t('design_system.s_f2124779'),
                                onPressed: widget.controller.dismiss,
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
