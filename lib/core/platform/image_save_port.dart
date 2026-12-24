import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

/// 图像写入系统相册结果枚举。
enum ImageSaveOutcome {
  saved,
  canceled,
  permissionDenied,
  storageFailure,
}

@immutable
class ImageSaveResult extends Equatable {
  const ImageSaveResult({
    required this.outcome,
    this.savedIdentifierOrUri,
    this.errorMessage,
  });

  final ImageSaveOutcome outcome;
  final String? savedIdentifierOrUri;
  final String? errorMessage;

  bool get isSaved => outcome == ImageSaveOutcome.saved;

  @override
  List<Object?> get props => <Object?>[
        outcome,
        savedIdentifierOrUri,
        errorMessage,
      ];
}

/// 三端统计分享长图与配对二维码写入系统相册端口抽象。
abstract interface class ImageSavePort {
  Future<ImageSaveResult> savePngToGallery({
    required Uint8List pngBytes,
    required String suggestedFileName,
  });
}
