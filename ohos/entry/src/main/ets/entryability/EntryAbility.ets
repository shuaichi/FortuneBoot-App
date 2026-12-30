import common from '@ohos.app.ability.common';
import Want from '@ohos.app.ability.Want';
import window from '@ohos.window';
import { FlutterAbility, FlutterEngine } from '@ohos/flutter_ohos';
import MethodCall from '@ohos/flutter_ohos/src/main/ets/plugin/common/MethodCall';
import MethodChannel, {
  MethodCallHandler,
  MethodResult,
} from '@ohos/flutter_ohos/src/main/ets/plugin/common/MethodChannel';
import {
  bindScreenCaptureWindow,
  reapplyScreenCaptureProtection,
} from 'fortuneboot_ohos_security';
import { GeneratedPluginRegistrant } from '../plugins/GeneratedPluginRegistrant';
import { MediaPickerChannel } from '../picker/MediaPickerChannel';
import { QrScannerChannel } from '../qr/QrScannerChannel';
import { DesktopWidgetChannel } from '../widget/DesktopWidgetChannel';
import { DesktopWidgetEvents } from '../widget/DesktopWidgetEvents';
import { DesktopWidgetStore } from '../widget/DesktopWidgetStore';

const APP_UPDATER_CHANNEL_NAME: string = 'com.fortuneboot/app_updater';

/**
 * 鸿蒙原生零依赖应用市场与官方 HTTPS 下载页跳转通道（`com.fortuneboot/app_updater`）。
 * 严格白名单校验 `https://` 与 `store://` 协议，阻断一切明文 `http://` 或本地文件 URI。
 */
class OhosAppUpdaterChannelHandler implements MethodCallHandler {
  private context: common.UIAbilityContext;

  constructor(context: common.UIAbilityContext) {
    this.context = context;
  }

  static register(
    engine: FlutterEngine,
    context: common.UIAbilityContext,
  ): MethodChannel {
    const channel = new MethodChannel(
      engine.getDartExecutor(),
      APP_UPDATER_CHANNEL_NAME,
    );
    channel.setMethodCallHandler(new OhosAppUpdaterChannelHandler(context));
    return channel;
  }

  onMethodCall(call: MethodCall, result: MethodResult): void {
    if (call.method === 'openExternalStoreOrUrl') {
      const urlObj: Object | null = call.argument('url');
      const rawUrl: string = typeof urlObj === 'string' ? urlObj.trim() : '';
      this.handleOpenExternalStoreOrUrl(rawUrl, result);
      return;
    }
    if (call.method === 'getApkDownloadCachePath') {
      result.success(null);
      return;
    }
    if (call.method === 'installAndroidApk') {
      result.success(false);
      return;
    }
    result.notImplemented();
  }

  private handleOpenExternalStoreOrUrl(
    rawUrl: string,
    result: MethodResult,
  ): void {
    const lower = rawUrl.toLowerCase();
    const isHttps = lower.startsWith('https://') && rawUrl.length > 8;
    const isStore = lower.startsWith('store://') && rawUrl.length > 8;
    if (!isHttps && !isStore) {
      result.success(false);
      return;
    }

    const primaryWant: Want = isStore
      ? {
          action: 'ohos.want.action.appdetail',
          uri: rawUrl,
        }
      : {
          action: 'ohos.want.action.viewData',
          entities: ['entity.system.browsable'],
          uri: rawUrl,
        };

    try {
      this.context
        .startAbility(primaryWant)
        .then(() => {
          result.success(true);
        })
        .catch(() => {
          if (isStore) {
            const fallbackWant: Want = {
              action: 'ohos.want.action.viewData',
              uri: rawUrl,
            };
            this.context
              .startAbility(fallbackWant)
              .then(() => {
                result.success(true);
              })
              .catch(() => {
                result.success(false);
              });
            return;
          }
          result.success(false);
        });
    } catch (_) {
      result.success(false);
    }
  }
}

export default class EntryAbility extends FlutterAbility {
  onWindowStageCreate(windowStage: window.WindowStage): void {
    super.onWindowStageCreate(windowStage);
    windowStage.getMainWindow().then((mainWindow: window.Window) => {
      bindScreenCaptureWindow(mainWindow);
    }).catch((): void => {
      console.error('Unable to bind screen capture window');
    });
    // 获取 Flutter 渲染视图并把 viewId 写入全局存储，供 ETS 页面读取
    // getFlutterView 由 FlutterAbility 提供
    // 防止异常导致白屏，这里加上兜底日志
    try {
      const flutterView = this.getFlutterView();
      if (flutterView) {
        // 将 viewId 写入 AppStorage，页面端从 AppStorage 获取
        // AppStorage 是全局级别，可在任意页面读取
        AppStorage.SetOrCreate('viewId', flutterView.getId());
      }
    } catch (e) {
      console.error('Failed to get FlutterView:', e);
    }
  }

  onForeground(): void {
    super.onForeground();
    reapplyScreenCaptureProtection();
    // App 回到前台时主动刷新桌面卡片（使用已缓存快照）。
    DesktopWidgetStore.publishToForms(this.context).catch((e: Object) => {
      console.error(`EntryAbility publish desktop widget failed: ${String(e)}`);
    });
  }

  onBackground(): void {
    reapplyScreenCaptureProtection();
    super.onBackground();
  }

  configureFlutterEngine(flutterEngine: FlutterEngine): void {
    super.configureFlutterEngine(flutterEngine);
    GeneratedPluginRegistrant.registerWith(flutterEngine);
    QrScannerChannel.register(flutterEngine, this.context);
    MediaPickerChannel.register(flutterEngine, this.context);
    OhosAppUpdaterChannelHandler.register(flutterEngine, this.context);
    DesktopWidgetChannel.register(flutterEngine, this.context);
    DesktopWidgetEvents.subscribeMonthChanged((year: number, month: number) => {
      DesktopWidgetChannel.notifyMonthChanged(year, month);
    });
  }
}
