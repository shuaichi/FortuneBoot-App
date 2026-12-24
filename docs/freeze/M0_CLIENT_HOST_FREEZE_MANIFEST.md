# FortuneBoot-App M0 客户端原生宿主封版清单（`M0-P4B`）

> **准出门禁锚点**：闭合《好记 v3.0 M0 至 M5 纯方案级开发实施计划与零冲突验收门禁》（卷 C-02）客户端侧 **`G-M0-01`**（基线打标、签名凭据零明文入库与个人绝对路径清零）与 **`G-M0-04`**（`M0-N1` 鸿蒙 `phone / tablet / 2in1` 三形态与多窗口自适应扩容），并与服务端 `FortuneBoot-Server@v1.8.2-freeze`（`257` 个生效 HTTP 端点不可变封版）形成双端 M0 闭环。

## 1. Git 基线、永久维护标签与施工分支祖先证明

| 维度 | 权威固定值 / 核验事实 |
| :--- | :--- |
| **客户端仓库** | `FortuneBoot-App`（`https://github.com/shuaichi/FortuneBoot-App.git`） |
| **旧版维护附注标签** | `v2.0-legacy-eol` |
| **`v2.0-legacy-eol` 指向提交（40 位 SHA）** | `23bd123bef121a4616a77767ab1c27d3da4ea1a0` |
| **旧版维护基线版本号** | `1.6.1+2026101816`（承接 Android 7.0~9.0［API 24~28］最终维护包） |
| **`feat/v3.0-rewrite` 公开远端父基线（40 位 SHA）** | `23bd123bef121a4616a77767ab1c27d3da4ea1a0`（公开 `origin/master` 最新可复现基线） |
| **祖先包含证明** | `git merge-base --is-ancestor 23bd123bef121a4616a77767ab1c27d3da4ea1a0 HEAD` 返回退出码 `0`（真）；M0-P4B 仅治理三端原生宿主与门禁测试，零改动 `lib/` 业务代码，导出的补丁对公开基线 `23bd123b` 及历史本地盘点分支均可零冲突应用 |
| **服务端协同封版基线** | `FortuneBoot-Server` 标签 `v1.8.2-freeze`（`74b73be02d1e841c1fe5be3323548cff1b343f8c`，完成 `M0-S1 ~ M0-S8` 全部八项改造，`257` 个生效 HTTP 端点签名 SHA-256 `ee3e1afbc3f7317cffa4132283675d06623c8a20658145bd5b0b6d5387942055`） |

## 2. 三端正式包名与原生宿主安全 / 多形态参数对照表

| 平台 | 正式应用包名标识（100% 锁定严禁变更） | SDK / 系统版本基线 | 签名注入与凭据零入库机制（`G-M0-01`） | 宿主安全加固与多形态能力（`G-M0-04` & 卷 C-01 §1.4.2） |
| :--- | :--- | :--- | :--- | :--- |
| **Android** | `applicationId = "com.fortuneboot.intelligent"`<br>（`android/app/build.gradle.kts`） | `minSdk = 29`（Android 10+）<br>`targetSdk = 36`<br>`compileSdk = maxOf(flutter.compileSdkVersion, 36)` | 优先读取 CI 环境变量 `ANDROID_SIGN_KEY_ALIAS`、`ANDROID_SIGN_KEY_PASSWORD`、`ANDROID_SIGN_STORE_FILE`、`ANDROID_SIGN_STORE_PASSWORD`，其次回退未跟踪的 `android/local.properties`（`sign.*`）；未提供时回退 `debug` 签名供本地编译 | 1. `packaging.jniLibs.useLegacyPackaging = false`（满足 Android 15/16 16KB 原生内存页对齐）；<br>2. `<application>` 显式声明 `android:allowBackup="false"` 与 `android:fullBackupContent="false"`；<br>3. `main / debug / profile` 清单彻底移除 `MANAGE_EXTERNAL_STORAGE`、`WRITE_EXTERNAL_STORAGE`、`READ_EXTERNAL_STORAGE`、`READ_MEDIA_IMAGES`、`READ_MEDIA_VIDEO`、`READ_MEDIA_VISUAL_USER_SELECTED`，仅保留 `INTERNET`、`ACCESS_NETWORK_STATE`、`USE_BIOMETRIC`、`USE_FINGERPRINT`、`CAMERA`。 |
| **HarmonyOS** | `bundleName = "com.fortuneboot.haoji"`<br>（`ohos/AppScope/app.json5`） | `runtimeOS = "HarmonyOS"`<br>`compatibleSdkVersion = "6.0.0(20)"`<br>`targetSdkVersion = "6.0.0(20)"` | `ohos/build-profile.json5` 的 `signingConfigs` 置空为 `[]` 并移除 `products[0].signingConfig`；由 `ohos/hvigorfile.ts` 自定义插件优先读取 `OHOS_SIGN_*` 环境变量，其次回退未跟踪文件 `ohos/signing/signing.local.json` 动态注入 `release` 签名，未配置时零报错编译未签名 HAP | 1. `M0-N1`：`entry/src/main/module.json5` 与 `ohosTest/module.json5` 的 `deviceTypes` 统一扩容为 `["phone", "tablet", "2in1"]`；<br>2. `EntryAbility` 启用 `"orientation": "auto_rotation_restricted"` 与 `"supportWindowMode": ["fullscreen", "split", "floating"]`；<br>3. `form_config.json` 全部 4 张桌面卡片（`2*2`、`4*4`、`6*4`）锁定 `"autoDesignWidth": true` 与 `"colorMode": "auto"`；<br>4. `oh-package.json5` 与 `scripts/ohos_env.bat` 彻底清除 `0000001B` 密文与 `E:/zhou`、`C:\Users\Administrator` 个人绝对路径。 |
| **iOS** | `PRODUCT_BUNDLE_IDENTIFIER = com.fortuneboot.HaoJiOpenSource`<br>（`DEVELOPMENT_TEAM = XMJ2H9WH53`） | `IPHONEOS_DEPLOYMENT_TARGET = 15.0` | Xcode Automatic / CI Keychain 注入，仓库零私钥与零明文口令入库 | 保持原 Bundle ID 与 Keychain 容器组连续性，确保 `flutter_secure_storage` 升级零丢票、零丢锁。 |

## 3. 保留静态资产完整性摘要表（19 张银行图标 + 离线节假日补丁）

### 3.1 银行与支付机构 PNG 图标清单（`assets/images/banks/*.png`，共 19 张）

| 序号 | 相对路径 | 字节数 | SHA-256 摘要 |
| :---: | :--- | ---: | :--- |
| 1 | `assets/images/banks/abc.png` | 6050 | `7e5b2008e7d009952561898b53de779d3ca06deb76b9ed16fc71d66a455d07d6` |
| 2 | `assets/images/banks/adbc.png` | 4656 | `3836fe70aeb8cf0d2cfc324774c5a227a98a253365dac6b58123802286c850a7` |
| 3 | `assets/images/banks/alipay.png` | 12749 | `14f16140808c76a7edecaf5be5efcf65af51110b275a314165ea5afe66d6f37c` |
| 4 | `assets/images/banks/boc.png` | 5735 | `3f76232807d04f0e0b4b96ced82fb7fd9df373c19a2d210f0051b1715f30c325` |
| 5 | `assets/images/banks/bocom.png` | 4562 | `725a39d77173fbe0d243485bb50956dc32b2deb0d22b3c8ac8367c0652c0fa8d` |
| 6 | `assets/images/banks/ccb.png` | 4890 | `a94e19e4b84b1b54f5d31f8b4421bf3936f0230a0f5ebf88ce3ecb225510bcb9` |
| 7 | `assets/images/banks/cdb.png` | 2300 | `03c47765ef5ab4d25aaef32253292f8b9f5942ae1f6d4735f4330817ee20bc87` |
| 8 | `assets/images/banks/ceb.png` | 6166 | `d991d9131542962e953f269076d8faaef4a51c0bc1d840e3be97db4054533b84` |
| 9 | `assets/images/banks/cmb.png` | 5932 | `4317c7c2d249635607ce29d425f2aca45ffa5ca9536b2360dc1712a6791f6809` |
| 10 | `assets/images/banks/eximbank.png` | 5473 | `cd6ca3b217b46a19ce03843e482e095d8ccd199a7eb5f265d1ce7bdd7761611e` |
| 11 | `assets/images/banks/huabei.png` | 6414 | `73fa696871d333704bf208c00084011b691dd5243229541d64a3a90d6443835d` |
| 12 | `assets/images/banks/icbc.png` | 5522 | `02a3167efc6c6349beacc4a8677a892041bfb59bb6f8c8843f26c391a786a012` |
| 13 | `assets/images/banks/lyb.png` | 4462 | `55f60fc0efaaa536f00ab7a458e8747b726f338395d523fcead5989261b78106` |
| 14 | `assets/images/banks/mybank.png` | 4978 | `ff8f3e7d9261c524d2977a6cb713d3f887ce452b74b0e6e69ec30230c0f10470` |
| 15 | `assets/images/banks/pbc.png` | 4583 | `1ccf611b3b9a0ec6b3c9f3459a2cc784d5cf10d32a43d4ef1d5b827614e6d141` |
| 16 | `assets/images/banks/psbc.png` | 3910 | `42e1fb24c3b0a1176ff9774bc7455a893c20d52ae42a6166d1d3dbd04f9ac131` |
| 17 | `assets/images/banks/wechat.png` | 5533 | `0af1cc779afad4e9ab734f27dd1cf1ca80d01f1c8873a8c63e6054c88ae6e955` |
| 18 | `assets/images/banks/yuebao.png` | 5289 | `855cdc8985b096e5a634f0e14492b3d8b8d27a0e879d874c7ff66d48c2f752b3` |
| 19 | `assets/images/banks/zhima.png` | 5679 | `f9c96cdf89dcbd9a504b36d63568c92be8a58f5c91bb5484a7cd10c21da18d29` |

### 3.2 离线节假日调休补丁（`assets/calendar/holiday-patch.json`）

| 相对路径 | 字节数 | 数据版本（`version`） | SHA-256 摘要 |
| :--- | ---: | :---: | :--- |
| `assets/calendar/holiday-patch.json` | 94 | `20270103` | `371a0500447691070d8bc3cf41894d862ab0119228447d909cc21d40fabcaf1d` |

## 4. 本地多平台适配插件封版清单（`packages/`，共 6 个）

| 序号 | 本地插件目录 | 插件包名 | 版本号 | 宿主职责说明 |
| :---: | :--- | :--- | :---: | :--- |
| 1 | `packages/fortuneboot_ohos_security` | `fortuneboot_ohos_security` | `0.1.0` | HarmonyOS 隐私防截屏窗口、HUKS 安全存储桥接、相册与文档保存桥接 |
| 2 | `packages/shared_preferences_ohos` | `shared_preferences_ohos` | `2.2.0` | `shared_preferences` 的 OpenHarmony / HarmonyOS 联邦插件实现 |
| 3 | `packages/path_provider_ohos` | `path_provider_ohos` | `2.2.1` | `path_provider` 的 OpenHarmony / HarmonyOS 联邦插件实现 |
| 4 | `packages/image_picker_ohos` | `image_picker_ohos` | `0.8.7+4` | `image_picker` 的 OpenHarmony / HarmonyOS 系统图库选择实现 |
| 5 | `packages/file_selector_ohos` | `file_selector_ohos` | `0.5.0+2` | `file_selector` 的 OpenHarmony / HarmonyOS 系统文件选择器实现 |
| 6 | `packages/country_pickers` | `country_pickers` | `3.0.1` | 补齐 `TargetPlatform.ohos` 穷尽分支的本地化国家/区号选择插件 |
