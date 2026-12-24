import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/currencies/data/currencies_models_and_service.dart';
import 'package:meta/meta.dart';

@immutable
class CurrenciesCenterState extends Equatable {
  const CurrenciesCenterState({
    this.baseCurrency = 'USD',
    this.searchKeyword = '',
    this.allRates = const <FortuneCurrencyVo>[],
    this.isLoading = false,
    this.isRefreshing = false,
    this.statusKind = FxCenterStatusKind.normal,
    this.statusMessage,
  });

  static const List<String> commonBaseCurrencies = <String>[
    'USD',
    'CNY',
    'EUR',
    'HKD',
    'JPY',
    'SGD',
    'GBP',
  ];

  final String baseCurrency;
  final String searchKeyword;
  final List<FortuneCurrencyVo> allRates;
  final bool isLoading;
  final bool isRefreshing;
  final FxCenterStatusKind statusKind;
  final String? statusMessage;

  List<FortuneCurrencyVo> get filteredRates {
    final String kw = searchKeyword.trim().toUpperCase();
    if (kw.isEmpty) {
      return allRates;
    }
    return allRates
        .where((FortuneCurrencyVo e) => e.currencyName.contains(kw))
        .toList(growable: false);
  }

  CurrenciesCenterState copyWith({
    String? baseCurrency,
    String? searchKeyword,
    List<FortuneCurrencyVo>? allRates,
    bool? isLoading,
    bool? isRefreshing,
    FxCenterStatusKind? statusKind,
    String? statusMessage,
    bool clearStatusMessage = false,
  }) {
    return CurrenciesCenterState(
      baseCurrency: baseCurrency ?? this.baseCurrency,
      searchKeyword: searchKeyword ?? this.searchKeyword,
      allRates: allRates ?? this.allRates,
      isLoading: isLoading ?? this.isLoading,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      statusKind: statusKind ?? this.statusKind,
      statusMessage:
          clearStatusMessage ? null : (statusMessage ?? this.statusMessage),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        baseCurrency,
        searchKeyword,
        allRates,
        isLoading,
        isRefreshing,
        statusKind,
        statusMessage,
      ];
}

/// View 5.3 全球汇率中心控制器（支持基准币切换、目标币过滤、`*:*:*` 手动刷新前置零发包硬门控与限流/不可达原位降级）。
class CurrenciesCubit extends Cubit<CurrenciesCenterState> {
  CurrenciesCubit({
    required CurrenciesApiService apiService,
    required ActiveScopeCubit activeScopeCubit,
    String initialBaseCurrency = 'USD',
  })  : _apiService = apiService,
        _activeScopeCubit = activeScopeCubit,
        super(
          CurrenciesCenterState(
            baseCurrency: initialBaseCurrency.trim().isEmpty
                ? 'USD'
                : initialBaseCurrency.trim().toUpperCase(),
          ),
        );

  final CurrenciesApiService _apiService;
  final ActiveScopeCubit _activeScopeCubit;

  bool get canRefreshGlobalCurrencyRates =>
      _activeScopeCubit.authorizer.canRefreshGlobalCurrencyRates;

  void updateSearchKeyword(String keyword) {
    emit(state.copyWith(searchKeyword: keyword));
  }

  Future<void> switchBaseCurrency(String nextBaseCurrency) async {
    final String normalized = nextBaseCurrency.trim().isEmpty
        ? 'USD'
        : nextBaseCurrency.trim().toUpperCase();
    emit(
      state.copyWith(
        baseCurrency: normalized,
        clearStatusMessage: true,
        statusKind: FxCenterStatusKind.normal,
      ),
    );
    await loadRates();
  }

  Future<void> loadRates() async {
    emit(
      state.copyWith(
        isLoading: true,
        statusKind: FxCenterStatusKind.normal,
        clearStatusMessage: true,
      ),
    );
    try {
      final List<FortuneCurrencyVo> rates = await _apiService.fetchCurrencyRates(
        baseCurrency: state.baseCurrency,
      );
      if (!isClosed) {
        emit(
          state.copyWith(
            isLoading: false,
            allRates: rates,
            statusKind: FxCenterStatusKind.normal,
          ),
        );
      }
    } on Object catch (e) {
      if (!isClosed) {
        final FxCenterStatusKind kind =
            CurrenciesApiService.classifyException(e);
        emit(
          state.copyWith(
            isLoading: false,
            statusKind: kind,
            statusMessage: kind == FxCenterStatusKind.rateLimitedCooldown
                ? '汇率查询请求较频繁，请稍后重试'
                : '全球汇率上游路由暂不可用 (fx_route_unavailable)，当前保留本地快照，可点击重试',
          ),
        );
      }
    }
  }

  /// 手动刷新全局汇率（`POST /fortune/currency/refresh`）：
  /// - 当 `OrthogonalRbacAuthorizer.canRefreshGlobalCurrencyRates == false` 时，前置硬拦截且 **0 网络请求发出**！
  ///   （`throwOnDenied == true` 时原样抛出 `RbacPermissionDeniedException`；默认 `false` 时更新 UI 状态说明并安全返回 `false`）。
  Future<bool> refresh({bool throwOnDenied = false}) async {
    final OrthogonalRbacAuthorizer authorizer = _activeScopeCubit.authorizer;
    if (!authorizer.canRefreshGlobalCurrencyRates) {
      emit(
        state.copyWith(
          statusMessage: '权限受限：手动刷新全局汇率仅限系统管理员 (*:*:*) 执行，分组管理员无法触发',
        ),
      );
      if (throwOnDenied) {
        authorizer.requireCanRefreshGlobalCurrencyRates();
      }
      return false;
    }

    emit(
      state.copyWith(
        isRefreshing: true,
        statusKind: FxCenterStatusKind.normal,
        clearStatusMessage: true,
      ),
    );

    try {
      await _apiService.refreshGlobalCurrencyRates(authorizer: authorizer);
      final List<FortuneCurrencyVo> refreshed =
          await _apiService.fetchCurrencyRates(baseCurrency: state.baseCurrency);
      if (!isClosed) {
        emit(
          state.copyWith(
            isRefreshing: false,
            allRates: refreshed,
            statusKind: FxCenterStatusKind.normal,
            statusMessage: '全局汇率刷新成功',
          ),
        );
      }
      return true;
    } on RbacPermissionDeniedException {
      if (!isClosed) {
        emit(
          state.copyWith(
            isRefreshing: false,
            statusMessage: '权限受限：需系统管理员 (*:*:*) 权限',
          ),
        );
      }
      if (throwOnDenied) {
        rethrow;
      }
      return false;
    } on Object catch (e) {
      if (!isClosed) {
        final FxCenterStatusKind kind =
            CurrenciesApiService.classifyException(e);
        emit(
          state.copyWith(
            isRefreshing: false,
            statusKind: kind,
            statusMessage: kind == FxCenterStatusKind.rateLimitedCooldown
                ? '全局汇率手动刷新触发 60 秒 3 次冷却限流，请稍候再试'
                : '汇率上游服务暂不可达 (fx_route_unavailable)，请检查容器外网连通性后重试',
          ),
        );
      }
      return false;
    }
  }
}
