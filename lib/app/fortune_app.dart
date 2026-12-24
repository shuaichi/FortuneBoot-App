import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:fortuneboot/app/router/fortune_router.dart';
import 'package:fortuneboot/design_system/design_system.dart';
import 'package:fortuneboot/domain_shared/domain_shared.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

/// L1 好记 v3.0 根级应用宿主组件（挂载 L4A 双主题、四档色觉模式、非线性 `HigTypographyScale` 与 L3 共享作用域）。
class FortuneApp extends StatefulWidget {
  const FortuneApp({
    super.key,
    this.themeMode = ThemeMode.system,
    this.financeColorMode = FinanceColorMode.modeA,
    this.scaleOverride,
    this.activeScopeCubit,
    this.receiptOwnerCubit,
  });

  final ThemeMode themeMode;
  final FinanceColorMode financeColorMode;
  final HigTypographyScale? scaleOverride;
  final ActiveScopeCubit? activeScopeCubit;
  final ReceiptOwnerCubit? receiptOwnerCubit;

  @override
  State<FortuneApp> createState() => _FortuneAppState();
}

class _FortuneAppState extends State<FortuneApp> {
  late final FortuneRouterDelegate _routerDelegate;
  late final FortuneRouteInformationParser _routeParser;
  late final ActiveScopeCubit _internalScopeCubit;
  late final ReceiptOwnerCubit _internalReceiptCubit;

  @override
  void initState() {
    super.initState();
    _routerDelegate = FortuneRouterDelegate();
    _routeParser = const FortuneRouteInformationParser();
    _internalScopeCubit = widget.activeScopeCubit ?? ActiveScopeCubit();
    _internalReceiptCubit = widget.receiptOwnerCubit ?? ReceiptOwnerCubit();
  }

  @override
  void dispose() {
    _routerDelegate.dispose();
    if (widget.activeScopeCubit == null) {
      _internalScopeCubit.close();
    }
    if (widget.receiptOwnerCubit == null) {
      _internalReceiptCubit.close();
    }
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
        BlocProvider<ActiveScopeCubit>.value(value: _internalScopeCubit),
        BlocProvider<ReceiptOwnerCubit>.value(value: _internalReceiptCubit),
      ],
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        onGenerateTitle: (BuildContext ctx) => AppLocalizations.of(ctx).appTitle,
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
