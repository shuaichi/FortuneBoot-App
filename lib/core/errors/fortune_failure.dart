import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

/// 服务端与客户端核心业务错误码常量（对齐《卷 C-01 §1.3/§2.2/§6.1》与《卷 C-02》）。
abstract final class FortuneBizCodes {
  static const int success = 0;
  static const int rateLimited = 102;
  static const int invalidParameter = 103;
  static const int notFound = 104;
  static const int commonNoAuthorization = 106;
  static const int noAuthorization = commonNoAuthorization;
  static const int invalidToken = 107;
  static const int tokenProcessFailed = 108;
  static const int registerDisabled = 10002;

  /// `GROUP_CANNOT_DISABLE_DEFAULT_GROUP`：分组被自己或组内其他成员设为个人默认分组，禁止停用或删除。
  static const int groupCannotDisableDefaultGroup = 21006;

  static const int adjustBillImmutable = 28010;
  static const int billIdempotentPayloadConflict = 28016;
  static const int orderOptimisticLockConflict = 30011;
  static const int orderIdempotentPayloadConflict = 30016;
}

/// L4B 统一领域与基座失败基类（零反向依赖）。
@immutable
sealed class FortuneFailure extends Equatable {
  const FortuneFailure({required this.message, this.code});

  final String message;
  final int? code;

  @override
  List<Object?> get props => <Object?>[code, message];
}

final class ValidationFailure extends FortuneFailure {
  const ValidationFailure(String message) : super(message: message);
}

final class NetworkSecurityFailure extends FortuneFailure {
  const NetworkSecurityFailure({
    required this.securityCode,
    required super.message,
  });

  /// 例如 `BLOCKED_PLAINTEXT_HTTP`、`BLOCKED_METADATA_SSRF`、`UNTRUSTED_CERT_PIN`。
  final String securityCode;

  @override
  List<Object?> get props => <Object?>[securityCode, message, code];
}

final class BusinessCodeFailure extends FortuneFailure {
  const BusinessCodeFailure({
    required int bizCode,
    required super.message,
  }) : super(code: bizCode);

  /// 严格仅将合法 JSON `code == 107`（`INVALID_TOKEN`）判定为服务端确证令牌失效，
  /// 排除网关未授权 `106` 与缓存暂时异常 `108`。
  bool get isConfirmedInvalidToken => code == FortuneBizCodes.invalidToken;
}
