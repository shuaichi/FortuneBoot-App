import 'package:equatable/equatable.dart';
import 'package:flutter/services.dart';
import 'package:meta/meta.dart';

/// 三端零 Pub 插件依赖原生相机扫码与相册选图识码统一通道名称。
const String kQrScannerChannelName = 'com.fortuneboot/qr_scanner';

/// 扫码或图片识码执行状态分类。
enum QrScanOutcomeStatus {
  /// 成功识别出非空二维码原文（如 `fortuneboot-pin://pair?...`、完整 64 位指纹或 `https://...`）。
  decoded,

  /// 用户主动点击关闭按钮或返回键取消扫码（零报错提示）。
  cancelled,

  /// 当前运行平台不支持原生摄像头（如桌面端 / Web 端或无摄像头设备），引导从文件选二维码截图或直接粘贴配对码。
  unsupportedCameraFallback,

  /// 用户拒绝授予相机权限且未从相册选图。
  permissionDenied,

  /// 所选相册图片中未检出有效二维码。
  noQrFound,

  /// 其他原生解码错误。
  failed,
}

/// 跨平台二维码扫描与相册识码结果值对象。
@immutable
class QrScanResult extends Equatable {
  const QrScanResult({
    required this.status,
    this.rawValue,
    this.errorMessage,
  });

  const QrScanResult.decoded(String value)
      : status = QrScanOutcomeStatus.decoded,
        rawValue = value,
        errorMessage = null;

  const QrScanResult.cancelled()
      : status = QrScanOutcomeStatus.cancelled,
        rawValue = null,
        errorMessage = null;

  const QrScanResult.unsupportedCameraFallback([this.errorMessage])
      : status = QrScanOutcomeStatus.unsupportedCameraFallback,
        rawValue = null;

  const QrScanResult.permissionDenied([this.errorMessage])
      : status = QrScanOutcomeStatus.permissionDenied,
        rawValue = null;

  const QrScanResult.noQrFound([this.errorMessage])
      : status = QrScanOutcomeStatus.noQrFound,
        rawValue = null;

  const QrScanResult.failed([this.errorMessage])
      : status = QrScanOutcomeStatus.failed,
        rawValue = null;

  final QrScanOutcomeStatus status;
  final String? rawValue;
  final String? errorMessage;

  bool get isDecoded =>
      status == QrScanOutcomeStatus.decoded &&
      rawValue != null &&
      rawValue!.trim().isNotEmpty;

  @override
  List<Object?> get props => <Object?>[status, rawValue, errorMessage];
}

/// L4B 三端原生内置相机取景扫码（自带手电筒与相册选二维码入口）及图片字节识码端口抽象。
///
/// - Android：`Camera2` + `TextureView` + `ImageReader(YUV_420_888)` + 纯 Java `com.google.zxing:core:3.5.3`（零 GMS 依赖）；
/// - iOS：`AVFoundation` (`AVCaptureSession` + `AVCaptureMetadataOutput .qr`) + `PHPickerViewController` + `CoreImage` (`CIDetectorTypeQRCode`)；
/// - HarmonyOS：内置 `@kit.ScanKit` (`scanBarcode.startScanForResult` + `detectBarcode.decode`)；
/// - Desktop / Web：捕获 `MissingPluginException` / `UNSUPPORTED` 优雅回退选图或粘贴引导，绝不崩溃。
abstract interface class QrScannerPort {
  /// 拉起原生全屏相机取景扫码界面（界面内集成手电筒开关、关闭按钮及「从相册选择二维码」入口）。
  Future<QrScanResult> scanQrFromCamera();

  /// 对已读取的二维码截图原始字节流执行离线解码（PNG / JPEG / WEBP）。
  Future<QrScanResult> decodeQrFromImageBytes(Uint8List bytes);
}

/// 基于 `MethodChannel('com.fortuneboot/qr_scanner')` 的三端标准扫码适配器。
class MethodChannelQrScannerAdapter implements QrScannerPort {
  const MethodChannelQrScannerAdapter({
    MethodChannel channel = const MethodChannel(kQrScannerChannelName),
  }) : _channel = channel;

  static const String methodScanQrFromCamera = 'scanQrFromCamera';
  static const String methodDecodeQrFromImageBytes = 'decodeQrFromImageBytes';

  final MethodChannel _channel;

  @override
  Future<QrScanResult> scanQrFromCamera() async {
    try {
      final Object? reply =
          await _channel.invokeMethod<Object?>(methodScanQrFromCamera);
      return _normalizeChannelReply(reply);
    } on MissingPluginException {
      return const QrScanResult.unsupportedCameraFallback();
    } on PlatformException catch (e) {
      return _mapPlatformException(e);
    } on Object catch (e) {
      return QrScanResult.failed('$e');
    }
  }

  @override
  Future<QrScanResult> decodeQrFromImageBytes(Uint8List bytes) async {
    if (bytes.isEmpty) {
      return const QrScanResult.noQrFound();
    }
    try {
      final Object? reply = await _channel.invokeMethod<Object?>(
        methodDecodeQrFromImageBytes,
        <String, Object?>{'bytes': bytes},
      );
      final QrScanResult parsed = _normalizeChannelReply(reply);
      if (parsed.status == QrScanOutcomeStatus.cancelled) {
        return const QrScanResult.noQrFound();
      }
      return parsed;
    } on MissingPluginException {
      return const QrScanResult.unsupportedCameraFallback();
    } on PlatformException catch (e) {
      return _mapPlatformException(e);
    } on Object catch (e) {
      return QrScanResult.failed('$e');
    }
  }

  static QrScanResult _normalizeChannelReply(Object? reply) {
    if (reply == null) {
      return const QrScanResult.cancelled();
    }
    if (reply is String) {
      final String trimmed = reply.trim();
      return trimmed.isEmpty
          ? const QrScanResult.cancelled()
          : QrScanResult.decoded(trimmed);
    }
    if (reply is Map) {
      if (reply['cancelled'] == true || reply['canceled'] == true) {
        return const QrScanResult.cancelled();
      }
      if (reply['unsupported'] == true) {
        return QrScanResult.unsupportedCameraFallback(
          reply['errorMessage']?.toString(),
        );
      }
      if (reply['permissionDenied'] == true) {
        return QrScanResult.permissionDenied(
          reply['errorMessage']?.toString(),
        );
      }
      if (reply['noQrFound'] == true) {
        return QrScanResult.noQrFound(reply['errorMessage']?.toString());
      }
      final String candidate = (reply['rawValue'] ??
              reply['text'] ??
              reply['value'] ??
              reply['code'] ??
              reply['data'] ??
              '')
          .toString()
          .trim();
      if (candidate.isNotEmpty) {
        return QrScanResult.decoded(candidate);
      }
      return const QrScanResult.cancelled();
    }
    final String fallback = reply.toString().trim();
    return fallback.isEmpty
        ? const QrScanResult.cancelled()
        : QrScanResult.decoded(fallback);
  }

  static QrScanResult _mapPlatformException(PlatformException e) {
    final String code = e.code.trim().toUpperCase();
    if (code == 'CANCELLED' || code == 'CANCELED' || code == 'USER_CANCELLED') {
      return const QrScanResult.cancelled();
    }
    if (code == 'UNSUPPORTED' ||
        code == 'UNSUPPORTED_PLATFORM' ||
        code == 'NO_CAMERA' ||
        code == 'CAMERA_UNAVAILABLE') {
      return QrScanResult.unsupportedCameraFallback(e.message);
    }
    if (code == 'PERMISSION_DENIED' || code == 'CAMERA_PERMISSION_DENIED') {
      return QrScanResult.permissionDenied(e.message);
    }
    if (code == 'QR_NOT_FOUND' || code == 'NO_QR_FOUND') {
      return QrScanResult.noQrFound(e.message);
    }
    return QrScanResult.failed(e.message ?? e.code);
  }
}
