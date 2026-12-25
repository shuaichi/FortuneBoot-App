import 'package:decimal/decimal.dart';
import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:meta/meta.dart';

/// 全球汇率中心异常与原位降级状态枚举（对齐《卷 B-02 §6.1 / 附录 B》）。
enum FxCenterStatusKind {
  normal('normal'),

  /// 命中服务端 `60s / 3次` 手动刷新全局限流（HTTP 429 或业务码 `102`）。
  rateLimitedCooldown('fx_rate_limited'),

  /// 汇率上游路由不可用或暂态网络失败原位降级态。
  fxRouteUnavailable('fx_route_unavailable');

  const FxCenterStatusKind(this.wireCode);

  final String wireCode;
}

/// 服务端 `FortuneCurrencyVo` 高精度十进制映射实体（严禁使用 `double` 计算正反向汇率）。
@immutable
class FortuneCurrencyVo extends Equatable {
  const FortuneCurrencyVo({
    required this.currencyName,
    required this.rate,
    required this.baseCurrency,
  });

  factory FortuneCurrencyVo.fromJson(
    Map<String, Object?> json, {
    String fallbackBaseCurrency = 'USD',
  }) {
    final String target = (json['currencyName'] ??
            json['targetCurrency'] ??
            json['currency'] ??
            json['code'])
        ?.toString()
        .trim()
        .toUpperCase() ??
        '';
    final String base =
        (json['baseCurrency'] ?? json['base'])?.toString().trim().toUpperCase() ??
            '';
    final String rawRate = json['rate']?.toString().trim() ?? '0';
    final Decimal parsedRate = Decimal.tryParse(rawRate) ?? Decimal.zero;
    return FortuneCurrencyVo(
      currencyName: target,
      rate: parsedRate,
      baseCurrency: base.isEmpty ? fallbackBaseCurrency.toUpperCase() : base,
    );
  }

  final String currencyName;
  final Decimal rate;
  final String baseCurrency;

  DecimalMoney get rateMoney => DecimalMoney(rate);

  /// 高精度反向参考汇率：`1 <target> = (1 / rate) <base>`（定点 HALF_UP 保留 4 位小数；`rate <= 0` 时安全返回 0）。
  Decimal get reverseRate {
    if (rate <= Decimal.zero) {
      return Decimal.zero;
    }
    return DecimalMoney(Decimal.one).divideHalfUp(rate, scale: 4).value;
  }

  String get formattedForwardRate4 =>
      rateMoney.roundHalfUp(scale: 4).value.toStringAsFixed(4);

  String get formattedReverseRate4 =>
      DecimalMoney(reverseRate).roundHalfUp(scale: 4).value.toStringAsFixed(4);

  @override
  List<Object?> get props => <Object?>[currencyName, rate, baseCurrency];
}

/// `FortuneCurrencyRest` 接口客户端服务（包含 `GET /fortune/currency`、`*:*:*` 硬门控 `POST /fortune/currency/refresh` 及 `L3` `FxReferenceRateLookupPort`）。
class CurrenciesApiService implements FxReferenceRateLookupPort {
  const CurrenciesApiService({
    required this.apiClientProvider,
  });

  final FortuneApiClient? Function() apiClientProvider;

  /// 查询给定基准币种（未传默认 `'USD'`）的全球汇率列表。
  Future<List<FortuneCurrencyVo>> fetchCurrencyRates({
    String baseCurrency = 'USD',
  }) async {
    final FortuneApiClient? client = apiClientProvider();
    if (client == null) {
      throw StateError('尚未建立受认证 HTTPS 节点连接');
    }
    final String cleanBase =
        baseCurrency.trim().isEmpty ? 'USD' : baseCurrency.trim().toUpperCase();
    final FortuneApiResponse<Object?> resp = await client.getJson(
      '/fortune/currency',
      queryParameters: <String, Object?>{'base': cleanBase},
    );
    final Object? data = resp.data;
    final Iterable<Object?> rawItems = switch (data) {
      final Iterable<Object?> list => list,
      final Map<Object?, Object?> map
          when map['rows'] is Iterable<Object?> =>
        map['rows']! as Iterable<Object?>,
      final Map<Object?, Object?> map
          when map['rates'] is Iterable<Object?> =>
        map['rates']! as Iterable<Object?>,
      _ => const <Object?>[],
    };

    final List<FortuneCurrencyVo> parsed = <FortuneCurrencyVo>[];
    for (final Object? item in rawItems) {
      if (item is Map) {
        final FortuneCurrencyVo vo = FortuneCurrencyVo.fromJson(
          item.map(
            (Object? k, Object? v) =>
                MapEntry<String, Object?>(k.toString(), v),
          ),
          fallbackBaseCurrency: cleanBase,
        );
        if (vo.currencyName.isNotEmpty) {
          parsed.add(vo);
        }
      }
    }
    return List<FortuneCurrencyVo>.unmodifiable(parsed);
  }

  /// 查询 `1 <fromCurrency> = ? <toCurrency>` 高精度参考汇率（零 `double` 运算，支持正向直出、反向求倒数与同基准交叉换算）。
  @override
  Future<Decimal?> lookupReferenceRate({
    required String fromCurrency,
    required String toCurrency,
  }) async {
    final String from = fromCurrency.trim().toUpperCase();
    final String to = toCurrency.trim().toUpperCase();
    if (from.isEmpty || to.isEmpty) {
      return null;
    }
    if (from == to) {
      return Decimal.one;
    }
    final FortuneApiClient? client = apiClientProvider();
    if (client == null) {
      return null;
    }
    try {
      final List<FortuneCurrencyVo> rates =
          await fetchCurrencyRates(baseCurrency: from);
      return resolveCrossRateFromList(
        rates: rates,
        fromCurrency: from,
        toCurrency: to,
      );
    } on Object {
      return null;
    }
  }

  /// 纯函数汇率解析：优先匹配 `base == from && target == to`，次选 `base == to && target == from` 求倒数，再次同 `base` 交叉比值（`HALF_UP` 4 位）。
  static Decimal? resolveCrossRateFromList({
    required List<FortuneCurrencyVo> rates,
    required String fromCurrency,
    required String toCurrency,
  }) {
    final String from = fromCurrency.trim().toUpperCase();
    final String to = toCurrency.trim().toUpperCase();
    if (from == to) {
      return Decimal.one;
    }
    for (final FortuneCurrencyVo vo in rates) {
      if (vo.baseCurrency == from &&
          vo.currencyName == to &&
          vo.rate > Decimal.zero) {
        return vo.rateMoney.roundHalfUp(scale: 4).value;
      }
    }
    for (final FortuneCurrencyVo vo in rates) {
      if (vo.baseCurrency == to &&
          vo.currencyName == from &&
          vo.rate > Decimal.zero) {
        return DecimalMoney(Decimal.one)
            .divideHalfUp(vo.rate, scale: 4)
            .value;
      }
    }
    final Map<String, Map<String, Decimal>> byBase =
        <String, Map<String, Decimal>>{};
    for (final FortuneCurrencyVo vo in rates) {
      if (vo.rate > Decimal.zero) {
        byBase.putIfAbsent(vo.baseCurrency, () => <String, Decimal>{})[
            vo.currencyName] = vo.rate;
      }
    }
    for (final MapEntry<String, Map<String, Decimal>> entry in byBase.entries) {
      final String base = entry.key;
      final Map<String, Decimal> targets = entry.value;
      final Decimal? baseToFrom =
          base == from ? Decimal.one : targets[from];
      final Decimal? baseToTo = base == to ? Decimal.one : targets[to];
      if (baseToFrom != null &&
          baseToFrom > Decimal.zero &&
          baseToTo != null &&
          baseToTo > Decimal.zero) {
        return DecimalMoney(baseToTo)
            .divideHalfUp(baseToFrom, scale: 4)
            .value;
      }
    }
    return null;
  }

  /// 手动刷新全局汇率（`POST /fortune/currency/refresh`）：
  /// **前置 RBAC 硬门控**：调用 `authorizer.requireCanRefreshGlobalCurrencyRates()`，
  /// 非 `*:*:*` 用户（含分组 `OWNER=1`）在此直接抛出 `RbacPermissionDeniedException`，**0 网络发包**！
  Future<void> refreshGlobalCurrencyRates({
    required OrthogonalRbacAuthorizer authorizer,
  }) async {
    authorizer.requireCanRefreshGlobalCurrencyRates();

    final FortuneApiClient? client = apiClientProvider();
    if (client == null) {
      throw StateError('尚未建立受认证 HTTPS 节点连接');
    }
    await client.postJson('/fortune/currency/refresh');
  }

  static FxCenterStatusKind classifyException(Object error) {
    if (error is FortuneBusinessException) {
      if (error.bizCode == FortuneBizCodes.rateLimited ||
          error.bizCode == -429) {
        return FxCenterStatusKind.rateLimitedCooldown;
      }
      return FxCenterStatusKind.fxRouteUnavailable;
    }
    if (error is DioException) {
      if (error.response?.statusCode == 429) {
        return FxCenterStatusKind.rateLimitedCooldown;
      }
      return FxCenterStatusKind.fxRouteUnavailable;
    }
    return FxCenterStatusKind.fxRouteUnavailable;
  }
}
