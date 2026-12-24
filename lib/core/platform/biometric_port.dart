import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

/// 设备生物识别模态类型。
enum BiometricModality {
  none,
  fingerprint,
  face,
  iris,
  strongGeneric,
}

/// 单飞生物识别认证结果枚举。
enum BiometricAuthOutcome {
  authenticated,
  canceledByUser,
  lockedOut,
  notEnrolled,
  hardwareUnavailable,
  busyInFlight,
  failed,
}

/// 生物识别硬件探测快照。
@immutable
class BiometricCapabilitySnapshot extends Equatable {
  const BiometricCapabilitySnapshot({
    required this.isHardwareSupported,
    required this.isEnrolled,
    this.availableModalities = const <BiometricModality>{},
  });

  static const BiometricCapabilitySnapshot unsupported =
      BiometricCapabilitySnapshot(
        isHardwareSupported: false,
        isEnrolled: false,
      );

  final bool isHardwareSupported;
  final bool isEnrolled;
  final Set<BiometricModality> availableModalities;

  bool get canAuthenticate => isHardwareSupported && isEnrolled;

  @override
  List<Object?> get props => <Object?>[
        isHardwareSupported,
        isEnrolled,
        availableModalities,
      ];
}

/// 三端生物识别单飞认证端口抽象（Android BiometricPrompt / iOS LocalAuthentication / HarmonyOS UserAuth）。
abstract interface class BiometricPort {
  Future<BiometricCapabilitySnapshot> probeCapability();

  /// 发起单飞互斥生物识别认证（若已有在途认证请求直接返回 `BiometricAuthOutcome.busyInFlight`）。
  Future<BiometricAuthOutcome> authenticateSingleFlight({
    required String localizedReason,
    Duration timeout = const Duration(seconds: 30),
  });
}
