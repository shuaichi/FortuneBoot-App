import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

/// 仅在行组件处于 `240ms` 预选中微高亮窗口（`isArmedPredicate() == true`）时才加入水平拖拽竞技场的手势识别器。
///
/// 【五态正交核心机制 / 防误报】
/// - 未预选中（单次按下直接左滑 / 直接右滑）时：[addAllowedPointer] 在 `0ms` 直接放弃入场，
///   父级 `PageView` 零竞争、零延迟（`0ms`）无感切换主标签页（`流水 <-> 总览 / 资产`）；
/// - 已预选中（第一次轻点在 `<= 220ms` & 位移 `<= 10pt` 内抬起后的 `240ms` 窗口内第二次按下拖动）时：
///   本识别器入场并主动赢取水平拖拽竞技场，锁止父级 `PageView` 切页，驱动行卡片 `1:1` 跟手滑出「复制同款」或「记退款」动作槽。
class _TapArmedHorizontalDragRecognizer
    extends HorizontalDragGestureRecognizer {
  _TapArmedHorizontalDragRecognizer({
    required this.isArmedPredicate,
    super.debugOwner,
  });

  bool Function() isArmedPredicate;

  @override
  void addAllowedPointer(PointerDownEvent event) {
    if (!isArmedPredicate()) {
      return;
    }
    super.addAllowedPointer(event);
  }
}

/// `UI-P13` 流水列表行五态正交手势识别容器（单击详情 / 单击右滑复制同款 / 单击左滑记退款 / 直接左右滑 `0ms` 切页）。
class FbTapThenSwipeBillRow extends StatefulWidget {
  const FbTapThenSwipeBillRow({
    required this.bill,
    required this.child,
    required this.onSingleTap,
    required this.onTriggerCopySame,
    required this.onTriggerRefund,
    required this.onIneligibleRefundHint,
    this.enabled = true,
    super.key,
  });

  static const Duration maxTapHoldDuration = Duration(milliseconds: 220);
  static const double maxTapSlopPt = 10.0;
  static const Duration armedObservationWindow = Duration(milliseconds: 240);
  static const double actionCommitThresholdPt = 56.0;
  static const double maxVisualSlidePt = 108.0;

  final FortuneBillDto bill;
  final Widget child;
  final VoidCallback onSingleTap;
  final VoidCallback onTriggerCopySame;
  final VoidCallback onTriggerRefund;
  final VoidCallback onIneligibleRefundHint;
  final bool enabled;

  @override
  State<FbTapThenSwipeBillRow> createState() => _FbTapThenSwipeBillRowState();
}

class _FbTapThenSwipeBillRowState extends State<FbTapThenSwipeBillRow>
    with TickerProviderStateMixin {
  late final AnimationController _armWindowController;
  late final AnimationController _reboundController;

  DateTime? _tapDownTimestamp;
  Offset? _tapDownGlobalPos;
  bool _isArmed = false;
  bool _isDraggingArmed = false;
  bool _thresholdHapticFired = false;
  double _rawDragDx = 0.0;
  double _visualDx = 0.0;
  double _reboundStartDx = 0.0;

  @override
  void initState() {
    super.initState();
    _armWindowController = AnimationController(
      vsync: this,
      duration: FbTapThenSwipeBillRow.armedObservationWindow,
    )..addStatusListener((AnimationStatus status) {
        if (status == AnimationStatus.completed &&
            mounted &&
            _isArmed &&
            !_isDraggingArmed) {
          setState(() {
            _isArmed = false;
          });
          widget.onSingleTap();
        }
      });

    _reboundController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    )..addListener(() {
        if (!mounted) {
          return;
        }
        final double t = Curves.easeOutCubic.transform(_reboundController.value);
        setState(() {
          _visualDx = _reboundStartDx * (1.0 - t);
        });
      });
  }

  @override
  void dispose() {
    _armWindowController.dispose();
    _reboundController.dispose();
    super.dispose();
  }

  void _handleTapDown(TapDownDetails details) {
    if (!widget.enabled) {
      return;
    }
    _tapDownTimestamp = DateTime.now();
    _tapDownGlobalPos = details.globalPosition;
  }

  void _handleTapUp(TapUpDetails details) {
    if (!widget.enabled) {
      widget.onSingleTap();
      return;
    }
    // 窗口期内连续第二次快点且未发生拖拽：不吞点击，立即取消观察窗并打开账单详情 Sheet。
    if (_isArmed && !_isDraggingArmed) {
      _armWindowController.stop();
      setState(() {
        _isArmed = false;
      });
      widget.onSingleTap();
      return;
    }

    final DateTime now = DateTime.now();
    final Duration hold = _tapDownTimestamp == null
        ? Duration.zero
        : now.difference(_tapDownTimestamp!);
    final double moveDist = _tapDownGlobalPos == null
        ? 0.0
        : (details.globalPosition - _tapDownGlobalPos!).distance;

    if (hold <= FbTapThenSwipeBillRow.maxTapHoldDuration &&
        moveDist <= FbTapThenSwipeBillRow.maxTapSlopPt) {
      setState(() {
        _isArmed = true;
      });
      _armWindowController.forward(from: 0.0);
    } else {
      widget.onSingleTap();
    }
  }

  void _handleArmedDragStart(DragStartDetails details) {
    if (!_isArmed) {
      return;
    }
    _armWindowController.stop();
    _reboundController.stop();
    setState(() {
      _isDraggingArmed = true;
      _thresholdHapticFired = false;
      _rawDragDx = 0.0;
      _visualDx = 0.0;
    });
  }

  void _handleArmedDragUpdate(DragUpdateDetails details) {
    if (!_isDraggingArmed) {
      return;
    }
    final double nextRaw = _rawDragDx + details.delta.dx;
    final bool eligibleRefund = widget.bill.isRefundableExpense;
    late final double nextVisual;
    if (nextRaw >= 0.0) {
      nextVisual = nextRaw.clamp(0.0, FbTapThenSwipeBillRow.maxVisualSlidePt);
    } else if (eligibleRefund) {
      nextVisual = nextRaw.clamp(-FbTapThenSwipeBillRow.maxVisualSlidePt, 0.0);
    } else {
      // 非可退支出单向左滑施加橡皮筋阻尼，视觉提示不可直接记退款。
      nextVisual = (nextRaw * 0.36).clamp(-44.0, 0.0);
    }

    final bool crossedRight =
        nextVisual >= FbTapThenSwipeBillRow.actionCommitThresholdPt;
    final bool crossedLeft = eligibleRefund &&
        nextVisual <= -FbTapThenSwipeBillRow.actionCommitThresholdPt;
    if ((crossedRight || crossedLeft) && !_thresholdHapticFired) {
      _thresholdHapticFired = true;
      unawaited(HapticFeedback.selectionClick());
    } else if (!crossedRight && !crossedLeft && _thresholdHapticFired) {
      _thresholdHapticFired = false;
    }

    setState(() {
      _rawDragDx = nextRaw;
      _visualDx = nextVisual;
    });
  }

  void _handleArmedDragEnd(DragEndDetails details) {
    if (!_isDraggingArmed) {
      return;
    }
    final double settledVisual = _visualDx;
    final double settledRaw = _rawDragDx;
    final bool eligibleRefund = widget.bill.isRefundableExpense;

    setState(() {
      _isArmed = false;
      _isDraggingArmed = false;
      _thresholdHapticFired = false;
      _rawDragDx = 0.0;
      _reboundStartDx = settledVisual;
    });
    _reboundController.forward(from: 0.0);

    if (settledVisual >= FbTapThenSwipeBillRow.actionCommitThresholdPt) {
      TelemetryCounterAccumulator.record(
        TelemetryEventKeys.gestureTapSwipeCopy,
      );
      widget.onTriggerCopySame();
    } else if (eligibleRefund &&
        settledVisual <= -FbTapThenSwipeBillRow.actionCommitThresholdPt) {
      TelemetryCounterAccumulator.record(
        TelemetryEventKeys.gestureTapSwipeRefund,
      );
      widget.onTriggerRefund();
    } else if (!eligibleRefund && settledRaw <= -24.0) {
      widget.onIneligibleRefundHint();
    }
  }

  void _handleArmedDragCancel() {
    if (!_isDraggingArmed && !_isArmed) {
      return;
    }
    _armWindowController.stop();
    setState(() {
      _isArmed = false;
      _isDraggingArmed = false;
      _thresholdHapticFired = false;
      _rawDragDx = 0.0;
      _reboundStartDx = _visualDx;
    });
    if (_visualDx.abs() > 0.5) {
      _reboundController.forward(from: 0.0);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) {
      return GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: widget.onSingleTap,
        child: widget.child,
      );
    }

    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final bool showingRightCopySlot = _visualDx > 1.0;
    final bool showingLeftRefundSlot = _visualDx < -1.0;
    final bool copyLocked =
        _visualDx >= FbTapThenSwipeBillRow.actionCommitThresholdPt;
    final bool refundLocked = widget.bill.isRefundableExpense &&
        _visualDx <= -FbTapThenSwipeBillRow.actionCommitThresholdPt;

    return RawGestureDetector(
      behavior: HitTestBehavior.translucent,
      gestures: <Type, GestureRecognizerFactory>{
        TapGestureRecognizer:
            GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
          TapGestureRecognizer.new,
          (TapGestureRecognizer instance) {
            instance
              ..onTapDown = _handleTapDown
              ..onTapUp = _handleTapUp;
          },
        ),
        _TapArmedHorizontalDragRecognizer: GestureRecognizerFactoryWithHandlers<
            _TapArmedHorizontalDragRecognizer>(
          () => _TapArmedHorizontalDragRecognizer(
            isArmedPredicate: () => _isArmed || _isDraggingArmed,
            debugOwner: this,
          ),
          (_TapArmedHorizontalDragRecognizer instance) {
            instance
              ..isArmedPredicate = (() => _isArmed || _isDraggingArmed)
              ..onStart = _handleArmedDragStart
              ..onUpdate = _handleArmedDragUpdate
              ..onEnd = _handleArmedDragEnd
              ..onCancel = _handleArmedDragCancel;
          },
        ),
      },
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          if (showingRightCopySlot)
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 10.0),
                child: DecoratedBox(
                  key: ValueKey<String>(
                    'bill_row_swipe_copy_slot_${widget.bill.billId}',
                  ),
                  decoration: BoxDecoration(
                    color: copyLocked
                        ? semantic.focusBlue.solidFill
                        : semantic.focusBlue.tintSurface,
                    borderRadius: BorderRadius.circular(16.0),
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(
                            Icons.copy_all_rounded,
                            size: 18.0,
                            color: copyLocked
                                ? semantic.focusBlue.onSolidForeground
                                : semantic.focusBlue.foreground,
                          ),
                          const SizedBox(width: 6.0),
                          Text(
                            context.t('bills.gesture.copy_same'),
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: copyLocked
                                  ? semantic.focusBlue.onSolidForeground
                                  : semantic.focusBlue.foreground,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          if (showingLeftRefundSlot)
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 10.0),
                child: DecoratedBox(
                  key: ValueKey<String>(
                    'bill_row_swipe_refund_slot_${widget.bill.billId}',
                  ),
                  decoration: BoxDecoration(
                    color: refundLocked
                        ? semantic.systemSuccessTeal.solidFill
                        : semantic.systemSuccessTeal.tintSurface,
                    borderRadius: BorderRadius.circular(16.0),
                  ),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(
                            Icons.keyboard_return_rounded,
                            size: 18.0,
                            color: refundLocked
                                ? semantic.systemSuccessTeal.onSolidForeground
                                : semantic.systemSuccessTeal.foreground,
                          ),
                          const SizedBox(width: 6.0),
                          Text(
                            context.t('bills.gesture.record_refund'),
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: refundLocked
                                  ? semantic.systemSuccessTeal.onSolidForeground
                                  : semantic.systemSuccessTeal.foreground,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          Transform.translate(
            offset: Offset(_visualDx, 0.0),
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16.0),
                border: _isArmed
                    ? Border.all(
                        color: semantic.focusBlue.foreground,
                        width: 1.4,
                      )
                    : null,
              ),
              child: widget.child,
            ),
          ),
        ],
      ),
    );
  }
}

/// 流水列表与详情通用的关联退款语义徽标（自动响应 `AmountMaskCubit` 隐身遮蔽）。
class FbBillRefundStatusBadge extends StatelessWidget {
  const FbBillRefundStatusBadge({
    required this.bill,
    required this.currencyPrefix,
    required this.hideAmounts,
    super.key,
  });

  final FortuneBillDto bill;
  final String currencyPrefix;
  final bool hideAmounts;

  @override
  Widget build(BuildContext context) {
    if (!bill.isRefundBill && !bill.hasRefundActivity) {
      return const SizedBox.shrink();
    }
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final SemanticColorCard tone = semantic.systemSuccessTeal;
    late final String badgeText;
    if (bill.isRefundBill) {
      badgeText = context.t('bills.refund.badge_refund_bill');
    } else if (bill.refundStatus == 'FULL' ||
        (bill.effectiveRefundableRemaining.isZero &&
            bill.effectiveRefundedAmount.isPositive)) {
      badgeText = context.t('bills.refund.badge_full');
    } else if (hideAmounts) {
      badgeText = context.t('bills.refund.badge_partial_masked');
    } else {
      badgeText = context.t(
        'bills.refund.badge_partial',
        <String, Object?>{
          'p0':
              '$currencyPrefix${bill.effectiveRefundedAmount.abs().toWireFixed2()}',
        },
      );
    }

    return DecoratedBox(
      key: ValueKey<String>('bill_refund_badge_${bill.billId}'),
      decoration: BoxDecoration(
        color: tone.tintSurface,
        borderRadius: BorderRadius.circular(8.0),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 2.0),
        child: Text(
          badgeText,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 11.0,
            fontWeight: FontWeight.w700,
            color: tone.foreground,
          ),
        ),
      ),
    );
  }
}
