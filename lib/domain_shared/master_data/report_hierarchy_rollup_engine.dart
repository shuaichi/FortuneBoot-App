import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';
import 'package:fortuneboot/core/core.dart';
import 'package:fortuneboot/domain_shared/bills/bill_stream_contracts.dart';
import 'package:fortuneboot/domain_shared/master_data/dictionaries_and_insights_contracts.dart';
import 'package:meta/meta.dart';

/// 报表分类/标签卡片展示模式：`hierarchy`（默认一级聚合 + 逐级下钻） vs `flatLeaf`（末级平铺直穿流水）。
enum ReportDrillDisplayMode {
  hierarchy,
  flatLeaf,
}

/// 报表统计原始输入项（兼容饼图 `FortunePieItemDto`、柱状图 `FortuneBarItemDto` 与总览 `DashboardCategoryShareDto`）。
@immutable
class ReportStatRawEntry extends Equatable {
  const ReportStatRawEntry({
    required this.name,
    required this.amount,
    this.entityId,
    this.rawPercent,
  });

  final String name;
  final DecimalMoney amount;
  final int? entityId;
  final Decimal? rawPercent;

  @override
  List<Object?> get props => <Object?>[name, amount, entityId, rawPercent];
}

/// 下钻面包屑路径节点（`nodeId == null` 代表顶层 `全部一级` 根节点）。
@immutable
class ReportDrillBreadcrumbNode extends Equatable {
  const ReportDrillBreadcrumbNode({
    required this.nodeId,
    required this.label,
    required this.totalAmount,
  });

  final int? nodeId;
  final String label;
  final DecimalMoney totalAmount;

  bool get isRoot => nodeId == null;

  @override
  List<Object?> get props => <Object?>[nodeId, label, totalAmount];
}

/// 当前层级解析后的单行展示模型（严格满足父子金额守恒与 Hare-Niemeyer `100.00%` 百分比守恒）。
@immutable
class ReportDrillResolvedRow extends Equatable {
  ReportDrillResolvedRow({
    required this.label,
    required this.amount,
    required this.percent,
    required this.clampedVisualRatio,
    required this.activeChildCount,
    required this.isDrillable,
    required this.isDirectSelfEntry,
    this.nodeId,
    List<int> penetrateEntityIds = const <int>[],
  }) : penetrateEntityIds = List<int>.unmodifiable(penetrateEntityIds);

  final int? nodeId;
  final String label;
  final DecimalMoney amount;
  final Decimal percent;

  /// 供环形饼图扇区与横向进度条消费的安全非负占比（`0.0..1.0`；红字退款冲销导致净额 `<= 0` 时严格钳制为 `0.0`）。
  final double clampedVisualRatio;

  /// 当前节点下含有非零净额数据的直接子分类/子标签个数。
  final int activeChildCount;

  /// 是否允许点击后继续在卡片内推入下一级（`L1 -> L2 -> L3`）。
  final bool isDrillable;

  /// 是否为父级自身存在直记流水且同时含活跃子级时自动生成的 `<父名称>（本级直记）` 虚拟末级行。
  final bool isDirectSelfEntry;

  /// 末级点击穿透至主流水时应携带的精确分类/标签 ID 列表。
  final List<int> penetrateEntityIds;

  @override
  List<Object?> get props => <Object?>[
        nodeId,
        label,
        amount,
        percent,
        clampedVisualRatio,
        activeChildCount,
        isDrillable,
        isDirectSelfEntry,
        penetrateEntityIds,
      ];
}

/// 分类/标签树形聚合与当前下钻层级完整投影快照。
@immutable
class ReportHierarchyLevelProjection extends Equatable {
  ReportHierarchyLevelProjection({
    required this.mode,
    required this.levelTotalAmount,
    List<int> sanitizedDrillPathIds = const <int>[],
    List<ReportDrillBreadcrumbNode> breadcrumbs =
        const <ReportDrillBreadcrumbNode>[],
    List<ReportDrillResolvedRow> rows = const <ReportDrillResolvedRow>[],
  })  : sanitizedDrillPathIds = List<int>.unmodifiable(sanitizedDrillPathIds),
        breadcrumbs = List<ReportDrillBreadcrumbNode>.unmodifiable(breadcrumbs),
        rows = List<ReportDrillResolvedRow>.unmodifiable(rows);

  final ReportDrillDisplayMode mode;
  final List<int> sanitizedDrillPathIds;
  final List<ReportDrillBreadcrumbNode> breadcrumbs;
  final List<ReportDrillResolvedRow> rows;
  final DecimalMoney levelTotalAmount;

  bool get isDrilledDown =>
      mode == ReportDrillDisplayMode.hierarchy &&
      sanitizedDrillPathIds.isNotEmpty;

  int get depthLevel => sanitizedDrillPathIds.length + 1;

  @override
  List<Object?> get props => <Object?>[
        mode,
        sanitizedDrillPathIds,
        breadcrumbs,
        rows,
        levelTotalAmount,
      ];
}

/// `L3` 纯 Dart 分类/标签三级树形上卷聚合与面包屑逐级下钻计算引擎（零 `package:flutter` 依赖）。
///
/// 【核心数学契约 / 防误报】
/// 1. 兼容服务端关联退款红字冲销后的有符号净额：子级或父级发生退款冲减后按真实有符号 `DecimalMoney` 逐级上卷；
///    若某节点冲销后净额 `<= 0`，其视觉绘图权重 `clampedVisualRatio` 严格钳制为 `0.0`，杜绝环形图负弧度反转或崩溃；
/// 2. 当父分类/父标签自身存在直记金额且同时有活跃子级数据时，下钻进入该父节点后自动补齐 `<父名称>（本级直记）` 行，
///    确保子级行金额之和恒等于面包屑展示的父级汇总金额；
/// 3. 采用最大余额法（Hare-Niemeyer / Largest Remainder Method，`0.01%` 精度基点 `10000`）分配同级百分比，
///    保证同级全部正值（或正总和下的有符号项）百分比之和严格等于 `100.00%`。
final class ReportHierarchyRollupEngine {
  const ReportHierarchyRollupEngine._();

  static ReportHierarchyLevelProjection project({
    required List<ReportStatRawEntry> rawEntries,
    required List<FilterDictionaryOptionDto> treeOptions,
    required ReportDrillDisplayMode mode,
    List<int> drillPathNodeIds = const <int>[],
    CategoryTypeEnum? categoryTypeFilter,
    String rootBreadcrumbLabel = '全部一级',
    String Function(String parentName)? directSelfEntryLabelBuilder,
  }) {
    final String Function(String) formatDirectSelf =
        directSelfEntryLabelBuilder ?? ((String p) => '$p（本级直记）');

    final List<FilterDictionaryOptionDto> scopedOptions = <FilterDictionaryOptionDto>[
      for (final FilterDictionaryOptionDto opt in treeOptions)
        if (opt.id > 0 &&
            (categoryTypeFilter == null ||
                opt.categoryType == null ||
                opt.categoryType == categoryTypeFilter))
          opt,
    ];

    final Map<int, FilterDictionaryOptionDto> nodeById =
        <int, FilterDictionaryOptionDto>{
      for (final FilterDictionaryOptionDto opt in scopedOptions) opt.id: opt,
    };

    if (mode == ReportDrillDisplayMode.flatLeaf) {
      return _projectFlatLeaf(
        rawEntries: rawEntries,
        scopedOptions: scopedOptions,
        nodeById: nodeById,
      );
    }

    // 构建树父子邻接表（防御孤儿 parentId 或环引用，最多 3 级深度）。
    final Map<int, List<int>> childIdsByParent = <int, List<int>>{};
    final List<int> rootNodeIds = <int>[];
    for (final FilterDictionaryOptionDto opt in scopedOptions) {
      final int pid = opt.parentId;
      final bool isValidParent =
          pid > 0 && pid != opt.id && nodeById.containsKey(pid) && !_createsCycle(opt.id, pid, nodeById);
      if (!isValidParent) {
        rootNodeIds.add(opt.id);
      } else {
        childIdsByParent.putIfAbsent(pid, () => <int>[]).add(opt.id);
      }
    }

    // 匹配每条原始统计项至树节点或独立未匹配叶项（如“未分类”或字典未预热时的降级平铺项）。
    final Map<int, DecimalMoney> directAmountByNode = <int, DecimalMoney>{};
    final List<_UnmatchedLeafBucket> unmatchedBuckets = <_UnmatchedLeafBucket>[];
    final Map<String, int> unmatchedIndexByName = <String, int>{};

    for (final ReportStatRawEntry entry in rawEntries) {
      if (entry.amount.isZero) {
        continue;
      }
      final int? matchedId = _resolveMatchingNodeId(
        entry: entry,
        scopedOptions: scopedOptions,
        nodeById: nodeById,
      );
      if (matchedId != null) {
        directAmountByNode[matchedId] =
            (directAmountByNode[matchedId] ?? DecimalMoney.zero) + entry.amount;
      } else {
        final String key =
            '${entry.entityId ?? 0}::${entry.name.trim()}';
        final int? existingIdx = unmatchedIndexByName[key];
        if (existingIdx != null) {
          final _UnmatchedLeafBucket prev = unmatchedBuckets[existingIdx];
          unmatchedBuckets[existingIdx] = _UnmatchedLeafBucket(
            name: prev.name,
            entityId: prev.entityId,
            amount: prev.amount + entry.amount,
          );
        } else {
          unmatchedIndexByName[key] = unmatchedBuckets.length;
          unmatchedBuckets.add(
            _UnmatchedLeafBucket(
              name: entry.name.trim().isEmpty ? '未分类' : entry.name.trim(),
              entityId: (entry.entityId != null && entry.entityId! > 0)
                  ? entry.entityId
                  : null,
              amount: entry.amount,
            ),
          );
        }
      }
    }

    // 递归自底向上汇总子树净额与全量后代 ID 集合。
    final Map<int, DecimalMoney> subtreeAmountByNode = <int, DecimalMoney>{};
    final Map<int, List<int>> subtreeIdsByNode = <int, List<int>>{};

    DecimalMoney computeSubtree(int nodeId, Set<int> visiting) {
      final DecimalMoney? memo = subtreeAmountByNode[nodeId];
      if (memo != null) {
        return memo;
      }
      if (!visiting.add(nodeId)) {
        return DecimalMoney.zero;
      }
      DecimalMoney sum = directAmountByNode[nodeId] ?? DecimalMoney.zero;
      final List<int> allIds = <int>[nodeId];
      final List<int> children = childIdsByParent[nodeId] ?? const <int>[];
      for (final int cid in children) {
        sum = sum + computeSubtree(cid, visiting);
        allIds.addAll(subtreeIdsByNode[cid] ?? <int>[cid]);
      }
      visiting.remove(nodeId);
      subtreeAmountByNode[nodeId] = sum;
      subtreeIdsByNode[nodeId] = allIds;
      return sum;
    }

    for (final int rid in rootNodeIds) {
      computeSubtree(rid, <int>{});
    }

    List<int> activeChildrenOf(int nodeId) {
      final List<int> children = childIdsByParent[nodeId] ?? const <int>[];
      return <int>[
        for (final int cid in children)
          if (!(subtreeAmountByNode[cid] ?? DecimalMoney.zero).isZero) cid,
      ];
    }

    // 校验并裁剪 drillPathNodeIds（最多深入到 L2 父节点以展示 L3 子级，即 path 长度 <= kMaxDictionaryTreeDepth - 1）。
    final List<int> validPath = <int>[];
    List<int> allowedNextLevelNodes = rootNodeIds;
    for (final int stepId in drillPathNodeIds) {
      if (validPath.length >= kMaxDictionaryTreeDepth - 1) {
        break;
      }
      if (!allowedNextLevelNodes.contains(stepId)) {
        break;
      }
      final List<int> activeKids = activeChildrenOf(stepId);
      if (activeKids.isEmpty) {
        break;
      }
      validPath.add(stepId);
      allowedNextLevelNodes = childIdsByParent[stepId] ?? const <int>[];
    }

    // 计算顶层 L1 总净额（供面包屑根节点展示）。
    DecimalMoney rootTotal = DecimalMoney.zero;
    for (final int rid in rootNodeIds) {
      rootTotal = rootTotal + (subtreeAmountByNode[rid] ?? DecimalMoney.zero);
    }
    for (final _UnmatchedLeafBucket ub in unmatchedBuckets) {
      rootTotal = rootTotal + ub.amount;
    }

    // 组装当前层级的草稿行集合。
    final List<_DraftResolvedRow> drafts = <_DraftResolvedRow>[];
    late final DecimalMoney currentLevelTotal;

    if (validPath.isEmpty) {
      currentLevelTotal = rootTotal;
      for (final int rid in rootNodeIds) {
        final DecimalMoney amt = subtreeAmountByNode[rid] ?? DecimalMoney.zero;
        if (amt.isZero) {
          continue;
        }
        final FilterDictionaryOptionDto node = nodeById[rid]!;
        final List<int> activeKids = activeChildrenOf(rid);
        final bool canDrill =
            activeKids.isNotEmpty && validPath.length < kMaxDictionaryTreeDepth - 1;
        drafts.add(
          _DraftResolvedRow(
            nodeId: rid,
            label: node.name,
            amount: amt,
            activeChildCount: canDrill ? activeKids.length : 0,
            isDrillable: canDrill,
            isDirectSelfEntry: false,
            penetrateEntityIds: subtreeIdsByNode[rid] ?? <int>[rid],
          ),
        );
      }
      for (final _UnmatchedLeafBucket ub in unmatchedBuckets) {
        if (ub.amount.isZero) {
          continue;
        }
        drafts.add(
          _DraftResolvedRow(
            nodeId: ub.entityId,
            label: ub.name,
            amount: ub.amount,
            activeChildCount: 0,
            isDrillable: false,
            isDirectSelfEntry: false,
            penetrateEntityIds:
                ub.entityId != null ? <int>[ub.entityId!] : const <int>[],
          ),
        );
      }
    } else {
      final int currentParentId = validPath.last;
      currentLevelTotal =
          subtreeAmountByNode[currentParentId] ?? DecimalMoney.zero;
      final List<int> activeKids = activeChildrenOf(currentParentId);
      for (final int cid in activeKids) {
        final DecimalMoney amt = subtreeAmountByNode[cid] ?? DecimalMoney.zero;
        if (amt.isZero) {
          continue;
        }
        final FilterDictionaryOptionDto childNode = nodeById[cid]!;
        final List<int> grandKids = activeChildrenOf(cid);
        final bool canDrillFurther = grandKids.isNotEmpty &&
            validPath.length < kMaxDictionaryTreeDepth - 1;
        drafts.add(
          _DraftResolvedRow(
            nodeId: cid,
            label: childNode.name,
            amount: amt,
            activeChildCount: canDrillFurther ? grandKids.length : 0,
            isDrillable: canDrillFurther,
            isDirectSelfEntry: false,
            penetrateEntityIds: subtreeIdsByNode[cid] ?? <int>[cid],
          ),
        );
      }
      final DecimalMoney parentDirect =
          directAmountByNode[currentParentId] ?? DecimalMoney.zero;
      if (!parentDirect.isZero) {
        final String parentName = nodeById[currentParentId]?.name ?? '';
        drafts.add(
          _DraftResolvedRow(
            nodeId: currentParentId,
            label: formatDirectSelf(parentName),
            amount: parentDirect,
            activeChildCount: 0,
            isDrillable: false,
            isDirectSelfEntry: true,
            penetrateEntityIds: <int>[currentParentId],
          ),
        );
      }
    }

    drafts.sort(
      (_DraftResolvedRow a, _DraftResolvedRow b) =>
          b.amount.compareTo(a.amount),
    );

    final List<ReportDrillResolvedRow> finalizedRows =
        _assignConservedPercentagesAndRatios(
      drafts: drafts,
      levelTotal: currentLevelTotal,
    );

    final List<ReportDrillBreadcrumbNode> breadcrumbs =
        validPath.isEmpty
            ? const <ReportDrillBreadcrumbNode>[]
            : <ReportDrillBreadcrumbNode>[
                ReportDrillBreadcrumbNode(
                  nodeId: null,
                  label: rootBreadcrumbLabel,
                  totalAmount: rootTotal,
                ),
                for (final int pid in validPath)
                  ReportDrillBreadcrumbNode(
                    nodeId: pid,
                    label: nodeById[pid]?.name ?? '#$pid',
                    totalAmount: subtreeAmountByNode[pid] ?? DecimalMoney.zero,
                  ),
              ];

    return ReportHierarchyLevelProjection(
      mode: ReportDrillDisplayMode.hierarchy,
      sanitizedDrillPathIds: validPath,
      breadcrumbs: breadcrumbs,
      rows: finalizedRows,
      levelTotalAmount: currentLevelTotal,
    );
  }

  static ReportHierarchyLevelProjection _projectFlatLeaf({
    required List<ReportStatRawEntry> rawEntries,
    required List<FilterDictionaryOptionDto> scopedOptions,
    required Map<int, FilterDictionaryOptionDto> nodeById,
  }) {
    DecimalMoney total = DecimalMoney.zero;
    final List<_DraftResolvedRow> drafts = <_DraftResolvedRow>[];
    for (final ReportStatRawEntry entry in rawEntries) {
      if (entry.amount.isZero) {
        continue;
      }
      total = total + entry.amount;
      final int? matchedId = _resolveMatchingNodeId(
        entry: entry,
        scopedOptions: scopedOptions,
        nodeById: nodeById,
      );
      final FilterDictionaryOptionDto? opt =
          matchedId == null ? null : nodeById[matchedId];
      final String label = opt != null && opt.breadcrumbPath.trim().isNotEmpty
          ? opt.breadcrumbPath.trim()
          : (entry.name.trim().isEmpty ? '未分类' : entry.name.trim());
      final int? effectiveId = matchedId ??
          ((entry.entityId != null && entry.entityId! > 0)
              ? entry.entityId
              : null);
      drafts.add(
        _DraftResolvedRow(
          nodeId: effectiveId,
          label: label,
          amount: entry.amount,
          activeChildCount: 0,
          isDrillable: false,
          isDirectSelfEntry: false,
          penetrateEntityIds:
              effectiveId != null ? <int>[effectiveId] : const <int>[],
        ),
      );
    }

    drafts.sort(
      (_DraftResolvedRow a, _DraftResolvedRow b) =>
          b.amount.compareTo(a.amount),
    );

    return ReportHierarchyLevelProjection(
      mode: ReportDrillDisplayMode.flatLeaf,
      rows: _assignConservedPercentagesAndRatios(
        drafts: drafts,
        levelTotal: total,
      ),
      levelTotalAmount: total,
    );
  }

  static List<ReportDrillResolvedRow> _assignConservedPercentagesAndRatios({
    required List<_DraftResolvedRow> drafts,
    required DecimalMoney levelTotal,
  }) {
    if (drafts.isEmpty) {
      return const <ReportDrillResolvedRow>[];
    }

    // 正值汇总供环形图扇区/进度条安全归一化（负值条目绘图占比恒钳制为 0.0）。
    Decimal positiveSum = Decimal.zero;
    bool hasNegative = false;
    for (final _DraftResolvedRow d in drafts) {
      if (d.amount.value > Decimal.zero) {
        positiveSum += d.amount.value;
      } else if (d.amount.value < Decimal.zero) {
        hasNegative = true;
      }
    }

    final List<Decimal> percentages =
        List<Decimal>.filled(drafts.length, Decimal.zero);
    const int targetBasisPoints = 10000; // 100.00% = 10000 * 0.01%

    if (!hasNegative && positiveSum > Decimal.zero) {
      final List<int> positiveIndices = <int>[
        for (int i = 0; i < drafts.length; i++)
          if (drafts[i].amount.value > Decimal.zero) i,
      ];
      _distributeBasisPointsHareNiemeyer(
        drafts: drafts,
        indices: positiveIndices,
        denominator: positiveSum,
        targetBasisPoints: targetBasisPoints,
        outPercentages: percentages,
      );
    } else if (hasNegative && levelTotal.value > Decimal.zero) {
      final List<int> allNonZeroIndices = <int>[
        for (int i = 0; i < drafts.length; i++)
          if (!drafts[i].amount.isZero) i,
      ];
      _distributeSignedBasisPoints(
        drafts: drafts,
        indices: allNonZeroIndices,
        denominator: levelTotal.value,
        targetBasisPoints: targetBasisPoints,
        outPercentages: percentages,
      );
    }

    final double posSumDouble = positiveSum.toDouble();
    return <ReportDrillResolvedRow>[
      for (int i = 0; i < drafts.length; i++)
        ReportDrillResolvedRow(
          nodeId: drafts[i].nodeId,
          label: drafts[i].label,
          amount: drafts[i].amount,
          percent: percentages[i],
          clampedVisualRatio:
              (posSumDouble > 0.0 && drafts[i].amount.value > Decimal.zero)
                  ? (drafts[i].amount.value.toDouble() / posSumDouble)
                      .clamp(0.0, 1.0)
                  : 0.0,
          activeChildCount: drafts[i].activeChildCount,
          isDrillable: drafts[i].isDrillable,
          isDirectSelfEntry: drafts[i].isDirectSelfEntry,
          penetrateEntityIds: drafts[i].penetrateEntityIds,
        ),
    ];
  }

  static void _distributeBasisPointsHareNiemeyer({
    required List<_DraftResolvedRow> drafts,
    required List<int> indices,
    required Decimal denominator,
    required int targetBasisPoints,
    required List<Decimal> outPercentages,
  }) {
    if (indices.isEmpty || denominator <= Decimal.zero) {
      return;
    }
    final Decimal scaleFactor = Decimal.fromInt(targetBasisPoints);
    final Decimal hundred = Decimal.fromInt(100);
    int allocatedBp = 0;
    final List<({int rowIndex, int floorBp, Decimal remainder})> slots =
        <({int rowIndex, int floorBp, Decimal remainder})>[];

    for (final int idx in indices) {
      final Decimal exactBp = ((drafts[idx].amount.value * scaleFactor) /
              denominator)
          .toDecimal(scaleOnInfinitePrecision: 10);
      final BigInt floorBig = exactBp.floor().toBigInt();
      final int floorBp = floorBig.toInt();
      final Decimal rem = exactBp - Decimal.fromBigInt(floorBig);
      allocatedBp += floorBp;
      slots.add((rowIndex: idx, floorBp: floorBp, remainder: rem));
    }

    int remaining = targetBasisPoints - allocatedBp;
    final List<int> order = List<int>.generate(slots.length, (int i) => i)
      ..sort((int a, int b) {
        final int cmp = slots[b].remainder.compareTo(slots[a].remainder);
        return cmp != 0 ? cmp : slots[a].rowIndex.compareTo(slots[b].rowIndex);
      });

    final List<int> finalBps = <int>[
      for (final ({int rowIndex, int floorBp, Decimal remainder}) s in slots)
        s.floorBp,
    ];
    for (int k = 0; k < order.length && remaining > 0; k++) {
      finalBps[order[k]] += 1;
      remaining -= 1;
    }

    for (int sIdx = 0; sIdx < slots.length; sIdx++) {
      outPercentages[slots[sIdx].rowIndex] =
          (Decimal.fromInt(finalBps[sIdx]) / hundred)
              .toDecimal(scaleOnInfinitePrecision: 2);
    }
  }

  static void _distributeSignedBasisPoints({
    required List<_DraftResolvedRow> drafts,
    required List<int> indices,
    required Decimal denominator,
    required int targetBasisPoints,
    required List<Decimal> outPercentages,
  }) {
    if (indices.isEmpty || denominator <= Decimal.zero) {
      return;
    }
    final Decimal scaleFactor = Decimal.fromInt(targetBasisPoints);
    final Decimal hundred = Decimal.fromInt(100);
    int sumBp = 0;
    final List<int> roundedBps = <int>[];
    for (final int idx in indices) {
      final Decimal exactBp = ((drafts[idx].amount.value * scaleFactor) /
              denominator)
          .toDecimal(scaleOnInfinitePrecision: 6);
      final int bp = exactBp.round().toBigInt().toInt();
      roundedBps.add(bp);
      sumBp += bp;
    }
    final int diff = targetBasisPoints - sumBp;
    if (diff != 0 && roundedBps.isNotEmpty) {
      roundedBps[0] += diff;
    }
    for (int i = 0; i < indices.length; i++) {
      outPercentages[indices[i]] = (Decimal.fromInt(roundedBps[i]) / hundred)
          .toDecimal(scaleOnInfinitePrecision: 2);
    }
  }

  static int? _resolveMatchingNodeId({
    required ReportStatRawEntry entry,
    required List<FilterDictionaryOptionDto> scopedOptions,
    required Map<int, FilterDictionaryOptionDto> nodeById,
  }) {
    if (entry.entityId != null &&
        entry.entityId! > 0 &&
        nodeById.containsKey(entry.entityId)) {
      return entry.entityId;
    }
    final String clean = entry.name.trim();
    if (clean.isEmpty) {
      return null;
    }
    for (final FilterDictionaryOptionDto opt in scopedOptions) {
      if (opt.displayLabel.trim() == clean) {
        return opt.id;
      }
    }
    FilterDictionaryOptionDto? bestMatch;
    for (final FilterDictionaryOptionDto opt in scopedOptions) {
      if (opt.name.trim() == clean) {
        if (bestMatch == null ||
            (opt.isLeaf && !bestMatch.isLeaf) ||
            (opt.isLeaf == bestMatch.isLeaf && opt.depth > bestMatch.depth)) {
          bestMatch = opt;
        }
      }
    }
    return bestMatch?.id;
  }

  static bool _createsCycle(
    int startId,
    int parentId,
    Map<int, FilterDictionaryOptionDto> nodeById,
  ) {
    final Set<int> seen = <int>{startId};
    int cursor = parentId;
    while (cursor > 0 && nodeById.containsKey(cursor)) {
      if (!seen.add(cursor)) {
        return true;
      }
      cursor = nodeById[cursor]!.parentId;
    }
    return false;
  }
}

class _UnmatchedLeafBucket {
  const _UnmatchedLeafBucket({
    required this.name,
    required this.entityId,
    required this.amount,
  });

  final String name;
  final int? entityId;
  final DecimalMoney amount;
}

class _DraftResolvedRow {
  const _DraftResolvedRow({
    required this.nodeId,
    required this.label,
    required this.amount,
    required this.activeChildCount,
    required this.isDrillable,
    required this.isDirectSelfEntry,
    required this.penetrateEntityIds,
  });

  final int? nodeId;
  final String label;
  final DecimalMoney amount;
  final int activeChildCount;
  final bool isDrillable;
  final bool isDirectSelfEntry;
  final List<int> penetrateEntityIds;
}
