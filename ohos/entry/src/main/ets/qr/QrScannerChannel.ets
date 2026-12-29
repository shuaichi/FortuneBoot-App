import common from '@ohos.app.ability.common';
import { BusinessError } from '@ohos.base';
import fs from '@ohos.file.fs';
import fileUri from '@ohos.file.fileuri';
import { detectBarcode, scanBarcode, scanCore } from '@kit.ScanKit';
import { FlutterEngine } from '@ohos/flutter_ohos';
import MethodCall from '@ohos/flutter_ohos/src/main/ets/plugin/common/MethodCall';
import MethodChannel, {
  MethodCallHandler,
  MethodResult,
} from '@ohos/flutter_ohos/src/main/ets/plugin/common/MethodChannel';

const QR_CHANNEL_NAME: string = 'com.fortuneboot/qr_scanner';
const SCAN_USER_CANCELED_CODE: number = 1000500002;

/**
 * 鸿蒙原生内置 `@kit.ScanKit` 扫码与相册选图识码通道桥（`com.fortuneboot/qr_scanner`）。
 * 100% 复用鸿蒙系统内置 ScanKit（原生含手电筒与相册选图入口），无需更改 `module.json5` 既有三形态结构。
 */
export class QrScannerChannel implements MethodCallHandler {
  private channel: MethodChannel | null = null;
  private context: common.UIAbilityContext | null = null;

  static register(
    engine: FlutterEngine,
    context: common.UIAbilityContext,
  ): QrScannerChannel {
    const bridge = new QrScannerChannel();
    bridge.context = context;
    bridge.channel = new MethodChannel(engine.getDartExecutor(), QR_CHANNEL_NAME);
    bridge.channel.setMethodCallHandler(bridge);
    return bridge;
  }

  onMethodCall(call: MethodCall, result: MethodResult): void {
    if (call.method === 'scanQrFromCamera') {
      this.handleScanFromCamera(result);
      return;
    }
    if (call.method === 'decodeQrFromImageBytes') {
      this.handleDecodeFromBytes(call, result);
      return;
    }
    result.notImplemented();
  }

  private handleScanFromCamera(result: MethodResult): void {
    const ctx = this.context;
    if (ctx === null) {
      result.success({ unsupported: true, errorMessage: 'Missing UIAbilityContext' });
      return;
    }
    const options: scanBarcode.ScanOptions = {
      scanTypes: [scanCore.ScanType.QR_CODE],
      enableMultiMode: false,
      enableAlbum: true,
    };
    try {
      scanBarcode
        .startScanForResult(ctx, options)
        .then((scanResult: scanBarcode.ScanResult) => {
          const text: string = (scanResult.originalValue ?? '').trim();
          if (text.length > 0) {
            result.success({ rawValue: text });
          } else {
            result.success({ cancelled: true });
          }
        })
        .catch((err: BusinessError) => {
          if (err && err.code === SCAN_USER_CANCELED_CODE) {
            result.success({ cancelled: true });
            return;
          }
          result.success({
            cancelled: true,
            errorMessage: err ? `${err.code}: ${err.message}` : 'Scan cancelled',
          });
        });
    } catch (e) {
      result.success({ unsupported: true, errorMessage: String(e) });
    }
  }

  private handleDecodeFromBytes(call: MethodCall, result: MethodResult): void {
    const ctx = this.context;
    if (ctx === null) {
      result.success({ unsupported: true });
      return;
    }
    const rawBytes: Uint8Array | null = call.argument('bytes') as Uint8Array | null;
    if (rawBytes === null || rawBytes.byteLength === 0) {
      result.success({ noQrFound: true });
      return;
    }
    const tempPath: string = `${ctx.cacheDir}/fortune_qr_decode_${Date.now()}.png`;
    try {
      const file = fs.openSync(
        tempPath,
        fs.OpenMode.CREATE | fs.OpenMode.READ_WRITE | fs.OpenMode.TRUNC,
      );
      fs.writeSync(file.fd, rawBytes.buffer);
      fs.closeSync(file);

      const inputImage: detectBarcode.InputImage = {
        uri: fileUri.getUriFromPath(tempPath),
      };
      const options: scanBarcode.ScanOptions = {
        scanTypes: [scanCore.ScanType.QR_CODE],
        enableMultiMode: false,
        enableAlbum: false,
      };
      detectBarcode
        .decode(inputImage, options)
        .then((list: Array<scanBarcode.ScanResult>) => {
          this.safeUnlink(tempPath);
          if (list && list.length > 0) {
            const val: string = (list[0].originalValue ?? '').trim();
            if (val.length > 0) {
              result.success({ rawValue: val });
              return;
            }
          }
          result.success({ noQrFound: true });
        })
        .catch(() => {
          this.safeUnlink(tempPath);
          result.success({ noQrFound: true });
        });
    } catch (_) {
      this.safeUnlink(tempPath);
      result.success({ noQrFound: true });
    }
  }

  private safeUnlink(path: string): void {
    try {
      if (fs.accessSync(path)) {
        fs.unlinkSync(path);
      }
    } catch (_) {
      // 忽略临时文件清理异常
    }
  }
}
