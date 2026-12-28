import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:meta/meta.dart';

/// 登录日志分页检索参数（对齐 `GET /logs/loginLogs` `LoginLogQuery`）。
@immutable
class LoginLogQuery extends Equatable {
  const LoginLogQuery({
    this.pageNum = 1,
    this.pageSize = 20,
    this.username = '',
    this.ipAddress = '',
    this.status,
  });

  final int pageNum;
  final int pageSize;
  final String username;
  final String ipAddress;
  final int? status;

  LoginLogQuery copyWith({
    int? pageNum,
    int? pageSize,
    String? username,
    String? ipAddress,
    int? status,
    bool clearStatus = false,
  }) {
    return LoginLogQuery(
      pageNum: pageNum ?? this.pageNum,
      pageSize: pageSize ?? this.pageSize,
      username: username ?? this.username,
      ipAddress: ipAddress ?? this.ipAddress,
      status: clearStatus ? null : (status ?? this.status),
    );
  }

  Map<String, Object?> toQueryParameters() {
    return <String, Object?>{
      'pageNum': pageNum,
      'pageSize': pageSize,
      'orderColumn': 'loginTime',
      'orderDirection': 'descending',
      if (username.trim().isNotEmpty) 'username': username.trim(),
      if (ipAddress.trim().isNotEmpty) 'ipAddress': ipAddress.trim(),
      if (status != null) 'status': status,
    };
  }

  @override
  List<Object?> get props =>
      <Object?>[pageNum, pageSize, username, ipAddress, status];
}

/// 服务端 `LoginLogDTO.java` 精确 Wire 映射实体。
///
/// 【工程约束 / 防误报】服务端 `LoginLogDTO.logId` 为 `String` 类型（同时容错 JSON 数字无损转 `String`）。
@immutable
class LoginLogDto extends Equatable {
  const LoginLogDto({
    required this.logId,
    this.username = '',
    this.ipAddress = '',
    this.loginLocation = '',
    this.operationSystem = '',
    this.browser = '',
    this.status,
    this.statusStr = '',
    this.msg = '',
    this.loginTime = '',
  });

  factory LoginLogDto.fromJson(Map<String, Object?> json) {
    final Object? rawLogId = json['logId'];
    final String parsedLogId = rawLogId == null ? '' : rawLogId.toString().trim();
    return LoginLogDto(
      logId: parsedLogId,
      username: json['username']?.toString().trim() ?? '',
      ipAddress: json['ipAddress']?.toString().trim() ?? '',
      loginLocation: json['loginLocation']?.toString().trim() ?? '',
      operationSystem: json['operationSystem']?.toString().trim() ?? '',
      browser: json['browser']?.toString().trim() ?? '',
      status: _parseOptionalInt(json['status']),
      statusStr: json['statusStr']?.toString().trim() ?? '',
      msg: json['msg']?.toString().trim() ?? '',
      loginTime: _normalizeTimeString(json['loginTime']),
    );
  }

  final String logId;
  final String username;
  final String ipAddress;
  final String loginLocation;
  final String operationSystem;
  final String browser;
  final int? status;
  final String statusStr;
  final String msg;
  final String loginTime;

  bool get isSuccess =>
      status == 1 ||
      status == 0 && statusStr.contains('成功') ||
      statusStr.contains('成功') ||
      statusStr.toUpperCase() == 'SUCCESS';

  /// 友好设备环境描述：将空 UA 或 `Unknown / Unknown` 兜底显示为自然的「当前移动设备」。
  static String formatFriendlyDeviceSummary(
    String rawOs,
    String rawBrowser,
  ) {
    bool isUnknownToken(String s) {
      final String lower = s.trim().toLowerCase();
      return lower.isEmpty ||
          lower == 'unknown' ||
          lower == 'unknow' ||
          lower == 'null' ||
          lower == '-' ||
          lower == '未知';
    }

    final bool osUnknown = isUnknownToken(rawOs);
    final bool browserUnknown = isUnknownToken(rawBrowser);
    if (osUnknown && browserUnknown) {
      return '当前移动设备';
    }
    if (osUnknown) {
      return rawBrowser.trim();
    }
    if (browserUnknown) {
      return rawOs.trim();
    }
    return '${rawOs.trim()} · ${rawBrowser.trim()}';
  }

  String get friendlyDeviceSummaryZh =>
      formatFriendlyDeviceSummary(operationSystem, browser);

  AuditLogDetailModalPayload toDetailModalPayload() {
    return AuditLogDetailModalPayload(
      category: AuditLogDetailCategory.loginLog,
      recordIdText: logId,
      title: username.isNotEmpty ? '登录审计 · $username' : '登录审计 · #$logId',
      statusLabel: statusStr.isNotEmpty
          ? statusStr
          : (isSuccess ? '成功' : '异常 (${status ?? ""})'),
      isSuccess: isSuccess,
      timestampText: loginTime,
      username: username,
      ipAddress: ipAddress,
      location: loginLocation,
      httpMethod: 'POST',
      requestUrl: '/login',
      browser: browser,
      operationSystem: operationSystem,
      operationResult: msg,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        logId,
        username,
        ipAddress,
        loginLocation,
        operationSystem,
        browser,
        status,
        statusStr,
        msg,
        loginTime,
      ];
}

/// 操作日志分页检索参数（对齐 `GET /logs/operationLogs` `OperationLogQuery`）。
@immutable
class OperationLogQuery extends Equatable {
  const OperationLogQuery({
    this.pageNum = 1,
    this.pageSize = 20,
    this.username = '',
    this.requestModule = '',
    this.businessType,
    this.status,
  });

  final int pageNum;
  final int pageSize;
  final String username;
  final String requestModule;
  final int? businessType;
  final int? status;

  OperationLogQuery copyWith({
    int? pageNum,
    int? pageSize,
    String? username,
    String? requestModule,
    int? businessType,
    bool clearBusinessType = false,
    int? status,
    bool clearStatus = false,
  }) {
    return OperationLogQuery(
      pageNum: pageNum ?? this.pageNum,
      pageSize: pageSize ?? this.pageSize,
      username: username ?? this.username,
      requestModule: requestModule ?? this.requestModule,
      businessType:
          clearBusinessType ? null : (businessType ?? this.businessType),
      status: clearStatus ? null : (status ?? this.status),
    );
  }

  Map<String, Object?> toQueryParameters() {
    return <String, Object?>{
      'pageNum': pageNum,
      'pageSize': pageSize,
      'orderColumn': 'operationTime',
      'orderDirection': 'descending',
      if (username.trim().isNotEmpty) 'username': username.trim(),
      if (requestModule.trim().isNotEmpty)
        'requestModule': requestModule.trim(),
      if (businessType != null) 'businessType': businessType,
      if (status != null) 'status': status,
    };
  }

  @override
  List<Object?> get props => <Object?>[
        pageNum,
        pageSize,
        username,
        requestModule,
        businessType,
        status,
      ];
}

/// 服务端 `OperationLogDTO.java` 精确 Wire 映射实体。
///
/// 【工程约束 / 防误报】服务端 `OperationLogDTO.operationId` 为 Java `Long` -> Dart `int`。
@immutable
class OperationLogDto extends Equatable {
  const OperationLogDto({
    required this.operationId,
    this.businessType,
    this.businessTypeStr = '',
    this.requestMethod = '',
    this.requestModule = '',
    this.requestUrl = '',
    this.calledMethod = '',
    this.operatorTypeStr = '',
    this.userId,
    this.username = '',
    this.operatorIp = '',
    this.operatorLocation = '',
    this.operationParam = '',
    this.operationResult = '',
    this.status,
    this.statusStr = '',
    this.errorStack = '',
    this.operationTime = '',
  });

  factory OperationLogDto.fromJson(Map<String, Object?> json) {
    return OperationLogDto(
      operationId: _parseOptionalInt(json['operationId']) ?? 0,
      businessType: _parseOptionalInt(json['businessType']),
      businessTypeStr: json['businessTypeStr']?.toString().trim() ?? '',
      requestMethod: json['requestMethod']?.toString().trim() ?? '',
      requestModule: json['requestModule']?.toString().trim() ?? '',
      requestUrl: json['requestUrl']?.toString().trim() ?? '',
      calledMethod: json['calledMethod']?.toString().trim() ?? '',
      operatorTypeStr: json['operatorTypeStr']?.toString().trim() ?? '',
      userId: _parseOptionalInt(json['userId']),
      username: json['username']?.toString().trim() ?? '',
      operatorIp: json['operatorIp']?.toString().trim() ?? '',
      operatorLocation: json['operatorLocation']?.toString().trim() ?? '',
      operationParam: _stringifyJsonOrText(json['operationParam']),
      operationResult: _stringifyJsonOrText(json['operationResult']),
      status: _parseOptionalInt(json['status']),
      statusStr: json['statusStr']?.toString().trim() ?? '',
      errorStack: json['errorStack']?.toString().trim() ?? '',
      operationTime: _normalizeTimeString(json['operationTime']),
    );
  }

  final int operationId;
  final int? businessType;
  final String businessTypeStr;
  final String requestMethod;
  final String requestModule;
  final String requestUrl;
  final String calledMethod;
  final String operatorTypeStr;
  final int? userId;
  final String username;
  final String operatorIp;
  final String operatorLocation;
  final String operationParam;
  final String operationResult;
  final int? status;
  final String statusStr;
  final String errorStack;
  final String operationTime;

  bool get isSuccess =>
      errorStack.isEmpty &&
      (status == 1 ||
          (status == 0 && !statusStr.contains('失败')) ||
          statusStr.contains('成功') ||
          statusStr.toUpperCase() == 'SUCCESS');

  /// 清晰中文业务动作主标题：优先展示中文模块与动作名；缺失或仅含英文代码时按 REST 路由智能翻译为中文业务动作。
  String get displayTitle {
    final String mod = requestModule.trim();
    final String biz = businessTypeStr.trim();
    if (mod.isNotEmpty && biz.isNotEmpty) {
      return '$mod · $biz';
    }
    final String inferred = inferChineseBusinessActionFromRoute(
      method: requestMethod,
      url: requestUrl,
    );
    if (mod.isNotEmpty) {
      return inferred.isNotEmpty && !inferred.startsWith(mod)
          ? '$mod · $inferred'
          : mod;
    }
    if (biz.isNotEmpty) {
      return inferred.isNotEmpty ? '$inferred · $biz' : biz;
    }
    if (inferred.isNotEmpty) {
      return inferred;
    }
    return '业务操作记录 #$operationId';
  }

  static String inferChineseBusinessActionFromRoute({
    required String method,
    required String url,
  }) {
    final String u = url.trim().toLowerCase();
    final String m = method.trim().toUpperCase();
    if (u.isEmpty) {
      return '';
    }
    final String verb = switch (m) {
      'DELETE' => '删除',
      'PUT' || 'PATCH' => '更新',
      'POST' => u.contains('remove') || u.contains('delete')
          ? '删除'
          : (u.contains('modify') || u.contains('edit') || u.contains('update')
              ? '修改'
              : (u.contains('refresh')
                  ? '同步刷新'
                  : (u.contains('import')
                      ? '批量导入'
                      : (u.contains('export') ? '导出数据' : '新增/提交')))),
      _ => '查询',
    };
    if (u.contains('/goods/keeper')) {
      if (u.contains('increment')) return '物品管理 · 记录使用 +1 次';
      if (u.contains('add')) return '物品管理 · 添加物品';
      return '物品管理 · $verb物品';
    }
    if (u.contains('/recurring/bill')) {
      return '周期自动记账 · $verb规则';
    }
    if (u.contains('/finance/order')) {
      return '报销与借贷 · $verb单据';
    }
    if (u.contains('/fortune/bill')) {
      if (u.contains('import')) return '账单流水 · 批量导入账单';
      if (u.contains('add')) return '账单流水 · 记一笔账单';
      return '账单流水 · $verb账单';
    }
    if (u.contains('/fortune/account')) {
      if (u.contains('adjust')) return '资金账户 · 校准账户余额';
      return '资金账户 · $verb账户';
    }
    if (u.contains('/fortune/group')) {
      return '财务分组 · $verb分组';
    }
    if (u.contains('/fortune/book')) {
      return '账本管理 · $verb账本';
    }
    if (u.contains('/fortune/category')) {
      return '分类管理 · $verb分类';
    }
    if (u.contains('/fortune/tag')) {
      return '标签管理 · $verb标签';
    }
    if (u.contains('/fortune/payee')) {
      return '交易对象 · $verb对象';
    }
    if (u.contains('/fortune/currency')) {
      return '全球汇率 · $verb汇率';
    }
    if (u.contains('/system/user/profile')) {
      return m == 'DELETE' ? '个人资料 · 注销账号' : '个人资料 · 更新个人资料';
    }
    return '';
  }

  AuditLogDetailModalPayload toDetailModalPayload() {
    return AuditLogDetailModalPayload(
      category: AuditLogDetailCategory.operationLog,
      recordIdText: '$operationId',
      title: displayTitle,
      statusLabel: statusStr.isNotEmpty
          ? statusStr
          : (isSuccess ? '成功' : '失败 (${status ?? ""})'),
      isSuccess: isSuccess,
      timestampText: operationTime,
      username: username,
      userIdText: userId == null ? '' : '$userId',
      operatorTypeStr: operatorTypeStr,
      ipAddress: operatorIp,
      location: operatorLocation,
      httpMethod: requestMethod,
      requestModule: requestModule,
      businessTypeStr: businessTypeStr,
      requestUrl: requestUrl,
      calledMethod: calledMethod,
      operationParam: operationParam,
      operationResult: operationResult,
      errorStack: errorStack,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        operationId,
        businessType,
        businessTypeStr,
        requestMethod,
        requestModule,
        requestUrl,
        calledMethod,
        operatorTypeStr,
        userId,
        username,
        operatorIp,
        operatorLocation,
        operationParam,
        operationResult,
        status,
        statusStr,
        errorStack,
        operationTime,
      ];
}

@immutable
class AuditLogPageDto<T> extends Equatable {
  const AuditLogPageDto({
    required this.rows,
    required this.total,
  });

  final List<T> rows;
  final int total;

  @override
  List<Object?> get props => <Object?>[rows, total];
}

/// View 6.3 审计日志服务端接口层（前置执行双独立权限点 `monitor:logininfor:list` / `monitor:operlog:list` 零越权发包守卫）。
class AuditLogsApiService {
  const AuditLogsApiService({
    required this.apiClientProvider,
  });

  final FortuneApiClient? Function() apiClientProvider;

  /// 查询登录日志（前置强校 `canReadLoginLogs`：无权限时直接抛 `RbacPermissionDeniedException`，**0 网络请求发出**！）。
  Future<AuditLogPageDto<LoginLogDto>> fetchLoginLogs({
    required OrthogonalRbacAuthorizer authorizer,
    LoginLogQuery query = const LoginLogQuery(),
  }) async {
    authorizer.requireCanReadLoginLogs();

    final FortuneApiClient? client = apiClientProvider();
    if (client == null) {
      throw StateError('尚未建立受认证 HTTPS 节点连接');
    }
    final FortuneApiResponse<Object?> resp = await client.getJson(
      '/logs/loginLogs',
      queryParameters: query.toQueryParameters(),
    );
    return _decodePage(resp.data, LoginLogDto.fromJson);
  }

  /// 查询操作日志（前置强校 `canReadOperationLogs`：无权限时直接抛 `RbacPermissionDeniedException`，**0 网络请求发出**！）。
  Future<AuditLogPageDto<OperationLogDto>> fetchOperationLogs({
    required OrthogonalRbacAuthorizer authorizer,
    OperationLogQuery query = const OperationLogQuery(),
  }) async {
    authorizer.requireCanReadOperationLogs();

    final FortuneApiClient? client = apiClientProvider();
    if (client == null) {
      throw StateError('尚未建立受认证 HTTPS 节点连接');
    }
    final FortuneApiResponse<Object?> resp = await client.getJson(
      '/logs/operationLogs',
      queryParameters: query.toQueryParameters(),
    );
    return _decodePage(resp.data, OperationLogDto.fromJson);
  }

  static AuditLogPageDto<T> _decodePage<T>(
    Object? rawData,
    T Function(Map<String, Object?>) itemMapper,
  ) {
    if (rawData is Map) {
      final Object? rawRows =
          rawData['rows'] ?? rawData['list'] ?? rawData['records'];
      final List<T> rows = <T>[];
      if (rawRows is Iterable) {
        for (final Object? entry in rawRows) {
          if (entry is Map) {
            rows.add(
              itemMapper(
                entry.map(
                  (Object? k, Object? v) =>
                      MapEntry<String, Object?>(k.toString(), v),
                ),
              ),
            );
          }
        }
      }
      final int total = _parseOptionalInt(rawData['total']) ?? rows.length;
      return AuditLogPageDto<T>(
        rows: List<T>.unmodifiable(rows),
        total: total,
      );
    }
    if (rawData is Iterable) {
      final List<T> rows = <T>[];
      for (final Object? entry in rawData) {
        if (entry is Map) {
          rows.add(
            itemMapper(
              entry.map(
                (Object? k, Object? v) =>
                    MapEntry<String, Object?>(k.toString(), v),
              ),
            ),
          );
        }
      }
      return AuditLogPageDto<T>(
        rows: List<T>.unmodifiable(rows),
        total: rows.length,
      );
    }
    return AuditLogPageDto<T>(rows: const <Never>[], total: 0);
  }
}

int? _parseOptionalInt(Object? raw) {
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

String _stringifyJsonOrText(Object? raw) {
  if (raw == null) {
    return '';
  }
  if (raw is String) {
    return raw.trim();
  }
  return jsonEncode(raw);
}

String _normalizeTimeString(Object? raw) {
  if (raw == null) {
    return '';
  }
  if (raw is num) {
    final int val = raw.toInt();
    final int ms = val > 1000000000000 ? val : val * 1000;
    return DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true)
        .toIso8601String();
  }
  return raw.toString().trim();
}
