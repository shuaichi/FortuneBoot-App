import fs from 'fs';
import path from 'path';
import { appTasks, OhosPluginId } from '@ohos/hvigor-ohos-plugin';
import { flutterHvigorPlugin } from 'flutter-hvigor-plugin';

interface OhosSigningMaterial {
  certpath: string;
  profile: string;
  storeFile: string;
  keyAlias: string;
  keyPassword: string;
  storePassword: string;
  signAlg: string;
}

const DEFAULT_SIGN_ALG = 'SHA256withECDSA';
const LOCAL_SIGNING_FILE = path.resolve(__dirname, 'signing', 'signing.local.json');

function isConfiguredValue(value: unknown): value is string {
  if (typeof value !== 'string') {
    return false;
  }
  const trimmed = value.trim();
  // 【工程约束 / 防误报】若开发者直接复制 signing.local.json.example 而未替换 <YOUR_...> 占位符，视为未配置并跳过注入，防止本地无证书编译报错。
  return trimmed.length > 0 && !/^<YOUR_[A-Z0-9_]+>$/.test(trimmed);
}

function resolveMaybeRelativePath(rawPath: string): string {
  const trimmed = rawPath.trim();
  return path.isAbsolute(trimmed) ? trimmed : path.resolve(__dirname, trimmed);
}

function resolveSigningMaterialFromEnv(): OhosSigningMaterial | null {
  const certPath = process.env.OHOS_SIGN_CERT_PATH;
  const profilePath = process.env.OHOS_SIGN_PROFILE_PATH;
  const storeFile = process.env.OHOS_SIGN_STORE_FILE;
  const keyAlias = process.env.OHOS_SIGN_KEY_ALIAS;
  const keyPassword = process.env.OHOS_SIGN_KEY_PASSWORD;
  const storePassword = process.env.OHOS_SIGN_STORE_PASSWORD;
  const signAlg = isConfiguredValue(process.env.OHOS_SIGN_ALG)
    ? process.env.OHOS_SIGN_ALG.trim()
    : DEFAULT_SIGN_ALG;

  if (
    !isConfiguredValue(certPath) ||
    !isConfiguredValue(profilePath) ||
    !isConfiguredValue(storeFile) ||
    !isConfiguredValue(keyAlias) ||
    !isConfiguredValue(keyPassword) ||
    !isConfiguredValue(storePassword)
  ) {
    return null;
  }

  return {
    certpath: resolveMaybeRelativePath(certPath),
    profile: resolveMaybeRelativePath(profilePath),
    storeFile: resolveMaybeRelativePath(storeFile),
    keyAlias: keyAlias.trim(),
    keyPassword: keyPassword.trim(),
    storePassword: storePassword.trim(),
    signAlg,
  };
}

function resolveSigningMaterialFromLocalFile(): OhosSigningMaterial | null {
  if (!fs.existsSync(LOCAL_SIGNING_FILE)) {
    return null;
  }

  const rawContent = fs.readFileSync(LOCAL_SIGNING_FILE, 'utf-8');
  const parsed = JSON.parse(rawContent) as Record<string, unknown>;
  const certPath = parsed.certpath ?? parsed.certPath;
  const profilePath = parsed.profile ?? parsed.profilePath;
  const storeFile = parsed.storeFile;
  const keyAlias = parsed.keyAlias;
  const keyPassword = parsed.keyPassword;
  const storePassword = parsed.storePassword;
  const signAlg = isConfiguredValue(parsed.signAlg)
    ? parsed.signAlg.trim()
    : DEFAULT_SIGN_ALG;

  if (
    !isConfiguredValue(certPath) ||
    !isConfiguredValue(profilePath) ||
    !isConfiguredValue(storeFile) ||
    !isConfiguredValue(keyAlias) ||
    !isConfiguredValue(keyPassword) ||
    !isConfiguredValue(storePassword)
  ) {
    return null;
  }

  return {
    certpath: resolveMaybeRelativePath(certPath),
    profile: resolveMaybeRelativePath(profilePath),
    storeFile: resolveMaybeRelativePath(storeFile),
    keyAlias: keyAlias.trim(),
    keyPassword: keyPassword.trim(),
    storePassword: storePassword.trim(),
    signAlg,
  };
}

/**
 * 【工程约束 / 防误报】G-M0-01 鸿蒙动态签名注入插件：
 * 1. 优先读取 CI Secrets 环境变量（OHOS_SIGN_*），其次回退本地未跟踪文件 ohos/signing/signing.local.json；
 * 2. 任一渠道完整提供签名材料时，在节点评估期动态向 buildProfileOpt 注入 release 签名并绑定 products[0]；
 * 3. 均未提供时保持 build-profile.json5 空 signingConfigs，保障干净克隆无证书亦可编译未签名 HAP。
 */
function fortunebootSigningInjectorPlugin() {
  return {
    pluginId: 'fortuneboot.ohos.signing.injector',
    apply(appNode: any) {
      const material =
        resolveSigningMaterialFromEnv() ?? resolveSigningMaterialFromLocalFile();
      if (!material) {
        return;
      }

      const applyToContext = (targetNode: any) => {
        const pluginId = OhosPluginId?.OHOS_APP_PLUGIN ?? 'ohos.app.plugin';
        const appContext = targetNode?.getContext?.(pluginId);
        if (
          !appContext ||
          typeof appContext.getBuildProfileOpt !== 'function' ||
          typeof appContext.setBuildProfileOpt !== 'function'
        ) {
          return;
        }

        const buildProfileOpt = appContext.getBuildProfileOpt() ?? {};
        buildProfileOpt.app = buildProfileOpt.app ?? {};

        const existingConfigs = Array.isArray(buildProfileOpt.app.signingConfigs)
          ? buildProfileOpt.app.signingConfigs.filter(
              (cfg: any) => cfg?.name !== 'release',
            )
          : [];
        buildProfileOpt.app.signingConfigs = [
          ...existingConfigs,
          {
            name: 'release',
            type: 'HarmonyOS',
            material,
          },
        ];

        if (
          Array.isArray(buildProfileOpt.app.products) &&
          buildProfileOpt.app.products.length > 0
        ) {
          buildProfileOpt.app.products[0] = {
            ...buildProfileOpt.app.products[0],
            signingConfig: 'release',
          };
        }

        appContext.setBuildProfileOpt(buildProfileOpt);
      };

      if (typeof appNode?.afterNodeEvaluate === 'function') {
        appNode.afterNodeEvaluate((evaluatedNode: any) => {
          applyToContext(evaluatedNode ?? appNode);
        });
      } else {
        applyToContext(appNode);
      }
    },
  };
}

export default {
  system: appTasks, /* Built-in plugin of Hvigor. It cannot be modified. */
  plugins: [
    flutterHvigorPlugin(path.dirname(__dirname)),
    fortunebootSigningInjectorPlugin(),
  ],
};