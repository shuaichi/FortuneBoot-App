import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:fortuneboot/app/router/fortune_router.dart';
import 'package:fortuneboot/app/shell/editor_controller_registry.dart';
import 'package:fortuneboot/core/security/amount_mask_cubit.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

/// L1 好记 v3.0 根级应用宿主组件
/// （顶层统一注入 `ActiveScopeCubit`、`ReceiptOwnerCubit`、`AmountMaskCubit`、`EditorControllerRegistry` 与 `MaskedToastController`）。
class FortuneApp extends StatefulWidget {
  const FortuneApp({
    super.key,
    this.themeMode = ThemeMode.system,
    this.financeColorMode = FinanceColorMode.modeA,
    this.locale = const Locale('zh'),
    this.scaleOverride,
    this.activeScopeCubit,
    this.receiptOwnerCubit,
    this.amountMaskCubit,
    this.editorRegistry,
    this.toastController,
    this.initialEditorOpen = false,
    this.initialModalOpen = false,
  });

  final ThemeMode themeMode;
  final FinanceColorMode financeColorMode;
  final Locale? locale;
  final HigTypographyScale? scaleOverride;
  final ActiveScopeCubit? activeScopeCubit;
  final ReceiptOwnerCubit? receiptOwnerCubit;
  final AmountMaskCubit? amountMaskCubit;
  final EditorControllerRegistry? editorRegistry;
  final MaskedToastController? toastController;
  final bool initialEditorOpen;
  final bool initialModalOpen;

  @override
  State<FortuneApp> createState() => _FortuneAppState();
}

class _FortuneAppState extends State<FortuneApp> {
  late final FortuneRouterDelegate _routerDelegate;
  late final FortuneRouteInformationParser _routeParser;
  ActiveScopeCubit? _ownedScopeCubit;
  ReceiptOwnerCubit? _ownedReceiptCubit;
  AmountMaskCubit? _ownedAmountMaskCubit;
  EditorControllerRegistry? _ownedEditorRegistry;
  MaskedToastController? _ownedToastController;

  ActiveScopeCubit get _effectiveScopeCubit =>
      widget.activeScopeCubit ?? (_ownedScopeCubit ??= ActiveScopeCubit());

  ReceiptOwnerCubit get _effectiveReceiptCubit =>
      widget.receiptOwnerCubit ?? (_ownedReceiptCubit ??= ReceiptOwnerCubit());

  AmountMaskCubit get _effectiveAmountMaskCubit =>
      widget.amountMaskCubit ?? (_ownedAmountMaskCubit ??= AmountMaskCubit());

  EditorControllerRegistry get _effectiveEditorRegistry =>
      widget.editorRegistry ??
      (_ownedEditorRegistry ??= EditorControllerRegistry());

  MaskedToastController get _effectiveToastController =>
      widget.toastController ??
      (_ownedToastController ??= MaskedToastController());

  @override
  void initState() {
    super.initState();
    _routerDelegate = FortuneRouterDelegate(
      editorRegistry: _effectiveEditorRegistry,
      toastController: _effectiveToastController,
      initialEditorOpen: widget.initialEditorOpen,
      initialModalOpen: widget.initialModalOpen,
    );
    _routeParser = const FortuneRouteInformationParser();
  }

  @override
  void didUpdateWidget(covariant FortuneApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    _routerDelegate.updateHostBindings(
      editorRegistry: _effectiveEditorRegistry,
      toastController: _effectiveToastController,
      initialEditorOpen: widget.initialEditorOpen,
      initialModalOpen: widget.initialModalOpen,
    );
  }

  @override
  void dispose() {
    _routerDelegate.dispose();
    _ownedScopeCubit?.close();
    _ownedReceiptCubit?.close();
    _ownedAmountMaskCubit?.close();
    _ownedEditorRegistry?.dispose();
    _ownedToastController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData lightTheme = buildFortuneThemeData(
      brightness: Brightness.light,
      financeColorMode: widget.financeColorMode,
    );
    final ThemeData darkTheme = buildFortuneThemeData(
      brightness: Brightness.dark,
      financeColorMode: widget.financeColorMode,
    );

    return MultiBlocProvider(
      providers: <BlocProvider<dynamic>>[
        BlocProvider<ActiveScopeCubit>.value(value: _effectiveScopeCubit),
        BlocProvider<ReceiptOwnerCubit>.value(value: _effectiveReceiptCubit),
        BlocProvider<AmountMaskCubit>.value(value: _effectiveAmountMaskCubit),
      ],
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        onGenerateTitle: (BuildContext ctx) => AppLocalizations.of(ctx).appTitle,
        locale: widget.locale,
        themeMode: widget.themeMode,
        theme: lightTheme,
        darkTheme: darkTheme,
        routerDelegate: _routerDelegate,
        routeInformationParser: _routeParser,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        builder: (BuildContext context, Widget? child) {
          final MediaQueryData mq = MediaQuery.of(context);
          final HigTypographyScale effectiveScale = widget.scaleOverride ??
              HigTypographyScale.fromSystemScaler(mq.textScaler);
          return MediaQuery(
            data: mq.copyWith(textScaler: effectiveScale),
            child: child ?? const SizedBox.shrink(),
          );
        },
      ),
    );
  }
}
