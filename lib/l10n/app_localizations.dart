import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:fortuneboot/core/l10n/compiled_locale_catalog.g.dart';

/// 受 Git 版本控制跟踪的 JSON 驱动多语言本地化委托（彻底废除对 `.gitignore` 忽略目录 `lib/generated/` 的依赖）。
///
/// 【工程约束 / 防误报】
/// 1. 所有词条（含 UI 文案、领域模型枚举与 205+ 全球货币名称）单一真值源均收口于 `lib/l10n/locales/*.json`，
///    由 `dart run tool/compile_l10n.dart` 编译为 `L4B` 纯 Dart 同步常量表 `CompiledLocaleCatalog`；
/// 2. 未来新增任意语言（如 `ja_JP.json`、`zh_TW.json`）只需放入 JSON 并运行一行编译脚本，
///    `supportedLocales`、偏好设置语言选择器与全仓 `context.t(key)` / `labelForLocale` 自动零代码生效；
/// 3. 冷启动未显式锁定其他语言偏好时统一默认锚定 `Locale('zh', 'CN')`，保障孤立单测与宿主环境零同屏语言撕裂。
class AppLocalizations {
  const AppLocalizations(this.locale);

  factory AppLocalizations.of(BuildContext context) {
    final AppLocalizations? instance =
        Localizations.of<AppLocalizations>(context, AppLocalizations);
    return instance ?? const AppLocalizations(Locale('zh', 'CN'));
  }

  final Locale locale;

  static List<Locale> get supportedLocales {
    final List<Locale> out = <Locale>[];
    final Set<String> seen = <String>{};
    for (final CompiledLocaleMeta meta
        in CompiledLocaleCatalog.supportedLocaleMetas) {
      if (meta.countryCode != null && meta.countryCode!.isNotEmpty) {
        final String fullKey = '${meta.languageCode}_${meta.countryCode}';
        if (seen.add(fullKey)) {
          out.add(Locale(meta.languageCode, meta.countryCode));
        }
      }
      if (seen.add(meta.languageCode)) {
        out.add(Locale(meta.languageCode));
      }
    }
    return List<Locale>.unmodifiable(out);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  bool get isEn => locale.languageCode.toLowerCase() == 'en';

  /// 完整区域标识（例如 `zh_CN`、`zh_TW`、`en_US`、`ja_JP` 或 `en`）。
  String get localeTag {
    final String lang = locale.languageCode.toLowerCase();
    final String country = (locale.countryCode ?? '').trim().toUpperCase();
    return country.isEmpty ? lang : '${lang}_$country';
  }

  /// 兼容领域层 `labelForLocale(languageCode)` 的语言/区域码：
  /// - `zh_CN` 返回 `'zh'`、`en_*` 返回 `'en'`，确保既有单测断言 100% 兼容；
  /// - `zh_TW` / `zh_HK` 等同语种异体保留完整 `'zh_TW'` 标签避免与 `zh_CN` 混淆；
  /// - `ja_JP` 等新增语种返回 `'ja'`（或通过 `CompiledLocaleCatalog.resolveTable` 自动精确匹配 `ja_JP`）。
  String get languageCode {
    final String lang = locale.languageCode.toLowerCase();
    final String country = (locale.countryCode ?? '').trim().toUpperCase();
    if (lang == 'zh' && country.isNotEmpty && country != 'CN') {
      return '${lang}_$country';
    }
    return lang;
  }

  String t(
    String key, [
    Map<String, Object?> params = const <String, Object?>{},
  ]) =>
      CompiledLocaleCatalog.t(localeTag, key, params);

  /// 动态运行时状态 / Toast / 异常消息翻译兜底：
  /// 保持纯 Dart Cubit 状态字段中文原文零改动（100% 兼容存量中文状态断言单测），
  /// 同时在非 `zh_CN` UI 渲染层将动态中文提示精准转换为目标语言。
  static String translateDynamicMessage(
    String? raw,
    String? languageCode,
  ) {
    final String msg = raw ?? '';
    if (msg.isEmpty) {
      return msg;
    }
    // 全局防 HTML 源码 / DioException 异常类名倾泻兜底防线（多语言同时生效）
    String sanitizedMsg = msg;
    final String lowerTrimmed = sanitizedMsg.trimLeft().toLowerCase();
    if (lowerTrimmed.startsWith('<!doctype') ||
        lowerTrimmed.startsWith('<html') ||
        lowerTrimmed.contains('<head>') ||
        lowerTrimmed.contains('<body>')) {
      sanitizedMsg =
          '该地址返回的是网页前端而非后端接口，请检查地址或填写接口路径前缀（如 /prod-api）';
    } else if (RegExp(
      r'DioException|SocketException|HandshakeException|TlsException|ClientException|#0\s+',
      caseSensitive: false,
    ).hasMatch(sanitizedMsg)) {
      sanitizedMsg = '无法连接到服务器，请检查网络连接或确认服务器地址是否正确';
    }
    final String cleanLang = (languageCode ?? 'zh').trim();
    final String lowerLang = cleanLang.toLowerCase().replaceAll('-', '_');
    if (lowerLang.isEmpty || lowerLang == 'zh' || lowerLang == 'zh_cn') {
      return sanitizedMsg;
    }
    if (!RegExp(r'[\u4e00-\u9fff]').hasMatch(sanitizedMsg)) {
      return sanitizedMsg;
    }
    final String? exact = CompiledLocaleCatalog.translateDynamicExact(
      cleanLang,
      sanitizedMsg.trim(),
    );
    if (exact != null) {
      return exact;
    }
    if (!lowerLang.startsWith('en')) {
      return sanitizedMsg;
    }
    String out = sanitizedMsg;
    final List<(RegExp, String Function(Match))> rules =
        <(RegExp, String Function(Match))>[
      (
        RegExp(r'^服务器版本 \(([^)]+)\) 低于最低要求 1\.8\.1，请联系管理员升级服务器$'),
        (Match m) =>
            'Server version (${m[1]}) is older than required 1.8.1. Please upgrade the server.',
      ),
      (
        RegExp(r'^服务器连接成功（版本 v([^ ]+) · 时区 ([^）]+)）$'),
        (Match m) => 'Connected to server (v${m[1]} · Timezone ${m[2]})',
      ),
      (
        RegExp(
          r'^检测到首次连接的自签 TLS 证书（尾码 ([^）]+)），请核对并粘贴完整 64 位 SHA-256 指纹完成信任绑定$',
        ),
        (Match m) =>
            'First-time self-signed TLS certificate detected (code ${m[1]}). Paste the full 64-char SHA-256 fingerprint to trust.',
      ),
      (
        RegExp(r'^读取服务器 TLS 证书信息失败：(.+)$'),
        (Match m) => 'Failed to read server TLS certificate: ${m[1]}',
      ),
      (
        RegExp(r'^服务器 TLS 证书指纹与已信任记录不一致，已中断连接以保护账号安全（([^）]+)）$'),
        (Match m) =>
            'Server TLS fingerprint mismatch. Connection blocked for security (${m[1]}).',
      ),
      (
        RegExp(r'^无法连接服务器，请检查地址或网络后重试：(.+)$'),
        (Match m) => 'Unable to reach server. Check URL or network: ${m[1]}',
      ),
      (
        RegExp(r'^加载可注册角色列表失败:\s*(.+)$'),
        (Match m) => 'Failed to load account roles: ${m[1]}',
      ),
      (
        RegExp(r'^图形验证码刷新触发限流，请等待\s*(\d+)\s*秒后重试$'),
        (Match m) => 'Captcha rate limit reached. Retry in ${m[1]}s.',
      ),
      (
        RegExp(r'^获取图形验证码失败:\s*(.+)$'),
        (Match m) => 'Failed to load captcha: ${m[1]}',
      ),
      (RegExp(r'^登录未成功：(.+)$'), (Match m) => 'Sign-in failed: ${m[1]}'),
      (
        RegExp(r'^用户名 "([^"]+)" 已被注册占用$'),
        (Match m) => 'Username "${m[1]}" is already taken.',
      ),
      (
        RegExp(r'^注册请求失败:\s*(.+)$'),
        (Match m) => 'Registration failed: ${m[1]}',
      ),
      (
        RegExp(r'^账号 "([^"]+)" 注册成功！请输入新刷新的图形验证码完成登录$'),
        (Match m) =>
            'Account "${m[1]}" created! Enter the refreshed captcha to sign in.',
      ),
      (
        RegExp(r'^账号已注册成功，但自动登录未完成，请携带账号返回登录页 \((.+)\)$'),
        (Match m) => 'Account created, please return to Sign In (${m[1]}).',
      ),
      (
        RegExp(r'^已取消默认账本轮询，可使用账号 "([^"]+)" 重新登录$'),
        (Match m) =>
            'Canceled ledger setup polling. You can sign in as "${m[1]}".',
      ),
      (
        RegExp(r'^默认账本准备就绪（([^）]+)）$'),
        (Match m) => 'Default ledger ready (${m[1]})',
      ),
      (
        RegExp(r'^分组影响预检读取失败：(.+)$'),
        (Match m) => 'Failed to load group impact preview: ${m[1]}',
      ),
      (
        RegExp(r'^已成功导出 (\d+) 笔双币种对账 CSV。$'),
        (Match m) => 'Exported ${m[1]} entries to dual-currency CSV.',
      ),
      (
        RegExp(r'^已导出 (\d+) 笔双币种对账 CSV。$'),
        (Match m) => 'Exported ${m[1]} entries to dual-currency CSV.',
      ),
      (
        RegExp(r'^当前筛选共 (\d+) 笔，已导出可重新导入的 Excel 账单文件。$'),
        (Match m) => 'Exported ${m[1]} entries to re-importable Excel.',
      ),
      (
        RegExp(r'^已下载并导出《账单导入模板\.xlsx》.*$'),
        (Match m) => 'Downloaded standard bill import template (.xlsx).',
      ),
      (
        RegExp(r'^已导出《([^》]+)》（(\d+) 字节），修正标红批注行后可重新选择文件上传。$'),
        (Match m) =>
            'Exported "${m[1]}" (${m[2]} B). Fix highlighted rows and upload again.',
      ),
      (
        RegExp(r'^单据 #(\d+) 已完成人工核对确认.*$'),
        (Match m) => 'Order #${m[1]} reconciliation confirmed.',
      ),
      (
        RegExp(r'^已创建草稿单据 #(\d+)$'),
        (Match m) => 'Created draft order #${m[1]}.',
      ),
      (
        RegExp(r'^空单据 #(\d+) 已删除$'),
        (Match m) => 'Deleted empty order #${m[1]}.',
      ),
      (
        RegExp(r'^「([^」]+)」已原子 \+1 次使用（累计 (\d+) 次，次均 ([^）]+)）$'),
        (Match m) =>
            '"${m[1]}" usage +1 (total ${m[2]} uses, ${m[3]}/use).',
      ),
      (
        RegExp(r'^归物档案「([^」]+)」已(全量保存|创建)$'),
        (Match m) => 'Item "${m[1]}" saved.',
      ),
      (
        RegExp(r'^归物档案 #(\d+) 已删除$'),
        (Match m) => 'Item #${m[1]} deleted.',
      ),
      (
        RegExp(r'^执行周期核对通过（时区 ([^）]+)）$'),
        (Match m) => 'Schedule verified (Timezone ${m[1]}).',
      ),
      (
        RegExp(r'^周期规则「([^」]+)」已(更新保存|新建生效)$'),
        (Match m) => 'Recurring rule "${m[1]}" saved.',
      ),
      (
        RegExp(r'^已启用周期规则「([^」]+)」$'),
        (Match m) => 'Enabled recurring rule "${m[1]}".',
      ),
      (
        RegExp(r'^已停用周期规则「([^」]+)」$'),
        (Match m) => 'Paused recurring rule "${m[1]}".',
      ),
      (
        RegExp(r'^周期规则 #(\d+) 已删除$'),
        (Match m) => 'Recurring rule #${m[1]} deleted.',
      ),
      (
        RegExp(r'^已导出统计报表：(.+)$'),
        (Match m) => 'Exported report: ${m[1]}',
      ),
      (
        RegExp(r'^诊断记录导出完成（共 (\d+) 条）$'),
        (Match m) => 'Exported ${m[1]} diagnostic log lines.',
      ),
      (
        RegExp(r'^登录审计 · (.+)$'),
        (Match m) => 'Login Audit · ${m[1]}',
      ),
      (
        RegExp(r'^业务操作记录 #(\d+)$'),
        (Match m) => 'Operation #${m[1]}',
      ),
      (
        RegExp(r'^二维码识别未完成：(.*)$'),
        (Match m) => 'QR code scan did not complete: ${m[1]}',
      ),
      (
        RegExp(r'^服务器 TLS 证书指纹与配对二维码不一致，已中断连接以保护账号安全（([^）]+)）$'),
        (Match m) =>
            'Server TLS fingerprint does not match QR code. Blocked for security (${m[1]}).',
      ),
    ];
    for (final (RegExp pattern, String Function(Match) builder) in rules) {
      final Match? m = pattern.firstMatch(out.trim());
      if (m != null) {
        return builder(m);
      }
    }
    const List<(String, String)> fragments = <(String, String)>[
      ('物品管理 · 记录使用 +1 次', 'Items · Usage +1'),
      ('物品管理 · 添加物品', 'Items · Add Item'),
      ('物品管理 · ', 'Items · '),
      ('周期自动记账 · ', 'Recurring · '),
      ('报销与借贷 · ', 'Claims & Loans · '),
      ('账单流水 · 批量导入账单', 'Ledger · Batch Import'),
      ('账单流水 · 记一笔账单', 'Ledger · Add Entry'),
      ('账单流水 · ', 'Ledger · '),
      ('资金账户 · 校准账户余额', 'Accounts · Adjust Balance'),
      ('资金账户 · ', 'Accounts · '),
      ('财务分组 · ', 'Groups · '),
      ('账本管理 · ', 'Ledgers · '),
      ('分类管理 · ', 'Categories · '),
      ('标签管理 · ', 'Tags · '),
      ('交易对象 · ', 'Payees · '),
      ('全球汇率 · ', 'Currencies · '),
      ('个人资料 · 注销账号', 'Profile · Delete Account'),
      ('个人资料 · 更新个人资料', 'Profile · Update Profile'),
      ('不支持在记账台编辑', 'cannot be edited in Quick Record'),
      ('不支持复制同款', 'cannot be duplicated'),
      ('新增/提交', 'Create '),
      ('同步刷新', 'Sync '),
      ('批量导入', 'Batch Import '),
      ('导出数据', 'Export '),
      ('删除', 'Delete '),
      ('修改', 'Edit '),
      ('更新', 'Update '),
      ('查询', 'Query '),
      ('物品', 'Item'),
      ('规则', 'Rule'),
      ('汇率', 'Rate'),
      ('对象', 'Payee'),
      ('异常', 'Abnormal'),
      ('当前尚未连接服务器，请先完成登录连接', 'Not connected to server. Please sign in first.'),
      ('当前尚未连接服务器', 'Not connected to server'),
      ('请先选择有效的当前账本', 'Please select a valid active ledger first'),
      ('未找到要编辑的账单记录', 'Bill record to edit was not found'),
      ('网络未连接或请求超时', 'Network disconnected or request timed out'),
      ('网络连接异常', 'Network connection error'),
      ('请求失败', 'Request failed'),
      ('加载失败', 'Failed to load'),
      ('保存失败', 'Failed to save'),
      ('操作失败', 'Operation failed'),
      ('操作成功', 'Completed'),
      ('已保存', 'Saved'),
      ('已更新', 'Updated'),
      ('已删除', 'Deleted'),
      ('已恢复', 'Restored'),
      ('权限不足', 'Insufficient permissions'),
      ('无权限', 'Permission denied'),
      ('系统管理员', 'System Admin'),
      ('分组管理员', 'Group Admin'),
      ('普通成员', 'Member'),
      ('访客', 'Viewer'),
      ('待确认', 'Unconfirmed'),
      ('已确认', 'Confirmed'),
      ('计入统计', 'Included'),
      ('不计入统计', 'Excluded'),
      ('内部转账', 'Transfer'),
      ('日常支出', 'Expense'),
      ('日常收入', 'Income'),
      ('报销垫付', 'Claim Advance'),
      ('报销到账', 'Claim Payout'),
      ('借出款项', 'Loan Out'),
      ('收回借款', 'Loan Repayment In'),
      ('借入款项', 'Borrow In'),
      ('归还借款', 'Debt Repayment Out'),
      ('原选账户', 'Selected account '),
      ('已停用', ' is disabled'),
      ('移入回收站', ' moved to Trash'),
      ('请手动改选其他账户', ' please choose another account'),
      ('请重新选择', ' please reselect'),
      ('不一致', ' mismatch'),
      ('单据', 'Order '),
      ('账户', 'Account '),
      ('分类', 'Category '),
      ('账本', 'Ledger '),
      ('分组', 'Group '),
      ('流水', 'entry'),
      ('金额', 'amount '),
      ('备注', 'note '),
      ('附件', 'attachment '),
      ('失败', ' failed'),
      ('成功', ' succeeded'),
      ('：', ': '),
      ('（', ' ('),
      ('）', ')'),
      ('「', '"'),
      ('」', '"'),
      ('，', ', '),
      ('。', '.'),
      ('、', ', '),
    ];
    for (final (String k, String v) in fragments) {
      out = out.replaceAll(k, v);
    }
    if (RegExp(r'[\u4e00-\u9fff]').hasMatch(out)) {
      out = out
          .replaceAll(RegExp(r'[\u4e00-\u9fff]+'), ' ')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
      if (out.isEmpty) {
        return 'Notice';
      }
    }
    return out;
  }

  String get appTitle => t('l10n.app_title');

  String get shellStageHeadline => t('l10n.shell_stage_headline');

  String get privateNodeConnection => t('l10n.private_node_connection');

  String get defaultGroupPlaceholder => t('l10n.default_group_placeholder');

  String get loadingGroupPlaceholder => t('l10n.loading_group_placeholder');

  String get parentingDedicatedBook => t('l10n.parenting_dedicated_book');

  String get loadingBookPlaceholder => t('l10n.loading_book_placeholder');

  String get discardCopyAndCreateNew => t('l10n.discard_copy_and_create_new');

  String get navDashboard => t('l10n.nav_dashboard');

  String get navBills => t('l10n.nav_bills');

  String get navAssets => t('l10n.nav_assets');

  String get navInsights => t('l10n.nav_insights');

  String get quickAddTodayWorkbench => t('l10n.quick_add_today_workbench');

  String get authenticatedHttpsBadge => t('l10n.authenticated_https_badge');
}

/// `BuildContext` 零空指针多语言扩展：
/// - 显式挂载 `AppLocalizations.delegate` 时，完整读取当前激活 `Locale`（支持任意编译期或运行时注册的 JSON 语言包）；
/// - 孤立组件单测（未注册 `AppLocalizations.delegate`）若显式设置 `Localizations(locale: Locale('en'))`（`countryCode` 为空而非测试框架默认宿主 `en_US`），同样识别为 `'en'`；
/// - 其余默认 `zh` 或裸 `MaterialApp(home: ...)` 单测宿主 `en_US` 一律安全回落至基准语言 `zh_CN`。
extension FortuneLocalizationContextX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);

  bool get isEn {
    final AppLocalizations? instance =
        Localizations.of<AppLocalizations>(this, AppLocalizations);
    if (instance != null) {
      return instance.isEn;
    }
    final Locale? ambient = Localizations.maybeLocaleOf(this);
    if (ambient != null &&
        ambient.languageCode.toLowerCase() == 'en' &&
        (ambient.countryCode ?? '').isEmpty) {
      return true;
    }
    return false;
  }

  String get localeTag {
    final AppLocalizations? instance =
        Localizations.of<AppLocalizations>(this, AppLocalizations);
    if (instance != null) {
      return instance.localeTag;
    }
    final Locale? ambient = Localizations.maybeLocaleOf(this);
    if (ambient != null) {
      final String lang = ambient.languageCode.toLowerCase();
      final String country = (ambient.countryCode ?? '').trim().toUpperCase();
      if (lang == 'en' && country.isEmpty) {
        return 'en_US';
      }
      if (lang != 'en' && lang != 'zh') {
        return country.isEmpty ? lang : '${lang}_$country';
      }
      if (lang == 'zh' && country.isNotEmpty && country != 'CN') {
        return '${lang}_$country';
      }
    }
    return 'zh_CN';
  }

  String get languageCode {
    final AppLocalizations? instance =
        Localizations.of<AppLocalizations>(this, AppLocalizations);
    if (instance != null) {
      return instance.languageCode;
    }
    final Locale? ambient = Localizations.maybeLocaleOf(this);
    if (ambient != null) {
      final String lang = ambient.languageCode.toLowerCase();
      final String country = (ambient.countryCode ?? '').trim().toUpperCase();
      if (lang == 'en' && country.isEmpty) {
        return 'en';
      }
      if (lang != 'en' && lang != 'zh') {
        return lang;
      }
      if (lang == 'zh' && country.isNotEmpty && country != 'CN') {
        return '${lang}_$country';
      }
    }
    return 'zh';
  }

  String t(
    String key, [
    Map<String, Object?> params = const <String, Object?>{},
  ]) =>
      CompiledLocaleCatalog.t(localeTag, key, params);

  String trMsg(String raw) =>
      AppLocalizations.translateDynamicMessage(raw, localeTag);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => CompiledLocaleCatalog
      .supportedLanguageCodes
      .contains(locale.languageCode.toLowerCase());

  @override
  Future<AppLocalizations> load(Locale locale) =>
      SynchronousFuture<AppLocalizations>(AppLocalizations(locale));

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}
