import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/contracts/request_scope_snapshot.dart';
import 'package:meta/meta.dart';

/// 入账回执来源通道标识。
enum ReceiptSourceChannel {
  quickAdd,
  financeOrderV2,
  balanceAdjust,
  goodsIncrement,
  batchImport,
}

/// 全局唯一入账回执仲裁状态（对齐《卷 C-01 §4.2 & 图 3》）。
@immutable
class ReceiptOwnerState extends Equatable {
  const ReceiptOwnerState({
    this.activeReceiptId,
    this.channel,
    this.sessionEpoch = 0,
    this.scopeRevision = 0,
    this.billId,
    this.summaryCode,
  });

  static const ReceiptOwnerState idle = ReceiptOwnerState();

  final String? activeReceiptId;
  final ReceiptSourceChannel? channel;
  final int sessionEpoch;
  final int scopeRevision;
  final int? billId;
  final String? summaryCode;

  bool get hasActiveReceipt => activeReceiptId != null;

  @override
  List<Object?> get props => <Object?>[
        activeReceiptId,
        channel,
        sessionEpoch,
        scopeRevision,
        billId,
        summaryCode,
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
  }) {
    emit(
      ReceiptOwnerState(
        activeReceiptId: receiptId,
        channel: channel,
        sessionEpoch: scopeSnapshot.sessionEpoch,
        scopeRevision: scopeSnapshot.scopeRevision,
        billId: billId,
        summaryCode: summaryCode,
      ),
    );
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
