import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// 受 Git 版本控制跟踪的强类型中英双语本地化委托（彻底废除对 `.gitignore` 忽略目录 `lib/generated/` 的依赖）。
///
/// 【工程约束 / 防误报】
/// 1. `UI-P6A` 起，冷启动未显式锁定英文偏好时统一默认锚定 `Locale('zh', 'CN')`，
///    终结宿主系统 `en_US` 导致外壳导航栏英文与内部业务卡片中文同屏撕裂；显式传入 `Locale('en')` 时正常渲染完整英文。
/// 2. `UI-P7B` 提供零空指针风险上下文扩展 `context.tr(zh, en)` 与纯函数 `FbL10n.tr(languageCode, zh, en)`：
///    当处于默认 `zh` 或孤立单测未包裹 `AppLocalizations.delegate` 时，100% 原样返回既有中文字符串 `zh`，
///    保障存量 30 套中文门禁测试字节级一致；当挂载 `Locale('en')` 时返回地道 Apple HIG 英文文案。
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

  bool get isEn => locale.languageCode.toLowerCase() == 'en';

  String get languageCode => isEn ? 'en' : 'zh';

  String tr(String zh, String en) => isEn ? en : zh;

  /// 无 `BuildContext` 场景（如格式化器或回调）按语言代码安全选择中英文案。
  static String trByCode(String? languageCode, String zh, String en) {
    final String clean = (languageCode ?? 'zh').trim().toLowerCase();
    return clean.startsWith('en') ? en : zh;
  }

  /// 动态运行时状态 / Toast / 异常消息翻译兜底：
  /// 保持纯 Dart Cubit 状态字段中文原文零改动（100% 兼容存量中文状态断言单测），
  /// 同时在 `Locale('en')` UI 渲染层将任何动态中文提示精准转换为地道英文（零汉字残留）。
  static String translateDynamicMessage(
    String? raw,
    String? languageCode,
  ) {
    final String msg = raw ?? '';
    if (msg.isEmpty) {
      return msg;
    }
    // 全局防 HTML 源码 / DioException 异常类名倾泻兜底防线（双语同时生效）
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
    final String cleanLang = (languageCode ?? 'zh').trim().toLowerCase();
    if (!cleanLang.startsWith('en')) {
      return sanitizedMsg;
    }
    final String msgForEn = sanitizedMsg;
    if (!RegExp(r'[\u4e00-\u9fff]').hasMatch(msgForEn)) {
      return msgForEn;
    }
    const Map<String, String> exactMap = <String, String>{
      '该地址返回的是网页前端而非后端接口，请检查地址或填写接口路径前缀（如 /prod-api）':
          'This URL returned a web page instead of the API service. Check the URL or enter an API path prefix (e.g. /prod-api).',
      '无法连接到服务器，请检查网络连接或确认服务器地址是否正确':
          'Unable to reach the server. Please check your network or verify the server URL.',
      '请输入服务器地址，或连接官方演示站 https://demo.fortuneboot.com':
          'Enter your server URL, or connect to the official demo https://demo.fortuneboot.com',
      '未找到对应的服务器接口，请检查服务器地址或填写接口路径前缀（如 /prod-api）':
          'API endpoint not found. Check the server URL or enter an API path prefix (e.g. /prod-api).',
      '服务器暂时不可用，请稍后重试':
          'Server is temporarily unavailable. Please try again shortly.',
      '服务器返回了不安全的跳转响应，已阻断连接，请确认接口地址是否正确':
          'Unsafe redirect blocked. Please verify the API endpoint URL.',
      '服务器安全证书校验未通过，请核对证书配置':
          'Server TLS certificate verification failed. Check the certificate configuration.',
      '登录状态已过期，请重新登录':
          'Session expired. Please sign in again.',
      '服务器未返回有效的登录加密公钥，请检查服务器配置':
          'Server did not return a valid login public key. Please check server configuration.',
      '全局汇率刷新成功': 'Exchange rates updated',
      '汇率查询请求较频繁，请稍后重试': 'Too many rate requests. Please try again shortly.',
      '60 秒内最多刷新 3 次，请稍候再试': 'Up to 3 manual refreshes per 60s. Please wait.',
      '手动刷新触发 60 秒 3 次限流冷却，请稍候重试': 'Rate limit reached (3 per 60s). Please try again shortly.',
      '在线汇率服务暂时不可用': 'Online exchange rate service is temporarily unavailable.',
      '在线汇率服务暂不可达，已为您保留最近一次汇率数据': 'Exchange rate service unreachable. Showing last synced rates.',
      '在线汇率数据源暂时无法访问，当前展示最近一次同步的参考汇率，可稍后重试': 'Exchange rate source unavailable. Showing last synced reference rates.',
      '权限受限：手动刷新全局汇率仅限系统管理员 (*:*:*) 执行，分组管理员无法触发': 'Permission denied: Manual global rate sync requires System Admin (*:*:*).',
      '权限受限：需系统管理员 (*:*:*) 权限': 'Permission denied: System Admin (*:*:*) required.',
      '已切换为 HTTPS 安全地址（8443 端口），请点击连接测试并核验证书指纹': 'Switched to HTTPS (port 8443). Tap Connect to verify certificate fingerprint.',
      '证书指纹核对通过并已保存信任，正在检测服务器环境…': 'Fingerprint verified and trusted. Probing server environment…',
      'HTTPS 安全加密地址校验通过': 'HTTPS secure endpoint verified',
      '为保障财务数据安全，已阻止不安全的明文 HTTP 连接': 'Unencrypted HTTP blocked to protect financial data.',
      '请先完成服务器连接检测': 'Please connect and verify the server first.',
      '请先发起一次服务器连接，获取待核对的证书信息': 'Please connect to the server first to retrieve its certificate.',
      '请先连接服务器后再登录': 'Please connect to the server before signing in.',
      '用户名与登录密码不能为空白': 'Username and password cannot be empty.',
      '请输入图形验证码': 'Please enter the captcha code.',
      '请输入注册用户名': 'Please enter a username.',
      '请输入用户昵称': 'Please enter a display name.',
      '用户昵称长度不能超过 32 个字符': 'Display name cannot exceed 32 characters.',
      '请选择注册角色': 'Please select an account role.',
      '登录密码长度必须为 6~50 位': 'Password must be 6–50 characters.',
      '两次输入的密码不一致': 'Passwords do not match.',
      '手机号码长度不能超过 18 位': 'Phone number cannot exceed 18 digits.',
      '电子邮箱长度不能超过 128 个字符': 'Email cannot exceed 128 characters.',
      '电子邮箱格式不正确': 'Invalid email format.',
      '请先连接服务器后再注册': 'Please connect to the server before registering.',
      '当前服务器未开放自助注册，请联系管理员开通账号': 'Self-registration is disabled on this server. Please contact your administrator.',
      '默认账本仍在准备中，您可以点击重新检查，或直接返回登录页登录': 'Default ledger is still initializing. You can check again or return to Sign In.',
      '已安全退出登录，本机应用锁设置已保留': 'Signed out safely. Local App Lock settings were preserved.',
      '个人资料已保存并更新': 'Profile saved and updated.',
      '个人资料已保存': 'Profile saved.',
      '当前设备暂不支持选择图片文件': 'Image selection is not supported on this device.',
      '个人头像已更新': 'Avatar updated.',
      '登录密码修改成功，请使用新密码重新登录': 'Password updated. Please sign in again with your new password.',
      '系统管理员账号不支持自助注销': 'Built-in administrator accounts cannot be self-deleted.',
      '请输入当前登录密码后再确认注销': 'Please enter your current password to confirm account deletion.',
      '账号已永久注销，本机登录信息与本地草稿已清理完毕': 'Account permanently deleted. Local credentials and drafts cleared.',
      '账号已安全注销，本机应用锁设置已保留': 'Account deleted safely. Local App Lock settings were preserved.',
      '请检查网络连接后重试': 'Please check your network connection and try again.',
      '请重试': 'Please try again.',
      '等待重连校验或两步人工核对': 'Awaiting reconnection check or manual verification',
      '未分类': 'Uncategorized',
      '多分类拆分': 'Split Categories',
      '余额调整': 'Balance Adjustment',
      '未指定': 'Unspecified',
      '当前移动设备': 'Current Mobile Device',
      '登录成功': 'Signed In',
      '登录失败': 'Sign-In Failed',
      '成功': 'Success',
      '失败': 'Failed',
      '无': 'None',
      '未记录': 'Not recorded',
      '活期账户': 'Checking & Cash',
      '信用账户': 'Credit Cards',
      '资产账户': 'Asset Accounts',
      '贷款账户': 'Loans',
      '当前尚未连接受认证账本节点，无法下载标准模板': 'Not connected to an authenticated ledger server. Cannot download template.',
      '当前环境未挂载文档导出分享端口': 'Document export is not available in this environment.',
      '当前尚未连接受认证账本节点，无法导出可回导 Excel 子集': 'Not connected to an authenticated ledger server. Cannot export Excel subset.',
      '当前尚未连接受认证账本节点，无法导出对账 CSV': 'Not connected to an authenticated ledger server. Cannot export CSV.',
      '当前筛选条件下暂无可导出的账单流水。': 'No matching bill entries to export under current filters.',
      '当前筛选范围内暂无可导出的流水记录。': 'No bill entries to export in the selected range.',
      '当前访客只读角色无权执行批量导入写入操作': 'Read-only viewers cannot batch import bills.',
      '当前环境未挂载系统文件选择器端口': 'System file picker is not available in this environment.',
      '当前访客只读角色无权上传导入账单工作簿': 'Read-only viewers cannot upload import workbooks.',
      '请先选择 .xls 或 .xlsx 格式 Excel 工作簿文件': 'Please select an .xls or .xlsx Excel workbook first.',
      '当前尚未连接受认证账本节点，无法执行批量导入': 'Not connected to an authenticated ledger server. Cannot run batch import.',
      '账本数据已更新，已同步最新列表': 'Ledger updated with the latest entries.',
      '请先勾选确认已核对流水列表且未入账': 'Please check the box confirming you verified the list and the entry was not recorded.',
      '当前访客只读角色无权删除账单流水': 'Read-only viewers cannot delete bill entries.',
      '当前访客只读角色无权修改流水确认状态': 'Read-only viewers cannot change confirmation status.',
      '当前访客只读角色无权修改流水计入统计状态': 'Read-only viewers cannot change stats inclusion.',
      '当前尚未连接受认证账本节点，无法拉取对账数据': 'Not connected to an authenticated ledger server. Cannot fetch reconciliation data.',
      '当前宿主尚未配置文档导出分享端口': 'Document export port is not configured on this host.',
      '导出对账 CSV 落盘失败，请重试': 'Failed to save reconciliation CSV. Please try again.',
      '余额调整流水不支持切换确认状态': 'Balance adjustments cannot change confirmation status.',
      '余额调整流水不支持切换统计口径': 'Balance adjustments cannot change stats inclusion.',
      '票据附件加载失败，请检查网络后重试': 'Failed to load receipt attachments. Check network and retry.',
      '正在加载原有附件，请稍候再保存修改': 'Loading existing attachments. Please wait before saving.',
      '原有票据附件尚未加载成功，请点击重试后再保存，以免丢失原有附件': 'Existing attachments failed to load. Please retry before saving to avoid losing receipts.',
      '单据核对 CSV 报告已导出': 'Order reconciliation CSV exported.',
      '单据核对 CSV 报告已成功导出': 'Order reconciliation CSV exported.',
      '导出核对 CSV 已取消': 'Reconciliation CSV export canceled.',
      '单据已创建（草稿）': 'Draft order created.',
      '单据元数据已更新': 'Order details updated.',
      '单据信息已保存': 'Order saved.',
      '空单据已删除': 'Empty order deleted.',
      '单据核对已确认，只读保护已解除': 'Reconciliation confirmed. Read-only lock lifted.',
      '远端单据已完成核对解锁，无需重复确认': 'Order is already verified and unlocked.',
      '分录已恢复计入统计': 'Entry included in stats.',
      '分录已设为不计入统计': 'Entry excluded from stats.',
      '已设为计入收支统计': 'Included in income/expense stats.',
      '已设为不计入收支统计': 'Excluded from income/expense stats.',
      '访客只读角色禁止执行归物 +1 次使用操作': 'Read-only viewers cannot increment item usage.',
      '访客只读角色禁止添加物品': 'Read-only viewers cannot add items.',
      '访客只读角色禁止新增或修改归物档案': 'Read-only viewers cannot create or edit items.',
      '访客只读角色禁止删除归物档案': 'Read-only viewers cannot delete items.',
      '访客只读角色禁止新建周期记账规则': 'Read-only viewers cannot create recurring rules.',
      '访客只读角色禁止新建或修改周期记账规则': 'Read-only viewers cannot create or edit recurring rules.',
      '访客只读角色禁止启停周期记账规则': 'Read-only viewers cannot toggle recurring rules.',
      '访客只读角色禁止删除周期记账规则': 'Read-only viewers cannot delete recurring rules.',
      '自定义周期规则 · 暂不支持可视化修改': 'Custom Cron Rule · Visual Editing Unavailable',
      '服务器判定该执行周期无效，请调整时间设置': 'Server rejected this schedule. Please adjust the timing.',
      '请先选定有效账本后再导出统计报表': 'Please select an active ledger before exporting reports.',
      '统计报表导出已取消': 'Report export canceled.',
      '当前设备暂不支持直接导出文件': 'Direct file export is not supported on this device.',
      '导出已取消': 'Export canceled.',
      '可回导 Excel 仅导出服务端允许重新导入的流水子集（负收入、负转账、非支/转附加费、关联已停用或重名主数据的流水无法直接回导；如需 100% 全量精准对账，请使用主流水双币种对账 CSV 导出）。':
          'Re-importable Excel exports only entries supported for re-import (negative income/transfers, non-standard fees, or disabled/duplicate dictionary references are excluded; use Dual-Currency CSV for 100% full reconciliation).',
    };
    final String? exact = exactMap[msgForEn.trim()];
    if (exact != null) {
      return exact;
    }
    String out = msgForEn;
    final List<(RegExp, String Function(Match))> rules = <(RegExp, String Function(Match))>[
      (RegExp(r'^服务器版本 \(([^)]+)\) 低于最低要求 1\.8\.1，请联系管理员升级服务器$'), (Match m) => 'Server version (${m[1]}) is older than required 1.8.1. Please upgrade the server.'),
      (RegExp(r'^服务器连接成功（版本 v([^ ]+) · 时区 ([^）]+)）$'), (Match m) => 'Connected to server (v${m[1]} · Timezone ${m[2]})'),
      (RegExp(r'^检测到首次连接的自签 TLS 证书（尾码 ([^）]+)），请核对并粘贴完整 64 位 SHA-256 指纹完成信任绑定$'), (Match m) => 'First-time self-signed TLS certificate detected (code ${m[1]}). Paste the full 64-char SHA-256 fingerprint to trust.'),
      (RegExp(r'^读取服务器 TLS 证书信息失败：(.+)$'), (Match m) => 'Failed to read server TLS certificate: ${m[1]}'),
      (RegExp(r'^服务器 TLS 证书指纹与已信任记录不一致，已中断连接以保护账号安全（([^）]+)）$'), (Match m) => 'Server TLS fingerprint mismatch. Connection blocked for security (${m[1]}).'),
      (RegExp(r'^无法连接服务器，请检查地址或网络后重试：(.+)$'), (Match m) => 'Unable to reach server. Check URL or network: ${m[1]}'),
      (RegExp(r'^加载可注册角色列表失败:\s*(.+)$'), (Match m) => 'Failed to load account roles: ${m[1]}'),
      (RegExp(r'^图形验证码刷新触发限流，请等待\s*(\d+)\s*秒后重试$'), (Match m) => 'Captcha rate limit reached. Retry in ${m[1]}s.'),
      (RegExp(r'^获取图形验证码失败:\s*(.+)$'), (Match m) => 'Failed to load captcha: ${m[1]}'),
      (RegExp(r'^登录未成功：(.+)$'), (Match m) => 'Sign-in failed: ${m[1]}'),
      (RegExp(r'^用户名 "([^"]+)" 已被注册占用$'), (Match m) => 'Username "${m[1]}" is already taken.'),
      (RegExp(r'^注册请求失败:\s*(.+)$'), (Match m) => 'Registration failed: ${m[1]}'),
      (RegExp(r'^账号 "([^"]+)" 注册成功！请输入新刷新的图形验证码完成登录$'), (Match m) => 'Account "${m[1]}" created! Enter the refreshed captcha to sign in.'),
      (RegExp(r'^账号已注册成功，但自动登录未完成，请携带账号返回登录页 \((.+)\)$'), (Match m) => 'Account created, please return to Sign In (${m[1]}).'),
      (RegExp(r'^已取消默认账本轮询，可使用账号 "([^"]+)" 重新登录$'), (Match m) => 'Canceled ledger setup polling. You can sign in as "${m[1]}".'),
      (RegExp(r'^默认账本准备就绪（([^）]+)）$'), (Match m) => 'Default ledger ready (${m[1]})'),
      (RegExp(r'^分组影响预检读取失败：(.+)$'), (Match m) => 'Failed to load group impact preview: ${m[1]}'),
      (RegExp(r'^已成功导出 (\d+) 笔双币种对账 CSV。$'), (Match m) => 'Exported ${m[1]} entries to dual-currency CSV.'),
      (RegExp(r'^已导出 (\d+) 笔双币种对账 CSV。$'), (Match m) => 'Exported ${m[1]} entries to dual-currency CSV.'),
      (RegExp(r'^当前筛选共 (\d+) 笔，已导出可重新导入的 Excel 账单文件。$'), (Match m) => 'Exported ${m[1]} entries to re-importable Excel.'),
      (RegExp(r'^已下载并导出《账单导入模板\.xlsx》.*$'), (Match m) => 'Downloaded standard bill import template (.xlsx).'),
      (RegExp(r'^已导出《([^》]+)》（(\d+) 字节），修正标红批注行后可重新选择文件上传。$'), (Match m) => 'Exported "${m[1]}" (${m[2]} B). Fix highlighted rows and upload again.'),
      (RegExp(r'^单据 #(\d+) 已完成人工核对确认.*$'), (Match m) => 'Order #${m[1]} reconciliation confirmed.'),
      (RegExp(r'^已创建草稿单据 #(\d+)$'), (Match m) => 'Created draft order #${m[1]}.'),
      (RegExp(r'^空单据 #(\d+) 已删除$'), (Match m) => 'Deleted empty order #${m[1]}.'),
      (RegExp(r'^「([^」]+)」已原子 \+1 次使用（累计 (\d+) 次，次均 ([^）]+)）$'), (Match m) => '"${m[1]}" usage +1 (total ${m[2]} uses, ${m[3]}/use).'),
      (RegExp(r'^归物档案「([^」]+)」已(全量保存|创建)$'), (Match m) => 'Item "${m[1]}" saved.'),
      (RegExp(r'^归物档案 #(\d+) 已删除$'), (Match m) => 'Item #${m[1]} deleted.'),
      (RegExp(r'^执行周期核对通过（时区 ([^）]+)）$'), (Match m) => 'Schedule verified (Timezone ${m[1]}).'),
      (RegExp(r'^周期规则「([^」]+)」已(更新保存|新建生效)$'), (Match m) => 'Recurring rule "${m[1]}" saved.'),
      (RegExp(r'^已启用周期规则「([^」]+)」$'), (Match m) => 'Enabled recurring rule "${m[1]}".'),
      (RegExp(r'^已停用周期规则「([^」]+)」$'), (Match m) => 'Paused recurring rule "${m[1]}".'),
      (RegExp(r'^周期规则 #(\d+) 已删除$'), (Match m) => 'Recurring rule #${m[1]} deleted.'),
      (RegExp(r'^已导出统计报表：(.+)$'), (Match m) => 'Exported report: ${m[1]}'),
      (RegExp(r'^诊断记录导出完成（共 (\d+) 条）$'), (Match m) => 'Exported ${m[1]} diagnostic log lines.'),
      (RegExp(r'^登录审计 · (.+)$'), (Match m) => 'Login Audit · ${m[1]}'),
      (RegExp(r'^业务操作记录 #(\d+)$'), (Match m) => 'Operation #${m[1]}'),
    ];
    for (final (RegExp pattern, String Function(Match) builder) in rules) {
      final Match? m = pattern.firstMatch(out.trim());
      if (m != null) {
        return builder(m);
      }
    }
    // Generic phrase replacements for dynamic exception/service messages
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
      out = out.replaceAll(RegExp(r'[\u4e00-\u9fff]+'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
      if (out.isEmpty) {
        return 'Notice';
      }
    }
    return out;
  }

  String get appTitle => isEn ? 'FortuneBoot' : '好记';

  String get shellStageHeadline =>
      isEn ? 'FortuneBoot Personal & Family Ledger' : '好记 · 个人与家庭记账';

  String get privateNodeConnection =>
      isEn ? 'Private Node Connection' : '私有节点连接';

  String get defaultGroupPlaceholder => isEn ? 'Default Group' : '默认分组';

  String get loadingGroupPlaceholder =>
      isEn ? 'Loading Group' : '正在加载分组';

  String get parentingDedicatedBook => isEn ? 'Default Ledger' : '默认账本';

  String get loadingBookPlaceholder =>
      isEn ? 'Loading Ledger' : '正在加载账本';

  String get discardCopyAndCreateNew =>
      isEn ? 'Discard Copy & New' : '放弃复制并新建';

  String get navDashboard => isEn ? 'Overview' : '总览';

  String get navBills => isEn ? 'Ledger' : '流水';

  String get navAssets => isEn ? 'Assets' : '资产';

  String get navInsights => isEn ? 'Insights' : '洞察';

  String get quickAddTodayWorkbench =>
      isEn ? 'Quick Record' : '记一笔';

  String get authenticatedHttpsBadge =>
      isEn ? 'Secure Connection Ready' : '安全连接已就绪';
}

/// `BuildContext` 零空指针双语扩展：
/// - 显式挂载 `AppLocalizations.delegate` 且当前 `locale.languageCode == 'en'` 时返回英文；
/// - 若处于孤立组件单测（未注册 `AppLocalizations.delegate`）但显式设置了 `Localizations(locale: Locale('en'))`（`countryCode` 为空而非测试框架默认宿主 `en_US`），同样识别为英文；
/// - 其余默认 `zh` 或裸 `MaterialApp(home: ...)` 单测宿主 `en_US` 一律安全返回既有 `zh` 字符串！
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

  String get languageCode => isEn ? 'en' : 'zh';

  String tr(String zh, String en) => isEn ? en : zh;

  String trMsg(String raw) =>
      AppLocalizations.translateDynamicMessage(raw, languageCode);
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
