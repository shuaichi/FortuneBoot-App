import 'dart:typed_data';

import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';

void main() {
  const BillContractBounds boundsValidator = BillContractBounds();
  const AttachmentConstraints attachmentValidator = AttachmentConstraints();
  const Sha256Fingerprint sha256Tool = Sha256Fingerprint();
  const AppLockVerifierFormat verifierInspector = AppLockVerifierFormat();

  group('L3 BillTypeCapability 12 类流水权威真值表与集合上界门禁', () {
    test('完整注册 1..12 共 12 类流水，公开新建严格仅开放 {1, 2, 3, 5}（含 PROFIT=5 恒保真）', () {
      expect(BillTypeCapability.registry.length, equals(12));
      for (int code = 1; code <= 12; code++) {
        expect(BillTypeCapability.of(code).billType, equals(code));
      }

      final List<int> creatableCodes = BillTypeCapability
          .publicCreatableCapabilities
          .map((BillTypeCapability c) => c.billType)
          .toList();
      expect(creatableCodes, equals(<int>[1, 2, 3, 5]));

      final BillTypeCapability profit = BillTypeCapability.of(5);
      expect(profit.enumCode, equals('PROFIT'));
      expect(profit.categoryTreeDomain, equals(CategoryTreeDomain.income));
      expect(profit.forbidsToAccount, isTrue);
      expect(profit.extrasPolicy, equals(ExtrasSupportPolicy.forbidden));
      expect(profit.countsInDailyOverviewWhenIncluded, isFalse);
      expect(profit.countsInFinanceProfitEndpoint, isTrue);
      expect(profit.canEditRecord(), isTrue);
      expect(profit.canCopyRecord(), isTrue);

      final BillTypeCapability adjust = BillTypeCapability.of(4);
      expect(adjust.allowPublicCreate, isFalse);
      expect(adjust.canEditRecord(), isFalse);
      expect(adjust.canCopyRecord(), isFalse);
      expect(
        adjust.immutableBlockedBizCode,
        equals(FortuneBizCodes.adjustBillImmutable),
      );

      final BillTypeCapability loss = BillTypeCapability.of(6);
      expect(loss.allowPublicCreate, isFalse);
      expect(loss.canEditRecord(), isFalse);
      expect(loss.canCopyRecord(), isFalse);
    });

    test('7..12 单据 V2 流水：孤立单 (orderId == null) 硬阻断编辑复制，白名单移除后严禁复制', () {
      for (final int typeCode in <int>[7, 8, 9, 10, 11, 12]) {
        final BillTypeCapability cap = BillTypeCapability.of(typeCode);
        expect(cap.allowPublicCreate, isFalse);
        expect(cap.canEditRecord(), isFalse);
        expect(cap.canEditRecord(orderId: 99), isTrue);
        expect(
          cap.canEditRecord(
            orderId: 99,
            isParentOrderReadOnlyLocked: true,
          ),
          isFalse,
        );

        expect(
          cap.canCopyRecord(
            sourceActionCode: cap.enumCode,
            latestAllowedEntryActions: <String>[cap.enumCode],
          ),
          isFalse,
        );
        expect(
          cap.canCopyRecord(
            orderId: 99,
            sourceActionCode: cap.enumCode,
            latestAllowedEntryActions: <String>[cap.enumCode, 'FEE'],
          ),
          isTrue,
        );
        expect(
          cap.canCopyRecord(
            orderId: 99,
            sourceActionCode: cap.enumCode,
            latestAllowedEntryActions: const <String>['FEE'],
          ),
          isFalse,
        );
      }
    });

    test('金额精度契约：1/2/3/5 未改额保留 4 位历史小数 (12.3456)，禁 0；7..12 严格 >0 且 <=2 位小数', () {
      final BillTypeCapability expense = BillTypeCapability.of(1);
      expect(
        expense.validateAmount(
          DecimalMoney.parse('12.3456'),
          isAmountEdited: false,
        ),
        isNull,
      );
      expect(
        expense.validateAmount(
          DecimalMoney.parse('12.3456'),
          isAmountEdited: true,
        ),
        isNotNull,
      );
      expect(
        expense.validateAmount(
          DecimalMoney.parse('-35.50'),
          isAmountEdited: true,
        ),
        isNull,
      );
      expect(
        expense.validateAmount(DecimalMoney.zero, isAmountEdited: true),
        isNotNull,
      );

      final BillTypeCapability advance = BillTypeCapability.of(7);
      expect(
        advance.validateAmount(
          DecimalMoney.parse('-10.00'),
          isAmountEdited: true,
        ),
        isNotNull,
      );
      expect(
        advance.validateAmount(
          DecimalMoney.parse('10.123'),
          isAmountEdited: false,
        ),
        isNotNull,
      );
      expect(
        advance.validateAmount(
          DecimalMoney.parse('10.25'),
          isAmountEdited: true,
        ),
        isNull,
      );

      expect(
        boundsValidator.validateSubmitCollectionSize(
          List<int>.filled(101, 1),
          fieldName: 'tagIds',
        ),
        isNotNull,
      );
      expect(
        boundsValidator.validateQueryCollectionSize(
          List<int>.filled(501, 1),
          fieldName: 'billIds',
        ),
        isNotNull,
      );
      expect(
        boundsValidator.validateBalanceAdjustText(title: 'A' * 51),
        isNotNull,
      );
      expect(
        boundsValidator.validateBalanceAdjustText(remark: 'B' * 513),
        isNotNull,
      );
    });
  });

  group('L3 OrderActionCapability 11 行富化表、只读硬锁与复制白名单零回退门禁', () {
    test('完整 11 行映射：报销 4 动作 / 借出 5 动作 / 借入 5 动作，借入 WRITE_OFF 走收入树(2)且强锁无账户已确认', () {
      expect(OrderActionCapability.allElevenRows.length, equals(11));

      final OrderActionCapability writeOffReimb = OrderActionCapability.lookup(
        orderType: 1,
        actionCode: 'WRITE_OFF',
      )!;
      expect(writeOffReimb.mappedBillType, equals(1));
      expect(
        writeOffReimb.categoryTreeDomain,
        equals(CategoryTreeDomain.expense),
      );
      expect(writeOffReimb.forbidsAccountSelection, isTrue);
      expect(writeOffReimb.isConfirmLockedTrue, isTrue);
      expect(writeOffReimb.requiresSecondaryConfirmAndRemark, isTrue);

      final OrderActionCapability writeOffLoanIn = OrderActionCapability.lookup(
        orderType: 3,
        actionCode: 'WRITE_OFF',
      )!;
      expect(writeOffLoanIn.mappedBillType, equals(2));
      expect(
        writeOffLoanIn.categoryTreeDomain,
        equals(CategoryTreeDomain.income),
      );
      expect(writeOffLoanIn.forbidsAccountSelection, isTrue);
      expect(writeOffLoanIn.isConfirmLockedTrue, isTrue);

      final List<OrderActionCapability> zeroPendingActions =
          OrderActionCapability.enrichAllowedActions(
        orderType: 2,
        allowedEntryActions: const <String>[
          'LOAN_RECOVER',
          'INTEREST_IN',
          'FEE',
        ],
        reconciliationStatus: 'READY',
        pendingAmount: DecimalMoney.zero,
      );
      expect(
        zeroPendingActions
            .map((OrderActionCapability c) => c.actionCode)
            .toList(),
        equals(<String>['INTEREST_IN', 'FEE']),
      );
    });

    test('REVIEW_REQUIRED 或 READY && pendingAmount == null 强制只读硬锁；复制缺失动作严禁回退首动作', () {
      expect(
        OrderActionCapability.enrichAllowedActions(
          orderType: 1,
          allowedEntryActions: const <String>['ADVANCE', 'REIMBURSE'],
          reconciliationStatus: 'REVIEW_REQUIRED',
          pendingAmount: DecimalMoney.parse('100.00'),
        ),
        isEmpty,
      );
      expect(
        OrderActionCapability.enrichAllowedActions(
          orderType: 1,
          allowedEntryActions: const <String>['ADVANCE', 'REIMBURSE'],
          reconciliationStatus: 'READY',
          pendingAmount: null,
        ),
        isEmpty,
      );

      expect(
        OrderActionCapability.resolveCopyTargetStrict(
          orderType: 1,
          sourceActionCode: 'ADVANCE',
          latestAllowedEntryActions: const <String>['REIMBURSE', 'FEE'],
          reconciliationStatus: 'READY',
          pendingAmount: DecimalMoney.parse('50.00'),
        ),
        isNull,
      );
    });
  });

  group('L3 三级正交 RBAC、ActiveScopeCubit 与 ReceiptOwnerCubit', () {
    test('分组三角色、账本权限与双独立系统日志权限点 (monitor:logininfor:list / monitor:operlog:list) 正交解耦', () {
      final BookPermission actorBook =
          BookPermission.fromGroupRole(GroupRole.actor);
      expect(actorBook.canWriteBillsAndOrders, isTrue);
      expect(actorBook.canAdjustAccountBalance, isTrue);
      expect(actorBook.canCreateOrEditBook, isTrue);
      expect(actorBook.canSetDefaultBook, isFalse);
      expect(actorBook.canToggleBookEnable, isFalse);
      expect(actorBook.canHardDeleteBook, isFalse);

      final BookPermission ownerBook =
          BookPermission.fromGroupRole(GroupRole.owner);
      expect(ownerBook.canSetDefaultBook, isTrue);
      expect(ownerBook.canHardDeleteBook, isTrue);

      const SystemCapabilities loginLogOnlyUser = SystemCapabilities(
        userId: 42,
        roleKey: 'auditor',
        permissions: <String>{'monitor:logininfor:list'},
      );
      expect(loginLogOnlyUser.canReadLoginLogs, isTrue);
      expect(loginLogOnlyUser.canReadOperLogs, isFalse);
      expect(loginLogOnlyUser.canRefreshCurrencyRates, isFalse);
      expect(loginLogOnlyUser.canSelfDeleteAccount, isTrue);

      const SystemCapabilities superAdmin = SystemCapabilities(
        userId: 1,
        roleKey: 'admin',
        permissions: <String>{'*:*:*'},
      );
      expect(superAdmin.isBuiltInSuperAdmin, isTrue);
      expect(superAdmin.canSelfDeleteAccount, isFalse);
      expect(superAdmin.canRefreshCurrencyRates, isTrue);
      expect(superAdmin.canReadLoginLogs, isTrue);
      expect(superAdmin.canReadOperLogs, isTrue);
    });

    test('ActiveScopeCubit 三级 CAS (sessionEpoch/scopeRevision) 与切账本在途请求取消及回执自动吊销', () async {
      final ActiveScopeCubit scopeCubit = ActiveScopeCubit();
      final ReceiptOwnerCubit receiptCubit = ReceiptOwnerCubit();

      scopeCubit.establishAuthenticatedSession(
        serverId: 'https://nas.local:8443',
        userId: 1001,
        groupId: 10,
        groupRole: GroupRole.owner,
        bookId: 201,
      );
      final int epoch1 = scopeCubit.currentScopeSnapshot.sessionEpoch;
      final int rev1 = scopeCubit.currentScopeSnapshot.scopeRevision;
      final prevCancelToken = scopeCubit.activeScopeCancelToken;

      receiptCubit.claimReceipt(
        receiptId: 'rcpt-1',
        channel: ReceiptSourceChannel.quickAdd,
        scopeSnapshot: scopeCubit.currentScopeSnapshot,
        billId: 8801,
      );
      expect(receiptCubit.state.hasActiveReceipt, isTrue);

      scopeCubit.switchActiveBookScope(
        groupId: 10,
        groupRole: GroupRole.actor,
        bookId: 202,
        baseCurrency: 'HKD',
      );
      expect(prevCancelToken.isCancelled, isTrue);
      expect(scopeCubit.currentScopeSnapshot.sessionEpoch, equals(epoch1));
      expect(scopeCubit.currentScopeSnapshot.scopeRevision, equals(rev1 + 1));

      receiptCubit.clearOnScopeChanged(scopeCubit.currentScopeSnapshot);
      expect(receiptCubit.state.hasActiveReceipt, isFalse);

      await scopeCubit.onUnauthorizedSessionExpired(
        observedSessionEpoch: epoch1 - 1,
      );
      expect(scopeCubit.currentScopeSnapshot.hasAuthenticatedSession, isTrue);

      await scopeCubit.onUnauthorizedSessionExpired(
        observedSessionEpoch: epoch1,
      );
      expect(scopeCubit.currentScopeSnapshot.hasAuthenticatedSession, isFalse);
      expect(scopeCubit.currentScopeSnapshot.sessionEpoch, equals(epoch1 + 1));

      await scopeCubit.close();
      await receiptCubit.close();
    });
  });

  group('L4B DecimalMoney、ExpressionAstEvaluator、五重附件门禁与安全格式契约', () {
    test('DecimalMoney 历史 4 位小数保真、正负对称 HALF_UP 舍入与真负号 U+2212 格式化', () {
      final DecimalMoney hist4 = DecimalMoney.parse('12.3456');
      expect(hist4.hasHistoricalHighPrecision, isTrue);
      expect(hist4.toWirePreservingHistoricalScale(), equals('12.3456'));
      expect(hist4.toWireFixed2(), equals('12.35'));

      expect(DecimalMoney.parse('1.005').toWireFixed2(), equals('1.01'));
      expect(DecimalMoney.parse('-1.005').toWireFixed2(), equals('-1.01'));
      expect(
        DecimalMoney.parse('-1234.5').formatDisplay(currencySymbol: '¥'),
        equals('\u2212¥1,234.50'),
      );
      expect(
        () => DecimalMoney.parse('10').divideHalfUp(Decimal.zero),
        throwsA(isA<MoneyDivisionByZeroException>()),
      );
    });

    test('ExpressionAstEvaluator 四则与括号求值、末尾悬挂运算符容错与除零安全阻断', () {
      const ExpressionAstEvaluator evaluator = ExpressionAstEvaluator();

      final ExpressionEvalResult r1 =
          evaluator.evaluate('(12.30 + 7.70) × 3 ÷ 4 − 0.005');
      expect(r1.isSuccess, isTrue);
      expect(r1.fixed2OrNull, equals('15.00'));

      final ExpressionEvalResult r2 = evaluator.evaluate('25.5 + 10 +');
      expect(r2.isSuccess, isTrue);
      expect(r2.hasTrailingIncompleteOperator, isTrue);
      expect(r2.fixed2OrNull, equals('35.50'));

      final ExpressionEvalResult divZero = evaluator.evaluate('100 / (5 - 5)');
      expect(divZero.isSuccess, isFalse);
      expect(divZero.errorKind, equals(ExpressionErrorKind.divisionByZero));

      final ExpressionEvalResult badParen = evaluator.evaluate('(10 + 20');
      expect(badParen.isSuccess, isFalse);
      expect(
        badParen.errorKind,
        equals(ExpressionErrorKind.mismatchedParentheses),
      );
    });

    test('AttachmentConstraints 票据五重前置门禁：拦截第 11 件、5.1MB 单件、18.5MB 整单、非法扩展名与超长文件名', () {
      final Uint8List dummyBytes = Uint8List(8);
      PickedAttachmentDescriptor makeFile(String name, int sizeBytes) =>
          PickedAttachmentDescriptor(
            fileName: name,
            sizeBytes: sizeBytes,
            bytes: dummyBytes,
          );

      expect(
        attachmentValidator.validateBatch(<PickedAttachmentDescriptor>[
          makeFile('receipt.jpg', 1024),
          makeFile('invoice.pdf', 2048),
          makeFile('scan.webp', 1024),
        ]).isValid,
        isTrue,
      );

      expect(
        attachmentValidator.validateBatch(
          List<PickedAttachmentDescriptor>.generate(
            11,
            (int i) => makeFile('r_$i.png', 1024),
          ),
        ).violationKind,
        equals(AttachmentViolationKind.exceedsMaxCount),
      );

      expect(
        attachmentValidator.validateBatch(<PickedAttachmentDescriptor>[
          makeFile('oversize.png', (5.1 * 1024 * 1024).round()),
        ]).violationKind,
        equals(AttachmentViolationKind.exceedsSingleFileSize),
      );

      expect(
        attachmentValidator.validateBatch(
          List<PickedAttachmentDescriptor>.generate(
            4,
            (int i) => makeFile('p_$i.jpg', (4.7 * 1024 * 1024).round()),
          ),
        ).violationKind,
        equals(AttachmentViolationKind.exceedsBatchTotalSize),
      );

      expect(
        attachmentValidator.validateBatch(<PickedAttachmentDescriptor>[
          makeFile('photo.heic', 2048),
        ]).violationKind,
        equals(AttachmentViolationKind.unsupportedExtension),
      );

      expect(
        attachmentValidator.validateBatch(<PickedAttachmentDescriptor>[
          makeFile('${'a' * 125}.png', 1024),
        ]).violationKind,
        equals(AttachmentViolationKind.invalidFileNameLength),
      );
    });

    test('9 路径匿名白名单、256-bit 64 位证书指纹防短码伪造、7 天防回拨授时租约与 pin:0:A 坏锁检测', () {
      const AnonymousEndpointWhitelist prodWhitelist =
          AnonymousEndpointWhitelist(apiPrefix: '/prod-api');
      const AnonymousEndpointWhitelist rootWhitelist =
          AnonymousEndpointWhitelist();

      expect(
        prodWhitelist.isAnonymousPath('/prod-api/getConfig'),
        isTrue,
      );
      expect(
        rootWhitelist.isAnonymousPath('/alice/checkRepeat'),
        isTrue,
      );
      expect(
        rootWhitelist.isAnonymousPath('/getLoginUserInfo'),
        isFalse,
      );

      expect(
        sha256Tool.normalizeAndValidateFull64Hex('A1B2C3D4'),
        isNull,
      );
      final String valid64 = '${'a' * 56}1234abcd';
      expect(
        sha256Tool.normalizeAndValidateFull64Hex(valid64),
        equals(valid64),
      );
      expect(
        sha256Tool.extractReadOnlyOob8Suffix(valid64),
        equals('1234ABCD'),
      );

      const TrustedServerClockSnapshot t0 = TrustedServerClockSnapshot(
        serverUtcEpochMs: 1700000000000,
        bootId: 'boot-1',
        monotonicElapsedMs: 1000,
      );
      const TrustedServerClockSnapshot tWithin6Days =
          TrustedServerClockSnapshot(
        serverUtcEpochMs: 1700000000000 + 6 * 86400 * 1000,
        bootId: 'boot-1',
        monotonicElapsedMs: 1000 + 6 * 86400 * 1000,
      );
      const TrustedServerClockSnapshot tDay91MonoExpired =
          TrustedServerClockSnapshot(
        serverUtcEpochMs: 1700000000000 + 91 * 86400 * 1000,
        bootId: 'boot-2',
        monotonicElapsedMs: 5000,
      );
      expect(t0.canAutoReplayWithinLease(tWithin6Days), isTrue);
      expect(t0.canAutoReplayWithinLease(tDay91MonoExpired), isFalse);

      for (final String? badSample in <String?>[
        'pin:0:A',
        'pin:${'a' * 31}:${'b' * 64}',
        'pin:${'A' * 32}:${'b' * 64}',
        'pattern:${'a' * 32}:${'b' * 64}',
        null,
      ]) {
        expect(
          verifierInspector
              .inspect(
                rawVerifier: badSample,
                expectedMethod: LegacyLockMethod.pin,
              )
              .isCorruptedRecoveryRequired,
          isTrue,
          reason: '坏锁样本 $badSample 必须进入 CorruptedLockRecoveryRequired',
        );
      }
      expect(
        verifierInspector
            .inspect(
              rawVerifier: 'pin:${'a' * 32}:${'f' * 64}',
              expectedMethod: LegacyLockMethod.pin,
            )
            .isValid,
        isTrue,
      );
    });
  });
}
