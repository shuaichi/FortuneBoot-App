import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/contracts/request_scope_snapshot.dart';
import 'package:fortuneboot/core/money/decimal_money.dart';
import 'package:meta/meta.dart';

/// 入账回执来源通道标识。
enum ReceiptSourceChannel {
  quickAdd,
  financeOrderV2,
  balanceAdjust,
  goodsIncrement,
  batchImport,
}

/// 全局唯一入账回执仲裁状态（对齐《卷 A-02 §5.2》与《卷 C-01 §4.2 / 图 3 / 图 7C》）。
///
/// 【工程约束 / 防误报】
/// 1. 同一时刻全局仅唯一最新一次写操作持有回执横幅所有权，切账本或登出（`sessionEpoch / scopeRevision` 推进）自动吊销；
/// 2. 携带精确服务端主键 `billId`、`bookId`、`orderId`、`isConfirmed` 与金额币种摘要，
///    支持点击「查看此笔流水」按 `#billId` 精确路由至主流水高亮详情（普通/已确认流水）或单据分录详情（`confirm == false` 待确认单据分录）。
@immutable
class ReceiptOwnerState extends Equatable {
  const ReceiptOwnerState({
    this.activeReceiptId,
    this.channel,
    this.sessionEpoch = 0,
    this.scopeRevision = 0,
    this.billId,
    this.summaryCode,
    this.bookId,
    this.orderId,
    this.billType,
    this.title,
    this.displayAmount,
    this.currencyCode,
    this.isConfirmed = true,
    this.accountSummary,
    this.categorySummary,
    this.tradeTime,
  });

  static const ReceiptOwnerState idle = ReceiptOwnerState();

  final String? activeReceiptId;
  final ReceiptSourceChannel? channel;
  final int sessionEpoch;
  final int scopeRevision;
  final int? billId;
  final String? summaryCode;
  final int? bookId;
  final int? orderId;
  final int? billType;
  final String? title;
  final DecimalMoney? displayAmount;
  final String? currencyCode;
  final bool isConfirmed;
  final String? accountSummary;
  final String? categorySummary;
  final String? tradeTime;

  bool get hasActiveReceipt => activeReceiptId != null;

  /// 是否属于尚未确认入账的报销/借贷单据 V2 分录（在 `order_ledger_version = 1` 下不会出现在主流水 `/fortune/bill/getPage`，需走单据分录接口按 `#billId` 直达）。
  bool get routesViaPendingOrderEntryEndpoint =>
      orderId != null && !isConfirmed;

  @override
  List<Object?> get props => <Object?>[
        activeReceiptId,
        channel,
        sessionEpoch,
        scopeRevision,
        billId,
        summaryCode,
        bookId,
        orderId,
        billType,
        title,
        displayAmount,
        currencyCode,
        isConfirmed,
        accountSummary,
        categorySummary,
        tradeTime,
      ];
}

/// 全局唯一入账回执所有权仲裁器：
/// 确保同一时刻仅最新一次写操作持有顶部/底部回执横幅所有权，并在切账本或登出代次推进时自动吊销旧账本回执。
class ReceiptOwnerCubit extends Cubit<ReceiptOwnerState> {
  ReceiptOwnerCubit() : super(ReceiptOwnerState.idle);

  void claimReceipt({
    required String receiptId,
    required ReceiptSourceChannel channel,
    required RequestScopeSnapshot scopeSnapshot,
    int? billId,
    String? summaryCode,
    int? bookId,
    int? orderId,
    int? billType,
    String? title,
    DecimalMoney? displayAmount,
    String? currencyCode,
    bool isConfirmed = true,
    String? accountSummary,
    String? categorySummary,
    String? tradeTime,
  }) {
    emit(
      ReceiptOwnerState(
        activeReceiptId: receiptId,
        channel: channel,
        sessionEpoch: scopeSnapshot.sessionEpoch,
        scopeRevision: scopeSnapshot.scopeRevision,
        billId: billId,
        summaryCode: summaryCode,
        bookId: bookId ?? scopeSnapshot.bookId,
        orderId: orderId,
        billType: billType,
        title: title,
        displayAmount: displayAmount,
        currencyCode: currencyCode ?? scopeSnapshot.baseCurrency,
        isConfirmed: isConfirmed,
        accountSummary: accountSummary,
        categorySummary: categorySummary,
        tradeTime: tradeTime,
      ),
    );
  }

  void dismiss() {
    if (state.hasActiveReceipt) {
      emit(ReceiptOwnerState.idle);
    }
  }

  void dismissIfOwned(String receiptId) {
    if (state.activeReceiptId == receiptId) {
      emit(ReceiptOwnerState.idle);
    }
  }

  void clearOnScopeChanged(RequestScopeSnapshot latestScope) {
    if (!state.hasActiveReceipt) {
      return;
    }
    if (!latestScope.matchesGeneration(
      expectedEpoch: state.sessionEpoch,
      expectedRevision: state.scopeRevision,
    )) {
      emit(ReceiptOwnerState.idle);
    }
  }
}
