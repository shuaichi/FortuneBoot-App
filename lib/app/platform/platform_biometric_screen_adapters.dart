import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:fortuneboot/core/platform/biometric_port.dart';
import 'package:fortuneboot/core/platform/screen_protection_port.dart';
import 'package:fortuneboot_ohos_security/fortuneboot_ohos_security.dart';
import 'package:local_auth/error_codes.dart' as auth_error;
import 'package:local_auth/local_auth.dart';

/// L1 三端单飞互斥生物识别认证适配器（Android / iOS `LocalAuthentication` + HarmonyOS `FortunebootOhosSecurity`）。
class PlatformBiometricAdapter implements BiometricPort {
  PlatformBiometricAdapter({
    LocalAuthentication? localAuth,
    FortunebootOhosSecurity? ohosSecurity,
    String? operatingSystemOverride,
  })  : _localAuth = localAuth ?? LocalAuthentication(),
        _ohosSecurity = ohosSecurity ?? FortunebootOhosSecurity(),
        _operatingSystemOverride = operatingSystemOverride;

  final LocalAuthentication _localAuth;
  final FortunebootOhosSecurity _ohosSecurity;
  final String? _operatingSystemOverride;

  bool _isAuthenticatingInFlight = false;

  bool get isAuthenticatingInFlight => _isAuthenticatingInFlight;

  bool get _isOhos {
    if (_operatingSystemOverride != null) {
      return _operatingSystemOverride == 'ohos';
    }
    return !kIsWeb && Platform.operatingSystem == 'ohos';
  }

  @override
  Future<BiometricCapabilitySnapshot> probeCapability() async {
    try {
      if (_isOhos) {
        final bool available = await _ohosSecurity.isBiometricAvailable();
        if (!available) {
          return BiometricCapabilitySnapshot.unsupported;
        }
        final Set<BiometricModality> modalities = <BiometricModality>{};
        if (await _ohosSecurity.isBiometricTypeAvailable('face')) {
          modalities.add(BiometricModality.face);
        }
        if (await _ohosSecurity.isBiometricTypeAvailable('fingerprint')) {
          modalities.add(BiometricModality.fingerprint);
        }
        if (modalities.isEmpty) {
          modalities.add(BiometricModality.strongGeneric);
        }
        return BiometricCapabilitySnapshot(
          isHardwareSupported: true,
          isEnrolled: true,
          availableModalities: modalities,
        );
      }

      final bool canCheck = await _localAuth.canCheckBiometrics;
      final bool deviceSupported = await _localAuth.isDeviceSupported();
      if (!canCheck && !deviceSupported) {
        return BiometricCapabilitySnapshot.unsupported;
      }
      final List<BiometricType> enrolled =
          await _localAuth.getAvailableBiometrics();
      final Set<BiometricModality> modalities = <BiometricModality>{
        for (final BiometricType t in enrolled)
          switch (t) {
            BiometricType.face => BiometricModality.face,
            BiometricType.fingerprint => BiometricModality.fingerprint,
            BiometricType.iris => BiometricModality.iris,
            BiometricType.strong ||
            BiometricType.weak =>
              BiometricModality.strongGeneric,
          },
      };
      return BiometricCapabilitySnapshot(
        isHardwareSupported: true,
        isEnrolled: enrolled.isNotEmpty,
        availableModalities: modalities,
      );
    } on Object {
      return BiometricCapabilitySnapshot.unsupported;
    }
  }

  @override
  Future<BiometricAuthOutcome> authenticateSingleFlight({
    required String localizedReason,
    Duration timeout = const Duration(seconds: 30),
  }) async {
    if (_isAuthenticatingInFlight) {
      return BiometricAuthOutcome.busyInFlight;
    }
    _isAuthenticatingInFlight = true;
    try {
      if (_isOhos) {
        final String rawStatus = await _ohosSecurity
            .authenticateBiometrics(localizedReason: localizedReason)
            .timeout(
              timeout,
              onTimeout: () => 'unavailable',
            );
        return switch (rawStatus) {
          'authenticated' => BiometricAuthOutcome.authenticated,
          'cancelled' => BiometricAuthOutcome.canceledByUser,
          'locked_out' => BiometricAuthOutcome.lockedOut,
          'not_enrolled' => BiometricAuthOutcome.notEnrolled,
          'failed' => BiometricAuthOutcome.failed,
          'unavailable' || _ => BiometricAuthOutcome.hardwareUnavailable,
        };
      }

      final bool authenticated = await _localAuth
          .authenticate(
            localizedReason: localizedReason,
            options: const AuthenticationOptions(
              biometricOnly: true,
              stickyAuth: true,
            ),
          )
          .timeout(timeout);
      return authenticated
          ? BiometricAuthOutcome.authenticated
          : BiometricAuthOutcome.canceledByUser;
    } on TimeoutException {
      return BiometricAuthOutcome.hardwareUnavailable;
    } on PlatformException catch (e) {
      return switch (e.code) {
        auth_error.lockedOut ||
        auth_error.permanentlyLockedOut =>
          BiometricAuthOutcome.lockedOut,
        auth_error.notEnrolled => BiometricAuthOutcome.notEnrolled,
        auth_error.notAvailable ||
        auth_error.passcodeNotSet =>
          BiometricAuthOutcome.hardwareUnavailable,
        _ => BiometricAuthOutcome.failed,
      };
    } on Object {
      return BiometricAuthOutcome.hardwareUnavailable;
    } finally {
      _isAuthenticatingInFlight = false;
    }
  }
}

/// L1 三端防截屏/录屏与切后台 `sigma=18` 高斯防窥遮罩适配器。
///
/// - HarmonyOS：调用 `FortunebootOhosSecurity.setScreenCaptureAllowed(!blocked)`；
/// - Android / iOS：优先同步原生宿主 `MethodChannel('fortuneboot/screen_capture_protection')`
///   （兼容备用通道 `'fortuneboot/screen_protection'`），容错 `MissingPluginException` 返回安全状态。
class PlatformScreenProtectionAdapter implements ScreenProtectionPort {
  PlatformScreenProtectionAdapter({
    MethodChannel? primaryNativeChannel,
    MethodChannel? fallbackNativeChannel,
    FortunebootOhosSecurity? ohosSecurity,
    String? operatingSystemOverride,
  })  : _primaryChannel = primaryNativeChannel ??
            const MethodChannel(hostNativeChannelName),
        _fallbackChannel = fallbackNativeChannel ??
            const MethodChannel(aliasChannelName),
        _ohosSecurity = ohosSecurity ?? FortunebootOhosSecurity(),
        _operatingSystemOverride = operatingSystemOverride;

  /// Android `MainActivity.kt:197` 与 iOS `SceneDelegate.swift:6` 既有注册通道名。
  static const String hostNativeChannelName =
      'fortuneboot/screen_capture_protection';

  /// 兼容别名通道名。
  static const String aliasChannelName = 'fortuneboot/screen_protection';

  final MethodChannel _primaryChannel;
  final MethodChannel _fallbackChannel;
  final FortunebootOhosSecurity _ohosSecurity;
  final String? _operatingSystemOverride;
  final StreamController<ScreenPrivacyState> _controller =
      StreamController<ScreenPrivacyState>.broadcast();

  ScreenPrivacyState _state = ScreenPrivacyState.initialProtected;
  bool _lastNativeSyncSucceeded = true;

  bool get lastNativeSyncSucceeded => _lastNativeSyncSucceeded;

  bool get _isOhos {
    if (_operatingSystemOverride != null) {
      return _operatingSystemOverride == 'ohos';
    }
    return !kIsWeb && Platform.operatingSystem == 'ohos';
  }

  @override
  ScreenPrivacyState get currentState => _state;

  @override
  Stream<ScreenPrivacyState> get privacyStateChanges => _controller.stream;

  @override
  Future<void> setScreenCaptureBlocked({required bool blocked}) async {
    final bool allowed = !blocked;
    _lastNativeSyncSucceeded = await _applyNativeCapturePolicy(allowed);
    _state = ScreenPrivacyState(
      screenCaptureBlocked: blocked,
      backgroundBlurActive: _state.backgroundBlurActive,
      blurSigma: _state.blurSigma,
    );
    if (!_controller.isClosed) {
      _controller.add(_state);
    }
  }

  @override
  Future<void> setBackgroundPrivacyMaskActive({required bool active}) async {
    _state = ScreenPrivacyState(
      screenCaptureBlocked: _state.screenCaptureBlocked,
      backgroundBlurActive: active,
    );
    if (!_controller.isClosed) {
      _controller.add(_state);
    }
  }

  Future<bool> _applyNativeCapturePolicy(bool allowed) async {
    if (kIsWeb && _operatingSystemOverride == null) {
      return false;
    }
    if (_isOhos) {
      try {
        await _ohosSecurity.setScreenCaptureAllowed(allowed);
        return true;
      } on MissingPluginException {
        return false;
      } on PlatformException {
        return false;
      }
    }

    final Map<String, Object?> payload = <String, Object?>{'allowed': allowed};
    try {
      await _primaryChannel.invokeMethod<void>(
        'setScreenCaptureAllowed',
        payload,
      );
      return true;
    } on MissingPluginException {
      try {
        await _fallbackChannel.invokeMethod<void>(
          'setScreenCaptureAllowed',
          payload,
        );
        return true;
      } on MissingPluginException {
        return false;
      } on PlatformException {
        return false;
      }
    } on PlatformException {
      return false;
    }
  }

  Future<void> dispose() async {
    await _controller.close();
  }
}
