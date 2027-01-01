import 'dart:async';

import 'package:flutter/material.dart';
import 'package:fortuneboot/core/security/app_lock_controller.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

/// `L1` 全局前后台防窥监听器（`PrivacyBlurObserver` · 对齐《卷 B-02 §3.4》与《卷 C-01 §4.4 图 3》）。
///
/// 【关键安全时序】
/// 1. 收到 `inactive / hidden / paused` 时：**同一帧内**立即挂载 `BackdropFilter(sigmaX: 18, sigmaY: 18)`
///    顶层防窥遮罩，并同步通知 `AppLockController.onAppBackgrounded()` 启动单调时钟宽限计时；
/// 2. 收到 `resumed` 时：**先同步调用** `AppLockController.onAppForegrounded()` 完成单调时钟宽限裁决
///    （若超期则 `HigAppLockOverlay` 在同一帧内已处于锁定挂载态，0 帧明文泄露！），再卸载瞬态后台遮罩，
///    最后异步非阻塞触发 `onForegroundResumedAsync`（重放 `ServerRevocationOutboxStore` 与鸿蒙墓碑补偿）。
class PrivacyBlurObserver extends StatefulWidget {
  const PrivacyBlurObserver({
    required this.appLockController,
    required this.child,
    super.key,
    this.onForegroundResumedAsync,
    this.onBackgroundPausedAsync,
  });

  final AppLockController appLockController;
  final Widget child;
  final Future<void> Function()? onForegroundResumedAsync;
  final Future<void> Function()? onBackgroundPausedAsync;

  @override
  State<PrivacyBlurObserver> createState() => PrivacyBlurObserverState();
}

class PrivacyBlurObserverState extends State<PrivacyBlurObserver>
    with WidgetsBindingObserver {
  bool _isBackgroundBlurActive = false;

  bool get isBackgroundBlurActive => _isBackgroundBlurActive;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final AppLifecycleState? initial = WidgetsBinding.instance.lifecycleState;
    if (initial != null && _shouldShieldForLifecycle(initial)) {
      _isBackgroundBlurActive = true;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  static bool _shouldShieldForLifecycle(AppLifecycleState state) {
    return state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    handleLifecycleTransition(state);
  }

  /// 支持 `WidgetsBinding` 生命周期回调与测试环境编程式精确注入。
  void handleLifecycleTransition(AppLifecycleState nextState) {
    if (_shouldShieldForLifecycle(nextState)) {
      widget.appLockController.onAppBackgrounded();
      if (!_isBackgroundBlurActive && mounted) {
        setState(() {
          _isBackgroundBlurActive = true;
        });
      }
      if (nextState == AppLifecycleState.paused) {
        final Future<void> Function()? pauseHook =
            widget.onBackgroundPausedAsync;
        if (pauseHook != null) {
          unawaited(pauseHook());
        }
      }
      return;
    }

    if (nextState == AppLifecycleState.resumed) {
      // 铁律：必须在卸载后台防窥盾前同步裁决单调时钟宽限期，确保超期重锁零帧裸露！
      widget.appLockController.onAppForegrounded();
      if (_isBackgroundBlurActive && mounted) {
        setState(() {
          _isBackgroundBlurActive = false;
        });
      }
      final Future<void> Function()? hook = widget.onForegroundResumedAsync;
      if (hook != null) {
        unawaited(hook());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;

    return Stack(
      key: const ValueKey<String>('privacy_blur_observer_stack'),
      fit: StackFit.expand,
      children: <Widget>[
        // 恒定索引 0：永不随防窥盾显隐增删移动底层子树，100% 保护 StableEditorHost 零断焦！
        ExcludeSemantics(
          excluding: _isBackgroundBlurActive,
          child: IgnorePointer(
            ignoring: _isBackgroundBlurActive,
            child: widget.child,
          ),
        ),
        if (_isBackgroundBlurActive)
          Positioned.fill(
            key: const ValueKey<String>('privacy_blur_shield_layer'),
            child: AbsorbPointer(
              child: HigFrostedSecurityBackdrop(
                backdropFilterKey:
                    const ValueKey<String>('privacy_blur_backdrop_filter'),
                scrimAlpha: 0.90,
                child: Center(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: surfaces.cardPrimary,
                      borderRadius: BorderRadius.circular(18.0),
                      border: Border.all(color: surfaces.cardDivider),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24.0,
                        vertical: 20.0,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(
                            Icons.privacy_tip_rounded,
                            size: 32.0,
                            color: semantic.focusBlue.foreground,
                          ),
                          const SizedBox(height: 10.0),
                          BalancedCjkLabel(
                            context.t('app.s_70e57e2a'),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 15.0,
                              fontWeight: FontWeight.w700,
                              color: surfaces.primaryInk,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
