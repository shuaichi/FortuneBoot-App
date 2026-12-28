import 'dart:convert';
import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/contracts/request_scope_snapshot.dart';
import 'package:fortuneboot/domain_shared/rbac/rbac_capabilities.dart';
import 'package:meta/meta.dart';

/// 服务端 `UserDTO.java` 完整 Wire/Domain 映射实体（对齐《卷 C-01 §6.2 UML 图 6》）。
@immutable
class UserDto extends Equatable {
  const UserDto({
    required this.userId,
    required this.username,
    this.roleId,
    this.roleName = '',
    this.nickname = '',
    this.userType = 0,
    this.email = '',
    this.phoneNumber = '',
    this.sex = 0,
    this.avatar = '',
    this.status = 1,
    this.loginIp = '',
    this.remark = '',
  });

  factory UserDto.fromJson(Map<String, Object?> json) {
    final int uid = _parseInt(json['userId']) ?? 0;
    final String uname =
        (json['username'] ?? json['userName'])?.toString().trim() ?? '';
    return UserDto(
      userId: uid,
      roleId: _parseInt(json['roleId']),
      roleName: json['roleName']?.toString().trim() ?? '',
      username: uname,
      nickname: (json['nickname'] ?? json['nickName'])?.toString().trim() ?? '',
      userType: _parseInt(json['userType']) ?? 0,
      email: json['email']?.toString().trim() ?? '',
      phoneNumber:
          (json['phoneNumber'] ?? json['phonenumber'])?.toString().trim() ?? '',
      sex: _parseInt(json['sex']) ?? 0,
      avatar: json['avatar']?.toString().trim() ?? '',
      status: _parseInt(json['status']) ?? 1,
      loginIp: json['loginIp']?.toString().trim() ?? '',
      remark: json['remark']?.toString().trim() ?? '',
    );
  }

  final int userId;
  final int? roleId;
  final String roleName;
  final String username;
  final String nickname;
  final int userType;
  final String email;
  final String phoneNumber;
  final int sex;
  final String avatar;
  final int status;
  final String loginIp;
  final String remark;

  String get displayName => nickname.isNotEmpty ? nickname : username;

  Map<String, Object?> toJson() => <String, Object?>{
        'userId': userId,
        'roleId': roleId,
        'roleName': roleName,
        'username': username,
        'nickname': nickname,
        'userType': userType,
        'email': email,
        'phoneNumber': phoneNumber,
        'sex': sex,
        'avatar': avatar,
        'status': status,
        'loginIp': loginIp,
        'remark': remark,
      };

  @override
  List<Object?> get props => <Object?>[
        userId,
        roleId,
        roleName,
        username,
        nickname,
        userType,
        email,
        phoneNumber,
        sex,
        avatar,
        status,
        loginIp,
        remark,
      ];
}

/// 服务端 `CurrentLoginUserDTO.java` 完整映射实体（对齐《卷 C-01 §6.2 UML 图 6》与《卷 B-02 §2.1》）。
///
/// 【工程约束 / 防误报】
/// 1. 服务端 `UserModel.java` 对内置超管的禁删判定为 `userId == 1 || username == 'admin' || roleKey == 'admin'`；
///    自定义角色即便授予 `*:*:*` 通配符权限，只要不命中上述三条件，`isBuiltInSuperAdmin` 仍为 `false`（保留注销入口交服务端裁决）；
/// 2. 登录日志 `monitor:logininfor:list` 与操作日志 `monitor:operlog:list` 严格正交独立。
@immutable
class CurrentLoginUserDto extends Equatable {
  CurrentLoginUserDto({
    required this.userInfo,
    required this.roleKey,
    required Set<String> permissions,
  }) : permissions = Set<String>.unmodifiable(permissions);

  factory CurrentLoginUserDto.fromJson(Map<String, Object?> json) {
    final Object? rawUserInfo = json['userInfo'] ?? json['user'];
    final Map<String, Object?> userMap = rawUserInfo is Map
        ? rawUserInfo.map(
            (Object? k, Object? v) => MapEntry<String, Object?>(k.toString(), v),
          )
        : json;
    final UserDto parsedUser = UserDto.fromJson(userMap);
    final String rKey = json['roleKey']?.toString().trim() ?? '';
    final Object? rawPerms = json['permissions'];
    final Set<String> permSet = <String>{};
    if (rawPerms is Iterable) {
      for (final Object? item in rawPerms) {
        final String clean = item?.toString().trim() ?? '';
        if (clean.isNotEmpty) {
          permSet.add(clean);
        }
      }
    }
    return CurrentLoginUserDto(
      userInfo: parsedUser,
      roleKey: rKey,
      permissions: permSet,
    );
  }

  final UserDto userInfo;
  final String roleKey;
  final Set<String> permissions;

  bool get isBuiltInSuperAdmin =>
      userInfo.userId == 1 ||
      userInfo.username.trim().toLowerCase() == 'admin' ||
      roleKey.trim().toLowerCase() == 'admin';

  bool get hasWildcardPermission =>
      permissions.contains(SystemCapabilities.wildcardPermission);

  bool get canRefreshGlobalCurrencyRates => hasWildcardPermission;

  bool get canReadLoginLogs =>
      hasWildcardPermission ||
      permissions.contains(SystemCapabilities.loginLogPermission);

  bool get canReadOperationLogs =>
      hasWildcardPermission ||
      permissions.contains(SystemCapabilities.operLogPermission);

  /// 兼容 UML 图 6 `canReadOperLogs` 命名。
  bool get canReadOperLogs => canReadOperationLogs;

  SystemCapabilities toSystemCapabilities() => SystemCapabilities(
        userId: userInfo.userId,
        username: userInfo.username,
        roleKey: roleKey,
        permissions: permissions,
      );

  Map<String, Object?> toJson() => <String, Object?>{
        'userInfo': userInfo.toJson(),
        'roleKey': roleKey,
        'permissions': permissions.toList(growable: false),
      };

  String toJsonString() => jsonEncode(toJson());

  @override
  List<Object?> get props => <Object?>[userInfo, roleKey, permissions];
}

/// 服务端 `TokenDTO.java` 登录响应实体（`token` + `currentUser`）。
@immutable
class TokenDto extends Equatable {
  const TokenDto({
    required this.token,
    required this.currentUser,
  });

  factory TokenDto.fromJson(Map<String, Object?> json) {
    final String rawToken = json['token']?.toString().trim() ?? '';
    final Object? rawCurrent = json['currentUser'];
    final Map<String, Object?> currentMap = rawCurrent is Map
        ? rawCurrent.map(
            (Object? k, Object? v) => MapEntry<String, Object?>(k.toString(), v),
          )
        : json;
    return TokenDto(
      token: rawToken,
      currentUser: CurrentLoginUserDto.fromJson(currentMap),
    );
  }

  final String token;
  final CurrentLoginUserDto currentUser;

  Map<String, Object?> toJson() => <String, Object?>{
        'token': token,
        'currentUser': currentUser.toJson(),
      };

  @override
  List<Object?> get props => <Object?>[token, currentUser];
}

/// 服务端 `GET /getConfig` 返回的匿名引导配置实体（完整保留 `db214a9` `registerEnabled == null` 语义）。
@immutable
class ServerBootstrapConfigDto extends Equatable {
  ServerBootstrapConfigDto({
    required this.isCaptchaOn,
    this.registerEnabled,
    this.passwordRsaTransportSupported,
    this.serverTimezone = kDefaultServerTimezone,
    Map<String, Object?> dictionary = const <String, Object?>{},
  }) : dictionary = Map<String, Object?>.unmodifiable(dictionary);

  factory ServerBootstrapConfigDto.fromJson(Map<String, Object?> json) {
    final bool captchaOn =
        json['isCaptchaOn'] == true || json['captchaEnabled'] == true;

    final Object? rawReg = json['registerEnabled'];
    final bool? regEnabled = switch (rawReg) {
      final bool b => b,
      'true' => true,
      'false' => false,
      _ => null,
    };

    final Object? rawRsa = json['passwordRsaTransportSupported'];
    final bool? rsaSupported = switch (rawRsa) {
      final bool b => b,
      'true' => true,
      'false' => false,
      _ => null,
    };

    final String rawTz = json['serverTimezone']?.toString().trim() ?? '';
    final String effectiveTz =
        rawTz.isEmpty ? kDefaultServerTimezone : rawTz;

    final Object? rawDict = json['dictionary'];
    final Map<String, Object?> dictMap = rawDict is Map
        ? rawDict.map(
            (Object? k, Object? v) => MapEntry<String, Object?>(k.toString(), v),
          )
        : const <String, Object?>{};

    return ServerBootstrapConfigDto(
      isCaptchaOn: captchaOn,
      registerEnabled: regEnabled,
      passwordRsaTransportSupported: rsaSupported,
      serverTimezone: effectiveTz,
      dictionary: dictMap,
    );
  }

  final bool isCaptchaOn;

  /// `839f0b2 / v1.8.2-freeze` 显式返回布尔值；旧版 `db214a9` 不含该字段时保留 `null`，
  /// 提交注册若返回 `10002` (`COMMON_UNSUPPORTED_OPERATION`) 再动态固化为 `reg_closed`。
  final bool? registerEnabled;

  /// `M0-S2 (v1.8.2-freeze)` 注册与改密叠加 RSA PKCS#1 v1.5 能力位。
  final bool? passwordRsaTransportSupported;

  /// 实例标准 IANA 时区（默认 `'Asia/Shanghai'`）。
  final String serverTimezone;

  final Map<String, Object?> dictionary;

  bool get isRegistrationExplicitlyClosed => registerEnabled == false;

  Map<String, Object?> toJson() => <String, Object?>{
        'isCaptchaOn': isCaptchaOn,
        'registerEnabled': registerEnabled,
        'passwordRsaTransportSupported': passwordRsaTransportSupported,
        'serverTimezone': serverTimezone,
        'dictionary': dictionary,
      };

  @override
  List<Object?> get props => <Object?>[
        isCaptchaOn,
        registerEnabled,
        passwordRsaTransportSupported,
        serverTimezone,
        dictionary,
      ];
}

/// 服务端 `GET /getAllowRegisterRoles` 返回的可注册角色选项实体（`RoleDTO`）。
@immutable
class RoleDto extends Equatable {
  const RoleDto({
    required this.roleId,
    required this.roleName,
    this.roleKey = '',
    this.roleSort = 0,
    this.remark = '',
  });

  factory RoleDto.fromJson(Map<String, Object?> json) {
    return RoleDto(
      roleId: _parseInt(json['roleId']) ?? 0,
      roleName: json['roleName']?.toString().trim() ?? '',
      roleKey: json['roleKey']?.toString().trim() ?? '',
      roleSort: _parseInt(json['roleSort']) ?? 0,
      remark: json['remark']?.toString().trim() ?? '',
    );
  }

  final int roleId;
  final String roleName;
  final String roleKey;
  final int roleSort;
  final String remark;

  @override
  List<Object?> get props =>
      <Object?>[roleId, roleName, roleKey, roleSort, remark];
}

/// 服务端 `GET /captchaImage` 返回的图形验证码实体（`CaptchaDTO`）。
@immutable
class CaptchaDto extends Equatable {
  const CaptchaDto({
    required this.captchaCodeKey,
    required this.captchaCodeImg,
    this.isCaptchaEnabled = true,
  });

  factory CaptchaDto.fromJson(Map<String, Object?> json) {
    final Object? rawEnabled =
        json['isCaptchaOn'] ?? json['captchaEnabled'] ?? json['enabled'];
    final bool enabled = rawEnabled != false;
    return CaptchaDto(
      captchaCodeKey: json['captchaCodeKey']?.toString().trim() ?? '',
      captchaCodeImg: json['captchaCodeImg']?.toString().trim() ?? '',
      isCaptchaEnabled: enabled,
    );
  }

  final String captchaCodeKey;
  final String captchaCodeImg;
  final bool isCaptchaEnabled;

  /// 剥离可选 `data:image/...;base64,` 前缀并解码原始图片字节；若非合法 Base64 返回 `null`。
  Uint8List? tryDecodeImageBytes() {
    if (captchaCodeImg.isEmpty) {
      return null;
    }
    String clean = captchaCodeImg.trim();
    final int commaIdx = clean.indexOf(',');
    if (clean.startsWith('data:') && commaIdx >= 0) {
      clean = clean.substring(commaIdx + 1).trim();
    }
    clean = clean.replaceAll(RegExp(r'\s+'), '');
    if (clean.isEmpty) {
      return null;
    }
    try {
      return base64Decode(clean);
    } on FormatException {
      return null;
    }
  }

  /// 校验解码后的字节是否属于 Flutter `Image.memory` 原生可解码的光栅图像（PNG / JPEG / GIF / WEBP / BMP）。
  static bool isSupportedRasterImageBytes(Uint8List? bytes) {
    if (bytes == null || bytes.length < 6) {
      return false;
    }
    if (bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return true;
    }
    if (bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF) {
      return true;
    }
    if (bytes[0] == 0x47 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x38) {
      return true;
    }
    if (bytes[0] == 0x42 && bytes[1] == 0x4D) {
      return true;
    }
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return true;
    }
    return false;
  }

  @override
  List<Object?> get props =>
      <Object?>[captchaCodeKey, captchaCodeImg, isCaptchaEnabled];
}

/// 分组引导摘要（对齐 `GET /fortune/group/getEnableList` 返回的 `FortuneGroupVo` 核心作用域字段）。
@immutable
class FortuneGroupSummaryDto extends Equatable {
  const FortuneGroupSummaryDto({
    required this.groupId,
    required this.groupName,
    this.defaultCurrency = 'CNY',
    this.defaultBookId,
    this.defaultBookName = '',
    this.enable = true,
    this.roleType,
  });

  factory FortuneGroupSummaryDto.fromJson(Map<String, Object?> json) {
    final String rawCurr =
        json['defaultCurrency']?.toString().trim().toUpperCase() ?? '';
    return FortuneGroupSummaryDto(
      groupId: _parseInt(json['groupId']) ?? 0,
      groupName: json['groupName']?.toString().trim() ?? '',
      defaultCurrency: rawCurr.isEmpty ? 'CNY' : rawCurr,
      defaultBookId: _parseInt(json['defaultBookId']),
      defaultBookName: json['defaultBookName']?.toString().trim() ?? '',
      enable: json['enable'] != false,
      roleType: GroupRole.tryParseWire(json['roleType'] ?? json['role_type']) ??
          GroupRole.tryParseWire(json['roleTypeDesc'] ?? json['roleName']),
    );
  }

  final int groupId;
  final String groupName;
  final String defaultCurrency;
  final int? defaultBookId;
  final String defaultBookName;
  final bool enable;
  final GroupRole? roleType;

  @override
  List<Object?> get props => <Object?>[
        groupId,
        groupName,
        defaultCurrency,
        defaultBookId,
        defaultBookName,
        enable,
        roleType,
      ];
}

/// 账本引导摘要（对齐 `GET /fortune/book/base/{groupId}/getEnableList` 返回的 `FortuneBookVo` 核心字段）。
@immutable
class FortuneBookSummaryDto extends Equatable {
  const FortuneBookSummaryDto({
    required this.bookId,
    required this.groupId,
    required this.bookName,
    this.defaultCurrency = 'CNY',
    this.enable = true,
  });

  factory FortuneBookSummaryDto.fromJson(Map<String, Object?> json) {
    final String rawCurr =
        json['defaultCurrency']?.toString().trim().toUpperCase() ?? '';
    return FortuneBookSummaryDto(
      bookId: _parseInt(json['bookId']) ?? 0,
      groupId: _parseInt(json['groupId']) ?? 0,
      bookName: json['bookName']?.toString().trim() ?? '',
      defaultCurrency: rawCurr.isEmpty ? 'CNY' : rawCurr,
      enable: json['enable'] != false,
    );
  }

  final int bookId;
  final int groupId;
  final String bookName;
  final String defaultCurrency;
  final bool enable;

  @override
  List<Object?> get props =>
      <Object?>[bookId, groupId, bookName, defaultCurrency, enable];
}

int? _parseInt(Object? raw) {
  if (raw == null) {
    return null;
  }
  if (raw is int) {
    return raw;
  }
  if (raw is num) {
    return raw.toInt();
  }
  return int.tryParse(raw.toString().trim());
}
