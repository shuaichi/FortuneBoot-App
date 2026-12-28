import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/bills/application/bills_stream_cubit.dart';

/// `L2` 主流水高密度果味工作台（1 行检索排序筛选栏 + 36×36pt 分类彩底语义图标 + 双同向键集分页 + `#billId` 青绿聚焦）。
///
/// 【UI-P6A 重构不变量 / 防误报】
/// 1. 顶部工具栏压缩为 1 行：`HigCupertinoSearchField`（防抖即搜）+ 排序胶囊（按时间 / 按金额）+ 筛选漏斗微标，
///    低频「账单回收站」与「导出账单明细 (CSV)」统一收纳至顶栏右上角 `⋯` 更多菜单（完整保留导出与回收站功能及测试 Key）；
/// 2. 账单行左侧图标按分类语义/流水类型映射 58 色白名单 `36×36pt` 彩底超椭圆徽章；未确认账单移除行右侧宽框按钮，
///    改为副标题旁紧凑琥珀微标 `待确认` + 左滑快捷确认 + 详情操作单顶部主按钮「确认此笔入账」；空或「未指定」成员自动省略。
class BillsStreamScreen extends StatefulWidget {
  const BillsStreamScreen({
    required this.cubit,
    super.key,
    this.topHeaderSlot,
    this.showInlineTopMoreButton = true,
    this.onOpenQuickAddSheet,
    this.onOpenImportExportCenter,
    this.onOpenRecurringBillsCenter,
  });

  final BillsStreamCubit cubit;
  final Widget? topHeaderSlot;
  final bool showInlineTopMoreButton;
  final VoidCallback? onOpenQuickAddSheet;
  final VoidCallback? onOpenImportExportCenter;
  final VoidCallback? onOpenRecurringBillsCenter;

  /// 构建流水页顶栏右上角 `⋯` 更多菜单按钮（收纳账单回收站与导出账单明细 CSV）。
  static Widget buildTopMoreMenuButton({
    required BuildContext context,
    required BillsStreamCubit cubit,
    VoidCallback? onOpenImportExportCenter,
    VoidCallback? onOpenRecurringBillsCenter,
  }) {
    return BlocBuilder<BillsStreamCubit, BillsStreamState>(
      bloc: cubit,
      builder: (BuildContext context, BillsStreamState state) {
        return HigIconButton(
          key: const ValueKey<String>('bills_top_more_menu_btn'),
          icon: Icons.more_horiz_rounded,
          semanticsLabel: '更多账单工具',
          onPressed: () => _showBillsTopMoreMenuSheet(
            context: context,
            cubit: cubit,
            onOpenImportExportCenter: onOpenImportExportCenter,
            onOpenRecurringBillsCenter: onOpenRecurringBillsCenter,
          ),
        );
      },
    );
  }

  static Future<void> _showBillsTopMoreMenuSheet({
    required BuildContext context,
    required BillsStreamCubit cubit,
    VoidCallback? onOpenImportExportCenter,
    VoidCallback? onOpenRecurringBillsCenter,
  }) async {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    await showFbAdaptivePickerOverlay<void>(
      context: context,
      builder: (BuildContext sheetCtx) {
        return BlocBuilder<BillsStreamCubit, BillsStreamState>(
          bloc: cubit,
          builder: (BuildContext ctx, BillsStreamState state) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(16.0, 14.0, 16.0, 20.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            BalancedCjkLabel(
                              '账单更多操作',
                              style: TextStyle(
                                fontSize: 16.0,
                                fontWeight: FontWeight.w700,
                                color: surfaces.primaryInk,
                              ),
                            ),
                            const SizedBox(height: 2.0),
                            Text(
                              '共 ${state.totalCount} 笔${state.recycleBinMode ? "（回收站）" : ""}',
                              key: const ValueKey<String>(
                                'bills_total_count_badge',
                              ),
                              style: TextStyle(
                                fontSize: 12.0,
                                color: surfaces.mutedInk,
                                fontFeatures:
                                    HigTextStyles.tabularFigureFeatures,
                              ),
                            ),
                          ],
                        ),
                      ),
                      HigSheetCloseButton(
                        onPressed: () => Navigator.of(sheetCtx).pop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12.0),
                  HigGroupedSectionCard(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Semantics(
                          button: true,
                          enabled: !state.isExportingDualCurrencyCsv,
                          excludeSemantics: true,
                          label: '导出当前筛选流水双币种对账 CSV',
                          child: HigCupertinoPressableRow(
                            rowKey: const ValueKey<String>(
                              'bills_export_dual_currency_csv_btn',
                            ),
                            onTap: state.isExportingDualCurrencyCsv
                                ? null
                                : () {
                                    Navigator.of(sheetCtx).pop();
                                    cubit
                                        .exportCurrentFilteredDualCurrencyCsv();
                                  },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16.0,
                              vertical: 12.0,
                            ),
                            child: Row(
                              children: <Widget>[
                                const HigSquircleIconBadge(
                                  icon: Icons.download_rounded,
                                  tone: HigBadgeTone.successTeal,
                                ),
                                const SizedBox(width: 12.0),
                                Expanded(
                                  child: BalancedCjkLabel(
                                    state.isExportingDualCurrencyCsv
                                        ? '正在导出账单明细...'
                                        : '导出账单明细 (CSV)',
                                    style: TextStyle(
                                      fontSize: 15.0,
                                      fontWeight: FontWeight.w500,
                                      color: surfaces.primaryInk,
                                    ),
                                  ),
                                ),
                                const HigCupertinoChevron(),
                              ],
                            ),
                          ),
                        ),
                        ),
                        const HigInsetHairline(),
                        HigCupertinoPressableRow(
                          rowKey: const ValueKey<String>(
                            'bills_toggle_recycle_bin_view_chip',
                          ),
                          semanticsLabel: state.recycleBinMode
                              ? '退出账单回收站'
                              : '账单回收站',
                          onTap: () {
                            Navigator.of(sheetCtx).pop();
                            cubit.setRecycleBinViewMode(!state.recycleBinMode);
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16.0,
                              vertical: 12.0,
                            ),
                            child: Row(
                              children: <Widget>[
                                HigSquircleIconBadge(
                                  icon: state.recycleBinMode
                                      ? Icons.restore_page_rounded
                                      : Icons.delete_outline_rounded,
                                  tone: state.recycleBinMode
                                      ? HigBadgeTone.focusBlue
                                      : HigBadgeTone.pendingAmber,
                                ),
                                const SizedBox(width: 12.0),
                                Expanded(
                                  child: BalancedCjkLabel(
                                    state.recycleBinMode
                                        ? '退出账单回收站'
                                        : '账单回收站',
                                    style: TextStyle(
                                      fontSize: 15.0,
                                      fontWeight: FontWeight.w500,
                                      color: surfaces.primaryInk,
                                    ),
                                  ),
                                ),
                                const HigCupertinoChevron(),
                              ],
                            ),
                          ),
                        ),
                        if (onOpenImportExportCenter != null) ...<Widget>[
                          const HigInsetHairline(),
                          HigCupertinoPressableRow(
                            rowKey: const ValueKey<String>(
                              'bills_more_open_import_export_btn',
                            ),
                            semanticsLabel: '账单导入与对账中心',
                            onTap: () {
                              Navigator.of(sheetCtx).pop();
                              onOpenImportExportCenter();
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16.0,
                                vertical: 12.0,
                              ),
                              child: Row(
                                children: <Widget>[
                                  const HigSquircleIconBadge(
                                    icon: Icons.upload_file_rounded,
                                  ),
                                  const SizedBox(width: 12.0),
                                  Expanded(
                                    child: BalancedCjkLabel(
                                      '批量导入账单 (Excel / CSV)',
                                      style: TextStyle(
                                        fontSize: 15.0,
                                        fontWeight: FontWeight.w500,
                                        color: surfaces.primaryInk,
                                      ),
                                    ),
                                  ),
                                  const HigCupertinoChevron(),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  /// 根据账单分类名称与流水类型自动映射 58 色白名单 36×36pt 彩底圆角语义图标（彻底淘汰千篇一律红绿斜箭头）。
  static (IconData, HigBadgeTone) resolveBillCategoryBadge(
    FortuneBillDto bill,
  ) {
    if (bill.billType == 3) {
      return (Icons.swap_horiz_rounded, HigBadgeTone.transferPurple);
    }
    if (bill.billType == 4) {
      return (Icons.tune_rounded, HigBadgeTone.neutralSlate);
    }
    if (bill.billType >= 7) {
      return (Icons.receipt_long_rounded, HigBadgeTone.orderIndigo);
    }

    final String text =
        '${bill.displayCategorySummary} ${bill.title}'.toLowerCase();
    bool hasAny(List<String> words) {
      for (final String w in words) {
        if (text.contains(w)) {
          return true;
        }
      }
      return false;
    }

    if (hasAny(const <String>[
      '餐', '吃', '饭', '食', '外卖', '奶茶', '咖啡', '水果',
      '零食', '菜', '酒', '饮', '早', '午', '晚', '宵夜', '火锅', '餐厅',
    ])) {
      return (Icons.restaurant_rounded, HigBadgeTone.pendingAmber);
    }
    if (hasAny(const <String>[
      '购', '买', '商', '超市', '服饰', '衣', '鞋', '包',
      '美妆', '护肤', '数码', '电器', '百货', '日用', '网购', '淘宝', '京东',
    ])) {
      return (Icons.shopping_bag_rounded, HigBadgeTone.negativeOutflow);
    }
    if (hasAny(const <String>[
      '交通', '车', '打车', '地铁', '公交', '高铁', '火车',
      '机票', '飞机', '加油', '停车', '高速', '出行', '差旅', '酒店', '旅行',
    ])) {
      return (Icons.directions_car_rounded, HigBadgeTone.focusBlue);
    }
    if (hasAny(const <String>[
      '居家', '房', '租', '物业', '水电', '燃气', '宽带', '话费',
      '通讯', '维修', '家政', '家具', '云服务', '服务器',
    ])) {
      return (Icons.home_rounded, HigBadgeTone.orderIndigo);
    }
    if (hasAny(const <String>[
      '医', '药', '看病', '挂号', '体检', '牙', '保健', '健康', '医院', '诊所',
    ])) {
      return (Icons.medical_services_rounded, HigBadgeTone.dangerCrimson);
    }
    if (hasAny(const <String>[
      '娱', '游戏', '电影', '影音', '会员', '订阅', '运动',
      '健身', '玩', '宠物', '猫', '狗', '休闲',
    ])) {
      return (Icons.sports_esports_rounded, HigBadgeTone.transferPurple);
    }
    if (hasAny(const <String>[
      '教', '学', '书', '课', '培训', '考试', '文具', '育儿', '学费',
    ])) {
      return (Icons.menu_book_rounded, HigBadgeTone.focusBlue);
    }
    if (hasAny(const <String>['人情', '红包', '礼', '孝敬', '请客', '捐赠'])) {
      return (Icons.card_giftcard_rounded, HigBadgeTone.negativeOutflow);
    }
    if (hasAny(const <String>[
      '薪', '工资', '奖金', '年终', '兼职', '报酬', '补贴', '公积金', '退款', '返现',
    ])) {
      return (Icons.payments_rounded, HigBadgeTone.positiveInflow);
    }
    if (hasAny(const <String>[
      '理财', '收益', '基金', '股票', '利息', '分红', '投资',
    ])) {
      return (Icons.trending_up_rounded, HigBadgeTone.successTeal);
    }

    if (bill.billType == 2 || bill.billType == 5) {
      return (Icons.account_balance_wallet_rounded, HigBadgeTone.positiveInflow);
    }
    return (Icons.local_offer_rounded, HigBadgeTone.focusBlue);
  }

  @override
  State<BillsStreamScreen> createState() => _BillsStreamScreenState();
}

class _BillsStreamScreenState extends State<BillsStreamScreen> {
  final ScrollController _scrollController = ScrollController();
  final Map<int, GlobalKey> _rowGlobalKeys = <int, GlobalKey>{};

  late final TextEditingController _quickTitleController;
  late final TextEditingController _drawerTitleController;
  late final TextEditingController _drawerRemarkController;
  late final TextEditingController _startDateController;
  late final TextEditingController _endDateController;
  late final TextEditingController _amountMinController;
  late final TextEditingController _amountMaxController;
  late final TextEditingController _orderIdController;

  int? _draftAccountId;
  Set<int> _draftBillTypes = <int>{};
  Set<int> _draftCategoryIds = <int>{};
  Set<int> _draftTagIds = <int>{};
  Set<int> _draftMemberIds = <int>{};
  int? _draftPayeeId;
  bool? _draftConfirm;
  bool? _draftInclude;
  bool? _draftFileInclude;

  BillStreamFilterQuery? _lastSyncedFilter;
  Timer? _quickSearchDebounce;
  Timer? _receiptLocateAutoDismissTimer;

  @override
  void initState() {
    super.initState();
    _quickTitleController = TextEditingController();
    _drawerTitleController = TextEditingController();
    _drawerRemarkController = TextEditingController();
    _startDateController = TextEditingController();
    _endDateController = TextEditingController();
    _amountMinController = TextEditingController();
    _amountMaxController = TextEditingController();
    _orderIdController = TextEditingController();
    _syncDraftFromQuery(widget.cubit.state.filter);
    _scrollController.addListener(_onScrollNotification);
    if (widget.cubit.state.highlightedBillId != null) {
      _scheduleReceiptLocateAutoDismiss(widget.cubit.state.highlightedBillId);
    }
  }

  @override
  void dispose() {
    _quickSearchDebounce?.cancel();
    _receiptLocateAutoDismissTimer?.cancel();
    _scrollController
      ..removeListener(_onScrollNotification)
      ..dispose();
    _quickTitleController.dispose();
    _drawerTitleController.dispose();
    _drawerRemarkController.dispose();
    _startDateController.dispose();
    _endDateController.dispose();
    _amountMinController.dispose();
    _amountMaxController.dispose();
    _orderIdController.dispose();
    super.dispose();
  }

  void _onScrollNotification() {
    if (!_scrollController.hasClients) {
      return;
    }
    final ScrollPosition pos = _scrollController.position;
    if (pos.maxScrollExtent > 0 &&
        pos.pixels >= pos.maxScrollExtent - 160.0) {
      widget.cubit.loadNextPage();
    }
  }

  void _syncDraftFromQuery(BillStreamFilterQuery q, {bool force = false}) {
    if (!force && _lastSyncedFilter == q) {
      return;
    }
    _lastSyncedFilter = q;
    if (_quickTitleController.text != q.title) {
      _quickTitleController.text = q.title;
    }
    if (_drawerTitleController.text != q.title) {
      _drawerTitleController.text = q.title;
    }
    _drawerRemarkController.text = q.remark;
    _startDateController.text = q.tradeTimeStartTime ?? '';
    _endDateController.text = q.tradeTimeEndTime ?? '';
    _amountMinController.text = q.amountMin == null
        ? ''
        : q.amountMin!.toWirePreservingHistoricalScale();
    _amountMaxController.text = q.amountMax == null
        ? ''
        : q.amountMax!.toWirePreservingHistoricalScale();
    _orderIdController.text = q.orderId == null ? '' : '${q.orderId}';
    _draftAccountId = q.accountId;
    _draftBillTypes = Set<int>.of(q.billTypes);
    _draftCategoryIds = Set<int>.of(q.categoryIds);
    _draftTagIds = Set<int>.of(q.tagIds);
    _draftMemberIds = Set<int>.of(q.memberIds);
    _draftPayeeId = q.payeeId;
    _draftConfirm = q.confirm;
    _draftInclude = q.include;
    _draftFileInclude = q.fileInclude;
  }

  Future<void> _submitDraft13Filters() async {
    final String rawOrderId = _orderIdController.text.trim();
    int? parsedOrderId;
    if (rawOrderId.isNotEmpty) {
      parsedOrderId = int.tryParse(rawOrderId) ?? -1;
    }

    final String rawMin = _amountMinController.text.trim();
    final String rawMax = _amountMaxController.text.trim();
    DecimalMoney? parsedMin;
    DecimalMoney? parsedMax;
    if (rawMin.isNotEmpty) {
      parsedMin = DecimalMoney.tryParse(rawMin);
      if (parsedMin == null) {
        ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
        return;
      }
    }
    if (rawMax.isNotEmpty) {
      parsedMax = DecimalMoney.tryParse(rawMax);
      if (parsedMax == null) {
        return;
      }
    }

    final BillStreamFilterQuery built = BillStreamFilterQuery(
      tradeTimeStartTime: _startDateController.text.trim().isEmpty
          ? null
          : _startDateController.text.trim(),
      tradeTimeEndTime: _endDateController.text.trim().isEmpty
          ? null
          : _endDateController.text.trim(),
      amountMin: parsedMin,
      amountMax: parsedMax,
      accountId: _draftAccountId,
      billTypes: _draftBillTypes.toList(),
      categoryIds: _draftCategoryIds.toList(),
      tagIds: _draftTagIds.toList(),
      memberIds: _draftMemberIds.toList(),
      payeeId: _draftPayeeId,
      title: _drawerTitleController.text.trim(),
      remark: _drawerRemarkController.text.trim(),
      confirm: _draftConfirm,
      include: _draftInclude,
      orderId: parsedOrderId,
      fileInclude: _draftFileInclude,
      orderColumn: widget.cubit.state.filter.orderColumn,
      orderDirection: widget.cubit.state.filter.orderDirection,
    );
    _quickTitleController.text = built.title;
    await widget.cubit.applyFilterQuery(built);
    if (mounted &&
        widget.cubit.state.validationOrActionError == null &&
        widget.cubit.state.isFilterPanelExpanded) {
      widget.cubit.toggleFilterPanelExpanded();
    }
  }

  void _scheduleReceiptLocateAutoDismiss(int? billId) {
    _receiptLocateAutoDismissTimer?.cancel();
    _receiptLocateAutoDismissTimer = null;
    if (billId == null) {
      return;
    }
    // 【工程约束 / 防误报】规格 6：定位完成后约 3.5 秒自动温润消隐横幅与行高亮；
    // Timer 严格绑定于 Widget State 生命周期并在 dispose() 与手动关闭时立即 cancel()，确保 FakeAsync 0 残留计时器。
    _receiptLocateAutoDismissTimer = Timer(
      const Duration(milliseconds: 3500),
      () {
        if (!mounted) {
          return;
        }
        if (widget.cubit.state.highlightedBillId == billId) {
          widget.cubit.dismissHighlightedBill();
        }
      },
    );
  }

  void _dismissReceiptLocateBannerImmediately() {
    _receiptLocateAutoDismissTimer?.cancel();
    _receiptLocateAutoDismissTimer = null;
    if (widget.cubit.state.highlightedBillId != null) {
      widget.cubit.dismissHighlightedBill();
    }
  }

  void _scrollToHighlightedBill(int billId) {
    final BuildContext? targetCtx = _rowGlobalKeys[billId]?.currentContext;
    if (targetCtx != null) {
      Scrollable.ensureVisible(
        targetCtx,
        duration: const Duration(milliseconds: 240),
        alignment: 0.2,
      );
    }
  }

  String _currencyPrefixFor(String code) {
    final String clean = FbCurrencyDisplayHelper.extractCleanIsoCode(code);
    return switch (clean) {
      'CNY' || 'RMB' => '¥',
      'USD' => r'$',
      'EUR' => '€',
      'GBP' => '£',
      'HKD' => r'HK$',
      'TWD' => r'NT$',
      'SGD' => r'S$',
      'JPY' => 'JPY',
      final String other => other.isEmpty ? '¥' : other,
    };
  }

  GlobalKey _keyForBillRow(int billId) =>
      _rowGlobalKeys.putIfAbsent(billId, GlobalKey.new);

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;

    return BlocProvider<BillsStreamCubit>.value(
      value: widget.cubit,
      child: BlocConsumer<BillsStreamCubit, BillsStreamState>(
        listenWhen: (BillsStreamState prev, BillsStreamState curr) =>
            prev.filter != curr.filter ||
            (!prev.isFilterPanelExpanded && curr.isFilterPanelExpanded) ||
            prev.highlightedBillId != curr.highlightedBillId,
        listener: (BuildContext context, BillsStreamState state) {
          _syncDraftFromQuery(
            state.filter,
            force: state.isFilterPanelExpanded,
          );
          _scheduleReceiptLocateAutoDismiss(state.highlightedBillId);
          if (state.highlightedBillId != null) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted && state.highlightedBillId != null) {
                _scrollToHighlightedBill(state.highlightedBillId!);
              }
            });
          }
        },
        builder: (BuildContext context, BillsStreamState state) {
          final ActiveScopeState scopeState =
              context.watch<ActiveScopeCubit>().state;
          final bool canMutate =
              scopeState.bookCapabilities.canWriteBillsAndOrders;

          final double textScale =
              MediaQuery.textScalerOf(context).scale(10.0) / 10.0;
          final double safeBottom = MediaQuery.paddingOf(context).bottom;
          final double bottomDockSafePad = 118.0 +
              safeBottom +
              (textScale > 1.0 ? (textScale - 1.0) * 56.0 : 0.0);

          final Widget streamScroll =
              NotificationListener<UserScrollNotification>(
            onNotification: (UserScrollNotification notification) {
              if (notification.direction != ScrollDirection.idle &&
                  state.highlightedBillId != null) {
                _dismissReceiptLocateBannerImmediately();
              }
              return false;
            },
            child: RefreshIndicator(
              onRefresh: () => widget.cubit.loadFirstPage(),
              child: SingleChildScrollView(
              key: const ValueKey<String>('bills_stream_stage_scroll'),
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              padding:
                  EdgeInsets.fromLTRB(16.0, 12.0, 16.0, bottomDockSafePad),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (widget.topHeaderSlot != null) ...<Widget>[
                  widget.topHeaderSlot!,
                  const SizedBox(height: 12.0),
                ],
                if (state.activeWeakNetPending != null) ...<Widget>[
                  _buildWeakNetTwoStepReconciliationBanner(
                    context: context,
                    state: state,
                    semantic: semantic,
                    surfaces: surfaces,
                  ),
                  const SizedBox(height: 12.0),
                ] else if (state.preVerifyFilterSnapshot != null) ...<Widget>[
                  _buildPreVerifyFilterSnapshotRestoreBar(
                    state: state,
                    surfaces: surfaces,
                  ),
                  const SizedBox(height: 12.0),
                ],
                _buildQuickSearchAndControlsHeader(
                  context: context,
                  state: state,
                  semantic: semantic,
                  surfaces: surfaces,
                ),
                const SizedBox(height: 12.0),



                if (state.csvExportBlockedOrErrorMessage != null) ...<Widget>[
                  _buildBannerCard(
                    key: const ValueKey<String>(
                      'bills_csv_export_blocked_banner',
                    ),
                    card: semantic.dangerCrimson,
                    text: state.csvExportBlockedOrErrorMessage!,
                    actionLabel: '知道了',
                    onAction: () => widget.cubit.dismissCsvExportFeedback(),
                  ),
                  const SizedBox(height: 10.0),
                ],

                if (state.csvExportSuccessMessage != null) ...<Widget>[
                  _buildBannerCard(
                    key: const ValueKey<String>(
                      'bills_csv_export_success_banner',
                    ),
                    card: semantic.systemSuccessTeal,
                    text: state.csvExportSuccessMessage!,
                    actionLabel: '收起',
                    onAction: () => widget.cubit.dismissCsvExportFeedback(),
                  ),
                  const SizedBox(height: 10.0),
                ],

                if (state.validationOrActionError != null) ...<Widget>[
                  _buildBannerCard(
                    key: const ValueKey<String>('bills_validation_error_banner'),
                    card: semantic.dangerCrimson,
                    text: state.validationOrActionError!,
                    actionLabel: '知道了',
                    onAction: () =>
                        widget.cubit.clearValidationOrActionError(),
                  ),
                  const SizedBox(height: 10.0),
                ],

                if (state.shouldShowFxQuarantineAmberBanner) ...<Widget>[
                  _buildBannerCard(
                    key: const ValueKey<String>(
                      'bills_fx_quarantine_amber_banner',
                    ),
                    card: semantic.pendingAmber,
                    text: state.fxQuarantinedCount > 0
                        ? '汇率提示：当前账本有 ${state.fxQuarantinedCount} 笔未配置汇率的外币历史流水暂未计入本位币汇总，在汇率中心补齐后将自动更新。'
                        : '汇率提示：当前账本有未配置汇率的外币历史流水暂未计入本位币汇总，在汇率中心补齐后将自动更新。',
                  ),
                  const SizedBox(height: 10.0),
                ],

                if (state.watermarkReanchoredBannerVisible) ...<Widget>[
                  _buildBannerCard(
                    key: const ValueKey<String>(
                      'bills_watermark_reanchored_banner',
                    ),
                    card: semantic.systemSuccessTeal,
                    text: state.watermarkReanchorMessage ??
                        '账本数据已更新，已同步最新列表',
                    actionLabel: '收起',
                    onAction: () =>
                        widget.cubit.dismissWatermarkReanchorBanner(),
                  ),
                  const SizedBox(height: 10.0),
                ],

                if (state.highlightedBillId != null) ...<Widget>[
                  _buildBannerCard(
                    key: const ValueKey<String>('bills_receipt_locate_banner'),
                    card: semantic.systemSuccessTeal,
                    text: '入账回执定位：已定位到目标流水',
                    actionLabel: '滚动至此笔',
                    onAction: () =>
                        _scrollToHighlightedBill(state.highlightedBillId!),
                    closeButtonKey: const ValueKey<String>(
                      'bills_receipt_locate_banner_close_btn',
                    ),
                    onClose: _dismissReceiptLocateBannerImmediately,
                  ),
                  const SizedBox(height: 10.0),
                ],

                if (state.isLoadingFirstPage)
                  const HigDecoupledPulseSkeleton(
                    key: ValueKey<String>('bills_loading_skeleton'),
                    statusLabel: '正在加载账单流水...',
                    placeholderBarCount: 4,
                  )
                else if (state.pageErrorMessage != null)
                  HigModuleInlineRetryCard(
                    key: const ValueKey<String>('bills_page_error_retry_card'),
                    title: '加载账单流水失败',
                    message: state.pageErrorMessage!,
                    onRetry: () => widget.cubit.loadFirstPage(),
                  )
                else if (state.items.isEmpty)
                  HigModuleEmptyStateCard(
                    key: const ValueKey<String>('bills_empty_state_card'),
                    title: state.recycleBinMode
                        ? '流水回收站为空'
                        : (state.filter.hasAnyActiveFilter
                            ? '当前筛选条件下暂无匹配流水'
                            : '当前账本暂无流水记录'),
                    subtitle: state.filter.hasAnyActiveFilter
                        ? '可清空筛选条件查看全账本记录'
                        : '点击新建记账即可录入第一笔账单',
                    actionLabel:
                        state.filter.hasAnyActiveFilter ? '清空全部筛选' : null,
                    onAction: state.filter.hasAnyActiveFilter
                        ? () => widget.cubit.clearAll13Filters()
                        : null,
                  )
                else if (state.timeoutFlatVerifyMode)
                  _buildTimeoutFlatVerifyList(
                    context: context,
                    state: state,
                    semantic: semantic,
                    surfaces: surfaces,
                    canMutate: canMutate,
                  )
                else if (state.isLargeAmountFlatMode)
                  _buildLargeAmountFlatList(
                    context: context,
                    state: state,
                    semantic: semantic,
                    surfaces: surfaces,
                    canMutate: canMutate,
                  )
                else
                  _buildDayGroupedTimeline(
                    context: context,
                    state: state,
                    semantic: semantic,
                    surfaces: surfaces,
                    canMutate: canMutate,
                  ),

                if (state.hasMorePages && !state.isLoadingFirstPage) ...<Widget>[
                  const SizedBox(height: 12.0),
                  HigButton(
                    key: const ValueKey<String>('bills_load_next_page_btn'),
                    label: state.isLoadingMore ? '正在加载下一页...' : '加载更多流水',
                    variant: HigButtonVariant.secondary,
                    expandFullWidth: true,
                    onPressed: state.isLoadingMore
                        ? null
                        : () => widget.cubit.loadNextPage(),
                  ),
                ] else if (!state.isLoadingFirstPage &&
                    state.items.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 8.0),
                  Center(
                    child: Text(
                      '已加载全部 · 共 ${state.totalCount} 笔',
                      key: const ValueKey<String>(
                        'bills_footer_total_count_text',
                      ),
                      style: TextStyle(
                        fontSize: 11.5,
                        color: surfaces.mutedInk,
                        fontFeatures: HigTextStyles.tabularFigureFeatures,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
            ),
          );

          return Stack(
            fit: StackFit.expand,
            children: <Widget>[
              streamScroll,
              if (state.isFilterPanelExpanded)
                Positioned.fill(
                  child: _build13FiltersModalDrawerOverlay(
                    context: context,
                    state: state,
                    semantic: semantic,
                    surfaces: surfaces,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  void _applyImmediateQuickTitleSearch(String raw) {
    _quickSearchDebounce?.cancel();
    final String trimmed = raw.trim();
    _drawerTitleController.text = trimmed;
    widget.cubit.updateQuickSearchTitle(trimmed);
  }

  void _onQuickTitleSearchChanged(String raw) {
    _quickSearchDebounce?.cancel();
    _quickSearchDebounce = Timer(const Duration(milliseconds: 280), () {
      if (!mounted) {
        return;
      }
      final String trimmed = raw.trim();
      if (widget.cubit.state.filter.title != trimmed) {
        _drawerTitleController.text = trimmed;
        widget.cubit.updateQuickSearchTitle(trimmed);
      }
    });
  }

  Future<void> _showBillsSortSheet(BuildContext context) async {
    final FortuneSurfacePalette surfaces =
        FortuneSemanticTheme.of(context).surfaces;
    await showFbAdaptivePickerOverlay<void>(
      context: context,
      builder: (BuildContext sheetCtx) {
        return BlocBuilder<BillsStreamCubit, BillsStreamState>(
          bloc: widget.cubit,
          builder: (BuildContext ctx, BillsStreamState state) {
            final bool byAmount =
                state.filter.orderColumn == BillSortColumn.convertedAmount;
            final bool isAsc =
                state.filter.orderDirection == BillSortDirection.ascending;
            final String dirText = byAmount
                ? (isAsc ? '金额从低到高（升序）' : '金额从高到低（降序）')
                : (isAsc ? '时间从早到晚（升序）' : '时间从新到旧（降序）');

            return Padding(
              padding: const EdgeInsets.fromLTRB(16.0, 14.0, 16.0, 20.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: BalancedCjkLabel(
                          '账单排序方式',
                          style: TextStyle(
                            fontSize: 16.0,
                            fontWeight: FontWeight.w700,
                            color: surfaces.primaryInk,
                          ),
                        ),
                      ),
                      HigSheetCloseButton(
                        onPressed: () => Navigator.of(sheetCtx).pop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12.0),
                  HigSegmentedControl<BillSortColumn>(
                    key: const ValueKey<String>(
                      'bills_sort_segmented_control',
                    ),
                    selectedValue: state.filter.orderColumn,
                    onChanged: (BillSortColumn col) {
                      widget.cubit.switchSortColumn(col);
                    },
                    items: const <HigSegmentItem<BillSortColumn>>[
                      HigSegmentItem<BillSortColumn>(
                        value: BillSortColumn.tradeTime,
                        label: '按时间',
                        itemKey: ValueKey<String>(
                          'bills_sort_trade_time_chip',
                        ),
                      ),
                      HigSegmentItem<BillSortColumn>(
                        value: BillSortColumn.convertedAmount,
                        label: '按金额',
                        itemKey: ValueKey<String>(
                          'bills_sort_converted_amount_chip',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12.0),
                  HigGroupedSectionCard(
                    child: HigCupertinoPressableRow(
                      rowKey: const ValueKey<String>(
                        'bills_sort_direction_chip',
                      ),
                      semanticsLabel: '切换升降序：$dirText',
                      onTap: () => widget.cubit.toggleSortDirection(),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16.0,
                          vertical: 12.0,
                        ),
                        child: Row(
                          children: <Widget>[
                            HigSquircleIconBadge(
                              icon: isAsc
                                  ? Icons.arrow_upward_rounded
                                  : Icons.arrow_downward_rounded,
                            ),
                            const SizedBox(width: 12.0),
                            Expanded(
                              child: BalancedCjkLabel(
                                dirText,
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w500,
                                  color: surfaces.primaryInk,
                                ),
                              ),
                            ),
                            BalancedCjkLabel(
                              '点击切换',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: surfaces.mutedInk,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildQuickSearchAndControlsHeader({
    required BuildContext context,
    required BillsStreamState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    final int activeFilters = state.filter.activeFilterControlCount;
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final bool expandedScale = scaler is HigTypographyScale
        ? scaler.isExpandedAccessibilityLayout
        : (scaler.scale(10.0) / 10.0) >= 1.35;

    final bool byAmount =
        state.filter.orderColumn == BillSortColumn.convertedAmount;
    final bool isAsc = state.filter.orderDirection == BillSortDirection.ascending;
    final String sortShortLabel = byAmount ? '按金额' : '按时间';

    final Widget searchField = Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) {
        if (state.highlightedBillId != null) {
          _dismissReceiptLocateBannerImmediately();
        }
      },
      child: HigCupertinoSearchField(
        textFieldKey: const ValueKey<String>('bills_quick_title_search_field'),
        controller: _quickTitleController,
        hintText: '搜索账单标题',
        onChanged: (String raw) {
          if (state.highlightedBillId != null) {
            _dismissReceiptLocateBannerImmediately();
          }
          _onQuickTitleSearchChanged(raw);
        },
        onSubmitted: _applyImmediateQuickTitleSearch,
        onClear: () => _applyImmediateQuickTitleSearch(''),
      ),
    );

    final Widget sortControl = state.timeoutFlatVerifyMode
        ? HigActionChip(
            key: const ValueKey<String>(
              'bills_sort_locked_flat_verify_pill',
            ),
            label: '排序：最新交易时间（核对中）',
            selected: true,
            semanticCard: semantic.pendingAmber,
          )
        : HigTouchTarget(
            key: const ValueKey<String>('bills_sort_menu_btn'),
            semanticsLabel:
                '排序：$sortShortLabel ${state.filter.orderDirection.labelZh}',
            onTap: () => _showBillsSortSheet(context),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: byAmount
                    ? semantic.focusBlue.tintSurface
                    : surfaces.cardPrimary,
                borderRadius: BorderRadius.circular(12.0),
                border: Border.all(
                  color: byAmount
                      ? semantic.focusBlue.foreground.withValues(alpha: 0.45)
                      : surfaces.cardDivider,
                  width: HigCupertinoMetrics.hairlineThickness,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10.0,
                  vertical: 9.0,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      isAsc
                          ? Icons.arrow_upward_rounded
                          : Icons.arrow_downward_rounded,
                      size: 14.5,
                      color: byAmount
                          ? semantic.focusBlue.foreground
                          : surfaces.secondaryInk,
                    ),
                    const SizedBox(width: 3.0),
                    Text(
                      sortShortLabel,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: byAmount
                            ? semantic.focusBlue.foreground
                            : surfaces.primaryInk,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );

    final Widget filterFunnelBtn = HigTouchTarget(
      key: const ValueKey<String>('bills_toggle_13_filters_chip'),
      semanticsLabel:
          activeFilters > 0 ? '筛选流水（已激活 $activeFilters 项）' : '筛选流水',
      onTap: () => widget.cubit.toggleFilterPanelExpanded(),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: <Widget>[
          DecoratedBox(
            decoration: BoxDecoration(
              color: (state.isFilterPanelExpanded || activeFilters > 0)
                  ? semantic.focusBlue.tintSurface
                  : surfaces.cardPrimary,
              borderRadius: BorderRadius.circular(12.0),
              border: Border.all(
                color: (state.isFilterPanelExpanded || activeFilters > 0)
                    ? semantic.focusBlue.foreground.withValues(alpha: 0.45)
                    : surfaces.cardDivider,
                width: HigCupertinoMetrics.hairlineThickness,
              ),
            ),
            child: SizedBox(
              width: 38.0,
              height: 38.0,
              child: Icon(
                Icons.filter_alt_outlined,
                size: 19.0,
                color: (state.isFilterPanelExpanded || activeFilters > 0)
                    ? semantic.focusBlue.foreground
                    : surfaces.secondaryInk,
              ),
            ),
          ),
          if (activeFilters > 0)
            Positioned(
              right: -2.0,
              top: -2.0,
              child: DecoratedBox(
                key: const ValueKey<String>('bills_active_filters_count_badge'),
                decoration: BoxDecoration(
                  color: semantic.focusBlue.solidFill,
                  borderRadius: BorderRadius.circular(999.0),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5.0,
                    vertical: 1.0,
                  ),
                  child: Text(
                    '$activeFilters',
                    style: TextStyle(
                      fontSize: 10.0,
                      fontWeight: FontWeight.w700,
                      color: semantic.focusBlue.onSolidForeground,
                      fontFeatures: HigTextStyles.tabularFigureFeatures,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );

    final Widget? inlineMoreBtn = widget.showInlineTopMoreButton
        ? BillsStreamScreen.buildTopMoreMenuButton(
            context: context,
            cubit: widget.cubit,
            onOpenImportExportCenter: widget.onOpenImportExportCenter,
            onOpenRecurringBillsCenter: widget.onOpenRecurringBillsCenter,
          )
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (expandedScale) ...<Widget>[
          searchField,
          const SizedBox(height: 8.0),
          Wrap(
            spacing: 8.0,
            runSpacing: 6.0,
            alignment: WrapAlignment.end,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              sortControl,
              filterFunnelBtn,
              ?inlineMoreBtn,
            ],
          ),
        ] else
          Row(
            children: <Widget>[
              Expanded(child: searchField),
              const SizedBox(width: 8.0),
              sortControl,
              const SizedBox(width: 6.0),
              filterFunnelBtn,
              if (inlineMoreBtn != null) ...<Widget>[
                const SizedBox(width: 4.0),
                inlineMoreBtn,
              ],
            ],
          ),
        if (state.recycleBinMode) ...<Widget>[
          const SizedBox(height: 8.0),
          DecoratedBox(
            decoration: BoxDecoration(
              color: semantic.pendingAmber.tintSurface,
              borderRadius: BorderRadius.circular(12.0),
            ),
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.0),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8.0,
                runSpacing: 4.0,
                children: <Widget>[
                  Text(
                    '当前正在查看账单回收站（共 ${state.totalCount} 笔）',
                    style: TextStyle(
                      fontSize: 12.0,
                      fontWeight: FontWeight.w600,
                      color: semantic.pendingAmber.foreground,
                    ),
                  ),
                  HigActionChip(
                    label: '退出回收站',
                    semanticCard: semantic.pendingAmber,
                    onTap: () => widget.cubit.setRecycleBinViewMode(false),
                  ),
                ],
              ),
            ),
          ),
        ],
        if (activeFilters > 0) ...<Widget>[
          const SizedBox(height: 8.0),
          Wrap(
            spacing: 8.0,
            runSpacing: 6.0,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Text(
                '已筛 $activeFilters 项',
                style: TextStyle(
                  fontSize: 12.0,
                  fontWeight: FontWeight.w600,
                  color: semantic.focusBlue.foreground,
                ),
              ),
              HigActionChip(
                key: const ValueKey<String>(
                  'bills_clear_all_13_filters_chip',
                ),
                label: '清除筛选',
                semanticCard: semantic.pendingAmber,
                onTap: () => widget.cubit.clearAll13Filters(),
              ),
            ],
          ),
        ],
      ],
    );
  }

  /// 独立全高模态筛选抽屉（遮罩 + 顶部固定标题关闭栏 + 中间独立滚动 13 维筛选器 + 底部常驻粘性「重置 / 应用筛选」栏）。
  Widget _build13FiltersModalDrawerOverlay({
    required BuildContext context,
    required BillsStreamState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    final String prefix = _currencyPrefixFor(state.baseCurrency);
    final int draftCount = _countDraftActiveFilters();

    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.cubit.toggleFilterPanelExpanded,
          child: ColoredBox(
            color: HigColorTokens.oledCanvasDark.withValues(alpha: 0.42),
          ),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680.0),
            child: FractionallySizedBox(
              heightFactor: 0.90,
              child: Material(
                key: const ValueKey<String>('bills_13_filters_drawer_panel'),
                color: surfaces.sheetNeutral,
                shape: RoundedRectangleBorder(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(24.0),
                  ),
                  side: BorderSide(color: surfaces.cardDivider),
                ),
                clipBehavior: Clip.antiAlias,
                child: SafeArea(
                  top: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16.0, 12.0, 12.0, 10.0),
                        child: Row(
                          children: <Widget>[
                            Expanded(
                              child: BalancedCjkLabel(
                                draftCount > 0
                                    ? '筛选流水（已选 $draftCount 项）'
                                    : '筛选流水',
                                style: TextStyle(
                                  fontSize: 16.0,
                                  fontWeight: FontWeight.w700,
                                  color: surfaces.primaryInk,
                                ),
                              ),
                            ),

                            HigTouchTarget(
                              key: const ValueKey<String>(
                                'bills_close_13_filters_btn',
                              ),
                              semanticsLabel: '关闭筛选面板',
                              onTap: widget.cubit.toggleFilterPanelExpanded,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: surfaces.insetSurface,
                                  borderRadius: BorderRadius.circular(12.0),
                                ),
                                child: SizedBox(
                                  width: 36.0,
                                  height: 36.0,
                                  child: Icon(
                                    Icons.close_rounded,
                                    size: 18.0,
                                    color: surfaces.primaryInk,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Divider(height: 1.0, color: surfaces.cardDivider),
                      Expanded(
                        child: SingleChildScrollView(
                          key: const ValueKey<String>(
                            'bills_13_filters_drawer_scroll',
                          ),
                          padding: const EdgeInsets.fromLTRB(
                            16.0,
                            12.0,
                            16.0,
                            16.0,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[

            _buildFilterSectionLabel(surfaces: surfaces, normal: '起止交易日期'),
            const SizedBox(height: 6.0),
            HigSegmentedControl<String>(
              key: const ValueKey<String>(
                'bills_filter_quick_period_segmented_bar',
              ),
              selectedValue: _resolveFilterDraftQuickPeriod(),
              onChanged: _applyFilterDraftQuickPeriod,
              items: const <HigSegmentItem<String>>[
                HigSegmentItem<String>(
                  value: 'this_month',
                  label: '本月',
                  itemKey: ValueKey<String>('bills_filter_period_this_month'),
                ),
                HigSegmentItem<String>(
                  value: 'last_month',
                  label: '上月',
                  itemKey: ValueKey<String>('bills_filter_period_last_month'),
                ),
                HigSegmentItem<String>(
                  value: 'this_year',
                  label: '本年',
                  itemKey: ValueKey<String>('bills_filter_period_this_year'),
                ),
                HigSegmentItem<String>(
                  value: 'all',
                  label: '全部',
                  itemKey: ValueKey<String>('bills_filter_period_all'),
                ),
              ],
            ),
            const SizedBox(height: 8.0),
            HigGroupedSectionCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _buildFilterDateFieldRow(
                    context: context,
                    fieldKey: const ValueKey<String>(
                      'bills_filter_1_start_date',
                    ),
                    pickerBtnKey: const ValueKey<String>(
                      'bills_filter_1_start_date_picker_btn',
                    ),
                    controller: _startDateController,
                    label: '开始日期',
                    hint: '不限起始日（点击选择）',
                    semantic: semantic,
                  ),
                  const HigInsetHairline(
                    indent: HigCupertinoMetrics.plainRowHairlineIndent,
                  ),
                  _buildFilterDateFieldRow(
                    context: context,
                    fieldKey: const ValueKey<String>('bills_filter_1_end_date'),
                    pickerBtnKey: const ValueKey<String>(
                      'bills_filter_1_end_date_picker_btn',
                    ),
                    controller: _endDateController,
                    label: '结束日期',
                    hint: '不限结束日（点击选择）',
                    semantic: semantic,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12.0),

            _buildFilterSectionLabel(
              surfaces: surfaces,
              normal: '金额区间（支持负数筛退款）',
            ),
            const SizedBox(height: 6.0),
            HigGroupedSectionCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  SensitiveAmountField(
                    key: const ValueKey<String>('bills_filter_2_amount_min'),
                    controller: _amountMinController,
                    currencyPrefix: prefix,
                    labelText: '最低金额',
                    hintText: '支持负数如 -500.00',
                    embeddedInGroupedCard: true,
                  ),
                  const HigInsetHairline(indent: 16.0),
                  SensitiveAmountField(
                    key: const ValueKey<String>('bills_filter_2_amount_max'),
                    controller: _amountMaxController,
                    currencyPrefix: prefix,
                    labelText: '最高金额',
                    hintText: '输入上限金额',
                    embeddedInGroupedCard: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12.0),

            Builder(
              builder: (BuildContext context) {
                EnabledAccountOptionDto? draftAcc;
                if (_draftAccountId != null) {
                  for (final EnabledAccountOptionDto acc
                      in state.enabledAccounts) {
                    if (acc.accountId == _draftAccountId) {
                      draftAcc = acc;
                      break;
                    }
                  }
                }
                return FbPickerSummaryRow(
                  key: const ValueKey<String>('bills_filter_3_account_picker'),
                  leadingIcon: Icons.account_balance_wallet_outlined,
                  leadingWidget: draftAcc == null
                      ? null
                      : FbAccountBrandAvatar(
                          icon: draftAcc.icon,
                          accountName: draftAcc.accountName,
                          cardNo: draftAcc.cardNo,
                          accountTypeCode: draftAcc.accountType.code,
                        ),
                  label: '资金账户',
                  summaryText:
                      _resolveDraftAccountSummary(state.enabledAccounts),
                  isPlaceholder: _draftAccountId == null,
                  onTap: () => _openFilterAccountSheet(context, state),
                );
              },
            ),
            const SizedBox(height: 8.0),
            FbPickerSummaryRow(
              key: const ValueKey<String>('bills_filter_4_bill_types_picker'),
              leadingIcon: Icons.swap_vert_rounded,
              label: '流水类型',
              summaryText: _resolveDraftBillTypesSummary(),
              isPlaceholder: _draftBillTypes.isEmpty,
              onTap: () => _openFilterBillTypesSheet(context),
            ),
            const SizedBox(height: 8.0),
            FbPickerSummaryRow(
              key: const ValueKey<String>('bills_filter_5_category_picker'),
              leadingIcon: Icons.category_outlined,
              label: '收支分类',
              summaryText: _resolveMultiDictSummary(
                options: state.dictionaries.categories,
                selectedIds: _draftCategoryIds,
                allLabel: '全部分类',
              ),
              isPlaceholder: _draftCategoryIds.isEmpty,
              onTap: () => _openFilterHierarchySheet(
                context: context,
                title: '筛选收支分类',
                searchHint: '搜索分类名称或上级路径',
                options: state.dictionaries.categories,
                selectedIds: _draftCategoryIds,
                keyPrefix: 'bills_filter_5_category',
                onApplied: (Set<int> next) => setState(() {
                  _draftCategoryIds
                    ..clear()
                    ..addAll(next);
                }),
              ),
            ),
            const SizedBox(height: 8.0),
            FbPickerSummaryRow(
              key: const ValueKey<String>('bills_filter_6_tag_picker'),
              leadingIcon: Icons.sell_outlined,
              label: '交易标签',
              summaryText: _resolveMultiDictSummary(
                options: state.dictionaries.tags,
                selectedIds: _draftTagIds,
                allLabel: '全部标签',
                prefixHash: true,
              ),
              isPlaceholder: _draftTagIds.isEmpty,
              onTap: () => _openFilterHierarchySheet(
                context: context,
                title: '筛选交易标签',
                searchHint: '搜索标签名称',
                options: state.dictionaries.tags,
                selectedIds: _draftTagIds,
                keyPrefix: 'bills_filter_6_tag',
                onApplied: (Set<int> next) => setState(() {
                  _draftTagIds
                    ..clear()
                    ..addAll(next);
                }),
              ),
            ),
            const SizedBox(height: 8.0),
            FbPickerSummaryRow(
              key: const ValueKey<String>('bills_filter_7_member_picker'),
              leadingIcon: Icons.people_outline_rounded,
              label: '记账成员',
              summaryText: _resolveMultiDictSummary(
                options: state.dictionaries.members,
                selectedIds: _draftMemberIds,
                allLabel: '全部成员',
              ),
              isPlaceholder: _draftMemberIds.isEmpty,
              onTap: () => _openFilterMembersSheet(context, state),
            ),
            const SizedBox(height: 8.0),
            FbPickerSummaryRow(
              key: const ValueKey<String>('bills_filter_8_payee_picker'),
              leadingIcon: Icons.storefront_outlined,
              label: '交易对象',
              summaryText: _resolveDraftPayeeSummary(state.dictionaries.payees),
              isPlaceholder: _draftPayeeId == null,
              onTap: () => _openFilterPayeeSheet(context, state),
            ),
            const SizedBox(height: 12.0),

            _buildFilterSectionLabel(
              surfaces: surfaces,
              normal: '标题与备注关键字',
            ),
            const SizedBox(height: 6.0),
            HigGroupedSectionCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _buildPlainTextField(
                    key: const ValueKey<String>('bills_filter_9_title'),
                    controller: _drawerTitleController,
                    label: '标题关键字',
                    hint: '仅匹配账单标题',
                    surfaces: surfaces,
                  ),
                  const HigInsetHairline(indent: 16.0),
                  _buildPlainTextField(
                    key: const ValueKey<String>('bills_filter_10_remark'),
                    controller: _drawerRemarkController,
                    label: '备注关键字',
                    hint: '仅匹配账单备注',
                    surfaces: surfaces,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12.0),

            _buildFilterSectionLabel(surfaces: surfaces, normal: '确认状态'),
            const SizedBox(height: 6.0),
            HigSegmentedControl<bool?>(
              selectedValue: _draftConfirm,
              onChanged: (bool? v) => setState(() => _draftConfirm = v),
              items: const <HigSegmentItem<bool?>>[
                HigSegmentItem<bool?>(
                  value: null,
                  label: '全部状态',
                  itemKey: ValueKey<String>('bills_filter_11_confirm_all'),
                ),
                HigSegmentItem<bool?>(
                  value: true,
                  label: '已确认',
                  itemKey: ValueKey<String>('bills_filter_11_confirm_true'),
                ),
                HigSegmentItem<bool?>(
                  value: false,
                  label: '待确认',
                  itemKey: ValueKey<String>('bills_filter_11_confirm_false'),
                ),
              ],
            ),
            const SizedBox(height: 12.0),

            _buildFilterSectionLabel(surfaces: surfaces, normal: '统计状态'),
            const SizedBox(height: 6.0),
            HigSegmentedControl<bool?>(
              selectedValue: _draftInclude,
              onChanged: (bool? v) => setState(() => _draftInclude = v),
              items: const <HigSegmentItem<bool?>>[
                HigSegmentItem<bool?>(
                  value: null,
                  label: '全部口径',
                  itemKey: ValueKey<String>('bills_filter_12_include_all'),
                ),
                HigSegmentItem<bool?>(
                  value: true,
                  label: '计入统计',
                  itemKey: ValueKey<String>('bills_filter_12_include_true'),
                ),
                HigSegmentItem<bool?>(
                  value: false,
                  label: '不计入统计',
                  itemKey: ValueKey<String>('bills_filter_12_include_false'),
                ),
              ],
            ),
            const SizedBox(height: 12.0),

            _buildFilterSectionLabel(
              surfaces: surfaces,
              normal: '关联报销/借贷单据与附件',
            ),
            const SizedBox(height: 6.0),
            HigGroupedSectionCard(
              child: _buildPlainTextField(
                key: const ValueKey<String>('bills_filter_13_order_id'),
                controller: _orderIdController,
                label: '关联单据编号',
                hint: '输入单据数字编号',
                keyboardType: TextInputType.number,
                surfaces: surfaces,
              ),
            ),
            const SizedBox(height: 8.0),
            Align(
              alignment: Alignment.centerLeft,
              child: HigActionChip(
                key: const ValueKey<String>('bills_filter_13_has_file_chip'),
                label: '仅看含票据附件',
                selected: _draftFileInclude == true,
                onTap: () => setState(() {
                  _draftFileInclude = _draftFileInclude == true ? null : true;
                }),
              ),
            ),
                            ],
                          ),
                        ),
                      ),
                      Divider(height: 1.0, color: surfaces.cardDivider),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16.0, 10.0, 16.0, 12.0),
                        child: Row(
                          children: <Widget>[
                            HigButton(
                              key: const ValueKey<String>(
                                'bills_drawer_reset_13_filters_btn',
                              ),
                              label: '重置',
                              variant: HigButtonVariant.secondary,
                              onPressed: () async {
                                await widget.cubit.clearAll13Filters();
                              },
                            ),
                            const SizedBox(width: 10.0),
                            Expanded(
                              child: HigButton(
                                key: const ValueKey<String>(
                                  'bills_apply_13_filters_btn',
                                ),
                                label: '查看结果',
                                expandFullWidth: true,
                                onPressed: _submitDraft13Filters,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDayGroupedTimeline({
    required BuildContext context,
    required BillsStreamState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required bool canMutate,
  }) {
    final List<BillDayGroupSection> sections = state.dayGroupedSections;
    final String basePrefix = _currencyPrefixFor(state.baseCurrency);

    return Column(
      key: const ValueKey<String>('bills_day_grouped_timeline'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final BillDayGroupSection sec in sections) ...<Widget>[
          DecoratedBox(
            key: ValueKey<String>('bills_day_header_${sec.dateKey}'),
            decoration: BoxDecoration(
              color: surfaces.insetSurface,
              borderRadius: BorderRadius.circular(12.0),
              border: Border.all(color: surfaces.cardDivider),
            ),
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12.0,
                runSpacing: 4.0,
                children: <Widget>[
                  Text(
                    sec.dateKey,
                    style: TextStyle(
                      fontSize: 13.0,
                      fontWeight: FontWeight.w700,
                      color: surfaces.primaryInk,
                      fontFeatures: HigTextStyles.tabularFigureFeatures,
                    ),
                  ),
                  Wrap(
                    spacing: 10.0,
                    runSpacing: 4.0,
                    children: <Widget>[
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          Text(
                            '日收 ',
                            style: TextStyle(
                              fontSize: 12.0,
                              color: surfaces.mutedInk,
                            ),
                          ),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: SensitiveAmountText(
                              money: sec.dayInflowSubtotal,
                              currencyPrefix: basePrefix,
                              tone: AmountSemanticTone.positiveInflow,
                              style: const TextStyle(fontSize: 12.0),
                            ),
                          ),
                        ],
                      ),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          Text(
                            '日支 ',
                            style: TextStyle(
                              fontSize: 12.0,
                              color: surfaces.mutedInk,
                            ),
                          ),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: SensitiveAmountText(
                              money: sec.dayOutflowSubtotal,
                              currencyPrefix: basePrefix,
                              tone: AmountSemanticTone.negativeOutflow,
                              style: const TextStyle(fontSize: 12.0),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8.0),
          for (final FortuneBillDto bill in sec.bills) ...<Widget>[
            _buildBillRowCard(
              context: context,
              bill: bill,
              state: state,
              semantic: semantic,
              surfaces: surfaces,
              canMutate: canMutate,
              isFlatAmountMode: false,
            ),
            const SizedBox(height: 8.0),
          ],
          const SizedBox(height: 6.0),
        ],
      ],
    );
  }

  /// 弱网超时两步严格状态分离的人工核对横幅（对齐门禁 `G-M3-04`）。
  Widget _buildWeakNetTwoStepReconciliationBanner({
    required BuildContext context,
    required BillsStreamState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    final WeakNetPendingSummaryDto pending = state.activeWeakNetPending!;
    final String prefix = _currencyPrefixFor(pending.currencyCode);

    return BlocBuilder<AmountMaskCubit, AmountMaskState>(
      builder: (BuildContext context, AmountMaskState maskState) {
        final String maskedAmt = maskState.masker.formatMoney(
          pending.signedAmount,
          currencyPrefix: prefix,
          spaceAfterPrefix: false,
        );

        if (!state.timeoutFlatVerifyMode) {
          return DecoratedBox(
            key: const ValueKey<String>('weaknet_step1_pending_amber_banner'),
            decoration: BoxDecoration(
              color: semantic.pendingAmber.tintSurface,
              borderRadius: BorderRadius.circular(20.0),
              border: Border.all(
                color: semantic.pendingAmber.foreground,
                width: 1.5,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  BalancedCjkLabel(
                    '第一步待执行：检测到弱网超时未决提交（当前流水筛选尚未清空）',
                    style: TextStyle(
                      fontSize: 13.0,
                      fontWeight: FontWeight.w700,
                      color: semantic.pendingAmber.foreground,
                    ),
                  ),
                  const SizedBox(height: 6.0),
                  Text(
                    '待核对记录：${pending.title} · $maskedAmt ${pending.currencyCode}',
                    style: TextStyle(
                      fontSize: 12.0,
                      color: surfaces.primaryInk,
                    ),
                  ),
                  const SizedBox(height: 10.0),
                  HigButton(
                    key: const ValueKey<String>(
                      'weaknet_step1_execute_clear_13_filters_btn',
                    ),
                    label: '执行第一步：切回原账本并清空全部 13 项筛选',
                    expandFullWidth: true,
                    onPressed: () => widget.cubit
                        .executeWeakNetStep1ClearAll13FiltersAndFlatSort(),
                  ),
                ],
              ),
            ),
          );
        }

        final bool unlockEnabled = !pending.requiresLegacyDuplicateRiskAck ||
            state.legacyDuplicateRiskAckChecked;

        return DecoratedBox(
          key: const ValueKey<String>('weaknet_step2_flat_reconcile_banner'),
          decoration: BoxDecoration(
            color: semantic.pendingAmber.tintSurface,
            borderRadius: BorderRadius.circular(20.0),
            border: Border.all(
              color: semantic.pendingAmber.foreground,
              width: 1.5,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                BalancedCjkLabel(
                  '第二步人工核对：已清空全部 13 项筛选（含金额区间）并按最新交易时间纯平铺',
                  style: TextStyle(
                    fontSize: 13.0,
                    fontWeight: FontWeight.w700,
                    color: semantic.pendingAmber.foreground,
                  ),
                ),
                const SizedBox(height: 6.0),
                Text(
                  '请在下方时间纯平铺列表中核对「${pending.title} · $maskedAmt ${pending.currencyCode}」是否已实际入账。',
                  style: TextStyle(
                    fontSize: 12.0,
                    color: surfaces.primaryInk,
                  ),
                ),
                if (pending.requiresLegacyDuplicateRiskAck) ...<Widget>[
                  const SizedBox(height: 8.0),
                  InkWell(
                    key: const ValueKey<String>(
                      'weaknet_legacy_risk_ack_checkbox',
                    ),
                    borderRadius: BorderRadius.circular(10.0),
                    onTap: () => widget.cubit
                        .toggleWeakNetLegacyDuplicateRiskAck(
                      !state.legacyDuplicateRiskAckChecked,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: HigTouchTargets.minInteractiveDimension,
                        minHeight: HigTouchTargets.minInteractiveDimension,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6.0,
                          vertical: 6.0,
                        ),
                        child: Row(
                          children: <Widget>[
                            Icon(
                              state.legacyDuplicateRiskAckChecked
                                  ? Icons.check_box
                                  : Icons.check_box_outline_blank,
                              color: semantic.pendingAmber.foreground,
                              size: 22.0,
                            ),
                            const SizedBox(width: 8.0),
                            Expanded(
                              child: Text(
                                '我已核对最新流水列表确认该笔未入账，继续重新提交',
                                style: TextStyle(
                                  fontSize: 12.0,
                                  fontWeight: FontWeight.w600,
                                  color: surfaces.primaryInk,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 10.0),
                Wrap(
                  spacing: 10.0,
                  runSpacing: 8.0,
                  children: <Widget>[
                    HigButton(
                      key: const ValueKey<String>(
                        'weaknet_step2_confirm_recorded_clear_btn',
                      ),
                      label: '已看到入账·清理未决',
                      onPressed: () =>
                          widget.cubit.confirmWeakNetSeenRecordedAndClear(),
                    ),
                    HigButton(
                      key: const ValueKey<String>(
                        'weaknet_step2_confirm_unrecorded_unlock_btn',
                      ),
                      label: '确认未入账·解锁提交',
                      variant: HigButtonVariant.danger,
                      onPressed: unlockEnabled
                          ? () => widget.cubit
                              .confirmWeakNetUnrecordedAndUnlockSubmit()
                          : null,
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPreVerifyFilterSnapshotRestoreBar({
    required BillsStreamState state,
    required FortuneSurfacePalette surfaces,
  }) {
    return DecoratedBox(
      key: const ValueKey<String>('weaknet_restore_filters_bar'),
      decoration: BoxDecoration(
        color: surfaces.cardPrimary,
        borderRadius: BorderRadius.circular(20.0),
        border: Border.all(color: surfaces.inputBorder, width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Wrap(
          spacing: 10.0,
          runSpacing: 8.0,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            Text(
              '人工核对已完成，可一键还原核对前的筛选与排序条件',
              style: TextStyle(
                fontSize: 12.0,
                fontWeight: FontWeight.w700,
                color: surfaces.primaryInk,
              ),
            ),
            Wrap(
              spacing: 8.0,
              runSpacing: 6.0,
              children: <Widget>[
                HigButton(
                  key: const ValueKey<String>(
                    'weaknet_restore_pre_verify_filters_btn',
                  ),
                  label: '恢复原筛选条件',
                  onPressed: () =>
                      widget.cubit.restorePreVerifyFilterSnapshot(),
                ),
                HigButton(
                  key: const ValueKey<String>(
                    'weaknet_dismiss_restore_filters_btn',
                  ),
                  label: '保持当前无筛选',
                  variant: HigButtonVariant.secondary,
                  onPressed: () =>
                      widget.cubit.dismissPreVerifyFilterSnapshotBar(),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeoutFlatVerifyList({
    required BuildContext context,
    required BillsStreamState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required bool canMutate,
  }) {
    return Column(
      key: const ValueKey<String>('bills_timeout_flat_verify_list'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final FortuneBillDto bill in state.items) ...<Widget>[
          _buildBillRowCard(
            context: context,
            bill: bill,
            state: state,
            semantic: semantic,
            surfaces: surfaces,
            canMutate: canMutate,
            isFlatAmountMode: false,
          ),
          const SizedBox(height: 8.0),
        ],
      ],
    );
  }

  Widget _buildLargeAmountFlatList({
    required BuildContext context,
    required BillsStreamState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required bool canMutate,
  }) {
    return Column(
      key: const ValueKey<String>('bills_flat_amount_list'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final FortuneBillDto bill in state.items) ...<Widget>[
          _buildBillRowCard(
            context: context,
            bill: bill,
            state: state,
            semantic: semantic,
            surfaces: surfaces,
            canMutate: canMutate,
            isFlatAmountMode: true,
          ),
          const SizedBox(height: 8.0),
        ],
      ],
    );
  }

  static String _formatCompactBillClock(String rawTradeTime) {
    final String clean = rawTradeTime.trim();
    final RegExpMatch? m = RegExp(r'(\d{2}:\d{2})').firstMatch(clean);
    if (m != null) {
      return m.group(1)!;
    }
    return clean;
  }

  Future<void> _showBillRowActionSheet({
    required BuildContext context,
    required FortuneBillDto bill,
    required BillsStreamState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required bool canMutate,
    required bool isMutating,
    required bool isAdjustImmutable,
    required String origPrefix,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: surfaces.groupedCanvas,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.0)),
      ),
      builder: (BuildContext sheetContext) {
        final double mediaHeight = MediaQuery.sizeOf(sheetContext).height;
        final double targetFactor = mediaHeight <= 640.0 ? 0.86 : 0.83;
        return FractionallySizedBox(
          heightFactor: targetFactor,
          child: _BillDetailGroupedSheet(
            initialBill: bill,
            cubit: widget.cubit,
            canMutate: canMutate,
            currencyPrefixResolver: _currencyPrefixFor,
            onOpenQuickAddSheet: widget.onOpenQuickAddSheet,
          ),
        );
      },
    );
  }

  Widget _buildBillRowCard({
    required BuildContext context,
    required FortuneBillDto bill,
    required BillsStreamState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required bool canMutate,
    required bool isFlatAmountMode,
  }) {
    final bool isHighlighted = state.highlightedBillId == bill.billId;
    final bool isAdjustImmutable = bill.billType == 4;
    final bool isPendingDeleteConfirm =
        state.pendingDeleteConfirmBillId == bill.billId;
    final bool isMutating = state.mutatingBillId == bill.billId;

    final String baseCurr = state.baseCurrency;
    final String basePrefix = _currencyPrefixFor(baseCurr);
    final String origPrefix = _currencyPrefixFor(bill.currencyCode);
    final DecimalMoney? effectiveBookConverted =
        bill.resolveEffectiveBookConvertedAmount(bookBaseCurrency: baseCurr);

    final DecimalMoney primaryMoneyRaw = isFlatAmountMode
        ? (effectiveBookConverted ?? bill.amount)
        : bill.amount;
    final String primaryPrefix = isFlatAmountMode ? basePrefix : origPrefix;

    final SignedBillAccountingDisplay accounting =
        bill.resolveAccountingDisplay(targetAmount: primaryMoneyRaw);

    final AmountSemanticTone primaryTone = switch (accounting.flowDirection) {
      AccountingFlowDirection.inflow => AmountSemanticTone.positiveInflow,
      AccountingFlowDirection.outflow => AmountSemanticTone.negativeOutflow,
      AccountingFlowDirection.transfer => AmountSemanticTone.transfer,
      AccountingFlowDirection.neutral => AmountSemanticTone.neutral,
    };

    final Color cardBg = isHighlighted
        ? semantic.systemSuccessTeal.tintSurface
        : surfaces.cardPrimary;
    final Color cardBorder = isHighlighted
        ? semantic.systemSuccessTeal.foreground
        : surfaces.cardDivider;

    final (IconData categoryIcon, HigBadgeTone categoryTone) =
        BillsStreamScreen.resolveBillCategoryBadge(bill);
    final String accountShort = bill.accountName.isEmpty
        ? ''
        : (bill.billType == 3 && bill.toAccountName.isNotEmpty
            ? '${bill.accountName}→${bill.toAccountName}'
            : bill.accountName);
    final String compactClock = isFlatAmountMode
        ? bill.tradeTime
        : _formatCompactBillClock(bill.tradeTime);

    void openSheet() {
      _showBillRowActionSheet(
        context: context,
        bill: bill,
        state: state,
        semantic: semantic,
        surfaces: surfaces,
        canMutate: canMutate,
        isMutating: isMutating,
        isAdjustImmutable: isAdjustImmutable,
        origPrefix: origPrefix,
      );
    }

    final bool canSwipeQuickConfirm = !state.recycleBinMode &&
        !isAdjustImmutable &&
        !bill.confirm &&
        canMutate &&
        !isMutating;

    final Widget rowCard = DecoratedBox(
        key: ValueKey<String>('bill_row_card_${bill.billId}'),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(14.0),
          border: Border.all(
            color: cardBorder,
            width: isHighlighted ? 1.8 : 1.0,
          ),
        ),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: openSheet,
          child: Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (isHighlighted) ...<Widget>[
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8.0,
                    runSpacing: 4.0,
                    children: <Widget>[
                      Text(
                        state.detailSheetBillId == bill.billId
                            ? '✓ 入账回执直达详情'
                            : '✓ 已定位此笔流水',
                        key: ValueKey<String>(
                          'bill_row_highlighted_${bill.billId}',
                        ),
                        style: TextStyle(
                          fontSize: 11.0,
                          fontWeight: FontWeight.w700,
                          color: semantic.systemSuccessTeal.foreground,
                        ),
                      ),
                      if (state.detailSheetBillId == bill.billId)
                        HigActionChip(
                          key: ValueKey<String>(
                            'bill_detail_sheet_close_${bill.billId}',
                          ),
                          label: '收起详情',
                          semanticCard: semantic.systemSuccessTeal,
                          onTap: widget.cubit.closeFocusedBillDetailSheet,
                        ),
                    ],
                  ),
                  const SizedBox(height: 4.0),
                ],
                Builder(
                  builder: (BuildContext context) {
                    final TextScaler scaler = MediaQuery.textScalerOf(context);
                    final bool isExpandedScale = scaler is HigTypographyScale
                        ? scaler.isExpandedAccessibilityLayout
                        : (scaler.scale(10.0) / 10.0) >= 1.35;

                    final Widget leadingBadge = HigSquircleIconBadge(
                      key: ValueKey<String>(
                        'bill_category_icon_badge_${bill.billId}',
                      ),
                      icon: categoryIcon,
                      tone: categoryTone,
                      dimension: 36.0,
                      iconSize: 18.5,
                      squircleRadius: 11.0,
                    );

                    final String rawMember = bill.displayMemberNames.trim();
                    final bool showExplicitMember =
                        rawMember.isNotEmpty && rawMember != '未指定';
                    final String metaSubtitle = <String>[
                      compactClock,
                      bill.displayCategorySummary,
                      if (accountShort.isNotEmpty) accountShort,
                      if (bill.payeeName.isNotEmpty) bill.payeeName,
                      if (showExplicitMember) '成员：$rawMember',
                    ].join(' · ');

                    final Widget? pendingMicroBadge =
                        (!isAdjustImmutable && !bill.confirm)
                            ? DecoratedBox(
                                key: ValueKey<String>(
                                  'bill_pending_badge_${bill.billId}',
                                ),
                                decoration: BoxDecoration(
                                  color: semantic.pendingAmber.tintSurface,
                                  borderRadius: BorderRadius.circular(6.0),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 5.5,
                                    vertical: 1.5,
                                  ),
                                  child: Text(
                                    '待确认',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: semantic.pendingAmber.foreground,
                                    ),
                                  ),
                                ),
                              )
                            : null;

                    final Widget titleAndMeta = Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Flexible(
                              child: Text(
                                bill.title,
                                maxLines: isExpandedScale ? 2 : 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w600,
                                  color: surfaces.primaryInk,
                                ),
                              ),
                            ),
                            if (!bill.include) ...<Widget>[
                              const SizedBox(width: 6.0),
                              DecoratedBox(
                                decoration: BoxDecoration(
                                  color: surfaces.insetSurface,
                                  borderRadius: BorderRadius.circular(6.0),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 5.0,
                                    vertical: 1.5,
                                  ),
                                  child: Text(
                                    '不计统计',
                                    style: TextStyle(
                                      fontSize: 10.0,
                                      fontWeight: FontWeight.w600,
                                      color: surfaces.mutedInk,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 3.0),
                        if (isExpandedScale && pendingMicroBadge != null)
                          Wrap(
                            spacing: 6.0,
                            runSpacing: 3.0,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: <Widget>[
                              pendingMicroBadge,
                              Text(
                                metaSubtitle,
                                key: ValueKey<String>(
                                  'bill_meta_line_${bill.billId}',
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: surfaces.secondaryInk,
                                  fontFeatures:
                                      HigTextStyles.tabularFigureFeatures,
                                ),
                              ),
                            ],
                          )
                        else
                          Row(
                            children: <Widget>[
                              if (pendingMicroBadge != null) ...<Widget>[
                                Flexible(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: pendingMicroBadge,
                                  ),
                                ),
                                const SizedBox(width: 4.0),
                              ],
                              Expanded(
                                child: Text(
                                  metaSubtitle,
                                  key: ValueKey<String>(
                                    'bill_meta_line_${bill.billId}',
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: surfaces.secondaryInk,
                                    fontFeatures:
                                        HigTextStyles.tabularFigureFeatures,
                                  ),
                                ),
                              ),
                            ],
                          ),
                      ],
                    );

                    final Widget amountColumn = Column(
                      crossAxisAlignment: isExpandedScale
                          ? CrossAxisAlignment.start
                          : CrossAxisAlignment.end,
                      children: <Widget>[
                        if (isFlatAmountMode)
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: isExpandedScale
                                ? Alignment.centerLeft
                                : Alignment.centerRight,
                            child: SensitiveAmountText(
                              key: ValueKey<String>(
                                'bill_primary_book_amount_${bill.billId}',
                              ),
                              money: effectiveBookConverted ?? bill.amount,
                              currencyPrefix: basePrefix,
                              tone: primaryTone,
                              style: const TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          )
                        else
                          Wrap(
                            spacing: 2.0,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: <Widget>[
                              if (accounting.semanticPrefix.isNotEmpty)
                                Text(
                                  '${accounting.semanticPrefix} ',
                                  key: ValueKey<String>(
                                    'bill_accounting_prefix_${bill.billId}',
                                  ),
                                  style: TextStyle(
                                    fontSize: 12.0,
                                    fontWeight: FontWeight.w700,
                                    color: surfaces.secondaryInk,
                                  ),
                                ),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerRight,
                                child: SensitiveAmountText(
                                  key: ValueKey<String>(
                                    'bill_primary_orig_amount_${bill.billId}',
                                  ),
                                  money: accounting.signedDisplayMoney,
                                  currencyPrefix: primaryPrefix,
                                  forcePlusSign: accounting.forcePlusSign,
                                  tone: primaryTone,
                                  style: const TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        if (bill.hasCrossCurrencyDetail(
                          bookBaseCurrency: baseCurr,
                        )) ...<Widget>[
                          const SizedBox(height: 2.0),
                          Wrap(
                            key: ValueKey<String>(
                              'bill_secondary_cross_currency_${bill.billId}',
                            ),
                            spacing: 4.0,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: <Widget>[
                              SensitiveAmountText(
                                money: bill.amount,
                                currencyPrefix: bill.currencyCode,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  color: surfaces.mutedInk,
                                ),
                              ),
                              if (bill.convertedAmount != null &&
                                  (bill.toCurrencyCode ?? '')
                                      .isNotEmpty) ...<Widget>[
                                Text(
                                  '→',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    color: surfaces.mutedInk,
                                  ),
                                ),
                                SensitiveAmountText(
                                  money: bill.convertedAmount!,
                                  currencyPrefix: bill.toCurrencyCode!,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    color: surfaces.mutedInk,
                                  ),
                                ),
                              ] else if (!isFlatAmountMode &&
                                  effectiveBookConverted != null) ...<Widget>[
                                Text(
                                  '≈',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    color: surfaces.mutedInk,
                                  ),
                                ),
                                SensitiveAmountText(
                                  money: effectiveBookConverted,
                                  currencyPrefix: basePrefix,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    color: surfaces.mutedInk,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ],
                    );

                    final Widget? attachmentAction = bill.hasFile
                        ? HigTouchTarget(
                            key: ValueKey<String>(
                              'bill_action_attachments_${bill.billId}',
                            ),
                            semanticsLabel: '查看票据附件',
                            onTap: () =>
                                widget.cubit.openBillAttachmentsLightbox(bill),
                            child: SizedBox(
                              width: 32.0,
                              height: 32.0,
                              child: Icon(
                                Icons.attachment_outlined,
                                size: 17.0,
                                color: semantic.focusBlue.foreground,
                              ),
                            ),
                          )
                        : null;

                    final Widget moreAction = HigTouchTarget(
                      key: ValueKey<String>(
                        'bill_action_more_${bill.billId}',
                      ),
                      semanticsLabel: '更多流水操作 ${bill.title}',
                      onTap: openSheet,
                      child: SizedBox(
                        width: 32.0,
                        height: 32.0,
                        child: Icon(
                          Icons.more_horiz_rounded,
                          size: 18.0,
                          color: surfaces.mutedInk,
                        ),
                      ),
                    );

                    if (!isExpandedScale) {
                      return Row(
                        children: <Widget>[
                          leadingBadge,
                          const SizedBox(width: 10.0),
                          Expanded(child: titleAndMeta),
                          const SizedBox(width: 8.0),
                          amountColumn,
                          if (attachmentAction != null) ...<Widget>[
                            const SizedBox(width: 2.0),
                            attachmentAction,
                          ],
                          const SizedBox(width: 2.0),
                          moreAction,
                        ],
                      );
                    }

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            leadingBadge,
                            const SizedBox(width: 10.0),
                            Expanded(child: titleAndMeta),
                            moreAction,
                          ],
                        ),
                        const SizedBox(height: 6.0),
                        Wrap(
                          spacing: 8.0,
                          runSpacing: 6.0,
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: <Widget>[
                            amountColumn,
                            ?attachmentAction,
                          ],
                        ),
                      ],
                    );
                  },
                ),
                if (isPendingDeleteConfirm) ...<Widget>[
                  const SizedBox(height: 8.0),
                  Wrap(
                    spacing: 8.0,
                    runSpacing: 8.0,
                    alignment: WrapAlignment.end,
                    children: <Widget>[
                      HigButton(
                        key: ValueKey<String>(
                          'bill_action_delete_cancel_${bill.billId}',
                        ),
                        label: '取消',
                        variant: HigButtonVariant.secondary,
                        onPressed: widget.cubit.cancelDeleteConfirmation,
                      ),
                      HigButton(
                        key: ValueKey<String>(
                          'bill_action_delete_confirm_${bill.billId}',
                        ),
                        label: '确认删除',
                        variant: HigButtonVariant.danger,
                        onPressed: (!canMutate || isMutating)
                            ? null
                            : () => widget.cubit.confirmAndRemoveBill(bill),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      );

    return KeyedSubtree(
      key: _keyForBillRow(bill.billId),
      child: canSwipeQuickConfirm
          ? Dismissible(
              key: ValueKey<String>('bill_swipe_confirm_${bill.billId}'),
              direction: DismissDirection.endToStart,
              confirmDismiss: (_) async {
                await widget.cubit.toggleBillConfirm(bill);
                return false;
              },
              background: DecoratedBox(
                decoration: BoxDecoration(
                  color: semantic.systemSuccessTeal.tintSurface,
                  borderRadius: BorderRadius.circular(14.0),
                ),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          Icons.check_circle_outline_rounded,
                          size: 18.0,
                          color: semantic.systemSuccessTeal.foreground,
                        ),
                        const SizedBox(width: 6.0),
                        Text(
                          '确认入账',
                          style: TextStyle(
                            fontSize: 13.0,
                            fontWeight: FontWeight.w700,
                            color: semantic.systemSuccessTeal.foreground,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              child: rowCard,
            )
          : rowCard,
    );
  }

  Widget _buildFilterSectionLabel({
    required FortuneSurfacePalette surfaces,
    required String normal,
  }) {
    return Text(
      normal,
      style: TextStyle(
        fontSize: 12.0,
        fontWeight: FontWeight.w700,
        color: surfaces.secondaryInk,
      ),
    );
  }

  static String _formatFilterYmd(DateTime d) =>
      '${d.year.toString().padLeft(4, "0")}-${d.month.toString().padLeft(2, "0")}-${d.day.toString().padLeft(2, "0")}';

  String _resolveFilterDraftQuickPeriod() {
    final String s = _startDateController.text.trim();
    final String e = _endDateController.text.trim();
    if (s.isEmpty && e.isEmpty) {
      return 'all';
    }
    final DateTime now = DateTime.now();
    if (s == _formatFilterYmd(DateTime(now.year, now.month)) &&
        e == _formatFilterYmd(DateTime(now.year, now.month + 1, 0))) {
      return 'this_month';
    }
    final DateTime prev = DateTime(now.year, now.month - 1);
    if (s == _formatFilterYmd(prev) &&
        e == _formatFilterYmd(DateTime(prev.year, prev.month + 1, 0))) {
      return 'last_month';
    }
    final String y = now.year.toString().padLeft(4, '0');
    if (s == '$y-01-01' && e == '$y-12-31') {
      return 'this_year';
    }
    return 'custom';
  }

  void _applyFilterDraftQuickPeriod(String mode) {
    final DateTime now = DateTime.now();
    String nextStart = '';
    String nextEnd = '';
    switch (mode) {
      case 'this_month':
        nextStart = _formatFilterYmd(DateTime(now.year, now.month));
        nextEnd = _formatFilterYmd(DateTime(now.year, now.month + 1, 0));
      case 'last_month':
        final DateTime prev = DateTime(now.year, now.month - 1);
        nextStart = _formatFilterYmd(prev);
        nextEnd = _formatFilterYmd(DateTime(prev.year, prev.month + 1, 0));
      case 'this_year':
        final String y = now.year.toString().padLeft(4, '0');
        nextStart = '$y-01-01';
        nextEnd = '$y-12-31';
      default:
        nextStart = '';
        nextEnd = '';
    }
    setState(() {
      _startDateController.text = nextStart;
      _endDateController.text = nextEnd;
    });
  }

  Future<void> _openFilterDatePickerSheet({
    required BuildContext context,
    required TextEditingController controller,
    required String title,
  }) async {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final DateTime initial =
        DateTime.tryParse(controller.text.trim()) ?? DateTime.now();
    DateTime tempPicked = initial;

    await showFbAdaptivePickerOverlay<void>(
      context: context,
      builder: (BuildContext sheetCtx) {
        return SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              HigVibrancySheetHeader(
                child: Row(
                  children: <Widget>[
                    HigTouchTarget(
                      semanticsLabel: '清空日期',
                      onTap: () {
                        setState(() => controller.clear());
                        Navigator.of(sheetCtx).pop();
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6.0),
                        child: Center(
                          widthFactor: 1.0,
                          child: Text(
                            '清空',
                            style: TextStyle(
                              fontSize: 14.5,
                              color: surfaces.secondaryInk,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Center(
                        child: BalancedCjkLabel(
                          title,
                          style: TextStyle(
                            fontSize: 16.0,
                            fontWeight: FontWeight.w700,
                            color: surfaces.primaryInk,
                          ),
                        ),
                      ),
                    ),
                    HigTouchTarget(
                      semanticsLabel: '确认日期',
                      onTap: () {
                        setState(
                          () => controller.text = _formatFilterYmd(tempPicked),
                        );
                        Navigator.of(sheetCtx).pop();
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6.0),
                        child: Center(
                          widthFactor: 1.0,
                          child: Text(
                            '确定',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                              color: semantic.focusBlue.foreground,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 210.0,
                child: CupertinoDatePicker(
                  mode: CupertinoDatePickerMode.date,
                  initialDateTime: initial,
                  minimumYear: 2000,
                  maximumYear: 2100,
                  onDateTimeChanged: (DateTime next) {
                    tempPicked = next;
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFilterDateFieldRow({
    required BuildContext context,
    required Key fieldKey,
    required Key pickerBtnKey,
    required TextEditingController controller,
    required String label,
    required String hint,
    required FortuneSemanticTheme semantic,
  }) {
    return HigCupertinoTextFieldRow(
      textFieldKey: fieldKey,
      label: label,
      controller: controller,
      hintText: hint,
      onChanged: (_) => setState(() {}),
      trailing: HigTouchTarget(
        key: pickerBtnKey,
        semanticsLabel: '选择$label',
        onTap: () => _openFilterDatePickerSheet(
          context: context,
          controller: controller,
          title: '选择$label',
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4.0),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                Icons.calendar_today_outlined,
                size: 15.0,
                color: semantic.focusBlue.foreground,
              ),
              const SizedBox(width: 2.0),
              const HigCupertinoChevron(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPlainTextField({
    required Key key,
    required TextEditingController controller,
    required String label,
    required String hint,
    required FortuneSurfacePalette surfaces,
    TextInputType? keyboardType,
  }) {
    return HigCupertinoTextFieldRow(
      textFieldKey: key,
      label: label,
      controller: controller,
      hintText: hint,
      keyboardType: keyboardType ?? TextInputType.text,
    );
  }

  int _countDraftActiveFilters() {
    int c = 0;
    if (_startDateController.text.trim().isNotEmpty ||
        _endDateController.text.trim().isNotEmpty) {
      c++;
    }
    if (_amountMinController.text.trim().isNotEmpty ||
        _amountMaxController.text.trim().isNotEmpty) {
      c++;
    }
    if (_draftAccountId != null) c++;
    if (_draftBillTypes.isNotEmpty) c++;
    if (_draftCategoryIds.isNotEmpty) c++;
    if (_draftTagIds.isNotEmpty) c++;
    if (_draftMemberIds.isNotEmpty) c++;
    if (_draftPayeeId != null) c++;
    if (_drawerTitleController.text.trim().isNotEmpty) c++;
    if (_drawerRemarkController.text.trim().isNotEmpty) c++;
    if (_draftConfirm != null) c++;
    if (_draftInclude != null) c++;
    if (_orderIdController.text.trim().isNotEmpty ||
        _draftFileInclude == true) {
      c++;
    }
    return c;
  }

  String _resolveDraftAccountSummary(List<EnabledAccountOptionDto> accounts) {
    if (_draftAccountId == null) {
      return '全部账户';
    }
    for (final EnabledAccountOptionDto acc in accounts) {
      if (acc.accountId == _draftAccountId) {
        final String iso =
            FbCurrencyDisplayHelper.extractCleanIsoCode(acc.currencyCode);
        return '${acc.accountName} ($iso)';
      }
    }
    return '已选账户';
  }

  String _resolveDraftBillTypesSummary() {
    if (_draftBillTypes.isEmpty) {
      return '全部类型';
    }
    final List<String> names = <String>[];
    for (final int bt in _draftBillTypes) {
      final BillTypeCapability? cap = BillTypeCapability.registry[bt];
      if (cap != null) {
        names.add(cap.labelZh);
      }
    }
    if (names.length <= 2) {
      return names.join('、');
    }
    return '${names.first} 等 ${names.length} 类';
  }

  String _resolveMultiDictSummary({
    required List<FilterDictionaryOptionDto> options,
    required Set<int> selectedIds,
    required String allLabel,
    bool prefixHash = false,
  }) {
    if (selectedIds.isEmpty) {
      return allLabel;
    }
    final List<String> names = <String>[];
    for (final FilterDictionaryOptionDto opt in options) {
      if (selectedIds.contains(opt.id)) {
        names.add('${prefixHash ? "#" : ""}${opt.name}');
      }
    }
    if (names.isEmpty) {
      return '已选 ${selectedIds.length} 项';
    }
    if (names.length <= 2) {
      return names.join('、');
    }
    return '${names.first} 等 ${names.length} 项';
  }

  String _resolveDraftPayeeSummary(List<FilterDictionaryOptionDto> payees) {
    if (_draftPayeeId == null) {
      return '全部交易对象';
    }
    for (final FilterDictionaryOptionDto p in payees) {
      if (p.id == _draftPayeeId) {
        return p.name;
      }
    }
    return '已选交易对象';
  }

  List<FbTreePickerNode<int>> _buildDictTreeNodes({
    required List<FilterDictionaryOptionDto> options,
    required String keyPrefix,
  }) {
    final Map<int, FilterDictionaryOptionDto> byId =
        <int, FilterDictionaryOptionDto>{
      for (final FilterDictionaryOptionDto item in options) item.id: item,
    };
    final Map<int, List<FilterDictionaryOptionDto>> childrenByParent =
        <int, List<FilterDictionaryOptionDto>>{};
    final List<FilterDictionaryOptionDto> roots = <FilterDictionaryOptionDto>[];
    for (final FilterDictionaryOptionDto item in options) {
      if (item.parentId <= 0 || !byId.containsKey(item.parentId)) {
        roots.add(item);
      } else {
        (childrenByParent[item.parentId] ??= <FilterDictionaryOptionDto>[])
            .add(item);
      }
    }
    FbTreePickerNode<int> mapNode(FilterDictionaryOptionDto item, int depth) {
      final List<FilterDictionaryOptionDto> kids =
          childrenByParent[item.id] ?? const <FilterDictionaryOptionDto>[];
      return FbTreePickerNode<int>(
        value: item.id,
        label: item.name,
        nodeKey: ValueKey<String>('${keyPrefix}_${item.id}'),
        searchKeywords: <String>[item.name, item.breadcrumbPath],
        children: depth >= 3
            ? const <FbTreePickerNode<int>>[]
            : <FbTreePickerNode<int>>[
                for (final FilterDictionaryOptionDto child in kids)
                  mapNode(child, depth + 1),
              ],
      );
    }

    return <FbTreePickerNode<int>>[
      for (final FilterDictionaryOptionDto root in roots) mapNode(root, 1),
    ];
  }

  Future<void> _openFilterAccountSheet(
    BuildContext context,
    BillsStreamState state,
  ) async {
    final List<FbPickerOption<int>> options = <FbPickerOption<int>>[
      const FbPickerOption<int>(
        value: 0,
        label: '全部账户',
        subtitle: '不限资金账户',
        optionKey: ValueKey<String>('bills_filter_3_account_all'),
      ),
      for (final EnabledAccountOptionDto acc in state.enabledAccounts)
        FbPickerOption<int>(
          value: acc.accountId,
          label: acc.accountName,
          leadingWidget: FbAccountBrandAvatar(
            icon: acc.icon,
            accountName: acc.accountName,
            cardNo: acc.cardNo,
            accountTypeCode: acc.accountType.code,
            dimension: 30.0,
            squircleRadius: 8.0,
          ),
          subtitle: FbCurrencyDisplayHelper.formatDisplayLabel(
            rawCode: acc.currencyCode,
          ),
          searchKeywords: <String>[
            acc.accountName,
            ...FbCurrencyDisplayHelper.buildSearchKeywords(
              rawCode: acc.currencyCode,
            ),
          ],
          optionKey: ValueKey<String>(
            'bills_filter_3_account_${acc.accountId}',
          ),
        ),
    ];
    final Set<int>? picked = await FbSearchablePickerSheet.show<int>(
      context: context,
      title: '选择筛选账户',
      searchHint: '搜索账户名称或币种',
      options: options,
      initialSelected: <int>{_draftAccountId ?? 0},
    );
    if (picked == null || !mounted) {
      return;
    }
    final int val = picked.isEmpty ? 0 : picked.first;
    setState(() {
      _draftAccountId = val <= 0 ? null : val;
    });
  }

  Future<void> _openFilterBillTypesSheet(BuildContext context) async {
    final List<FbPickerOption<int>> options = <FbPickerOption<int>>[
      for (final BillTypeCapability cap in BillTypeCapability.registry.values)
        FbPickerOption<int>(
          value: cap.billType,
          label: cap.labelZh,
          searchKeywords: <String>[cap.labelZh],
          optionKey: ValueKey<String>(
            'bills_filter_4_bill_type_${cap.billType}',
          ),
        ),
    ];
    final Set<int>? picked = await FbSearchablePickerSheet.show<int>(
      context: context,
      title: '选择流水类型',
      searchHint: '搜索流水类型名称',
      options: options,
      initialSelected: Set<int>.of(_draftBillTypes),
      multiSelect: true,
    );
    if (picked == null || !mounted) {
      return;
    }
    setState(() {
      _draftBillTypes
        ..clear()
        ..addAll(picked);
    });
  }

  Future<void> _openFilterHierarchySheet({
    required BuildContext context,
    required String title,
    required String searchHint,
    required List<FilterDictionaryOptionDto> options,
    required Set<int> selectedIds,
    required String keyPrefix,
    required ValueChanged<Set<int>> onApplied,
  }) async {
    final Set<int>? picked = await FbHierarchicalPickerSheet.show<int>(
      context: context,
      title: title,
      searchHint: searchHint,
      roots: _buildDictTreeNodes(options: options, keyPrefix: keyPrefix),
      initialSelected: Set<int>.of(selectedIds),
      multiSelect: true,
    );
    if (picked == null || !mounted) {
      return;
    }
    onApplied(picked);
  }

  Future<void> _openFilterMembersSheet(
    BuildContext context,
    BillsStreamState state,
  ) async {
    final List<FbPickerOption<int>> options = <FbPickerOption<int>>[
      for (final FilterDictionaryOptionDto m in state.dictionaries.members)
        FbPickerOption<int>(
          value: m.id,
          label: m.name,
          searchKeywords: <String>[m.name],
          optionKey: ValueKey<String>('bills_filter_7_member_${m.id}'),
        ),
    ];
    final Set<int>? picked = await FbSearchablePickerSheet.show<int>(
      context: context,
      title: '选择记账成员',
      searchHint: '搜索成员名称',
      options: options,
      initialSelected: Set<int>.of(_draftMemberIds),
      multiSelect: true,
    );
    if (picked == null || !mounted) {
      return;
    }
    setState(() {
      _draftMemberIds
        ..clear()
        ..addAll(picked);
    });
  }

  Future<void> _openFilterPayeeSheet(
    BuildContext context,
    BillsStreamState state,
  ) async {
    final List<FbPickerOption<int>> options = <FbPickerOption<int>>[
      const FbPickerOption<int>(
        value: 0,
        label: '全部交易对象',
        optionKey: ValueKey<String>('bills_filter_8_payee_all'),
      ),
      for (final FilterDictionaryOptionDto p in state.dictionaries.payees)
        FbPickerOption<int>(
          value: p.id,
          label: p.name,
          searchKeywords: <String>[p.name],
          optionKey: ValueKey<String>('bills_filter_8_payee_${p.id}'),
        ),
    ];
    final Set<int>? picked = await FbSearchablePickerSheet.show<int>(
      context: context,
      title: '选择交易对象',
      searchHint: '搜索商户或往来方名称',
      options: options,
      initialSelected: <int>{_draftPayeeId ?? 0},
    );
    if (picked == null || !mounted) {
      return;
    }
    final int val = picked.isEmpty ? 0 : picked.first;
    setState(() {
      _draftPayeeId = val <= 0 ? null : val;
    });
  }

  Widget _buildBannerCard({
    required Key key,
    required SemanticColorCard card,
    required String text,
    String? actionLabel,
    VoidCallback? onAction,
    Key? closeButtonKey,
    VoidCallback? onClose,
  }) {
    return DecoratedBox(
      key: key,
      decoration: BoxDecoration(
        color: card.tintSurface,
        borderRadius: BorderRadius.circular(20.0),
        border: Border.all(color: card.foreground),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          14.0,
          onClose != null ? 6.0 : 12.0,
          onClose != null ? 6.0 : 14.0,
          onClose != null ? 6.0 : 12.0,
        ),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 10.0,
                runSpacing: 6.0,
                children: <Widget>[
                  BalancedCjkLabel(
                    text,
                    maxLines: 3,
                    style: TextStyle(
                      fontSize: 12.0,
                      fontWeight: FontWeight.w600,
                      color: card.foreground,
                    ),
                  ),
                  if (actionLabel != null && onAction != null)
                    HigActionChip(
                      label: actionLabel,
                      semanticCard: card,
                      onTap: onAction,
                    ),
                ],
              ),
            ),
            if (onClose != null) ...<Widget>[
              const SizedBox(width: 4.0),
              HigTouchTarget(
                key: closeButtonKey,
                semanticsLabel: '关闭提示横幅',
                onTap: onClose,
                child: Center(
                  child: Icon(
                    Icons.close_rounded,
                    size: 18.0,
                    color: card.foreground,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// `UI-P7A` 规格 1 / 2 / 3：78%~86% 高屏沉浸式 Apple HIG 分组账单详情抽屉与等宽语义操作区。
class _BillDetailGroupedSheet extends StatefulWidget {
  const _BillDetailGroupedSheet({
    required this.initialBill,
    required this.cubit,
    required this.canMutate,
    required this.currencyPrefixResolver,
    this.onOpenQuickAddSheet,
  });

  final FortuneBillDto initialBill;
  final BillsStreamCubit cubit;
  final bool canMutate;
  final String Function(String code) currencyPrefixResolver;
  final VoidCallback? onOpenQuickAddSheet;

  @override
  State<_BillDetailGroupedSheet> createState() =>
      _BillDetailGroupedSheetState();
}

class _BillDetailGroupedSheetState extends State<_BillDetailGroupedSheet> {
  List<FortuneFileVo> _loadedFiles = const <FortuneFileVo>[];
  bool _isLoadingFiles = false;
  String? _fileLoadError;
  bool _confirmingDelete = false;

  @override
  void initState() {
    super.initState();
    final List<FortuneFileVo>? cached =
        widget.cubit.getCachedBillFiles(widget.initialBill.billId);
    if (cached != null) {
      _loadedFiles = cached;
    } else if (widget.initialBill.hasFile &&
        widget.cubit.hasConnectedApiClient) {
      _fetchAttachments(forceRefresh: false);
    }
  }

  Future<void> _fetchAttachments({required bool forceRefresh}) async {
    setState(() {
      _isLoadingFiles = true;
      _fileLoadError = null;
    });
    try {
      final List<FortuneFileVo> files =
          await widget.cubit.loadBillAttachmentFiles(
        widget.initialBill.billId,
        forceRefresh: forceRefresh,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _isLoadingFiles = false;
        _loadedFiles = files;
      });
    } on Object catch (e) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isLoadingFiles = false;
        _fileLoadError = switch (e) {
          final FortuneBusinessException ex => ex.message,
          final RbacPermissionDeniedException ex => ex.message,
          _ => '票据附件加载失败，请检查网络后重试',
        };
      });
    }
  }

  EnabledAccountOptionDto? _matchAccount(
    List<EnabledAccountOptionDto> enabledAccounts,
    int? accountId,
    String accountName,
  ) {
    if (accountId != null) {
      for (final EnabledAccountOptionDto acc in enabledAccounts) {
        if (acc.accountId == accountId) {
          return acc;
        }
      }
    }
    if (accountName.trim().isNotEmpty) {
      for (final EnabledAccountOptionDto acc in enabledAccounts) {
        if (acc.accountName == accountName.trim()) {
          return acc;
        }
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    final double textScale =
        MediaQuery.textScalerOf(context).scale(10.0) / 10.0;
    final bool expandedScale = textScale >= 1.35;
    final bool stackActionColumns = textScale >= 2.0;

    return BlocBuilder<BillsStreamCubit, BillsStreamState>(
      bloc: widget.cubit,
      builder: (BuildContext context, BillsStreamState state) {
        FortuneBillDto liveBill = widget.initialBill;
        for (final FortuneBillDto candidate in state.items) {
          if (candidate.billId == widget.initialBill.billId) {
            liveBill = candidate;
            break;
          }
        }

        final bool isAdjustImmutable = liveBill.billType == 4;
        final bool isMutating = state.mutatingBillId == liveBill.billId;
        final bool canEditOrCopy = !state.recycleBinMode &&
            liveBill.billType != 4 &&
            liveBill.billType != 6 &&
            !(liveBill.capability.requiresOrderV2ForEditOrCopy &&
                liveBill.orderId == null);

        final String origPrefix =
            widget.currencyPrefixResolver(liveBill.currencyCode);
        final String basePrefix =
            widget.currencyPrefixResolver(state.baseCurrency);
        final DecimalMoney? effectiveBookConverted =
            liveBill.resolveEffectiveBookConvertedAmount(
          bookBaseCurrency: state.baseCurrency,
        );
        final SignedBillAccountingDisplay accounting =
            liveBill.resolveAccountingDisplay(targetAmount: liveBill.amount);
        final AmountSemanticTone primaryTone =
            switch (accounting.flowDirection) {
          AccountingFlowDirection.inflow => AmountSemanticTone.positiveInflow,
          AccountingFlowDirection.outflow => AmountSemanticTone.negativeOutflow,
          AccountingFlowDirection.transfer => AmountSemanticTone.transfer,
          AccountingFlowDirection.neutral => AmountSemanticTone.neutral,
        };

        final List<Widget> infoCards = <Widget>[
          _buildHeroStageCard(
            context: context,
            bill: liveBill,
            state: state,
            semantic: semantic,
            surfaces: surfaces,
            accounting: accounting,
            primaryTone: primaryTone,
            origPrefix: origPrefix,
            basePrefix: basePrefix,
            effectiveBookConverted: effectiveBookConverted,
            isAdjustImmutable: isAdjustImmutable,
            isMutating: isMutating,
          ),
          const SizedBox(height: 12.0),
          _buildCoreAccountingWhiteCard(
            bill: liveBill,
            state: state,
            surfaces: surfaces,
            origPrefix: origPrefix,
            expandedScale: expandedScale,
          ),
          if (_hasAttributionOrRelations(liveBill)) ...<Widget>[
            const SizedBox(height: 12.0),
            _buildAttributionAndRelationsWhiteCard(
              sheetContext: context,
              bill: liveBill,
              semantic: semantic,
              surfaces: surfaces,
              expandedScale: expandedScale,
            ),
          ],
          if (_shouldShowRemarkOrAttachmentsCard(liveBill)) ...<Widget>[
            const SizedBox(height: 12.0),
            _buildRemarkAndAttachmentsWhiteCard(
              sheetContext: context,
              bill: liveBill,
              semantic: semantic,
              surfaces: surfaces,
            ),
          ],
        ];

        final List<Widget> actionCards = <Widget>[
          if (canEditOrCopy) ...<Widget>[
            _buildEqualWidthQuickActionsBar(
              sheetContext: context,
              bill: liveBill,
              semantic: semantic,
              surfaces: surfaces,
              isMutating: isMutating,
              stackVertically: stackActionColumns,
            ),
            const SizedBox(height: 12.0),
          ],
          if (!isAdjustImmutable && !state.recycleBinMode) ...<Widget>[
            _buildStatusSwitchWhiteCard(
              bill: liveBill,
              semantic: semantic,
              surfaces: surfaces,
              isMutating: isMutating,
              expandedScale: expandedScale,
            ),
            const SizedBox(height: 12.0),
          ],
          _buildDangerDeleteCard(
            sheetContext: context,
            bill: liveBill,
            state: state,
            semantic: semantic,
            surfaces: surfaces,
            isMutating: isMutating,
            stackVertically: stackActionColumns,
          ),
        ];

        return Material(
          key: ValueKey<String>('bill_detail_grouped_sheet_${liveBill.billId}'),
          color: surfaces.groupedCanvas,
          child: SafeArea(
            top: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                HigVibrancySheetHeader(
                  child: Row(
                    children: <Widget>[
                      const SizedBox(width: 44.0),
                      Expanded(
                        child: Center(
                          child: BalancedCjkLabel(
                            '账单详情',
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w700,
                              color: surfaces.primaryInk,
                            ),
                          ),
                        ),
                      ),
                      HigSheetCloseButton(
                        buttonKey: const ValueKey<String>(
                          'bill_detail_sheet_header_close_btn',
                        ),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (
                      BuildContext context,
                      BoxConstraints constraints,
                    ) {
                      final bool useWideInspectorSplit =
                          constraints.maxWidth >= 700.0 && textScale < 1.6;
                      if (useWideInspectorSplit) {
                        return Padding(
                          padding: const EdgeInsets.fromLTRB(
                            16.0,
                            12.0,
                            16.0,
                            16.0,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Expanded(
                                flex: 11,
                                child: SingleChildScrollView(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: infoCards,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14.0),
                              Expanded(
                                flex: 9,
                                child: SingleChildScrollView(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: actionCards,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }

                      return SingleChildScrollView(
                        key: ValueKey<String>(
                          'bill_detail_scroll_${liveBill.billId}',
                        ),
                        padding: const EdgeInsets.fromLTRB(
                          16.0,
                          12.0,
                          16.0,
                          20.0,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            ...infoCards,
                            const SizedBox(height: 14.0),
                            ...actionCards,
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeroStageCard({
    required BuildContext context,
    required FortuneBillDto bill,
    required BillsStreamState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required SignedBillAccountingDisplay accounting,
    required AmountSemanticTone primaryTone,
    required String origPrefix,
    required String basePrefix,
    required DecimalMoney? effectiveBookConverted,
    required bool isAdjustImmutable,
    required bool isMutating,
  }) {
    final (IconData categoryIcon, HigBadgeTone categoryTone) =
        BillsStreamScreen.resolveBillCategoryBadge(bill);
    final bool showConfirmHeroBtn =
        !isAdjustImmutable && !bill.confirm && !state.recycleBinMode;

    return HigGroupedSectionCard(
      key: ValueKey<String>('bill_detail_hero_card_${bill.billId}'),
      squircleRadius: 20.0,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18.0, 20.0, 18.0, 18.0),
        child: Column(
          children: <Widget>[
            HigSquircleIconBadge(
              icon: categoryIcon,
              tone: categoryTone,
              dimension: 44.0,
              iconSize: 22.0,
              squircleRadius: 13.0,
            ),
            const SizedBox(height: 10.0),
            BalancedCjkLabel(
              bill.title,
              maxLines: 2,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16.5,
                fontWeight: FontWeight.w700,
                color: surfaces.primaryInk,
              ),
            ),
            if ((!isAdjustImmutable && !bill.confirm) ||
                !bill.include ||
                state.recycleBinMode) ...<Widget>[
              const SizedBox(height: 6.0),
              Wrap(
                spacing: 6.0,
                runSpacing: 4.0,
                alignment: WrapAlignment.center,
                children: <Widget>[
                  if (!isAdjustImmutable && !bill.confirm)
                    _buildStatusMicroCapsule(
                      label: '待确认入账',
                      backgroundColor: semantic.pendingAmber.tintSurface,
                      foregroundColor: semantic.pendingAmber.foreground,
                    ),
                  if (!bill.include)
                    _buildStatusMicroCapsule(
                      label: '不计收支统计',
                      backgroundColor: surfaces.insetSurface,
                      foregroundColor: surfaces.mutedInk,
                    ),
                  if (state.recycleBinMode)
                    _buildStatusMicroCapsule(
                      label: '回收站',
                      backgroundColor: semantic.dangerCrimson.tintSurface,
                      foregroundColor: semantic.dangerCrimson.foreground,
                    ),
                ],
              ),
            ],
            const SizedBox(height: 10.0),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: <Widget>[
                  if (accounting.semanticPrefix.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(right: 4.0),
                      child: Text(
                        accounting.semanticPrefix,
                        style: TextStyle(
                          fontSize: 15.0,
                          fontWeight: FontWeight.w700,
                          color: surfaces.secondaryInk,
                        ),
                      ),
                    ),
                  SensitiveAmountText(
                    key: ValueKey<String>(
                      'bill_detail_hero_amount_${bill.billId}',
                    ),
                    money: accounting.signedDisplayMoney,
                    currencyPrefix: origPrefix,
                    forcePlusSign: accounting.forcePlusSign,
                    tone: primaryTone,
                    style: const TextStyle(
                      fontSize: 34.0,
                      fontWeight: FontWeight.w800,
                      height: 1.15,
                      letterSpacing: -0.6,
                      fontFeatures: HigTextStyles.tabularFigureFeatures,
                    ),
                  ),
                ],
              ),
            ),
            if (bill.hasCrossCurrencyDetail(
              bookBaseCurrency: state.baseCurrency,
            )) ...<Widget>[
              const SizedBox(height: 6.0),
              Wrap(
                spacing: 5.0,
                runSpacing: 2.0,
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  SensitiveAmountText(
                    money: bill.amount,
                    currencyPrefix: bill.currencyCode,
                    style: TextStyle(fontSize: 12.0, color: surfaces.mutedInk),
                  ),
                  if (bill.convertedAmount != null &&
                      (bill.toCurrencyCode ?? '').isNotEmpty) ...<Widget>[
                    Text(
                      '→',
                      style: TextStyle(fontSize: 12.0, color: surfaces.mutedInk),
                    ),
                    SensitiveAmountText(
                      money: bill.convertedAmount!,
                      currencyPrefix: bill.toCurrencyCode!,
                      style: TextStyle(
                        fontSize: 12.0,
                        fontWeight: FontWeight.w600,
                        color: surfaces.secondaryInk,
                      ),
                    ),
                  ] else if (effectiveBookConverted != null) ...<Widget>[
                    Text(
                      '≈ 本位币',
                      style: TextStyle(fontSize: 12.0, color: surfaces.mutedInk),
                    ),
                    SensitiveAmountText(
                      money: effectiveBookConverted,
                      currencyPrefix: basePrefix,
                      style: TextStyle(
                        fontSize: 12.0,
                        fontWeight: FontWeight.w600,
                        color: surfaces.secondaryInk,
                      ),
                    ),
                  ],
                ],
              ),
            ],
            if (bill.extras.isNotEmpty) ...<Widget>[
              const SizedBox(height: 8.0),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: surfaces.subtleRowSurface,
                  borderRadius: BorderRadius.circular(10.0),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10.0,
                    vertical: 6.0,
                  ),
                  child: Wrap(
                    spacing: 12.0,
                    runSpacing: 4.0,
                    alignment: WrapAlignment.center,
                    children: <Widget>[
                      for (final BillExtraItemDto ex in bill.extras)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Text(
                              '${ex.extraTypeLabelZh} ',
                              style: TextStyle(
                                fontSize: 12.0,
                                color: surfaces.mutedInk,
                              ),
                            ),
                            SensitiveAmountText(
                              money: ex.amount,
                              currencyPrefix: origPrefix,
                              style: TextStyle(
                                fontSize: 12.0,
                                fontWeight: FontWeight.w600,
                                color: surfaces.secondaryInk,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ],
            if (showConfirmHeroBtn) ...<Widget>[
              const SizedBox(height: 14.0),
              HigButton(
                key: ValueKey<String>('bill_action_confirm_${bill.billId}'),
                label: '✓ 确认此笔入账',
                expandFullWidth: true,
                onPressed: (!widget.canMutate || isMutating)
                    ? null
                    : () => widget.cubit.toggleBillConfirm(bill),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStatusMicroCapsule({
    required String label,
    required Color backgroundColor,
    required Color foregroundColor,
  }) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999.0),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9.0, vertical: 2.5),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: foregroundColor,
          ),
        ),
      ),
    );
  }

  Widget _buildCoreAccountingWhiteCard({
    required FortuneBillDto bill,
    required BillsStreamState state,
    required FortuneSurfacePalette surfaces,
    required String origPrefix,
    required bool expandedScale,
  }) {
    final List<Widget> rows = <Widget>[];

    void addRow(Widget row) {
      if (rows.isNotEmpty) {
        rows.add(const HigInsetHairline());
      }
      rows.add(row);
    }

    // 1. 分类（转账态免此行）
    if (bill.billType != 3) {
      final (IconData catIcon, HigBadgeTone catTone) =
          BillsStreamScreen.resolveBillCategoryBadge(bill);
      if (bill.categoryAmountPair.length > 1) {
        addRow(
          _buildInfoRow(
            surfaces: surfaces,
            expandedScale: expandedScale,
            leading: HigSquircleIconBadge(icon: catIcon, tone: catTone),
            label: '分类（多笔拆分）',
            trailingWidget: Column(
              crossAxisAlignment: expandedScale
                  ? CrossAxisAlignment.start
                  : CrossAxisAlignment.end,
              children: <Widget>[
                for (final BillCategoryAmountDto split
                    in bill.categoryAmountPair)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2.0),
                    child: Wrap(
                      spacing: 4.0,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        Text(
                          split.categoryName,
                          style: TextStyle(
                            fontSize: 13.0,
                            fontWeight: FontWeight.w500,
                            color: surfaces.primaryInk,
                          ),
                        ),
                        SensitiveAmountText(
                          money: split.amount,
                          currencyPrefix: origPrefix,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: surfaces.secondaryInk,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );
      } else {
        addRow(
          _buildInfoRow(
            surfaces: surfaces,
            expandedScale: expandedScale,
            leading: HigSquircleIconBadge(icon: catIcon, tone: catTone),
            label: '分类',
            valueText: bill.displayCategorySummary,
          ),
        );
      }
    }

    // 2. 资金账户（前置真实银行/支付品牌图标；转账态清晰分列转出账户与转入账户）
    if (bill.billType == 3) {
      final EnabledAccountOptionDto? fromAcc = _matchAccount(
        state.enabledAccounts,
        bill.accountId,
        bill.accountName,
      );
      final EnabledAccountOptionDto? toAcc = _matchAccount(
        state.enabledAccounts,
        bill.toAccountId,
        bill.toAccountName,
      );
      addRow(
        _buildInfoRow(
          rowKey: ValueKey<String>('bill_detail_from_account_${bill.billId}'),
          surfaces: surfaces,
          expandedScale: expandedScale,
          leading: FbAccountBrandAvatar(
            icon: bill.accountIcon ?? fromAcc?.icon,
            accountName: bill.accountName.isNotEmpty
                ? bill.accountName
                : (fromAcc?.accountName ?? ''),
            cardNo: fromAcc?.cardNo,
            accountTypeCode: fromAcc?.accountType.code,
          ),
          label: '转出账户',
          valueText:
              bill.accountName.isNotEmpty ? bill.accountName : '未指定账户',
        ),
      );
      addRow(
        _buildInfoRow(
          rowKey: ValueKey<String>('bill_detail_to_account_${bill.billId}'),
          surfaces: surfaces,
          expandedScale: expandedScale,
          leading: FbAccountBrandAvatar(
            icon: bill.toAccountIcon ?? toAcc?.icon,
            accountName: bill.toAccountName.isNotEmpty
                ? bill.toAccountName
                : (toAcc?.accountName ?? ''),
            cardNo: toAcc?.cardNo,
            accountTypeCode: toAcc?.accountType.code,
            fallbackTone: HigBadgeTone.transferPurple,
          ),
          label: '转入账户',
          valueText:
              bill.toAccountName.isNotEmpty ? bill.toAccountName : '未指定账户',
        ),
      );
    } else if (bill.accountName.isNotEmpty || bill.accountId != null) {
      final EnabledAccountOptionDto? acc = _matchAccount(
        state.enabledAccounts,
        bill.accountId,
        bill.accountName,
      );
      addRow(
        _buildInfoRow(
          rowKey: ValueKey<String>('bill_detail_account_${bill.billId}'),
          surfaces: surfaces,
          expandedScale: expandedScale,
          leading: FbAccountBrandAvatar(
            icon: bill.accountIcon ?? acc?.icon,
            accountName: bill.accountName.isNotEmpty
                ? bill.accountName
                : (acc?.accountName ?? ''),
            cardNo: acc?.cardNo,
            accountTypeCode: acc?.accountType.code,
          ),
          label: '资金账户',
          valueText: bill.accountName.isNotEmpty
              ? bill.accountName
              : (acc?.accountName ?? '已关联账户'),
        ),
      );
    }

    // 3. 交易时间
    addRow(
      _buildInfoRow(
        surfaces: surfaces,
        expandedScale: expandedScale,
        leading: const HigSquircleIconBadge(
          icon: Icons.schedule_rounded,
          tone: HigBadgeTone.orderIndigo,
        ),
        label: '交易时间',
        valueText: bill.tradeTime,
        tabularValue: true,
      ),
    );

    // 4. 账单类型
    addRow(
      _buildInfoRow(
        surfaces: surfaces,
        expandedScale: expandedScale,
        leading: const HigSquircleIconBadge(
          icon: Icons.layers_outlined,
          tone: HigBadgeTone.successTeal,
        ),
        label: '账单类型',
        valueText: bill.capability.labelZh,
      ),
    );

    return HigGroupedSectionCard(
      key: ValueKey<String>('bill_detail_accounting_card_${bill.billId}'),
      squircleRadius: 18.0,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: rows,
      ),
    );
  }

  bool _hasAttributionOrRelations(FortuneBillDto bill) {
    final String rawMember = bill.displayMemberNames.trim();
    final bool hasMembers = rawMember.isNotEmpty && rawMember != '未指定';
    return bill.tagList.isNotEmpty ||
        bill.payeeName.trim().isNotEmpty ||
        hasMembers ||
        bill.orderId != null;
  }

  Widget _buildAttributionAndRelationsWhiteCard({
    required BuildContext sheetContext,
    required FortuneBillDto bill,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required bool expandedScale,
  }) {
    final List<Widget> rows = <Widget>[];

    void addRow(Widget row) {
      if (rows.isNotEmpty) {
        rows.add(const HigInsetHairline());
      }
      rows.add(row);
    }

    if (bill.tagList.isNotEmpty) {
      addRow(
        _buildInfoRow(
          surfaces: surfaces,
          expandedScale: expandedScale,
          leading: const HigSquircleIconBadge(
            icon: Icons.sell_outlined,
            tone: HigBadgeTone.pendingAmber,
          ),
          label: '关联标签',
          trailingWidget: Wrap(
            spacing: 6.0,
            runSpacing: 6.0,
            alignment:
                expandedScale ? WrapAlignment.start : WrapAlignment.end,
            children: <Widget>[
              for (final BillTagItemDto tag in bill.tagList)
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: semantic.focusBlue.tintSurface,
                    borderRadius: BorderRadius.circular(999.0),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9.0,
                      vertical: 3.0,
                    ),
                    child: Text(
                      '#${tag.tagName}',
                      style: TextStyle(
                        fontSize: 12.0,
                        fontWeight: FontWeight.w600,
                        color: semantic.focusBlue.foreground,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    }

    if (bill.payeeName.trim().isNotEmpty) {
      addRow(
        _buildInfoRow(
          surfaces: surfaces,
          expandedScale: expandedScale,
          leading: const HigSquircleIconBadge(
            icon: Icons.storefront_outlined,
          ),
          label: '交易对象',
          valueText: bill.payeeName.trim(),
        ),
      );
    }

    final String rawMember = bill.displayMemberNames.trim();
    if (rawMember.isNotEmpty && rawMember != '未指定') {
      addRow(
        _buildInfoRow(
          surfaces: surfaces,
          expandedScale: expandedScale,
          leading: const HigSquircleIconBadge(
            icon: Icons.people_outline_rounded,
            tone: HigBadgeTone.neutralSlate,
          ),
          label: '受益成员',
          valueText: rawMember,
        ),
      );
    }

    if (bill.orderId != null) {
      final String orderLabel = '单据 #${bill.orderId}';
      addRow(
        HigCupertinoPressableRow(
          rowKey: ValueKey<String>(
            'bill_detail_related_order_row_${bill.billId}',
          ),
          minHeight: 48.0,
          semanticsLabel: '关联报销/借贷单：$orderLabel，点击查看单据详情',
          onTap: () {
            Navigator.of(sheetContext).pop();
            widget.cubit.navigateToRelatedFinanceOrder(bill);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 11.0,
            ),
            child: expandedScale
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          const HigSquircleIconBadge(
                            icon: Icons.receipt_long_outlined,
                            tone: HigBadgeTone.orderIndigo,
                          ),
                          const SizedBox(width: 12.0),
                          Expanded(
                            child: BalancedCjkLabel(
                              '关联报销/借贷单',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w500,
                                color: surfaces.secondaryInk,
                              ),
                            ),
                          ),
                          const HigCupertinoChevron(),
                        ],
                      ),
                      const SizedBox(height: 4.0),
                      Padding(
                        padding: const EdgeInsets.only(left: 40.0),
                        child: Text(
                          orderLabel,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: surfaces.primaryInk,
                          ),
                        ),
                      ),
                    ],
                  )
                : Row(
                    children: <Widget>[
                      const HigSquircleIconBadge(
                        icon: Icons.receipt_long_outlined,
                        tone: HigBadgeTone.orderIndigo,
                      ),
                      const SizedBox(width: 12.0),
                      Expanded(
                        child: BalancedCjkLabel(
                          '关联报销/借贷单',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                            color: surfaces.secondaryInk,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8.0),
                      Text(
                        orderLabel,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: surfaces.primaryInk,
                          fontFeatures: HigTextStyles.tabularFigureFeatures,
                        ),
                      ),
                      const SizedBox(width: 4.0),
                      const HigCupertinoChevron(),
                    ],
                  ),
          ),
        ),
      );
    }

    return HigGroupedSectionCard(
      key: ValueKey<String>('bill_detail_attribution_card_${bill.billId}'),
      squircleRadius: 18.0,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: rows,
      ),
    );
  }

  bool _shouldShowRemarkOrAttachmentsCard(FortuneBillDto bill) {
    return bill.remark.trim().isNotEmpty ||
        bill.hasFile ||
        _isLoadingFiles ||
        _fileLoadError != null ||
        _loadedFiles.isNotEmpty;
  }

  SemanticColorCard _resolveAttachmentBadgeTone(
    FortuneAttachmentFileKind kind,
    FortuneSemanticTheme semantic,
  ) {
    return switch (kind) {
      FortuneAttachmentFileKind.pdf => semantic.dangerCrimson,
      FortuneAttachmentFileKind.archive => semantic.orderIndigo,
      FortuneAttachmentFileKind.spreadsheet => semantic.systemSuccessTeal,
      FortuneAttachmentFileKind.document ||
      FortuneAttachmentFileKind.image ||
      FortuneAttachmentFileKind.genericFile =>
        semantic.focusBlue,
    };
  }

  Widget _buildRemarkAndAttachmentsWhiteCard({
    required BuildContext sheetContext,
    required FortuneBillDto bill,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    final bool hasRemark = bill.remark.trim().isNotEmpty;
    final bool hasAttachmentSection = bill.hasFile ||
        _isLoadingFiles ||
        _fileLoadError != null ||
        _loadedFiles.isNotEmpty;

    final List<(int, FortuneFileVo)> imageEntries = <(int, FortuneFileVo)>[];
    final List<(int, FortuneFileVo)> nonImageEntries = <(int, FortuneFileVo)>[];
    for (int i = 0; i < _loadedFiles.length; i++) {
      final FortuneFileVo f = _loadedFiles[i];
      if (f.isRasterImage) {
        imageEntries.add((i, f));
      } else {
        nonImageEntries.add((i, f));
      }
    }

    return HigGroupedSectionCard(
      key: ValueKey<String>(
        'bill_detail_remark_attachments_card_${bill.billId}',
      ),
      squircleRadius: 18.0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (hasRemark)
            Padding(
              padding: const EdgeInsets.fromLTRB(16.0, 14.0, 16.0, 14.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const HigSquircleIconBadge(
                    icon: Icons.notes_rounded,
                    tone: HigBadgeTone.neutralSlate,
                  ),
                  const SizedBox(width: 12.0),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          '备注说明',
                          style: TextStyle(
                            fontSize: 12.0,
                            fontWeight: FontWeight.w600,
                            color: surfaces.mutedInk,
                          ),
                        ),
                        const SizedBox(height: 4.0),
                        Text(
                          bill.remark.trim(),
                          style: TextStyle(
                            fontSize: 14.0,
                            height: 1.4,
                            color: surfaces.primaryInk,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          if (hasRemark && hasAttachmentSection) const HigInsetHairline(),
          if (hasAttachmentSection)
            Padding(
              padding: const EdgeInsets.fromLTRB(16.0, 14.0, 16.0, 14.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      const HigSquircleIconBadge(
                        icon: Icons.attach_file_rounded,
                      ),
                      const SizedBox(width: 12.0),
                      Expanded(
                        child: Text(
                          _loadedFiles.isNotEmpty
                              ? '票据与附件（${_loadedFiles.length}）'
                              : '票据与附件',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: surfaces.primaryInk,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12.0),
                  if (_isLoadingFiles)
                    DecoratedBox(
                      key: ValueKey<String>(
                        'bill_detail_attachments_loading_${bill.billId}',
                      ),
                      decoration: BoxDecoration(
                        color: surfaces.subtleRowSurface,
                        borderRadius: BorderRadius.circular(12.0),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14.0,
                          vertical: 16.0,
                        ),
                        child: Row(
                          children: <Widget>[
                            const CupertinoActivityIndicator(radius: 9.0),
                            const SizedBox(width: 10.0),
                            Expanded(
                              child: Text(
                                '正在加载票据缩略图与文档附件…',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: surfaces.secondaryInk,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else if (_fileLoadError != null)
                    DecoratedBox(
                      key: ValueKey<String>(
                        'bill_detail_attachments_error_${bill.billId}',
                      ),
                      decoration: BoxDecoration(
                        color: semantic.pendingAmber.tintSurface,
                        borderRadius: BorderRadius.circular(12.0),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12.0,
                          vertical: 10.0,
                        ),
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8.0,
                          runSpacing: 6.0,
                          children: <Widget>[
                            Text(
                              _fileLoadError!,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: semantic.pendingAmber.foreground,
                              ),
                            ),
                            HigActionChip(
                              key: ValueKey<String>(
                                'bill_detail_attachments_retry_btn_${bill.billId}',
                              ),
                              label: '重试加载',
                              semanticCard: semantic.pendingAmber,
                              onTap: () => _fetchAttachments(forceRefresh: true),
                            ),
                          ],
                        ),
                      ),
                    )
                  else if (_loadedFiles.isEmpty)
                    Text(
                      '暂无可预览的附件内容',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: surfaces.mutedInk,
                      ),
                    )
                  else ...<Widget>[
                    if (imageEntries.isNotEmpty)
                      Wrap(
                        spacing: 10.0,
                        runSpacing: 10.0,
                        children: <Widget>[
                          for (final (int idx, FortuneFileVo imgFile)
                              in imageEntries)
                            _buildImageThumbnailTile(
                              sheetContext: sheetContext,
                              bill: bill,
                              file: imgFile,
                              indexInAllFiles: idx,
                              surfaces: surfaces,
                            ),
                        ],
                      ),
                    if (imageEntries.isNotEmpty && nonImageEntries.isNotEmpty)
                      const SizedBox(height: 10.0),
                    for (int k = 0; k < nonImageEntries.length; k++) ...<
                        Widget>[
                      if (k > 0) const SizedBox(height: 8.0),
                      _buildAppleFilesAttachmentRow(
                        sheetContext: sheetContext,
                        bill: bill,
                        file: nonImageEntries[k].$2,
                        indexInAllFiles: nonImageEntries[k].$1,
                        semantic: semantic,
                        surfaces: surfaces,
                      ),
                    ],
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildImageThumbnailTile({
    required BuildContext sheetContext,
    required FortuneBillDto bill,
    required FortuneFileVo file,
    required int indexInAllFiles,
    required FortuneSurfacePalette surfaces,
  }) {
    final Uint8List? bytes = file.tryDecodeBytes();
    return GestureDetector(
      key: ValueKey<String>('bill_detail_image_thumb_${file.fileId}'),
      onTap: () {
        Navigator.of(sheetContext).pop();
        widget.cubit.openBillAttachmentsLightbox(
          bill,
          initialFiles: _loadedFiles,
          initialIndex: indexInAllFiles,
        );
      },
      child: Semantics(
        button: true,
        label: '预览票据图片 ${file.originalName}',
        child: Container(
          width: 88.0,
          height: 88.0,
          decoration: BoxDecoration(
            color: surfaces.insetSurface,
            borderRadius: BorderRadius.circular(12.0),
            border: Border.all(
              color: surfaces.cardDivider,
              width: HigCupertinoMetrics.hairlineThickness,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: bytes == null
              ? _buildThumbnailFallback(file, surfaces)
              : Image.memory(
                  bytes,
                  width: 88.0,
                  height: 88.0,
                  fit: BoxFit.cover,
                  errorBuilder: (
                    BuildContext ctx,
                    Object err,
                    StackTrace? st,
                  ) =>
                      _buildThumbnailFallback(file, surfaces),
                ),
        ),
      ),
    );
  }

  Widget _buildThumbnailFallback(
    FortuneFileVo file,
    FortuneSurfacePalette surfaces,
  ) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(6.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.broken_image_outlined,
              size: 20.0,
              color: surfaces.mutedInk,
            ),
            const SizedBox(height: 3.0),
            Text(
              file.badgeShortCode,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.0,
                fontWeight: FontWeight.w600,
                color: surfaces.mutedInk,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppleFilesAttachmentRow({
    required BuildContext sheetContext,
    required FortuneBillDto bill,
    required FortuneFileVo file,
    required int indexInAllFiles,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    final SemanticColorCard badgeCard = _resolveAttachmentBadgeTone(
      file.fileKind,
      semantic,
    );

    return DecoratedBox(
      key: ValueKey<String>('bill_detail_file_row_${file.fileId}'),
      decoration: BoxDecoration(
        color: surfaces.subtleRowSurface,
        borderRadius: BorderRadius.circular(13.0),
        border: Border.all(
          color: surfaces.cardDivider,
          width: HigCupertinoMetrics.hairlineThickness,
        ),
      ),
      child: HigCupertinoPressableRow(
        minHeight: 54.0,
        borderRadius: BorderRadius.circular(13.0),
        semanticsLabel: '附件 ${file.originalName}，大小 ${file.formattedSizeText}，点击查看或导出',
        onTap: () {
          Navigator.of(sheetContext).pop();
          widget.cubit.openBillAttachmentsLightbox(
            bill,
            initialFiles: _loadedFiles,
            initialIndex: indexInAllFiles,
          );
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 9.0),
          child: Row(
            children: <Widget>[
              Container(
                width: 36.0,
                height: 36.0,
                decoration: BoxDecoration(
                  color: badgeCard.tintSurface,
                  borderRadius: BorderRadius.circular(9.5),
                ),
                alignment: Alignment.center,
                child: Text(
                  file.badgeShortCode,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: badgeCard.foreground,
                  ),
                ),
              ),
              const SizedBox(width: 11.0),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    BalancedCjkLabel(
                      file.originalName,
                      maxLines: 2,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: surfaces.primaryInk,
                      ),
                    ),
                    const SizedBox(height: 2.0),
                    Text(
                      file.formattedSizeText,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: surfaces.mutedInk,
                        fontFeatures: HigTextStyles.tabularFigureFeatures,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8.0),
              Icon(
                Icons.open_in_new_rounded,
                size: 16.5,
                color: semantic.focusBlue.foreground,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEqualWidthQuickActionsBar({
    required BuildContext sheetContext,
    required FortuneBillDto bill,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required bool isMutating,
    required bool stackVertically,
  }) {
    final bool enabled = widget.canMutate && !isMutating;

    final Widget editTile = _buildSemanticActionTile(
      tileKey: ValueKey<String>('bill_action_edit_${bill.billId}'),
      icon: Icons.edit_outlined,
      label: '编辑',
      card: semantic.focusBlue,
      surfaces: surfaces,
      enabled: enabled,
      onTap: () {
        Navigator.of(sheetContext).pop();
        widget.cubit.requestEditBillInQuickAdd(bill);
        widget.onOpenQuickAddSheet?.call();
      },
    );

    final Widget copyTile = _buildSemanticActionTile(
      tileKey: ValueKey<String>('bill_action_copy_${bill.billId}'),
      icon: Icons.copy_rounded,
      label: '复制同款',
      card: semantic.systemSuccessTeal,
      surfaces: surfaces,
      enabled: enabled,
      onTap: () {
        Navigator.of(sheetContext).pop();
        widget.cubit.requestCopyBillInQuickAdd(bill);
        widget.onOpenQuickAddSheet?.call();
      },
    );

    if (stackVertically) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          editTile,
          const SizedBox(height: 10.0),
          copyTile,
        ],
      );
    }

    // 【工程约束 / 防误报】规格 1.2：Row + 双 Expanded 保证「编辑」与「复制同款」高度统一 50pt、间距 10pt、宽度 100% 严格相等。
    return Row(
      children: <Widget>[
        Expanded(child: editTile),
        const SizedBox(width: 10.0),
        Expanded(child: copyTile),
      ],
    );
  }

  Widget _buildSemanticActionTile({
    required Key tileKey,
    required IconData icon,
    required String label,
    required SemanticColorCard card,
    required FortuneSurfacePalette surfaces,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    final Color bg = enabled ? card.tintSurface : surfaces.disabledContainer;
    final Color fg = enabled ? card.foreground : surfaces.disabledForeground;

    return HigCupertinoPressableRow(
      rowKey: tileKey,
      minHeight: 50.0,
      borderRadius: BorderRadius.circular(16.0),
      semanticsLabel: label,
      onTap: enabled ? onTap : null,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16.0),
          border: Border.all(
            color: enabled
                ? fg.withValues(alpha: 0.22)
                : surfaces.cardDivider,
            width: HigCupertinoMetrics.hairlineThickness,
          ),
        ),
        child: SizedBox(
          height: 50.0,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Icon(icon, size: 18.0, color: fg),
                const SizedBox(width: 7.0),
                Flexible(
                  child: BalancedCjkLabel(
                    label,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: fg,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusSwitchWhiteCard({
    required FortuneBillDto bill,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required bool isMutating,
    required bool expandedScale,
  }) {
    final bool enabled = widget.canMutate && !isMutating;

    Widget buildSwitchRow({
      required Key rowKey,
      required Key switchKey,
      required IconData icon,
      required HigBadgeTone tone,
      required String title,
      required bool value,
      required VoidCallback onToggle,
    }) {
      final Widget cupertinoSwitch = HigCupertinoSwitch(
        switchKey: switchKey,
        value: value,
        semanticsLabel: title,
        activeTrackColor: semantic.focusBlue.solidFill,
        onChanged: enabled ? (_) => onToggle() : null,
      );

      return HigCupertinoPressableRow(
        rowKey: rowKey,
        minHeight: 50.0,
        semanticsLabel: '$title：${value ? "已开启" : "已关闭"}',
        onTap: enabled ? onToggle : null,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16.0, 6.0, 12.0, 6.0),
          child: expandedScale
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        HigSquircleIconBadge(icon: icon, tone: tone),
                        const SizedBox(width: 12.0),
                        Expanded(
                          child: BalancedCjkLabel(
                            title,
                            style: TextStyle(
                              fontSize: 14.0,
                              fontWeight: FontWeight.w500,
                              color: enabled
                                  ? surfaces.primaryInk
                                  : surfaces.mutedInk,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: cupertinoSwitch,
                    ),
                  ],
                )
              : Row(
                  children: <Widget>[
                    HigSquircleIconBadge(icon: icon, tone: tone),
                    const SizedBox(width: 12.0),
                    Expanded(
                      child: BalancedCjkLabel(
                        title,
                        style: TextStyle(
                          fontSize: 14.0,
                          fontWeight: FontWeight.w500,
                          color:
                              enabled ? surfaces.primaryInk : surfaces.mutedInk,
                        ),
                      ),
                    ),
                    cupertinoSwitch,
                  ],
                ),
        ),
      );
    }

    return HigGroupedSectionCard(
      key: ValueKey<String>('bill_detail_switches_card_${bill.billId}'),
      squircleRadius: 18.0,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          buildSwitchRow(
            rowKey: ValueKey<String>(
              'bill_action_confirm_row_${bill.billId}',
            ),
            switchKey: ValueKey<String>(
              'bill_action_confirm_switch_${bill.billId}',
            ),
            icon: Icons.verified_outlined,
            tone: HigBadgeTone.successTeal,
            title: '已确认入账',
            value: bill.confirm,
            onToggle: () => widget.cubit.toggleBillConfirm(bill),
          ),
          const HigInsetHairline(),
          buildSwitchRow(
            rowKey: ValueKey<String>('bill_action_include_${bill.billId}'),
            switchKey: ValueKey<String>(
              'bill_action_include_switch_${bill.billId}',
            ),
            icon: Icons.pie_chart_outline_rounded,
            tone: HigBadgeTone.focusBlue,
            title: '计入收支统计',
            value: bill.include,
            onToggle: () => widget.cubit.toggleBillInclude(bill),
          ),
        ],
      ),
    );
  }

  Widget _buildDangerDeleteCard({
    required BuildContext sheetContext,
    required FortuneBillDto bill,
    required BillsStreamState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
    required bool isMutating,
    required bool stackVertically,
  }) {
    final bool enabled = widget.canMutate && !isMutating;

    if (!_confirmingDelete) {
      final Color bg = enabled
          ? semantic.dangerCrimson.tintSurface
          : surfaces.disabledContainer;
      final Color fg = enabled
          ? semantic.dangerCrimson.foreground
          : surfaces.disabledForeground;

      return HigCupertinoPressableRow(
        rowKey: ValueKey<String>('bill_action_delete_request_${bill.billId}'),
        minHeight: 48.0,
        borderRadius: BorderRadius.circular(16.0),
        semanticsLabel: '删除此笔账单',
        onTap: enabled
            ? () => setState(() => _confirmingDelete = true)
            : null,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(16.0),
            border: Border.all(
              color: enabled
                  ? fg.withValues(alpha: 0.24)
                  : surfaces.cardDivider,
              width: HigCupertinoMetrics.hairlineThickness,
            ),
          ),
          child: SizedBox(
            height: 48.0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Icon(Icons.delete_outline_rounded, size: 18.5, color: fg),
                const SizedBox(width: 7.0),
                BalancedCjkLabel(
                  '删除此笔账单',
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: fg,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final Widget cancelBtn = HigButton(
      key: ValueKey<String>('bill_action_delete_cancel_${bill.billId}'),
      label: '取消',
      variant: HigButtonVariant.secondary,
      expandFullWidth: true,
      onPressed: () => setState(() => _confirmingDelete = false),
    );

    final Widget confirmBtn = HigButton(
      key: ValueKey<String>('bill_action_delete_confirm_${bill.billId}'),
      label: '确认删除',
      variant: HigButtonVariant.danger,
      expandFullWidth: true,
      onPressed: !enabled
          ? null
          : () {
              Navigator.of(sheetContext).pop();
              widget.cubit.confirmAndRemoveBill(bill);
            },
    );

    return HigGroupedSectionCard(
      squircleRadius: 18.0,
      backgroundColor: semantic.dangerCrimson.tintSurface,
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            BalancedCjkLabel(
              state.recycleBinMode
                  ? '确定彻底删除此笔账单？删除后不可恢复。'
                  : '确定将此笔账单移入流水回收站？',
              maxLines: 2,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.0,
                fontWeight: FontWeight.w600,
                color: semantic.dangerCrimson.foreground,
              ),
            ),
            const SizedBox(height: 10.0),
            if (stackVertically) ...<Widget>[
              cancelBtn,
              const SizedBox(height: 8.0),
              confirmBtn,
            ] else
              Row(
                children: <Widget>[
                  Expanded(child: cancelBtn),
                  const SizedBox(width: 10.0),
                  Expanded(child: confirmBtn),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow({
    Key? rowKey,
    required FortuneSurfacePalette surfaces,
    required bool expandedScale,
    required Widget leading,
    required String label,
    String? valueText,
    Widget? trailingWidget,
    bool tabularValue = false,
  }) {
    final Widget resolvedTrailing = trailingWidget ??
        BalancedCjkLabel(
          valueText ?? '',
          maxLines: 3,
          textAlign: expandedScale ? TextAlign.start : TextAlign.end,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: surfaces.primaryInk,
            fontFeatures:
                tabularValue ? HigTextStyles.tabularFigureFeatures : null,
          ),
        );

    return Padding(
      key: rowKey,
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 11.0),
      child: expandedScale
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    leading,
                    const SizedBox(width: 12.0),
                    Expanded(
                      child: BalancedCjkLabel(
                        label,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          color: surfaces.secondaryInk,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4.0),
                Padding(
                  padding: const EdgeInsets.only(left: 40.0),
                  child: resolvedTrailing,
                ),
              ],
            )
          : Row(
              children: <Widget>[
                leading,
                const SizedBox(width: 12.0),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 120.0),
                  child: BalancedCjkLabel(
                    label,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                      color: surfaces.secondaryInk,
                    ),
                  ),
                ),
                const SizedBox(width: 12.0),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: resolvedTrailing,
                  ),
                ),
              ],
            ),
    );
  }
}
