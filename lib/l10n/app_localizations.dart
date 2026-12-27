import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// 受 Git 版本控制跟踪的强类型中英双语本地化委托（彻底废除对 `.gitignore` 忽略目录 `lib/generated/` 的依赖）。
///
/// 【工程约束 / 防误报】`UI-P6A` 起，冷启动未显式锁定英文偏好时统一默认锚定 `Locale('zh', 'CN')`，
/// 终结宿主系统 `en_US` 导致外壳导航栏英文与内部业务卡片中文同屏撕裂；显式传入 `Locale('en')` 时仍正常渲染英文。
class AppLocalizations {
  const AppLocalizations(this.locale);

  factory AppLocalizations.of(BuildContext context) {
    final AppLocalizations? instance =
        Localizations.of<AppLocalizations>(context, AppLocalizations);
    return instance ?? const AppLocalizations(Locale('zh', 'CN'));
  }

  final Locale locale;

  static const List<Locale> supportedLocales = <Locale>[
    Locale('zh', 'CN'),
    Locale('zh'),
    Locale('en'),
  ];

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  bool get _isEn => locale.languageCode.toLowerCase() == 'en';

  String get appTitle => _isEn ? 'FortuneBoot' : '好记';

  String get shellStageHeadline =>
      _isEn ? 'FortuneBoot Personal & Family Ledger' : '好记 · 个人与家庭记账';

  String get privateNodeConnection =>
      _isEn ? 'Private Node Connection' : '私有节点连接';

  String get defaultGroupPlaceholder => _isEn ? 'Default Group' : '默认分组';

  String get loadingGroupPlaceholder =>
      _isEn ? 'Loading Group' : '正在加载分组';

  String get parentingDedicatedBook => _isEn ? 'Default Ledger' : '默认账本';

  String get loadingBookPlaceholder =>
      _isEn ? 'Loading Ledger' : '正在加载账本';

  String get discardCopyAndCreateNew =>
      _isEn ? 'Discard Copy & New' : '放弃复制并新建';

  String get navDashboard => _isEn ? 'Overview' : '总览';

  String get navBills => _isEn ? 'Ledger' : '流水';

  String get navAssets => _isEn ? 'Assets' : '资产';

  String get navInsights => _isEn ? 'Insights' : '洞察';

  String get quickAddTodayWorkbench =>
      _isEn ? 'Quick Record' : '记一笔';

  String get authenticatedHttpsBadge =>
      _isEn ? 'Secure Connection Ready' : '安全连接已就绪';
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
