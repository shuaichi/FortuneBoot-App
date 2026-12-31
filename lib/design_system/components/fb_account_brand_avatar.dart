import 'package:flutter/material.dart';
import 'package:fortuneboot/design_system/components/hig_cupertino_grouped.dart';
import 'package:fortuneboot/design_system/theme/fortune_semantic_theme.dart';
import 'package:fortuneboot/design_system/tokens/registered_hex_whitelist.dart';
import 'package:fortuneboot/l10n/app_localizations.dart';

/// 仓库内置 19 张银行与支付渠道品牌图标元数据（`L4A design_system` 零领域耦合，严格仅引用 `assets/images/banks/*.png` 真实入库资产）。
///
/// 【工程约束 / 防误报】
/// 1. `L4A design_system` 严禁反向 `import` `L3 domain_shared`，因此在此维护纯视觉级 19 家品牌图标双重匹配表；
/// 2. 优先按显式 `icon` 品牌码/路径匹配；当 `icon` 为空或为通用 `mdi:*` 编码时，自动按账户名称关键字与常见银行卡 BIN 前缀识别；
/// 3. 仓库 `assets/images/banks/` 物理存在且已注册于 `pubspec.yaml` 的图标共 19 张（不含中信、平安、浦发、兴业、广发、华夏、北京/上海银行、云闪付等未入库 PNG）：
///    未命中任何内置 PNG 或测试环境 Asset 解码失败时，100% 经 `errorBuilder` 无缝回退至圆角超椭圆彩底矢量图标徽章，绝不抛异常或渲染破损占位框。
@immutable
class FbBuiltInBankBrandSpec {
  const FbBuiltInBankBrandSpec({
    required this.key,
    required this.labelZh,
    required this.labelEn,
    required this.nameKeywords,
    this.binPrefixes = const <String>[],
  });

  final String key;
  final String labelZh;
  final String labelEn;
  final List<String> nameKeywords;
  final List<String> binPrefixes;

  String get assetPath => 'assets/images/banks/$key.png';
}

/// 统一资金账户品牌头像组件（`UI-P7A` 规格 3：记账台、账户选择面板、流水详情、余额校准、账本默认账户与账户中心全触点共用）。
class FbAccountBrandAvatar extends StatelessWidget {
  const FbAccountBrandAvatar({
    super.key,
    this.icon,
    this.accountName = '',
    this.cardNo,
    this.accountTypeCode,
    this.dimension = 28.0,
    this.squircleRadius = 7.5,
    this.fallbackIcon,
    this.fallbackTone,
    this.fallbackCustomCard,
  });

  /// 服务端存储的账户 `icon` 字段（如 `'icbc'`、`'cmb.png'`、`'assets/images/banks/wechat.png'` 或 `'mdi:wallet'`）。
  final String? icon;

  /// 账户展示名称（用于 `icon` 为空或通用编码时的智能关键字匹配，如 `'招商银行工资卡'`、`'微信零钱'`）。
  final String accountName;

  /// 可选银行卡号（用于 BIN 号辅助识别）。
  final String? cardNo;

  /// 可选账户类型编码（`1 活期 / 2 信用 / 3 资产 / 4 贷款`），决定未命中品牌时的兜底矢量图标与语义色。
  final int? accountTypeCode;

  final double dimension;
  final double squircleRadius;
  final IconData? fallbackIcon;
  final HigBadgeTone? fallbackTone;
  final SemanticColorCard? fallbackCustomCard;

  /// 仓库 `assets/images/banks/*.png` 全量 19 张真实内置品牌资产规格表。
  /// 注意顺序：`余额宝`、`花呗`、`芝麻` 置于通用支付词之前，确保「支付宝余额宝」优先命中更精确的 `yuebao.png`。
  static const List<FbBuiltInBankBrandSpec> builtIn19Brands =
      <FbBuiltInBankBrandSpec>[
    FbBuiltInBankBrandSpec(
      key: 'yuebao',
      labelZh: '余额宝',
      labelEn: "Yu'e Bao",
      nameKeywords: <String>['余额宝', 'YUEBAO'],
    ),
    FbBuiltInBankBrandSpec(
      key: 'huabei',
      labelZh: '蚂蚁花呗',
      labelEn: 'Ant Credit Pay',
      nameKeywords: <String>['花呗', '借呗', 'HUABEI', 'ANT CREDIT'],
    ),
    FbBuiltInBankBrandSpec(
      key: 'zhima',
      labelZh: '芝麻信用',
      labelEn: 'Zhima Credit',
      nameKeywords: <String>['芝麻信用', '芝麻分', '芝麻', 'ZHIMA'],
    ),
    FbBuiltInBankBrandSpec(
      key: 'alipay',
      labelZh: '支付宝',
      labelEn: 'Alipay',
      nameKeywords: <String>['支付宝', 'ALIPAY'],
    ),
    FbBuiltInBankBrandSpec(
      key: 'wechat',
      labelZh: '微信支付',
      labelEn: 'WeChat Pay',
      nameKeywords: <String>['微信支付', '微信零钱', '零钱通', '微信', '零钱', 'WECHAT', 'WEIXIN'],
    ),
    FbBuiltInBankBrandSpec(
      key: 'icbc',
      labelZh: '中国工商银行',
      labelEn: 'ICBC',
      nameKeywords: <String>['工商银行', '工行', 'ICBC'],
      binPrefixes: <String>['622202', '622208', '621226', '620200', '955880'],
    ),
    FbBuiltInBankBrandSpec(
      key: 'abc',
      labelZh: '中国农业银行',
      labelEn: 'Agricultural Bank of China',
      nameKeywords: <String>['农业银行', '农行', 'ABC'],
      binPrefixes: <String>['622848', '622845', '621336'],
    ),
    FbBuiltInBankBrandSpec(
      key: 'ccb',
      labelZh: '中国建设银行',
      labelEn: 'China Construction Bank',
      nameKeywords: <String>['建设银行', '建行', 'CCB'],
      binPrefixes: <String>['621700', '622700', '436742', '621284'],
    ),
    FbBuiltInBankBrandSpec(
      key: 'cmb',
      labelZh: '招商银行',
      labelEn: 'China Merchants Bank',
      nameKeywords: <String>['招商银行', '招行', '掌上生活', 'CMB'],
      binPrefixes: <String>['622588', '621483', '622609', '439225'],
    ),
    FbBuiltInBankBrandSpec(
      key: 'bocom',
      labelZh: '交通银行',
      labelEn: 'Bank of Communications',
      nameKeywords: <String>['交通银行', '交行', '买单吧', 'BOCOM', 'COMM'],
      binPrefixes: <String>['622260', '622262', '458123'],
    ),
    FbBuiltInBankBrandSpec(
      key: 'psbc',
      labelZh: '中国邮政储蓄银行',
      labelEn: 'Postal Savings Bank of China',
      nameKeywords: <String>['邮政储蓄', '邮储银行', '邮政银行', '邮储', 'PSBC'],
      binPrefixes: <String>['622188', '621799', '622150'],
    ),
    FbBuiltInBankBrandSpec(
      key: 'ceb',
      labelZh: '中国光大银行',
      labelEn: 'China Everbright Bank',
      nameKeywords: <String>['光大银行', '光大', 'CEB'],
      binPrefixes: <String>['622660', '622662', '622666'],
    ),
    FbBuiltInBankBrandSpec(
      key: 'adbc',
      labelZh: '中国农业发展银行',
      labelEn: 'Agricultural Development Bank of China',
      nameKeywords: <String>['农业发展银行', '农发行', 'ADBC'],
    ),
    FbBuiltInBankBrandSpec(
      key: 'cdb',
      labelZh: '国家开发银行',
      labelEn: 'China Development Bank',
      nameKeywords: <String>['国家开发银行', '国开行', 'CDB'],
    ),
    FbBuiltInBankBrandSpec(
      key: 'eximbank',
      labelZh: '中国进出口银行',
      labelEn: 'Export-Import Bank of China',
      nameKeywords: <String>['进出口银行', '口行', 'EXIMBANK', 'EXIM'],
    ),
    FbBuiltInBankBrandSpec(
      key: 'pbc',
      labelZh: '中国人民银行',
      labelEn: "People's Bank of China",
      nameKeywords: <String>['中国人民银行', '人民银行', '央行', 'PBC', 'PBOC'],
    ),
    FbBuiltInBankBrandSpec(
      key: 'mybank',
      labelZh: '网商银行',
      labelEn: 'MYbank',
      nameKeywords: <String>['网商银行', '余利宝', '网商', 'MYBANK'],
    ),
    FbBuiltInBankBrandSpec(
      key: 'lyb',
      labelZh: '辽阳银行',
      labelEn: 'Bank of Liaoyang',
      nameKeywords: <String>['辽阳银行', '辽阳', 'LYB'],
    ),
    // 注意：'中国银行'/'中行'/'BOC' 置于 '中国人民银行'/'中国工商银行'/'中国农业银行'/'中国建设银行'/'交通银行(BOCOM)' 之后，防止短码 BOC 误伤 BOCOM。
    FbBuiltInBankBrandSpec(
      key: 'boc',
      labelZh: '中国银行',
      labelEn: 'Bank of China',
      nameKeywords: <String>['中国银行', '中行', '中银', 'BOC'],
      binPrefixes: <String>['621661', '621660', '456351', '601382'],
    ),
  ];

  static final Map<String, FbBuiltInBankBrandSpec> _byKey =
      <String, FbBuiltInBankBrandSpec>{
    for (final FbBuiltInBankBrandSpec b in builtIn19Brands) b.key: b,
  };

  /// 双重智能解析：
  /// 1. 优先解析显式 `icon`（兼容 `'cmb'`、`'cmb.png'`、`'bank:cmb'`、`'assets/images/banks/cmb.png'`）；
  /// 2. 若 `icon` 为空或非内置 19 张品牌码，再按 `accountName` 关键字与 `cardNo` BIN 前缀自动识别；
  /// 3. 均未命中时返回 `null`（由组件优雅回退圆角彩底矢量图标）。
  static FbBuiltInBankBrandSpec? resolveBrand({
    String? icon,
    String accountName = '',
    String? cardNo,
  }) {
    final String rawIcon = (icon ?? '').trim().toLowerCase();
    if (rawIcon.isNotEmpty) {
      String candidate = rawIcon;
      final int slashIdx = candidate.lastIndexOf('/');
      if (slashIdx >= 0 && slashIdx < candidate.length - 1) {
        candidate = candidate.substring(slashIdx + 1);
      }
      if (candidate.startsWith('bank:')) {
        candidate = candidate.substring(5);
      }
      if (candidate.endsWith('.png')) {
        candidate = candidate.substring(0, candidate.length - 4);
      }
      final FbBuiltInBankBrandSpec? directHit = _byKey[candidate];
      if (directHit != null) {
        return directHit;
      }
    }

    final String upperName = accountName.trim().toUpperCase();
    if (upperName.isNotEmpty) {
      for (final FbBuiltInBankBrandSpec spec in builtIn19Brands) {
        for (final String kw in spec.nameKeywords) {
          final String upperKw = kw.toUpperCase();
          if (_isAsciiCodeKeyword(upperKw)) {
            if (_containsStandaloneAsciiToken(upperName, upperKw)) {
              return spec;
            }
          } else if (upperName.contains(upperKw)) {
            return spec;
          }
        }
      }
    }

    final String digitsOnly =
        (cardNo ?? '').replaceAll(RegExp('[^0-9]'), '');
    if (digitsOnly.length >= 6) {
      for (final FbBuiltInBankBrandSpec spec in builtIn19Brands) {
        for (final String prefix in spec.binPrefixes) {
          if (digitsOnly.startsWith(prefix)) {
            return spec;
          }
        }
      }
    }

    return null;
  }

  /// 快捷解析匹配的 `assets/images/banks/<key>.png` 路径；未命中返回 `null`。
  static String? resolveAssetPath({
    String? icon,
    String accountName = '',
    String? cardNo,
  }) {
    return resolveBrand(
      icon: icon,
      accountName: accountName,
      cardNo: cardNo,
    )?.assetPath;
  }

  static bool _isAsciiCodeKeyword(String upperKw) {
    return RegExp(r'^[A-Z0-9 ]+$').hasMatch(upperKw);
  }

  static bool _containsStandaloneAsciiToken(String upperText, String token) {
    int start = 0;
    while (true) {
      final int idx = upperText.indexOf(token, start);
      if (idx < 0) {
        return false;
      }
      final bool leftAscii =
          idx > 0 && _isAsciiLetter(upperText.codeUnitAt(idx - 1));
      final int endIdx = idx + token.length;
      final bool rightAscii = endIdx < upperText.length &&
          _isAsciiLetter(upperText.codeUnitAt(endIdx));
      if (!leftAscii && !rightAscii) {
        return true;
      }
      start = idx + 1;
    }
  }

  static bool _isAsciiLetter(int codeUnit) {
    return (codeUnit >= 0x41 && codeUnit <= 0x5A) ||
        (codeUnit >= 0x61 && codeUnit <= 0x7A);
  }

  IconData _effectiveFallbackIcon() {
    if (fallbackIcon != null) {
      return fallbackIcon!;
    }
    return switch (accountTypeCode) {
      2 => Icons.credit_card_rounded,
      3 => Icons.savings_rounded,
      4 => Icons.real_estate_agent_rounded,
      5 => Icons.savings_outlined,
      _ => Icons.account_balance_wallet_rounded,
    };
  }

  HigBadgeTone _effectiveFallbackTone() {
    if (fallbackTone != null) {
      return fallbackTone!;
    }
    return switch (accountTypeCode) {
      2 => HigBadgeTone.orderIndigo,
      3 => HigBadgeTone.focusBlue,
      4 => HigBadgeTone.pendingAmber,
      5 => HigBadgeTone.successTeal,
      _ => HigBadgeTone.successTeal,
    };
  }

  Widget _buildVectorFallback() {
    return HigSquircleIconBadge(
      icon: _effectiveFallbackIcon(),
      tone: _effectiveFallbackTone(),
      customCard: fallbackCustomCard,
      dimension: dimension,
      iconSize: (dimension * 0.57).clamp(13.0, 26.0),
      squircleRadius: squircleRadius,
    );
  }

  @override
  Widget build(BuildContext context) {
    final FbBuiltInBankBrandSpec? brand = resolveBrand(
      icon: icon,
      accountName: accountName,
      cardNo: cardNo,
    );
    if (brand == null) {
      return _buildVectorFallback();
    }

    final FortuneSemanticTheme semantic = FortuneSemanticTheme.of(context);
    final bool isDark = semantic.brightness == Brightness.dark;
    final double innerPad = (dimension * 0.13).clamp(2.5, 6.0);

    return SizedBox(
      width: dimension,
      height: dimension,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: isDark
              ? HigColorTokens.cardPrimaryLight
              : semantic.surfaces.subtleRowSurface,
          shape: ContinuousRectangleBorder(
            borderRadius: BorderRadius.circular(squircleRadius * 1.45),
            side: BorderSide(
              color: isDark
                  ? semantic.surfaces.insetSurface
                  : semantic.surfaces.cardDivider,
              width: HigCupertinoMetrics.hairlineThickness,
            ),
          ),
        ),
        child: Padding(
          padding: EdgeInsets.all(innerPad),
          child: Image.asset(
            brand.assetPath,
            key: ValueKey<String>('fb_bank_brand_asset_${brand.key}'),
            fit: BoxFit.contain,
            semanticLabel: context.isEn ? brand.labelEn : brand.labelZh,
            errorBuilder: (
              BuildContext context,
              Object error,
              StackTrace? stackTrace,
            ) {
              return Center(
                child: Icon(
                  _effectiveFallbackIcon(),
                  size: (dimension * 0.55).clamp(12.0, 24.0),
                  color: semantic.focusBlue.foreground,
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
