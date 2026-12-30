import 'package:fortuneboot/app/platform/platform_biometric_screen_adapters.dart';
import 'package:fortuneboot/app/platform/platform_media_document_adapters.dart';
import 'package:fortuneboot/app/platform/platform_secure_vault_adapter.dart';
import 'package:fortuneboot/core/core.dart';

export 'platform_biometric_screen_adapters.dart';
export 'platform_media_document_adapters.dart';
export 'platform_secure_vault_adapter.dart';

/// L1 三端平台端口与五阶段升级迁移器统一装配注册表（通过 `L1 -> L4B` 单向依赖倒置注入）。
class PlatformPortRegistry {
  const PlatformPortRegistry({
    required this.secureVault,
    required this.biometric,
    required this.screenProtection,
    required this.filePicker,
    required this.imageSave,
    required this.documentExport,
    required this.ohosSnapshotBridge,
    required this.legacyPreferencesDriver,
    required this.legacyVerifierDriver,
    this.qrScanner = const MethodChannelQrScannerAdapter(),
    this.appUpdater = const MethodChannelAppUpdaterAdapter(),
  });

  /// 创建生产环境真实三端绑定（自动按运行时 `Platform.operatingSystem` 分流 Android / iOS / HarmonyOS）。
  factory PlatformPortRegistry.createRuntime({
    String? operatingSystemOverride,
  }) {
    final bool? isOhosOverride = operatingSystemOverride == null
        ? null
        : operatingSystemOverride == 'ohos';
    return PlatformPortRegistry(
      secureVault: PlatformSecureVaultAdapter(
        operatingSystemOverride: operatingSystemOverride,
      ),
      biometric: PlatformBiometricAdapter(
        operatingSystemOverride: operatingSystemOverride,
      ),
      screenProtection: PlatformScreenProtectionAdapter(
        operatingSystemOverride: operatingSystemOverride,
      ),
      filePicker: PlatformFilePickerAdapter(
        operatingSystemOverride: operatingSystemOverride,
      ),
      imageSave: PlatformImageSaveAdapter(
        operatingSystemOverride: operatingSystemOverride,
      ),
      documentExport: PlatformDocumentExportAdapter(
        operatingSystemOverride: operatingSystemOverride,
      ),
      ohosSnapshotBridge: OhosDesktopSnapshotBridge(
        isOhosPlatformOverride: isOhosOverride,
      ),
      legacyPreferencesDriver: SharedPreferencesLegacyDriver(),
      legacyVerifierDriver: PlatformLegacyVerifierDriver(
        operatingSystemOverride: operatingSystemOverride,
      ),
    );
  }

  final SecureVaultPort secureVault;
  final BiometricPort biometric;
  final ScreenProtectionPort screenProtection;
  final FilePickerPort filePicker;
  final ImageSavePort imageSave;
  final DocumentExportPort documentExport;
  final OhosDesktopSnapshotBridge ohosSnapshotBridge;
  final LegacyPreferencesDriver legacyPreferencesDriver;
  final LegacyVerifierDriver legacyVerifierDriver;
  final QrScannerPort qrScanner;
  final AppUpdaterPort appUpdater;

  /// 构建绑定当前端口注册表的全量 53 键五阶段崩溃安全迁移器。
  LegacyStorageMigrator createLegacyStorageMigrator() {
    return LegacyStorageMigrator(
      preferencesDriver: legacyPreferencesDriver,
      legacyVerifierDriver: legacyVerifierDriver,
      secureVault: secureVault,
      ohosSnapshotBridge: ohosSnapshotBridge,
    );
  }
}
