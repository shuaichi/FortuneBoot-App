import 'dart:convert';
import 'dart:io';

/// 零依赖纯 Dart 同步多语言词典编译器。
///
/// 扫描 `lib/l10n/locales/*.json`，校验所有语言包与基准包 `zh_CN.json` 的键集合对称一致性、
/// 键名字典序规范及零未转义 Dart `$var` 插值残留，并生成零 `package:flutter` 导入的
/// `L4B` 同步常量注册表 `lib/core/l10n/compiled_locale_catalog.g.dart`。
///
/// 运行方式：
///   `dart run tool/compile_l10n.dart`
void main(List<String> args) {
  final Directory repoRoot = args.isNotEmpty
      ? Directory(args.first)
      : Directory('${Directory.current.path}/lib/l10n/locales').existsSync()
          ? Directory.current
          : File.fromUri(Platform.script).parent.parent;
  final Directory localesDir = Directory('${repoRoot.path}/lib/l10n/locales');
  if (!localesDir.existsSync()) {
    stderr.writeln('Error: locales directory not found at ${localesDir.path}');
    exitCode = 1;
    return;
  }

  final List<File> jsonFiles = localesDir
      .listSync()
      .whereType<File>()
      .where((File f) => f.path.endsWith('.json'))
      .toList()
    ..sort((File a, File b) => a.path.compareTo(b.path));

  if (jsonFiles.isEmpty) {
    stderr.writeln('Error: no *.json locale files found in ${localesDir.path}');
    exitCode = 1;
    return;
  }

  final RegExp rawDartVarPattern = RegExp(r'\$[a-zA-Z_{]');
  final Map<String, Map<String, String>> parsedByTag =
      <String, Map<String, String>>{};
  final List<_LocaleMeta> metas = <_LocaleMeta>[];

  for (final File file in jsonFiles) {
    final String raw = file.readAsStringSync();
    final Object? decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      stderr.writeln('Error: ${file.path} root must be a JSON object.');
      exitCode = 1;
      return;
    }
    final Map<String, String> flat = <String, String>{};
    for (final MapEntry<String, dynamic> entry in decoded.entries) {
      if (entry.value is! String) {
        stderr.writeln(
          'Error: ${file.path} key "${entry.key}" must have a String value.',
        );
        exitCode = 1;
        return;
      }
      final String val = entry.value as String;
      if (rawDartVarPattern.hasMatch(val)) {
        stderr.writeln(
          'Error: ${file.path} key "${entry.key}" contains unescaped Dart '
          'interpolation syntax in "$val". Use {paramName} instead.',
        );
        exitCode = 1;
        return;
      }
      flat[entry.key] = val;
    }

    final String localeTag =
        (flat['_meta.locale'] ?? _basenameWithoutExt(file.path)).trim();
    final String languageCode =
        (flat['_meta.languageCode'] ?? localeTag.split('_').first).trim();
    final String nativeName =
        (flat['_meta.nativeName'] ?? localeTag).trim();
    final String? countryCode = localeTag.contains('_')
        ? localeTag.split('_').sublist(1).join('_')
        : null;

    if (localeTag.isEmpty || languageCode.isEmpty || nativeName.isEmpty) {
      stderr.writeln('Error: ${file.path} has empty _meta.* fields.');
      exitCode = 1;
      return;
    }

    parsedByTag[localeTag] = flat;
    metas.add(
      _LocaleMeta(
        localeTag: localeTag,
        languageCode: languageCode,
        countryCode: countryCode,
        nativeName: nativeName,
      ),
    );
  }

  // 保证基准语言 zh_CN 排第一位，en_US 排第二位，其余新增语言按 localeTag 稳定字典序排列
  metas.sort((_LocaleMeta a, _LocaleMeta b) {
    if (a.localeTag == 'zh_CN') return -1;
    if (b.localeTag == 'zh_CN') return 1;
    if (a.localeTag == 'en_US') return -1;
    if (b.localeTag == 'en_US') return 1;
    return a.localeTag.compareTo(b.localeTag);
  });

  final Map<String, String>? baseCatalog = parsedByTag['zh_CN'];
  if (baseCatalog == null) {
    stderr.writeln('Error: baseline locale file zh_CN.json is required.');
    exitCode = 1;
    return;
  }

  // 校验所有语言包与基准包键集合 100% 对称相等
  final Set<String> baseKeys = baseCatalog.keys.toSet();
  for (final _LocaleMeta meta in metas) {
    if (meta.localeTag == 'zh_CN') continue;
    final Set<String> otherKeys = parsedByTag[meta.localeTag]!.keys.toSet();
    final Set<String> missing = baseKeys.difference(otherKeys);
    final Set<String> extra = otherKeys.difference(baseKeys);
    if (missing.isNotEmpty || extra.isNotEmpty) {
      stderr.writeln(
        'Error: key mismatch in ${meta.localeTag}: '
        'missing=${missing.length}, extra=${extra.length}',
      );
      if (missing.isNotEmpty) {
        stderr.writeln('  Missing sample: ${missing.take(5).join(', ')}');
      }
      if (extra.isNotEmpty) {
        stderr.writeln('  Extra sample: ${extra.take(5).join(', ')}');
      }
      exitCode = 1;
      return;
    }
  }

  final List<String> sortedKeys = baseCatalog.keys.toList()..sort();
  final List<String> sortedCurrencyIsos = sortedKeys
      .where((String k) => k.startsWith('currency.name.'))
      .map((String k) => k.substring('currency.name.'.length))
      .toList(growable: false);

  // 生成 L4B 纯 Dart 同步常量注册表（0 package:flutter 导入）
  final StringBuffer sb = StringBuffer()
    ..writeln('// GENERATED CODE - DO NOT EDIT BY HAND.')
    ..writeln('// Generated by: dart run tool/compile_l10n.dart')
    ..writeln('// Source: lib/l10n/locales/*.json')
    ..writeln()
    ..writeln('/// 已注册语言包元信息（纯 Dart L4B 模型，零 Flutter 导入）。')
    ..writeln('class CompiledLocaleMeta {')
    ..writeln('  const CompiledLocaleMeta({')
    ..writeln('    required this.localeTag,')
    ..writeln('    required this.languageCode,')
    ..writeln('    required this.nativeName,')
    ..writeln('    this.countryCode,')
    ..writeln('  });')
    ..writeln()
    ..writeln('  final String localeTag;')
    ..writeln('  final String languageCode;')
    ..writeln('  final String? countryCode;')
    ..writeln('  final String nativeName;')
    ..writeln()
    ..writeln('  /// 持久化与偏好选择器唯一标识码（保持存量 `zh` / `en` 存储键 100% 零漂移，新语言如 `ja_JP` / `zh_TW` 零冲突）。')
    ..writeln('  String get preferenceCode {')
    ..writeln("    if (localeTag == 'zh_CN') return 'zh';")
    ..writeln("    if (localeTag == 'en_US') return 'en';")
    ..writeln("    if (languageCode == 'zh' && countryCode != null && countryCode!.isNotEmpty) {")
    ..writeln('      return localeTag;')
    ..writeln('    }')
    ..writeln('    return languageCode;')
    ..writeln('  }')
    ..writeln('}')
    ..writeln()
    ..writeln('/// 编译期生成的全仓同步 O(1) 多语言词典注册表（位于 L4B core，供 L1~L4A 全层共享）。')
    ..writeln('class CompiledLocaleCatalog {')
    ..writeln('  const CompiledLocaleCatalog._();')
    ..writeln()
    ..writeln("  static const String fallbackLocaleTag = 'zh_CN';")
    ..writeln()
    ..writeln('  static const List<CompiledLocaleMeta> _compiledLocaleMetas =')
    ..writeln('      <CompiledLocaleMeta>[');

  for (final _LocaleMeta meta in metas) {
    sb
      ..writeln('    CompiledLocaleMeta(')
      ..writeln('      localeTag: ${_dartStr(meta.localeTag)},')
      ..writeln('      languageCode: ${_dartStr(meta.languageCode)},')
      ..writeln(
        '      countryCode: ${meta.countryCode == null ? 'null' : _dartStr(meta.countryCode!)},',
      )
      ..writeln('      nativeName: ${_dartStr(meta.nativeName)},')
      ..writeln('    ),');
  }
  sb
    ..writeln('  ];')
    ..writeln()
    ..writeln('  static const List<String> supportedCurrencyIsoCodes = <String>[');
  for (final String iso in sortedCurrencyIsos) {
    sb.writeln('    ${_dartStr(iso)},');
  }
  sb
    ..writeln('  ];')
    ..writeln()
    ..writeln('  static const Map<String, Map<String, String>> _compiledCatalogs =')
    ..writeln('      <String, Map<String, String>>{');

  final Set<String> boundShortCodes = <String>{};
  for (final _LocaleMeta meta in metas) {
    final String mapName = '_locale${_pascal(meta.localeTag)}';
    sb.writeln('    ${_dartStr(meta.localeTag)}: $mapName,');
    if (meta.localeTag != meta.languageCode &&
        boundShortCodes.add(meta.languageCode)) {
      sb.writeln('    ${_dartStr(meta.languageCode)}: $mapName,');
    }
  }
  sb
    ..writeln('  };')
    ..writeln()
    ..writeln('  static final List<CompiledLocaleMeta> _runtimeExtraMetas =')
    ..writeln('      <CompiledLocaleMeta>[];')
    ..writeln('  static final Map<String, Map<String, String>> _runtimeExtraCatalogs =')
    ..writeln('      <String, Map<String, String>>{};')
    ..writeln('  static Map<String, Map<String, String>>? _cachedDynamicReverseMaps;')
    ..writeln()
    ..writeln('  /// 已注册的全部语言包元信息列表（编译期 JSON 语言包 + 测试期动态注册语言包）。')
    ..writeln('  static List<CompiledLocaleMeta> get supportedLocaleMetas =>')
    ..writeln('      _runtimeExtraMetas.isEmpty')
    ..writeln('          ? _compiledLocaleMetas')
    ..writeln('          : List<CompiledLocaleMeta>.unmodifiable(<CompiledLocaleMeta>[')
    ..writeln('              ..._compiledLocaleMetas,')
    ..writeln('              ..._runtimeExtraMetas,')
    ..writeln('            ]);')
    ..writeln()
    ..writeln('  static List<String> get supportedLanguageCodes {')
    ..writeln('    final List<String> out = <String>[];')
    ..writeln('    for (final CompiledLocaleMeta m in supportedLocaleMetas) {')
    ..writeln('      if (!out.contains(m.languageCode)) {')
    ..writeln('        out.add(m.languageCode);')
    ..writeln('      }')
    ..writeln('    }')
    ..writeln('    return List<String>.unmodifiable(out);')
    ..writeln('  }')
    ..writeln()
    ..writeln('  static Map<String, Map<String, String>> get catalogs =>')
    ..writeln('      _runtimeExtraCatalogs.isEmpty')
    ..writeln('          ? _compiledCatalogs')
    ..writeln('          : <String, Map<String, String>>{')
    ..writeln('              ..._compiledCatalogs,')
    ..writeln('              ..._runtimeExtraCatalogs,')
    ..writeln('            };')
    ..writeln()
    ..writeln('  /// 专供门禁测试在内存中模拟挂载第 3 语言包（如 `ja_JP`），验证 UI 零代码扩容与即时切换。')
    ..writeln('  static void registerRuntimeLocaleForTesting({')
    ..writeln('    required CompiledLocaleMeta meta,')
    ..writeln('    required Map<String, String> translations,')
    ..writeln('  }) {')
    ..writeln('    _runtimeExtraMetas.removeWhere(')
    ..writeln('      (CompiledLocaleMeta m) => m.localeTag == meta.localeTag,')
    ..writeln('    );')
    ..writeln('    _runtimeExtraMetas.add(meta);')
    ..writeln('    final Map<String, String> merged = <String, String>{')
    ..writeln('      ..._compiledCatalogs[fallbackLocaleTag]!,')
    ..writeln('      ...translations,')
    ..writeln('    };')
    ..writeln('    _runtimeExtraCatalogs[meta.localeTag] = merged;')
    ..writeln('    if (!_compiledCatalogs.containsKey(meta.languageCode)) {')
    ..writeln('      _runtimeExtraCatalogs[meta.languageCode] = merged;')
    ..writeln('    }')
    ..writeln('    _cachedDynamicReverseMaps = null;')
    ..writeln('  }')
    ..writeln()
    ..writeln('  static void resetRuntimeLocalesForTesting() {')
    ..writeln('    _runtimeExtraMetas.clear();')
    ..writeln('    _runtimeExtraCatalogs.clear();')
    ..writeln('    _cachedDynamicReverseMaps = null;')
    ..writeln('  }')
    ..writeln()
    ..writeln('  /// 根据偏好存储码、语言代码或区域标签匹配对应的 [CompiledLocaleMeta]。')
    ..writeln('  static CompiledLocaleMeta? resolveLocaleMeta(String? codeOrTag) {')
    ..writeln("    final String clean = (codeOrTag ?? '').trim().replaceAll('-', '_');")
    ..writeln('    if (clean.isEmpty) return null;')
    ..writeln('    final String lower = clean.toLowerCase();')
    ..writeln('    for (final CompiledLocaleMeta meta in supportedLocaleMetas) {')
    ..writeln('      if (meta.preferenceCode.toLowerCase() == lower ||')
    ..writeln('          meta.localeTag.toLowerCase() == lower) {')
    ..writeln('        return meta;')
    ..writeln('      }')
    ..writeln('    }')
    ..writeln('    for (final CompiledLocaleMeta meta in supportedLocaleMetas) {')
    ..writeln('      if (meta.languageCode.toLowerCase() == lower ||')
    ..writeln("          lower.startsWith('\${meta.languageCode.toLowerCase()}_')) {")
    ..writeln('        return meta;')
    ..writeln('      }')
    ..writeln('    }')
    ..writeln('    return null;')
    ..writeln('  }')
    ..writeln()
    ..writeln('  static Map<String, Map<String, String>> _ensureDynamicReverseMaps() {')
    ..writeln('    final Map<String, Map<String, String>>? cached =')
    ..writeln('        _cachedDynamicReverseMaps;')
    ..writeln('    if (cached != null) return cached;')
    ..writeln('    final Map<String, Map<String, String>> allCatalogs = catalogs;')
    ..writeln('    final Map<String, String> base = allCatalogs[fallbackLocaleTag]!;')
    ..writeln('    final Map<String, Map<String, String>> out =')
    ..writeln('        <String, Map<String, String>>{};')
    ..writeln('    for (final CompiledLocaleMeta meta in supportedLocaleMetas) {')
    ..writeln('      if (meta.localeTag == fallbackLocaleTag) continue;')
    ..writeln('      final Map<String, String>? target = allCatalogs[meta.localeTag];')
    ..writeln('      if (target == null) continue;')
    ..writeln('      final Map<String, String> rev = <String, String>{};')
    ..writeln('      for (final MapEntry<String, String> e in base.entries) {')
    ..writeln("        if (e.key.startsWith('dynamic.')) {")
    ..writeln('          final String? translated = target[e.key];')
    ..writeln('          if (translated != null && translated.isNotEmpty) {')
    ..writeln('            rev[e.value] = translated;')
    ..writeln('          }')
    ..writeln('        }')
    ..writeln('      }')
    ..writeln('      out[meta.localeTag] = rev;')
    ..writeln('      out.putIfAbsent(meta.languageCode, () => rev);')
    ..writeln('    }')
    ..writeln('    _cachedDynamicReverseMaps = out;')
    ..writeln('    return out;')
    ..writeln('  }')
    ..writeln()
    ..writeln('  /// 根据语言代码/区域标签查表翻译，并替换命名占位符 `{param}`。')
    ..writeln('  static String t(')
    ..writeln('    String? languageOrLocale,')
    ..writeln('    String key, [')
    ..writeln('    Map<String, Object?> params = const <String, Object?>{},')
    ..writeln('  ]) {')
    ..writeln('    final Map<String, String> table = resolveTable(languageOrLocale);')
    ..writeln('    String template = table[key] ??')
    ..writeln('        _compiledCatalogs[fallbackLocaleTag]?[key] ??')
    ..writeln('        key;')
    ..writeln('    if (params.isNotEmpty) {')
    ..writeln('      for (final MapEntry<String, Object?> entry in params.entries) {')
    ..writeln('        template = template.replaceAll(')
    ..writeln("          '{\${entry.key}}',")
    ..writeln("          entry.value?.toString() ?? '',")
    ..writeln('        );')
    ..writeln('      }')
    ..writeln('    }')
    ..writeln('    return template;')
    ..writeln('  }')
    ..writeln()
    ..writeln('  static Map<String, String> resolveTable(String? languageOrLocale) {')
    ..writeln("    final String raw = (languageOrLocale ?? '').trim().replaceAll('-', '_');")
    ..writeln('    if (raw.isEmpty) {')
    ..writeln('      return _compiledCatalogs[fallbackLocaleTag]!;')
    ..writeln('    }')
    ..writeln('    if (_runtimeExtraCatalogs.containsKey(raw)) {')
    ..writeln('      return _runtimeExtraCatalogs[raw]!;')
    ..writeln('    }')
    ..writeln('    if (_compiledCatalogs.containsKey(raw)) {')
    ..writeln('      return _compiledCatalogs[raw]!;')
    ..writeln('    }')
    ..writeln('    final CompiledLocaleMeta? matched = resolveLocaleMeta(raw);')
    ..writeln('    if (matched != null) {')
    ..writeln('      return _runtimeExtraCatalogs[matched.localeTag] ??')
    ..writeln('          _compiledCatalogs[matched.localeTag] ??')
    ..writeln('          _compiledCatalogs[fallbackLocaleTag]!;')
    ..writeln('    }')
    ..writeln('    return _compiledCatalogs[fallbackLocaleTag]!;')
    ..writeln('  }')
    ..writeln()
    ..writeln('  static String? resolveCurrencyName(')
    ..writeln('    String? languageOrLocale,')
    ..writeln('    String isoCode,')
    ..writeln('  ) {')
    ..writeln('    final String clean = isoCode.trim().toUpperCase();')
    ..writeln('    if (clean.isEmpty) return null;')
    ..writeln('    final Map<String, String> table = resolveTable(languageOrLocale);')
    ..writeln("    return table['currency.name.\$clean'];")
    ..writeln('  }')
    ..writeln()
    ..writeln('  static String? translateDynamicExact(')
    ..writeln('    String? languageOrLocale,')
    ..writeln('    String rawZh,')
    ..writeln('  ) {')
    ..writeln("    final String raw = (languageOrLocale ?? '').trim().replaceAll('-', '_');")
    ..writeln('    if (raw.isEmpty) return null;')
    ..writeln('    final Map<String, Map<String, String>> revMaps =')
    ..writeln('        _ensureDynamicReverseMaps();')
    ..writeln('    final Map<String, String>? exact = revMaps[raw];')
    ..writeln('    if (exact != null) return exact[rawZh];')
    ..writeln("    final String short = raw.split('_').first.toLowerCase();")
    ..writeln('    return revMaps[short]?[rawZh];')
    ..writeln('  }')
    ..writeln('}');

  for (final _LocaleMeta meta in metas) {
    final Map<String, String> map = parsedByTag[meta.localeTag]!;
    sb
      ..writeln()
      ..writeln(
        'const Map<String, String> _locale${_pascal(meta.localeTag)} = <String, String>{',
      );
    for (final String k in sortedKeys) {
      sb.writeln('  ${_dartStr(k)}: ${_dartStr(map[k]!)},');
    }
    sb.writeln('};');
  }

  final Directory outDir = Directory('${repoRoot.path}/lib/core/l10n');
  if (!outDir.existsSync()) {
    outDir.createSync(recursive: true);
  }
  final File outFile = File('${outDir.path}/compiled_locale_catalog.g.dart');
  outFile.writeAsStringSync(sb.toString());
  stdout.writeln(
    'Compiled ${metas.length} locales (${sortedKeys.length} keys each) '
    '-> lib/core/l10n/compiled_locale_catalog.g.dart',
  );
}

String _basenameWithoutExt(String path) {
  final String norm = path.replaceAll('\\', '/');
  final String name = norm.split('/').last;
  final int dot = name.lastIndexOf('.');
  return dot > 0 ? name.substring(0, dot) : name;
}

String _dartStr(String value) {
  final String escaped = value
      .replaceAll('\\', '\\\\')
      .replaceAll("'", "\\'")
      .replaceAll('\$', '\\\$')
      .replaceAll('\n', '\\n')
      .replaceAll('\r', '\\r')
      .replaceAll('\t', '\\t');
  return "'$escaped'";
}

class _LocaleMeta {
  const _LocaleMeta({
    required this.localeTag,
    required this.languageCode,
    required this.nativeName,
    this.countryCode,
  });

  final String localeTag;
  final String languageCode;
  final String? countryCode;
  final String nativeName;
}

String _pascal(String tag) {
  return tag
      .split('_')
      .map(
        (String s) => s.isEmpty
            ? ''
            : '${s[0].toUpperCase()}${s.substring(1).toLowerCase()}',
      )
      .join();
}
