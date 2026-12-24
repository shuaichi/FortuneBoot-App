import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// 受 Git 版本控制跟踪的强类型中英双语本地化委托（彻底废除对 `.gitignore` 忽略目录 `lib/generated/` 的依赖）。
class AppLocalizations {
  const AppLocalizations(this.locale);

  factory AppLocalizations.of(BuildContext context) {
    final AppLocalizations? instance =
        Localizations.of<AppLocalizations>(context, AppLocalizations);
    return instance ?? const AppLocalizations(Locale('zh'));
  }

  final Locale locale;

  static const List<Locale> supportedLocales = <Locale>[
    Locale('zh'),
    Locale('en'),
  ];

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  bool get _isEn => locale.languageCode.toLowerCase() == 'en';

  String get appTitle => _isEn ? 'FortuneBoot' : '好记';

  String get shellStageHeadline =>
      _isEn ? 'FortuneBoot v3.0 Clean Architecture Stage' : '好记 v3.0 五层整洁架构宿主基座';

  String get privateNodeConnection =>
      _isEn ? 'Private Node Connection' : '私有节点连接';

  String get parentingDedicatedBook =>
      _isEn ? 'Parenting Dedicated Ledger' : '育儿专项账本';

  String get discardCopyAndCreateNew =>
      _isEn ? 'Discard Copy & New' : '放弃复制并新建';

  String get navDashboard => _isEn ? 'Overview' : '总览';

  String get navBills => _isEn ? 'Ledger' : '流水';

  String get navAssets => _isEn ? 'Assets' : '资产';

  String get navInsights => _isEn ? 'Insights' : '洞察';

  String get quickAddTodayWorkbench =>
      _isEn ? 'Today Quick-Add Workbench' : '今日速记台';

  String get authenticatedHttpsBadge =>
      _isEn ? 'AUTHENTICATED_HTTPS Ready' : '受认证 HTTPS 基座就绪';
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => <String>{
        'zh',
        'en',
      }.contains(locale.languageCode.toLowerCase());

  @override
  Future<AppLocalizations> load(Locale locale) =>
      SynchronousFuture<AppLocalizations>(AppLocalizations(locale));

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}
