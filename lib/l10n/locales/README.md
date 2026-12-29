# FortuneBoot 多语言语言包（JSON 配置中心）

本目录是 FortuneBoot-App 全应用多语言词条的**唯一真值源**（包含全部 UI 文本、动态状态提示与 209 项 ISO-4217 / CLDR 全球货币名称）。

## 3 步新增任意语言（零业务代码改动）

1. **复制基准文件**：复制 `zh_CN.json` 或 `en_US.json`，按标准 `<language>_<REGION>.json` 命名（例如 `ja_JP.json`、`zh_TW.json`）。
2. **整文件翻译并更新头部元信息**：
   ```json
   {
     "_meta.languageCode": "ja",
     "_meta.locale": "ja_JP",
     "_meta.nativeName": "日本語"
   }
   ```
   请保留所有 `{p0}`、`{p1}` 等命名占位符以及键名不变，仅翻译值文本。
3. **运行一行编译脚本**：
   ```bash
   dart run tool/compile_l10n.dart
   ```
   脚本会自动校验键集合与 `zh_CN.json` 100% 一致，并重新生成 `lib/core/l10n/compiled_locale_catalog.g.dart`（纯 Dart、零 Flutter 导入、O(1) 同步内存查表）。偏好设置中的语言列表会自动读取 `_meta.nativeName` 渲染新语言。
