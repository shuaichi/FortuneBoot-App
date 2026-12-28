import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:fortuneboot/design_system/components/fb_currency_display_helper.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/currencies/data/currencies_models_and_service.dart';
import 'package:meta/meta.dart';

@immutable
class CurrenciesCenterState extends Equatable {
  const CurrenciesCenterState({
    this.baseCurrency = 'CNY',
    this.searchKeyword = '',
    this.allRates = const <FortuneCurrencyVo>[],
    this.isLoading = false,
    this.isRefreshing = false,
    this.statusKind = FxCenterStatusKind.normal,
    this.statusMessage,
  });

  /// 首屏置顶的常用核心外币顺序（配合当前分组/账本/账户已用币种共同置顶于第一分组白卡）。
  static const List<String> pinnedCommonIsoCodes = <String>[
    'CNY',
    'USD',
    'HKD',
    'EUR',
    'JPY',
    'GBP',
    'SGD',
    'AUD',
    'CAD',
  ];

  static const List<String> commonBaseCurrencies = pinnedCommonIsoCodes;

  final String baseCurrency;
  final String searchKeyword;
  final List<FortuneCurrencyVo> allRates;
  final bool isLoading;
  final bool isRefreshing;
  final FxCenterStatusKind statusKind;
  final String? statusMessage;

  /// 支持 ISO 代码与中文货币名称（如 `美元`、`港币`、`日元`、`USD`）双语即时搜索。
  List<FortuneCurrencyVo> get filteredRates {
    final String kw = searchKeyword.trim().toLowerCase();
    if (kw.isEmpty) {
      return allRates;
    }
    return allRates
        .where((FortuneCurrencyVo e) {
          final List<String> tokens = FbCurrencyDisplayHelper
              .buildSearchKeywords(rawCode: e.currencyName);
          return e.currencyName.toLowerCase().contains(kw) ||
              tokens.any((String t) => t.toLowerCase().contains(kw));
        })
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

/// View 5.3 全球汇率中心控制器：
/// - 默认自动锚定当前活跃账本本位币（如 `CNY · 人民币`，切换账本时若未手动锁死基准币则自动同步）；
/// - 支持点击基准行切换其他基准币、中英文/ISO 检索、`*:*:*` 手动刷新前置零发包硬门控与限流/不可达原位降级。
class CurrenciesCubit extends Cubit<CurrenciesCenterState> {
  CurrenciesCubit({
    required CurrenciesApiService apiService,
    required ActiveScopeCubit activeScopeCubit,
    String? initialBaseCurrency,
  })  : _apiService = apiService,
        _activeScopeCubit = activeScopeCubit,
        _hasManualBaseOverride =
            initialBaseCurrency != null && initialBaseCurrency.trim().isNotEmpty,
        super(
          CurrenciesCenterState(
            baseCurrency: _resolveInitialBaseCurrency(
              explicitBase: initialBaseCurrency,
              scopeBase: activeScopeCubit.state.snapshot.baseCurrency,
            ),
          ),
        ) {
    _scopeSub = _activeScopeCubit.stream.listen(_onActiveScopeChanged);
  }

  static String _resolveInitialBaseCurrency({
    required String? explicitBase,
    required String scopeBase,
  }) {
    final String cleanExplicit =
        FbCurrencyDisplayHelper.extractCleanIsoCode(explicitBase ?? '');
    if (cleanExplicit.isNotEmpty) {
      return cleanExplicit;
    }
    final String cleanScope =
        FbCurrencyDisplayHelper.extractCleanIsoCode(scopeBase);
    if (cleanScope.isNotEmpty) {
      return cleanScope;
    }
    return 'CNY';
  }

  final CurrenciesApiService _apiService;
  final ActiveScopeCubit _activeScopeCubit;
  StreamSubscription<ActiveScopeState>? _scopeSub;
  bool _hasManualBaseOverride;

  void _onActiveScopeChanged(ActiveScopeState scopeState) {
    if (_hasManualBaseOverride || isClosed) {
      return;
    }
    final String nextScopeBase = FbCurrencyDisplayHelper.extractCleanIsoCode(
      scopeState.snapshot.baseCurrency,
    );
    if (nextScopeBase.isEmpty || nextScopeBase == state.baseCurrency) {
      return;
    }
    final bool hadLoadedRates = state.allRates.isNotEmpty;
    emit(
      state.copyWith(
        baseCurrency: nextScopeBase,
        clearStatusMessage: true,
        statusKind: FxCenterStatusKind.normal,
      ),
    );
    if (hadLoadedRates) {
      unawaited(loadRates());
    }
  }

  bool get canRefreshGlobalCurrencyRates =>
      _activeScopeCubit.authorizer.canRefreshGlobalCurrencyRates;

  void updateSearchKeyword(String keyword) {
    emit(state.copyWith(searchKeyword: keyword));
  }

  Future<void> switchBaseCurrency(String nextBaseCurrency) async {
    final String normalized =
        FbCurrencyDisplayHelper.extractCleanIsoCode(nextBaseCurrency);
    final String effective = normalized.isEmpty ? 'CNY' : normalized;
    _hasManualBaseOverride = true;
    emit(
      state.copyWith(
        baseCurrency: effective,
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
      final List<FortuneCurrencyVo> rates =
          await _apiService.fetchCurrencyRates(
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
                : '在线汇率数据源暂时无法访问，当前展示最近一次同步的参考汇率，可稍后重试',
          ),
        );
      }
    }
  }

  /// 手动刷新全局汇率（`POST /fortune/currency/refresh`）：
  /// - 当 `OrthogonalRbacAuthorizer.canRefreshGlobalCurrencyRates == false` 时，前置硬拦截且 **0 网络请求发出**！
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
                ? '60 秒内最多刷新 3 次，请稍候再试'
                : '在线汇率服务暂不可达，已为您保留最近一次汇率数据',
          ),
        );
      }
      return false;
    }
  }

  @override
  Future<void> close() async {
    await _scopeSub?.cancel();
    await super.close();
  }
}
