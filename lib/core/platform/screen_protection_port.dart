import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

/// 切后台隐私高斯模糊标准半径（对齐 UML 图 3 / §4.1 `sigma = 18`）。
const double kPrivacyBackgroundBlurSigma = 18.0;

/// 屏幕截屏保护与后台防窥遮罩状态快照。
@immutable
class ScreenPrivacyState extends Equatable {
  const ScreenPrivacyState({
    required this.screenCaptureBlocked,
    required this.backgroundBlurActive,
    this.blurSigma = kPrivacyBackgroundBlurSigma,
  });

  static const ScreenPrivacyState initialProtected = ScreenPrivacyState(
    screenCaptureBlocked: true,
    backgroundBlurActive: false,
  );

  final bool screenCaptureBlocked;
  final bool backgroundBlurActive;
  final double blurSigma;

  @override
  List<Object?> get props => <Object?>[
        screenCaptureBlocked,
        backgroundBlurActive,
        blurSigma,
      ];
}

/// 三端防截屏/录屏与切后台高斯防窥遮罩端口抽象。
abstract interface class ScreenProtectionPort {
  ScreenPrivacyState get currentState;

  Stream<ScreenPrivacyState> get privacyStateChanges;

  Future<void> setScreenCaptureBlocked({required bool blocked});

  Future<void> setBackgroundPrivacyMaskActive({required bool active});
}
