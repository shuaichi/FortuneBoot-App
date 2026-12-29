import 'dart:async' show unawaited;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fortuneboot/core/storage/sanitized_ring_logger.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/features/settings_diagnostics/application/diagnostics_logs_cubit.dart';
import 'package:fortuneboot/features/settings_diagnostics/data/audit_logs_models_and_service.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

/// View 6.3 双独立权限点审计日志与本机脱敏环形诊断中心（严格对齐《卷 B-02 §2.1 / §6.3》与门禁 `G-M2-01`）：
/// 1. 「登录日志」页签（`monitor:logininfor:list` 或 `*:*:*`）：无权限时渲染不透明禁用灰锁止卡片且 `/logs/loginLogs` 请求数为 `0`；
/// 2. 「操作日志」页签（`monitor:operlog:list` 或 `*:*:*`）：无权限时渲染不透明禁用灰锁止卡片且 `/logs/operationLogs` 请求数为 `0`；
/// 3. 「本机脱敏诊断日志」页签（全员可用）：实时查看最近 500 条脱敏环形日志并经 `DocumentExportPort` 一键导出。
class DiagnosticsAuditCenterView extends StatefulWidget {
  const DiagnosticsAuditCenterView({
    required this.cubit,
    super.key,
    this.onOpenUserProfile,
    this.onOpenGlobalPreferences,
    this.onOpenPasswordChangeModal,
    this.onOpenHandshakeDetailModal,
    this.onOpenImportExportCenter,
    this.onOpenRecurringBillsCenter,
    this.onSafeLogout,
  });

  final DiagnosticsLogsCubit cubit;
  final VoidCallback? onOpenUserProfile;
  final VoidCallback? onOpenGlobalPreferences;
  final VoidCallback? onOpenPasswordChangeModal;
  final VoidCallback? onOpenHandshakeDetailModal;
  final VoidCallback? onOpenImportExportCenter;
  final VoidCallback? onOpenRecurringBillsCenter;
  final VoidCallback? onSafeLogout;

  @override
  State<DiagnosticsAuditCenterView> createState() =>
      _DiagnosticsAuditCenterViewState();
}

class _DiagnosticsAuditCenterViewState
    extends State<DiagnosticsAuditCenterView> {
  late final TextEditingController _loginUserFilterCtrl;
  late final TextEditingController _loginIpFilterCtrl;
  late final TextEditingController _operUserFilterCtrl;
  late final TextEditingController _operModuleFilterCtrl;

  @override
  void initState() {
    super.initState();
    final DiagnosticsLogsState s = widget.cubit.state;
    _loginUserFilterCtrl = TextEditingController(text: s.loginQuery.username);
    _loginIpFilterCtrl = TextEditingController(text: s.loginQuery.ipAddress);
    _operUserFilterCtrl =
        TextEditingController(text: s.operationQuery.username);
    _operModuleFilterCtrl =
        TextEditingController(text: s.operationQuery.requestModule);
    unawaited(widget.cubit.ensureInitialActiveTabLoaded());
  }

  @override
  void didUpdateWidget(covariant DiagnosticsAuditCenterView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.cubit != widget.cubit) {
      unawaited(widget.cubit.ensureInitialActiveTabLoaded());
    }
  }

  static String _friendlyRoleLabel({
    required String roleKey,
    required bool isSuperAdmin,
    String? languageCode,
  }) {
    final bool en = (languageCode ?? 'zh').toLowerCase().startsWith('en');
    if (isSuperAdmin) {
      return en ? 'System Admin' : '系统管理员';
    }
    final String clean = roleKey.trim();
    return switch (clean) {
      '' || 'common' || 'COMMON' || '普通角色' => en ? 'Member' : '普通成员',
      'admin' || 'ADMIN' => en ? 'System Admin' : '系统管理员',
      _ => clean,
    };
  }

  static String _friendlyTimestamp(String raw) {
    final String clean = raw.trim();
    if (clean.isEmpty) {
      return '';
    }
    final RegExp isoRegex = RegExp(
      r'^(\d{4}-\d{2}-\d{2})[T ](\d{2}:\d{2}(?::\d{2})?)',
    );
    final RegExpMatch? m = isoRegex.firstMatch(clean);
    if (m != null) {
      return '${m.group(1)} ${m.group(2)}';
    }
    return clean;
  }

  static String _friendlyRingEntryLine(DiagnosticLogEntry entry) {
    final String raw = entry.formatLine(maskFinancialAmounts: true);
    return raw.replaceFirstMapped(
      RegExp(r'^\[(\d{4}-\d{2}-\d{2})T(\d{2}:\d{2}:\d{2})(?:\.\d+)?Z?\]'),
      (Match m) => '[${m.group(1)} ${m.group(2)}]',
    );
  }

  @override
  void dispose() {
    _loginUserFilterCtrl.dispose();
    _loginIpFilterCtrl.dispose();
    _operUserFilterCtrl.dispose();
    _operModuleFilterCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final FortuneSurfacePalette surfaces = semantic.surfaces;
    const HigTextStyles textStyles = HigTextStyles();

    return BlocConsumer<ActiveScopeCubit, ActiveScopeState>(
      listenWhen: (ActiveScopeState prev, ActiveScopeState curr) =>
          prev.snapshot.sessionEpoch != curr.snapshot.sessionEpoch ||
          prev.snapshot.userId != curr.snapshot.userId ||
          prev.authorizer != curr.authorizer,
      listener: (BuildContext context, ActiveScopeState scopeState) {
        unawaited(widget.cubit.ensureInitialActiveTabLoaded());
      },
      builder: (BuildContext context, ActiveScopeState scopeState) {
        final OrthogonalRbacAuthorizer authorizer = scopeState.authorizer;
        final bool canLoginLogs = authorizer.canReadLoginLogs;
        final bool canOperLogs = authorizer.canReadOperationLogs;

        return BlocBuilder<DiagnosticsLogsCubit, DiagnosticsLogsState>(
          bloc: widget.cubit,
          builder: (BuildContext context, DiagnosticsLogsState logState) {
            return SingleChildScrollView(
              key: const ValueKey<String>('view_6_3_diagnostics_center_scroll'),
              padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 108.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  // 顶部安全快捷栏与三页签切换器
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: surfaces.cardPrimary,
                      borderRadius: BorderRadius.circular(20.0),
                      border: Border.all(color: surfaces.cardDivider),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          BalancedCjkLabel(
                            context.t('settings_diagnostics.s_77be05da'),
                            style: textStyles.cardTitle(
                              color: surfaces.primaryInk,
                            ),
                          ),
                          const SizedBox(height: 6.0),
                          Text(
                            context.t('settings_diagnostics.s_b8b3690e', <String, Object?>{'p0': scopeState.username.isEmpty ? "已登录用户" : scopeState.username, 'p1': _friendlyRoleLabel(roleKey: scopeState.roleKey, isSuperAdmin: authorizer.isBuiltInSuperAdmin), 'p2': scopeState.username.isEmpty ? "Authenticated User" : scopeState.username, 'p3': _friendlyRoleLabel(roleKey: scopeState.roleKey, isSuperAdmin: authorizer.isBuiltInSuperAdmin, languageCode: context.languageCode)}),
                            style: TextStyle(
                              fontSize: 12.0,
                              color: surfaces.secondaryInk,
                            ),
                          ),
                          if (widget.onOpenHandshakeDetailModal != null) ...<Widget>[
                            const SizedBox(height: 10.0),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: HigActionChip(
                                key: const ValueKey<String>(
                                  'settings_open_handshake_btn',
                                ),
                                label: context.t('settings_diagnostics.s_f056056b'),
                                leadingIcon: Icons.verified_user_outlined,
                                semanticCard: semantic.systemSuccessTeal,
                                onTap: widget.onOpenHandshakeDetailModal,
                              ),
                            ),
                          ],
                          const SizedBox(height: 14.0),
                          HigSegmentedControl<DiagnosticsCenterTab>(
                            key: const ValueKey<String>('diagnostics_tabs_wrap'),
                            selectedValue: logState.activeTab,
                            onChanged: widget.cubit.selectTab,
                            items: <HigSegmentItem<DiagnosticsCenterTab>>[
                              HigSegmentItem<DiagnosticsCenterTab>(
                                value: DiagnosticsCenterTab.loginLogs,
                                itemKey: const ValueKey<String>(
                                  'diagnostics_tab_login_logs',
                                ),
                                label: canLoginLogs ? context.t('settings_diagnostics.s_ff61e740') : context.t('settings_diagnostics.s_c313afda'),
                              ),
                              HigSegmentItem<DiagnosticsCenterTab>(
                                value: DiagnosticsCenterTab.operationLogs,
                                itemKey: const ValueKey<String>(
                                  'diagnostics_tab_operation_logs',
                                ),
                                label: canOperLogs ? context.t('settings_diagnostics.s_29690884') : context.t('settings_diagnostics.s_ae809782'),
                              ),
                              HigSegmentItem<DiagnosticsCenterTab>(
                                value: DiagnosticsCenterTab.localSanitizedLogs,
                                itemKey: const ValueKey<String>(
                                  'diagnostics_tab_local_ring_logs',
                                ),
                                label: context.t('settings_diagnostics.s_0cadba47'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14.0),
                  switch (logState.activeTab) {
                    DiagnosticsCenterTab.loginLogs => _buildLoginLogsTab(
                        canReadLoginLogs: canLoginLogs,
                        state: logState,
                        semantic: semantic,
                        surfaces: surfaces,
                      ),
                    DiagnosticsCenterTab.operationLogs =>
                      _buildOperationLogsTab(
                        canReadOperationLogs: canOperLogs,
                        state: logState,
                        semantic: semantic,
                        surfaces: surfaces,
                      ),
                    DiagnosticsCenterTab.localSanitizedLogs =>
                      _buildLocalSanitizedRingTab(
                        state: logState,
                        semantic: semantic,
                        surfaces: surfaces,
                      ),
                  },
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildLoginLogsTab({
    required bool canReadLoginLogs,
    required DiagnosticsLogsState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    if (!canReadLoginLogs) {
      return _RbacLockedAuditTabCard(
        cardKey: const ValueKey<String>('login_logs_rbac_locked_card'),
        title: context.t('settings_diagnostics.s_ecbfd3c5'),
        requiredPermissionCode: SystemCapabilities.loginLogPermission,
        description:
            context.t('settings_diagnostics.s_35e3b89f'),
        surfaces: surfaces,
      );
    }

    return Column(
      key: const ValueKey<String>('login_logs_authorized_panel'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        HigCupertinoSearchField(
          textFieldKey:
              const ValueKey<String>('login_logs_username_filter_field'),
          controller: _loginUserFilterCtrl,
          hintText: context.t('settings_diagnostics.s_92a87fb8'),
          onChanged: (String val) =>
              widget.cubit.updateLoginSearchDebounced(username: val),
          onClear: () =>
              widget.cubit.updateLoginSearchDebounced(username: ''),
        ),
        const SizedBox(height: 8.0),
        HigCupertinoSearchField(
          textFieldKey: const ValueKey<String>('login_logs_ip_filter_field'),
          controller: _loginIpFilterCtrl,
          hintText: context.t('settings_diagnostics.s_a1abc751'),
          onChanged: (String val) =>
              widget.cubit.updateLoginSearchDebounced(ipAddress: val),
          onClear: () =>
              widget.cubit.updateLoginSearchDebounced(ipAddress: ''),
        ),
        const SizedBox(height: 12.0),
        if (state.loginLogsError != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 10.0),
            child: Text(
              context.trMsg(state.loginLogsError!),
              style: TextStyle(
                fontSize: 12.0,
                color: semantic.dangerCrimson.foreground,
              ),
            ),
          ),
        if (state.isLoadingLoginLogs)
          Text(
            context.t('settings_diagnostics.s_e45443bd'),
            style: TextStyle(fontSize: 13.0, color: surfaces.mutedInk),
          )
        else if (state.loginLogs.isEmpty)
          DecoratedBox(
            decoration: BoxDecoration(
              color: surfaces.cardPrimary,
              borderRadius: BorderRadius.circular(14.0),
              border: Border.all(color: surfaces.cardDivider),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text(
                context.t('settings_diagnostics.s_9e02fbf7'),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13.0, color: surfaces.mutedInk),
              ),
            ),
          )
        else ...<Widget>[
          Text(
            context.t('settings_diagnostics.s_f57ebe50', <String, Object?>{'p0': state.loginTotal}),
            style: TextStyle(fontSize: 12.0, color: surfaces.mutedInk),
          ),
          const SizedBox(height: 8.0),
          for (final LoginLogDto row in state.loginLogs)
            Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: HigTouchTarget(
                key: ValueKey<String>('login_log_row_${row.logId}'),
                semanticsLabel: context.t('settings_diagnostics.s_cef4364a', <String, Object?>{'p0': row.logId}),
                onTap: () => widget.cubit.openLoginLogDetail(row),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: surfaces.cardPrimary,
                    borderRadius: BorderRadius.circular(14.0),
                    border: Border.all(color: surfaces.cardDivider),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          '${row.username} · ${row.statusStr.isEmpty ? (row.isSuccess ? context.t('settings_diagnostics.s_c9e5f14a') : context.t('settings_diagnostics.s_58be82ca')) : context.trMsg(row.statusStr)}',
                          style: TextStyle(
                            fontSize: 13.0,
                            fontWeight: FontWeight.w700,
                            color: row.isSuccess
                                ? semantic.systemSuccessTeal.foreground
                                : semantic.dangerCrimson.foreground,
                          ),
                        ),
                        const SizedBox(height: 4.0),
                        Text(
                          <String>[
                            if (row.ipAddress.isNotEmpty &&
                                row.loginLocation.isNotEmpty)
                              '${row.ipAddress} (${context.trMsg(row.loginLocation)})'
                            else if (row.ipAddress.isNotEmpty)
                              row.ipAddress,
                            context.trMsg(row.friendlyDeviceSummaryZh),
                          ].join(' · '),
                          style: TextStyle(
                            fontSize: 12.0,
                            color: surfaces.secondaryInk,
                          ),
                        ),
                        if (row.msg.isNotEmpty || row.loginTime.isNotEmpty) ...<Widget>[
                          const SizedBox(height: 2.0),
                          Text(
                            '${_friendlyTimestamp(row.loginTime)}${row.msg.isNotEmpty ? " · ${context.trMsg(row.msg)}" : ""}',
                            style: TextStyle(
                              fontSize: 11.0,
                              color: surfaces.mutedInk,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ],
    );
  }

  Widget _buildOperationLogsTab({
    required bool canReadOperationLogs,
    required DiagnosticsLogsState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    if (!canReadOperationLogs) {
      return _RbacLockedAuditTabCard(
        cardKey: const ValueKey<String>('operation_logs_rbac_locked_card'),
        title: context.t('settings_diagnostics.s_9168f70c'),
        requiredPermissionCode: SystemCapabilities.operLogPermission,
        description:
            context.t('settings_diagnostics.s_94205c76'),
        surfaces: surfaces,
      );
    }

    return Column(
      key: const ValueKey<String>('operation_logs_authorized_panel'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        HigCupertinoSearchField(
          textFieldKey: const ValueKey<String>(
            'operation_logs_module_filter_field',
          ),
          controller: _operModuleFilterCtrl,
          hintText: context.t('settings_diagnostics.s_810ab912'),
          onChanged: (String val) =>
              widget.cubit.updateOperationSearchDebounced(requestModule: val),
          onClear: () =>
              widget.cubit.updateOperationSearchDebounced(requestModule: ''),
        ),
        const SizedBox(height: 8.0),
        HigCupertinoSearchField(
          textFieldKey: const ValueKey<String>(
            'operation_logs_username_filter_field',
          ),
          controller: _operUserFilterCtrl,
          hintText: context.t('settings_diagnostics.s_15e6c29b'),
          onChanged: (String val) =>
              widget.cubit.updateOperationSearchDebounced(username: val),
          onClear: () =>
              widget.cubit.updateOperationSearchDebounced(username: ''),
        ),
        const SizedBox(height: 12.0),
        if (state.operationLogsError != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 10.0),
            child: Text(
              context.trMsg(state.operationLogsError!),
              style: TextStyle(
                fontSize: 12.0,
                color: semantic.dangerCrimson.foreground,
              ),
            ),
          ),
        if (state.isLoadingOperationLogs)
          Text(
            context.t('settings_diagnostics.s_683e75cb'),
            style: TextStyle(fontSize: 13.0, color: surfaces.mutedInk),
          )
        else if (state.operationLogs.isEmpty)
          DecoratedBox(
            decoration: BoxDecoration(
              color: surfaces.cardPrimary,
              borderRadius: BorderRadius.circular(14.0),
              border: Border.all(color: surfaces.cardDivider),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text(
                context.t('settings_diagnostics.s_d3d3b25a'),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13.0, color: surfaces.mutedInk),
              ),
            ),
          )
        else ...<Widget>[
          Text(
            context.t('settings_diagnostics.s_7543c378', <String, Object?>{'p0': state.operationTotal}),
            style: TextStyle(fontSize: 12.0, color: surfaces.mutedInk),
          ),
          const SizedBox(height: 8.0),
          for (final OperationLogDto row in state.operationLogs)
            Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: HigTouchTarget(
                key: ValueKey<String>('operation_log_row_${row.operationId}'),
                semanticsLabel: context.t('settings_diagnostics.s_6a29a3eb', <String, Object?>{'p0': row.operationId}),
                onTap: () => widget.cubit.openOperationLogDetail(row),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: surfaces.cardPrimary,
                    borderRadius: BorderRadius.circular(14.0),
                    border: Border.all(color: surfaces.cardDivider),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: BalancedCjkLabel(
                                context.trMsg(row.displayTitle),
                                style: TextStyle(
                                  fontSize: 14.0,
                                  fontWeight: FontWeight.w600,
                                  color: surfaces.primaryInk,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8.0),
                            Text(
                              row.statusStr.isEmpty
                                  ? (row.isSuccess ? context.t('settings_diagnostics.s_47959c37') : context.t('auth_onboarding.s_1dad4921'))
                                  : context.trMsg(row.statusStr),
                              style: TextStyle(
                                fontSize: 12.0,
                                fontWeight: FontWeight.w600,
                                color: row.isSuccess
                                    ? semantic.systemSuccessTeal.foreground
                                    : semantic.dangerCrimson.foreground,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4.0),
                        Text(
                          <String>[
                            if (row.username.isNotEmpty) row.username,
                            if (row.operatorIp.isNotEmpty) row.operatorIp,
                            if (row.operationTime.isNotEmpty)
                              _friendlyTimestamp(row.operationTime),
                          ].join(' · '),
                          style: TextStyle(
                            fontSize: 12.0,
                            color: surfaces.secondaryInk,
                            fontFeatures: HigTextStyles.tabularFigureFeatures,
                          ),
                        ),
                        if (row.requestUrl.isNotEmpty) ...<Widget>[
                          const SizedBox(height: 2.0),
                          Text(
                            '${row.requestMethod} ${row.requestUrl}'.trim(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10.5,
                              color: surfaces.mutedInk,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ],
    );
  }

  Widget _buildLocalSanitizedRingTab({
    required DiagnosticsLogsState state,
    required FortuneSemanticTheme semantic,
    required FortuneSurfacePalette surfaces,
  }) {
    final List<DiagnosticLogEntry> entries = state.localRingEntries;

    return Column(
      key: const ValueKey<String>('local_sanitized_ring_logs_panel'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        DecoratedBox(
          decoration: BoxDecoration(
            color: surfaces.cardPrimary,
            borderRadius: BorderRadius.circular(14.0),
            border: Border.all(color: surfaces.cardDivider),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                BalancedCjkLabel(
                  context.t('settings_diagnostics.s_fd682405'),
                  style: TextStyle(
                    fontSize: 14.0,
                    fontWeight: FontWeight.w700,
                    color: surfaces.primaryInk,
                  ),
                ),
                const SizedBox(height: 6.0),
                Text(
                  context.t('settings_diagnostics.s_ce6f061f', <String, Object?>{'p0': entries.length, 'p1': SanitizedRingLogger.defaultCapacity}),
                  style: TextStyle(
                    fontSize: 12.0,
                    color: surfaces.secondaryInk,
                  ),
                ),
                if (state.exportNotice != null) ...<Widget>[
                  const SizedBox(height: 8.0),
                  DecoratedBox(
                    key: const ValueKey<String>('ring_logs_export_notice'),
                    decoration: BoxDecoration(
                      color: semantic.systemSuccessTeal.tintSurface,
                      borderRadius: BorderRadius.circular(10.0),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Text(
                        context.trMsg(state.exportNotice!),
                        style: TextStyle(
                          fontSize: 12.0,
                          fontWeight: FontWeight.w600,
                          color: semantic.systemSuccessTeal.foreground,
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12.0),
                HigButton(
                  key: const ValueKey<String>('export_sanitized_ring_logs_btn'),
                  label: state.isExportingRingLogs
                      ? context.t('settings_diagnostics.s_58e4c044')
                      : context.t('settings_diagnostics.s_9a655e88'),
                  isBlindHighFrequency: true,
                  expandFullWidth: true,
                  onPressed: state.isExportingRingLogs
                      ? null
                      : widget.cubit.exportSanitizedDiagnosticLogs,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12.0),
        if (entries.isEmpty)
          DecoratedBox(
            decoration: BoxDecoration(
              color: surfaces.cardPrimary,
              borderRadius: BorderRadius.circular(14.0),
              border: Border.all(color: surfaces.cardDivider),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text(
                context.t('settings_diagnostics.s_991c9598'),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13.0, color: surfaces.mutedInk),
              ),
            ),
          )
        else
          for (final DiagnosticLogEntry entry in entries.reversed.take(50))
            Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: surfaces.insetSurface,
                  borderRadius: BorderRadius.circular(12.0),
                  border: Border.all(color: surfaces.cardDivider),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(10.0),
                  child: Text(
                    _friendlyRingEntryLine(entry),
                    softWrap: true,
                    style: TextStyle(
                      fontSize: 12.0,
                      height: 1.35,
                      color: surfaces.primaryInk,
                    ),
                  ),
                ),
              ),
            ),
      ],
    );
  }
}

class _RbacLockedAuditTabCard extends StatelessWidget {
  const _RbacLockedAuditTabCard({
    required this.cardKey,
    required this.title,
    required this.requiredPermissionCode,
    required this.description,
    required this.surfaces,
  });

  final Key cardKey;
  final String title;
  final String requiredPermissionCode;
  final String description;
  final FortuneSurfacePalette surfaces;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      key: cardKey,
      decoration: BoxDecoration(
        color: surfaces.disabledContainer,
        borderRadius: BorderRadius.circular(20.0),
        border: Border.all(color: surfaces.cardDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            BalancedCjkLabel(
              title,
              style: TextStyle(
                fontSize: 15.0,
                fontWeight: FontWeight.w700,
                color: surfaces.disabledForeground,
              ),
            ),
            const SizedBox(height: 8.0),
            Text(
              context.t('settings_diagnostics.s_0a07c778'),
              style: TextStyle(
                fontSize: 12.0,
                fontWeight: FontWeight.w600,
                color: surfaces.disabledForeground,
              ),
            ),
            const SizedBox(height: 6.0),
            Text(
              description,
              style: TextStyle(
                fontSize: 12.0,
                height: 1.4,
                color: surfaces.secondaryInk,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
