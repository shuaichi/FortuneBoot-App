import 'package:flutter/material.dart';
import 'package:fortuneboot/design_system/components/hig_touch_targets.dart';
import 'package:fortuneboot/design_system/theme/fortune_semantic_theme.dart';
import 'package:fortuneboot/design_system/typography/balanced_cjk_label.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

/// 模块级五态加载统一视图状态枚举（对齐《卷 A-02 §6 第 3 点》）。
enum ModuleLoadPhase {
  loadingSkeleton,
  empty,
  ready,
  partialError,
  networkDisconnected,
}

/// 骨架屏脉冲动画与 `opacity: 1.0` 可读文案物理彻底解耦组件（对齐《卷 A-02 §6 第 3 点》）。
///
/// 【工程约束 / 防误报】
/// 1. `animate-pulse`（`opacity: 0.50 ~ 1.0`）**严格仅作用于 `ExcludeSemantics` 包裹的装饰占位色块**；
/// 2. 可读加载状态文案 [statusLabel] 置于 `FadeTransition` 动画层**外部**，恒定保持 `opacity: 1.0`
///    （亮色 `#475569` / `#F2F2F7` = `6.79:1`，暗色 `#A1A1AA` / `#000000` = `8.19:1`）；
/// 3. 当系统无障碍开启减弱动态效果（`MediaQuery.disableAnimations == true`）或 [enableLivePulse] 为 `false` 时，
///    自动停用脉冲动画并固定不透明度为 `1.0`；全部颜色 100% 取自 58 色注册白名单。
class HigDecoupledPulseSkeleton extends StatefulWidget {
  const HigDecoupledPulseSkeleton({
    required this.statusLabel,
    super.key,
    this.placeholderBarCount = 3,
    this.enableLivePulse = true,
  });

  final String statusLabel;
  final int placeholderBarCount;
  final bool enableLivePulse;

  @override
  State<HigDecoupledPulseSkeleton> createState() =>
      HigDecoupledPulseSkeletonState();
}

class HigDecoupledPulseSkeletonState extends State<HigDecoupledPulseSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double> _pulseOpacity;
  bool _isAnimatingPulse = false;

  /// 暴露当前脉冲动画激活状态（供无障碍 `disableAnimations` 解耦门禁断言）。
  bool get isAnimatingPulse => _isAnimatingPulse;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
      value: 1.0,
    );
    _pulseOpacity = Tween<double>(begin: 0.50, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimationPolicy();
  }

  @override
  void didUpdateWidget(covariant HigDecoupledPulseSkeleton oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncAnimationPolicy();
  }

  void _syncAnimationPolicy() {
    final bool systemDisableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final bool shouldAnimate =
        widget.enableLivePulse && !systemDisableAnimations;
    if (shouldAnimate && !_isAnimatingPulse) {
      _isAnimatingPulse = true;
      _pulseController.repeat(reverse: true);
    } else if (!shouldAnimate && _isAnimatingPulse) {
      _isAnimatingPulse = false;
      _pulseController
        ..stop()
        ..value = 1.0;
    } else if (!shouldAnimate) {
      _pulseController.value = 1.0;
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final int barCount = widget.placeholderBarCount.clamp(1, 6);

    return DecoratedBox(
      key: const ValueKey<String>('hig_decoupled_pulse_skeleton_root'),
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            // 可读文案严格位于 FadeTransition 脉冲动画层外部，恒保 opacity == 1.0
            Semantics(
              liveRegion: true,
              child: BalancedCjkLabel(
                widget.statusLabel,
                key: const ValueKey<String>(
                  'hig_decoupled_skeleton_readable_label',
                ),
                style: TextStyle(
                  fontSize: 13.0,
                  fontWeight: FontWeight.w600,
                  color: surfaces.mutedInk,
                ),
              ),
            ),
            const SizedBox(height: 12.0),
            // 脉冲层严格包裹 ExcludeSemantics，仅供视觉占位
            ExcludeSemantics(
              key: const ValueKey<String>(
                'hig_decoupled_skeleton_decorative_bars',
              ),
              child: FadeTransition(
                opacity: _pulseOpacity,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    for (int i = 0; i < barCount; i++) ...<Widget>[
                      if (i > 0) const SizedBox(height: 10.0),
                      FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: i == barCount - 1 ? 0.68 : 1.0,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: surfaces.insetSurface,
                            borderRadius: BorderRadius.circular(8.0),
                            border: Border.all(color: surfaces.cardDivider),
                          ),
                          child: const SizedBox(height: 18.0),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 模块级局部失败原地重试卡片（不拖垮其余已成功模块，重试按钮恒 `>= 44×44pt`）。
class HigModuleInlineRetryCard extends StatelessWidget {
  const HigModuleInlineRetryCard({
    required this.title,
    required this.message,
    required this.onRetry,
    super.key,
    this.retryLabel = '原地重试',
    this.isNetworkDisconnected = false,
  });

  final String title;
  final String message;
  final VoidCallback onRetry;
  final String retryLabel;
  final bool isNetworkDisconnected;

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final SemanticColorCard toneCard = isNetworkDisconnected
        ? semantic.pendingAmber
        : semantic.dangerCrimson;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: toneCard.tintSurface,
        borderRadius: BorderRadius.circular(14.0),
        border: Border.all(color: toneCard.foreground),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            BalancedCjkLabel(
              title,
              style: TextStyle(
                fontSize: 13.0,
                fontWeight: FontWeight.w700,
                color: toneCard.foreground,
              ),
            ),
            const SizedBox(height: 6.0),
            Text(
              message,
              style: TextStyle(
                fontSize: 12.0,
                fontWeight: FontWeight.w500,
                color: surfaces.primaryInk,
              ),
            ),
            const SizedBox(height: 10.0),
            Align(
              alignment: Alignment.centerLeft,
              child: HigButton(
                label: (context.isEn && retryLabel == '原地重试') ? 'Retry' : retryLabel,
                variant: HigButtonVariant.secondary,
                leadingIcon: Icons.refresh_outlined,
                onPressed: onRetry,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 模块级轻量空态提示卡片（58 色中性底板 + 可选 `>= 44×44pt` 引导动作）。
class HigModuleEmptyStateCard extends StatelessWidget {
  const HigModuleEmptyStateCard({
    required this.title,
    required this.subtitle,
    super.key,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            BalancedCjkLabel(
              title,
              style: TextStyle(
                fontSize: 14.0,
                fontWeight: FontWeight.w700,
                color: surfaces.primaryInk,
              ),
            ),
            const SizedBox(height: 6.0),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 12.0,
                color: surfaces.mutedInk,
              ),
            ),
            if (actionLabel != null && onAction != null) ...<Widget>[
              const SizedBox(height: 12.0),
              Align(
                alignment: Alignment.centerLeft,
                child: HigButton(
                  label: actionLabel!,
                  variant: HigButtonVariant.secondary,
                  onPressed: onAction,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
