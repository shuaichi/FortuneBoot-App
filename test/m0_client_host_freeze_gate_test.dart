import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

/// M0-P4B 客户端原生宿主封版自动化门禁单测（闭合 G-M0-01 / G-M0-04）
///
/// 【工程约束 / 防误报】
/// 1. 本测试仅依赖 `flutter_test` 与 `dart:*` 标准库（内置纯 Dart FIPS 180-4 SHA-256 校验器），
///    确保在 M0 旧依赖树与后续 M1 五层架构切换后均可零外部依赖独立执行；
/// 2. 同时覆盖正向全目录扫描断言与反向恶意样本注入自检，杜绝正则漏报或假阳性。
void main() {
  final Directory repoRoot = Directory.current;

  group('G-M0-01 明文密钥与个人路径清零门禁', () {
    test('FIPS 180-4 SHA-256 内置校验器符合 NIST 标准向量', () {
      expect(
        _sha256Hex(utf8.encode('abc')),
        equals(
          'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
        ),
      );
    });

    test('扫描器反向自检：注入 0000001B 密文、硬编码口令与个人路径样本必须 100% 检出', () {
      expect(
        _scanContentForViolations(
          relativePath: 'ohos/build-profile.json5',
          content: '"storePassword": "0000001B3CA1034B"',
        ),
        isNotEmpty,
      );
      expect(
        _scanContentForViolations(
          relativePath: 'ohos/hvigorfile.ts',
          content: 'const cfg = { keyPassword: "mySecretPassword" };',
        ),
        isNotEmpty,
      );
      expect(
        _scanContentForViolations(
          relativePath: 'android/app/build.gradle.kts',
          content: 'storePassword = "hardcodedAndroidSecret"',
        ),
        isNotEmpty,
      );
      expect(
        _scanContentForViolations(
          relativePath: 'ohos/oh-package.json5',
          content: '"@ohos/flutter_ohos": "file:E:/zhou/WeiHu/flutter.har"',
        ),
        isNotEmpty,
      );
      expect(
        _scanContentForViolations(
          relativePath: 'scripts/ohos_env.bat',
          content: r'set "HUANJING=E:\zhou\WeiHu\fortuneboot\HuanJing"',
        ),
        isNotEmpty,
      );
      expect(
        _scanContentForViolations(
          relativePath: 'ohos/build-profile.json5',
          content: r'"certpath": "C:\\Users\\Administrator\\.ohos\\cert.cer"',
        ),
        isNotEmpty,
      );
      expect(
        _scanContentForViolations(
          relativePath: 'ohos/signing/signing.local.json.example',
          content: '{"storePassword": "realLeakInExampleFile"}',
        ),
        isNotEmpty,
      );
      // 合法的 .example 占位符与动态变量引用不应误报
      expect(
        _scanContentForViolations(
          relativePath: 'ohos/signing/signing.local.json.example',
          content:
              '{"keyPassword": "<YOUR_KEY_PASSWORD>", "storePassword": "<YOUR_STORE_PASSWORD>"}',
        ),
        isEmpty,
      );
    });

    test('ohos/、android/、ios/、scripts/ 全量受控文件零明文口令与零个人绝对路径', () {
      const List<String> targetDirs = <String>[
        'ohos',
        'android',
        'ios',
        'scripts',
      ];
      final List<String> violations = <String>[];
      int scannedFileCount = 0;

      for (final String dirName in targetDirs) {
        final Directory dir = Directory('${repoRoot.path}/$dirName');
        expect(dir.existsSync(), isTrue, reason: '目录缺失: $dirName');

        for (final File file in _collectScannableTextFiles(dir, repoRoot)) {
          scannedFileCount++;
          final String relPath = _toRelativePath(file.path, repoRoot.path);
          final String content = file.readAsStringSync();
          violations.addAll(
            _scanContentForViolations(relativePath: relPath, content: content),
          );
        }
      }

      expect(scannedFileCount, greaterThan(20));
      expect(
        violations,
        isEmpty,
        reason: '检出违反 G-M0-01 的明文密钥或个人绝对路径:\n${violations.join('\n')}',
      );
    });

    test('ohos/build-profile.json5 签名置空且 ohos/hvigorfile.ts 与模板支持动态注入', () {
      final Map<String, dynamic> buildProfile = _readJsonFile(
        repoRoot,
        'ohos/build-profile.json5',
      );
      final Map<String, dynamic> app =
          buildProfile['app'] as Map<String, dynamic>;
      expect(app['signingConfigs'], equals(<dynamic>[]));

      final List<dynamic> products = app['products'] as List<dynamic>;
      expect(products, isNotEmpty);
      final Map<String, dynamic> defaultProduct =
          products.first as Map<String, dynamic>;
      expect(defaultProduct['name'], equals('default'));
      expect(defaultProduct.containsKey('signingConfig'), isFalse);
      expect(defaultProduct['compatibleSdkVersion'], equals('6.0.0(20)'));
      expect(defaultProduct['runtimeOS'], equals('HarmonyOS'));
      expect(defaultProduct['targetSdkVersion'], equals('6.0.0(20)'));

      final String hvigorContent = File(
        '${repoRoot.path}/ohos/hvigorfile.ts',
      ).readAsStringSync();
      for (final String requiredToken in <String>[
        'flutterHvigorPlugin',
        'OHOS_SIGN_CERT_PATH',
        'OHOS_SIGN_PROFILE_PATH',
        'OHOS_SIGN_STORE_FILE',
        'OHOS_SIGN_KEY_ALIAS',
        'OHOS_SIGN_KEY_PASSWORD',
        'OHOS_SIGN_STORE_PASSWORD',
        'OHOS_SIGN_ALG',
        'SHA256withECDSA',
        'signing.local.json',
      ]) {
        expect(
          hvigorContent,
          contains(requiredToken),
          reason: 'ohos/hvigorfile.ts 缺少关键签名注入标识: $requiredToken',
        );
      }

      final Map<String, dynamic> exampleJson = _readJsonFile(
        repoRoot,
        'ohos/signing/signing.local.json.example',
      );
      expect(exampleJson['certpath'], equals('<YOUR_CERT_PATH>'));
      expect(exampleJson['profile'], equals('<YOUR_PROFILE_PATH>'));
      expect(exampleJson['storeFile'], equals('<YOUR_STORE_FILE_PATH>'));
      expect(exampleJson['keyAlias'], equals('<YOUR_KEY_ALIAS>'));
      expect(exampleJson['keyPassword'], equals('<YOUR_KEY_PASSWORD>'));
      expect(exampleJson['storePassword'], equals('<YOUR_STORE_PASSWORD>'));
      expect(exampleJson['signAlg'], equals('SHA256withECDSA'));
    });
  });

  group('G-M0-04 鸿蒙三形态、多窗口旋转与包名/卡片声明校验', () {
    test(
      '主模块与测试模块 module.json5 精确包含 phone/tablet/2in1 且 EntryAbility 开启旋转与多窗口',
      () {
        const List<String> expectedDeviceTypes = <String>[
          'phone',
          'tablet',
          '2in1',
        ];

        final Map<String, dynamic> mainModuleJson = _readJsonFile(
          repoRoot,
          'ohos/entry/src/main/module.json5',
        );
        final Map<String, dynamic> mainModule =
            mainModuleJson['module'] as Map<String, dynamic>;
        expect(mainModule['deviceTypes'], equals(expectedDeviceTypes));

        final List<dynamic> abilities =
            mainModule['abilities'] as List<dynamic>;
        final Map<String, dynamic> entryAbility = abilities
            .cast<Map<String, dynamic>>()
            .firstWhere(
              (Map<String, dynamic> a) => a['name'] == 'EntryAbility',
            );
        expect(
          entryAbility['orientation'],
          equals('auto_rotation_restricted'),
        );
        expect(
          entryAbility['supportWindowMode'],
          equals(<String>['fullscreen', 'split', 'floating']),
        );

        final Map<String, dynamic> testModuleJson = _readJsonFile(
          repoRoot,
          'ohos/entry/src/ohosTest/module.json5',
        );
        final Map<String, dynamic> testModule =
            testModuleJson['module'] as Map<String, dynamic>;
        expect(testModule['deviceTypes'], equals(expectedDeviceTypes));
      },
    );

    test('鸿蒙正式包名保持 com.fortuneboot.haoji 且 4 张桌面卡片保持自适应宽度与自动深浅色', () {
      final Map<String, dynamic> appJson = _readJsonFile(
        repoRoot,
        'ohos/AppScope/app.json5',
      );
      final Map<String, dynamic> app = appJson['app'] as Map<String, dynamic>;
      expect(app['bundleName'], equals('com.fortuneboot.haoji'));

      final Map<String, dynamic> formConfig = _readJsonFile(
        repoRoot,
        'ohos/entry/src/main/resources/base/profile/form_config.json',
      );
      final List<dynamic> forms = formConfig['forms'] as List<dynamic>;
      expect(forms.length, equals(4));

      final Set<String> dimensions = <String>{};
      for (final Map<String, dynamic> form
          in forms.cast<Map<String, dynamic>>()) {
        final Map<String, dynamic> window =
            form['window'] as Map<String, dynamic>;
        expect(
          window['autoDesignWidth'],
          isTrue,
          reason: '卡片 ${form['name']} 必须保持 autoDesignWidth: true',
        );
        expect(
          form['colorMode'],
          equals('auto'),
          reason: '卡片 ${form['name']} 必须保持 colorMode: "auto"',
        );
        dimensions.addAll(
          (form['supportDimensions'] as List<dynamic>).cast<String>(),
        );
      }
      expect(dimensions, containsAll(<String>['2*2', '4*4', '6*4']));
    });
  });

  group('Android 与 iOS 宿主安全基线及正式包名红线校验', () {
    test(
      'android/app/build.gradle.kts 锁定包名、minSdk=29、targetSdk=36 与 16KB 页对齐',
      () {
        final String gradleKts = File(
          '${repoRoot.path}/android/app/build.gradle.kts',
        ).readAsStringSync();

        expect(
          gradleKts,
          contains('applicationId = "com.fortuneboot.intelligent"'),
        );
        expect(
          RegExp(r'\bminSdk\s*=\s*29\b').hasMatch(gradleKts),
          isTrue,
          reason: 'minSdk 必须锁定为 29',
        );
        expect(
          RegExp(r'\btargetSdk\s*=\s*36\b').hasMatch(gradleKts),
          isTrue,
          reason: 'targetSdk 必须锁定为 36',
        );
        expect(
          RegExp(
            r'\bcompileSdk\s*=\s*(?:maxOf\(\s*flutter\.compileSdkVersion\s*,\s*36\s*\)|36\b)',
          ).hasMatch(gradleKts),
          isTrue,
          reason: 'compileSdk 必须确保不低于 36',
        );
        expect(
          RegExp(r'\buseLegacyPackaging\s*=\s*false\b').hasMatch(gradleKts),
          isTrue,
          reason: '必须配置 jniLibs.useLegacyPackaging = false 满足 16KB 页对齐',
        );
        for (final String envKey in <String>[
          'ANDROID_SIGN_KEY_ALIAS',
          'ANDROID_SIGN_KEY_PASSWORD',
          'ANDROID_SIGN_STORE_FILE',
          'ANDROID_SIGN_STORE_PASSWORD',
        ]) {
          expect(gradleKts, contains(envKey));
        }
      },
    );

    test('AndroidManifest.xml 禁用备份并彻底清零宽泛外部存储与媒体读取权限，iOS 包名零漂移', () {
      final String mainManifest = File(
        '${repoRoot.path}/android/app/src/main/AndroidManifest.xml',
      ).readAsStringSync();

      expect(mainManifest, contains('android:allowBackup="false"'));
      expect(mainManifest, contains('android:fullBackupContent="false"'));

      for (final String requiredPerm in <String>[
        'android.permission.INTERNET',
        'android.permission.ACCESS_NETWORK_STATE',
        'android.permission.USE_BIOMETRIC',
        'android.permission.USE_FINGERPRINT',
        'android.permission.CAMERA',
      ]) {
        expect(
          mainManifest,
          contains(requiredPerm),
          reason: 'Android 主清单缺少必要权限: $requiredPerm',
        );
      }

      const List<String> forbiddenStoragePermissions = <String>[
        'MANAGE_EXTERNAL_STORAGE',
        'WRITE_EXTERNAL_STORAGE',
        'READ_EXTERNAL_STORAGE',
        'READ_MEDIA_IMAGES',
        'READ_MEDIA_VIDEO',
        'READ_MEDIA_VISUAL_USER_SELECTED',
      ];
      for (final String manifestRelPath in <String>[
        'android/app/src/main/AndroidManifest.xml',
        'android/app/src/debug/AndroidManifest.xml',
        'android/app/src/profile/AndroidManifest.xml',
      ]) {
        final File manifestFile = File('${repoRoot.path}/$manifestRelPath');
        if (!manifestFile.existsSync()) {
          continue;
        }
        final String xml = manifestFile.readAsStringSync();
        for (final String forbidden in forbiddenStoragePermissions) {
          expect(
            xml.contains(forbidden),
            isFalse,
            reason: '$manifestRelPath 仍残留禁止的宽泛存储/媒体权限: $forbidden',
          );
        }
      }

      final String pbxproj = File(
        '${repoRoot.path}/ios/Runner.xcodeproj/project.pbxproj',
      ).readAsStringSync();
      final Iterable<RegExpMatch> bundleMatches = RegExp(
        r'PRODUCT_BUNDLE_IDENTIFIER\s*=\s*([^;]+);',
      ).allMatches(pbxproj);
      expect(bundleMatches, isNotEmpty);
      for (final RegExpMatch match in bundleMatches) {
        expect(
          match.group(1)!.trim(),
          equals('com.fortuneboot.HaoJiOpenSource'),
        );
      }
    });
  });

  group('静态资产、本地适配插件与客户端宿主封版清单完整性校验', () {
    const Map<String, String> expectedBankPngDigests = <String, String>{
      'abc.png':
          '7e5b2008e7d009952561898b53de779d3ca06deb76b9ed16fc71d66a455d07d6',
      'adbc.png':
          '3836fe70aeb8cf0d2cfc324774c5a227a98a253365dac6b58123802286c850a7',
      'alipay.png':
          '14f16140808c76a7edecaf5be5efcf65af51110b275a314165ea5afe66d6f37c',
      'boc.png':
          '3f76232807d04f0e0b4b96ced82fb7fd9df373c19a2d210f0051b1715f30c325',
      'bocom.png':
          '725a39d77173fbe0d243485bb50956dc32b2deb0d22b3c8ac8367c0652c0fa8d',
      'ccb.png':
          'a94e19e4b84b1b54f5d31f8b4421bf3936f0230a0f5ebf88ce3ecb225510bcb9',
      'cdb.png':
          '03c47765ef5ab4d25aaef32253292f8b9f5942ae1f6d4735f4330817ee20bc87',
      'ceb.png':
          'd991d9131542962e953f269076d8faaef4a51c0bc1d840e3be97db4054533b84',
      'cmb.png':
          '4317c7c2d249635607ce29d425f2aca45ffa5ca9536b2360dc1712a6791f6809',
      'eximbank.png':
          'cd6ca3b217b46a19ce03843e482e095d8ccd199a7eb5f265d1ce7bdd7761611e',
      'huabei.png':
          '73fa696871d333704bf208c00084011b691dd5243229541d64a3a90d6443835d',
      'icbc.png':
          '02a3167efc6c6349beacc4a8677a892041bfb59bb6f8c8843f26c391a786a012',
      'lyb.png':
          '55f60fc0efaaa536f00ab7a458e8747b726f338395d523fcead5989261b78106',
      'mybank.png':
          'ff8f3e7d9261c524d2977a6cb713d3f887ce452b74b0e6e69ec30230c0f10470',
      'pbc.png':
          '1ccf611b3b9a0ec6b3c9f3459a2cc784d5cf10d32a43d4ef1d5b827614e6d141',
      'psbc.png':
          '42e1fb24c3b0a1176ff9774bc7455a893c20d52ae42a6166d1d3dbd04f9ac131',
      'wechat.png':
          '0af1cc779afad4e9ab734f27dd1cf1ca80d01f1c8873a8c63e6054c88ae6e955',
      'yuebao.png':
          '855cdc8985b096e5a634f0e14492b3d8b8d27a0e879d874c7ff66d48c2f752b3',
      'zhima.png':
          'f9c96cdf89dcbd9a504b36d63568c92be8a58f5c91bb5484a7cd10c21da18d29',
    };

    const String expectedHolidayPatchSha256 =
        '371a0500447691070d8bc3cf41894d862ab0119228447d909cc21d40fabcaf1d';

    const List<String> expectedLocalPlugins = <String>[
      'fortuneboot_ohos_security',
      'shared_preferences_ohos',
      'path_provider_ohos',
      'image_picker_ohos',
      'file_selector_ohos',
      'country_pickers',
    ];

    test('19 张银行 PNG 图标、holiday-patch.json、6 个本地插件与封版清单完整无损', () {
      final Directory banksDir = Directory(
        '${repoRoot.path}/assets/images/banks',
      );
      expect(banksDir.existsSync(), isTrue);

      final List<File> actualPngFiles = banksDir
          .listSync()
          .whereType<File>()
          .where((File f) => f.path.endsWith('.png'))
          .toList();
      expect(actualPngFiles.length, equals(19));

      const List<int> pngSignature = <int>[
        0x89,
        0x50,
        0x4E,
        0x47,
        0x0D,
        0x0A,
        0x1A,
        0x0A,
      ];
      for (final MapEntry<String, String> entry
          in expectedBankPngDigests.entries) {
        final File pngFile = File('${banksDir.path}/${entry.key}');
        expect(pngFile.existsSync(), isTrue, reason: '缺失银行图标: ${entry.key}');
        final Uint8List bytes = pngFile.readAsBytesSync();
        expect(bytes.length, greaterThan(8));
        expect(bytes.sublist(0, 8), equals(pngSignature));
        expect(
          _sha256Hex(bytes),
          equals(entry.value),
          reason: '银行图标 SHA-256 漂移: ${entry.key}',
        );
      }

      final File holidayFile = File(
        '${repoRoot.path}/assets/calendar/holiday-patch.json',
      );
      expect(holidayFile.existsSync(), isTrue);
      final Uint8List holidayBytes = holidayFile.readAsBytesSync();
      expect(_sha256Hex(holidayBytes), equals(expectedHolidayPatchSha256));
      final Map<String, dynamic> holidayJson =
          jsonDecode(utf8.decode(holidayBytes)) as Map<String, dynamic>;
      expect(holidayJson['version'], isA<int>());
      expect(holidayJson['data'], isA<String>());
      expect(holidayJson['data'] as String, isNotEmpty);

      for (final String pluginName in expectedLocalPlugins) {
        final Directory pluginDir = Directory(
          '${repoRoot.path}/packages/$pluginName',
        );
        final File pluginPubspec = File('${pluginDir.path}/pubspec.yaml');
        expect(
          pluginDir.existsSync(),
          isTrue,
          reason: '缺失本地插件目录: packages/$pluginName',
        );
        expect(
          pluginPubspec.existsSync(),
          isTrue,
          reason: '缺失本地插件 pubspec.yaml: packages/$pluginName/pubspec.yaml',
        );
        expect(
          pluginPubspec.readAsStringSync(),
          contains('name: $pluginName'),
        );
      }

      final File manifestFile = File(
        '${repoRoot.path}/docs/freeze/M0_CLIENT_HOST_FREEZE_MANIFEST.md',
      );
      expect(manifestFile.existsSync(), isTrue);
      final String manifestText = manifestFile.readAsStringSync();
      for (final String token in <String>[
        'v2.0-legacy-eol',
        '23bd123bef121a4616a77767ab1c27d3da4ea1a0',
        '1.6.1+2026101816',
        'feat/v3.0-rewrite',
        'com.fortuneboot.intelligent',
        'com.fortuneboot.haoji',
        'com.fortuneboot.HaoJiOpenSource',
        expectedHolidayPatchSha256,
        ...expectedBankPngDigests.values,
        ...expectedLocalPlugins,
      ]) {
        expect(
          manifestText,
          contains(token),
          reason: '封版清单遗漏关键记录项: $token',
        );
      }
    });
  });
}

Map<String, dynamic> _readJsonFile(Directory repoRoot, String relativePath) {
  final File file = File('${repoRoot.path}/$relativePath');
  expect(file.existsSync(), isTrue, reason: '文件不存在: $relativePath');
  return jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
}

String _toRelativePath(String fullPath, String rootPath) {
  final String normalizedFull = fullPath.replaceAll('\\', '/');
  final String normalizedRoot = rootPath.replaceAll('\\', '/');
  if (normalizedFull.startsWith('$normalizedRoot/')) {
    return normalizedFull.substring(normalizedRoot.length + 1);
  }
  return normalizedFull;
}

Iterable<File> _collectScannableTextFiles(
  Directory dir,
  Directory repoRoot,
) sync* {
  const Set<String> ignoredDirNames = <String>{
    '.git',
    '.hvigor',
    'oh_modules',
    '.gradle',
    '.kotlin',
    '.cxx',
    'build',
    'Pods',
    '.symlinks',
    'ephemeral',
  };
  const Set<String> binaryExtensions = <String>{
    '.png',
    '.jpg',
    '.jpeg',
    '.webp',
    '.gif',
    '.ico',
    '.jar',
    '.har',
    '.so',
    '.a',
    '.p12',
    '.jks',
    '.keystore',
    '.cer',
    '.p7b',
    '.zip',
    '.gz',
    '.xz',
  };

  for (final FileSystemEntity entity in dir.listSync(followLinks: false)) {
    final String baseName = entity.uri.pathSegments
        .where((String s) => s.isNotEmpty)
        .last;
    if (entity is Directory) {
      if (ignoredDirNames.contains(baseName)) {
        continue;
      }
      yield* _collectScannableTextFiles(entity, repoRoot);
    } else if (entity is File) {
      final String lower = baseName.toLowerCase();
      if (binaryExtensions.any(lower.endsWith)) {
        continue;
      }
      final String rel = _toRelativePath(entity.path, repoRoot.path);
      if (rel == 'android/local.properties' ||
          rel == 'ohos/local.properties' ||
          rel == 'ohos/signing/signing.local.json') {
        continue;
      }
      yield entity;
    }
  }
}

List<String> _scanContentForViolations({
  required String relativePath,
  required String content,
}) {
  final List<String> violations = <String>[];
  final bool isExampleTemplate = relativePath.endsWith('.example');

  if (RegExp('0000001B', caseSensitive: false).hasMatch(content)) {
    violations.add('$relativePath: 检出鸿蒙加密口令字面量前缀 0000001B');
  }
  if (RegExp(r'E:[/\\]zhou', caseSensitive: false).hasMatch(content)) {
    violations.add('$relativePath: 检出个人盘符路径 E:/zhou 或 E:\\zhou');
  }
  if (RegExp(
    r'C:[/\\]+Users[/\\]+Administrator',
    caseSensitive: false,
  ).hasMatch(content)) {
    violations.add('$relativePath: 检出本机绝对路径 C:\\Users\\Administrator');
  }

  // 检测 JSON / TS / Kotlin / Groovy 中对 storePassword 或 keyPassword 的非空硬编码字符串赋值
  final RegExp hardcodedPasswordLiteral = RegExp(
    r'''["']?(?:storePassword|keyPassword)["']?\s*[:=]\s*["']([^"']+)["']''',
  );
  for (final RegExpMatch match
      in hardcodedPasswordLiteral.allMatches(content)) {
    final String assignedValue = match.group(1)!.trim();
    if (isExampleTemplate &&
        RegExp(r'^<YOUR_[A-Z0-9_]+>$').hasMatch(assignedValue)) {
      continue;
    }
    violations.add(
      '$relativePath: 检出非空硬编码签名口令字面量 (${match.group(0)})',
    );
  }

  return violations;
}

/// 纯 Dart FIPS 180-4 SHA-256 计算（零外部包依赖）
String _sha256Hex(List<int> input) {
  const List<int> k = <int>[
    0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5,
    0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
    0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3,
    0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
    0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc,
    0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
    0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7,
    0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
    0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13,
    0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
    0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3,
    0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
    0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5,
    0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
    0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208,
    0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
  ];

  int rotr(int x, int n) =>
      ((x & 0xffffffff) >>> n) | ((x << (32 - n)) & 0xffffffff);

  int h0 = 0x6a09e667;
  int h1 = 0xbb67ae85;
  int h2 = 0x3c6ef372;
  int h3 = 0xa54ff53a;
  int h4 = 0x510e527f;
  int h5 = 0x9b05688c;
  int h6 = 0x1f83d9ab;
  int h7 = 0x5be0cd19;

  final int bitLen = input.length * 8;
  final int padZeroBytes = (55 - (input.length % 64) + 64) % 64;
  final Uint8List padded = Uint8List(input.length + 1 + padZeroBytes + 8);
  padded.setRange(0, input.length, input);
  padded[input.length] = 0x80;

  final ByteData bd = ByteData.sublistView(padded);
  bd.setUint32(padded.length - 8, (bitLen >>> 32) & 0xffffffff);
  bd.setUint32(padded.length - 4, bitLen & 0xffffffff);

  final Uint32List w = Uint32List(64);
  for (int offset = 0; offset < padded.length; offset += 64) {
    for (int i = 0; i < 16; i++) {
      w[i] = bd.getUint32(offset + i * 4);
    }
    for (int i = 16; i < 64; i++) {
      final int s0 =
          rotr(w[i - 15], 7) ^ rotr(w[i - 15], 18) ^ (w[i - 15] >>> 3);
      final int s1 =
          rotr(w[i - 2], 17) ^ rotr(w[i - 2], 19) ^ (w[i - 2] >>> 10);
      w[i] = (w[i - 16] + s0 + w[i - 7] + s1) & 0xffffffff;
    }

    int a = h0;
    int b = h1;
    int c = h2;
    int d = h3;
    int e = h4;
    int f = h5;
    int g = h6;
    int h = h7;

    for (int i = 0; i < 64; i++) {
      final int s1 = rotr(e, 6) ^ rotr(e, 11) ^ rotr(e, 25);
      final int ch = (e & f) ^ ((~e & 0xffffffff) & g);
      final int temp1 = (h + s1 + ch + k[i] + w[i]) & 0xffffffff;
      final int s0 = rotr(a, 2) ^ rotr(a, 13) ^ rotr(a, 22);
      final int maj = (a & b) ^ (a & c) ^ (b & c);
      final int temp2 = (s0 + maj) & 0xffffffff;

      h = g;
      g = f;
      f = e;
      e = (d + temp1) & 0xffffffff;
      d = c;
      c = b;
      b = a;
      a = (temp1 + temp2) & 0xffffffff;
    }

    h0 = (h0 + a) & 0xffffffff;
    h1 = (h1 + b) & 0xffffffff;
    h2 = (h2 + c) & 0xffffffff;
    h3 = (h3 + d) & 0xffffffff;
    h4 = (h4 + e) & 0xffffffff;
    h5 = (h5 + f) & 0xffffffff;
    h6 = (h6 + g) & 0xffffffff;
    h7 = (h7 + h) & 0xffffffff;
  }

  String hex32(int v) => v.toRadixString(16).padLeft(8, '0');
  return '${hex32(h0)}${hex32(h1)}${hex32(h2)}${hex32(h3)}'
      '${hex32(h4)}${hex32(h5)}${hex32(h6)}${hex32(h7)}';
}
