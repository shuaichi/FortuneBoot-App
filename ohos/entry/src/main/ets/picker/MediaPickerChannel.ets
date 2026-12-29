import common from '@ohos.app.ability.common';
import fs from '@ohos.file.fs';
import picker from '@ohos.file.picker';
import photoAccessHelper from '@ohos.file.photoAccessHelper';
import { FlutterEngine } from '@ohos/flutter_ohos';
import MethodCall from '@ohos/flutter_ohos/src/main/ets/plugin/common/MethodCall';
import MethodChannel, {
  MethodCallHandler,
  MethodResult,
} from '@ohos/flutter_ohos/src/main/ets/plugin/common/MethodChannel';

const MEDIA_PICKER_CHANNEL_NAME: string = 'com.fortuneboot/media_picker';

/**
 * 鸿蒙原生「系统图库选图 (photoAccessHelper.PhotoViewPicker)」与「本地文档选取 (picker.DocumentViewPicker)」分流通道桥。
 * 全程采用系统安全 Picker URI 零宽泛存储权限读取，严格保持 `module.json5` 三形态结构不变。
 */
export class MediaPickerChannel implements MethodCallHandler {
  private channel: MethodChannel | null = null;
  private context: common.UIAbilityContext | null = null;

  static register(
    engine: FlutterEngine,
    context: common.UIAbilityContext,
  ): MediaPickerChannel {
    const bridge = new MediaPickerChannel();
    bridge.context = context;
    bridge.channel = new MethodChannel(
      engine.getDartExecutor(),
      MEDIA_PICKER_CHANNEL_NAME,
    );
    bridge.channel.setMethodCallHandler(bridge);
    return bridge;
  }

  onMethodCall(call: MethodCall, result: MethodResult): void {
    if (call.method === 'pickImageFromGallery') {
      const maxImagesObj: Object | null = call.argument('maxImages');
      const maxImages: number = typeof maxImagesObj === 'number'
        ? Math.max(1, Math.min(10, maxImagesObj))
        : 1;
      this.handlePickImageFromGallery(maxImages, result);
      return;
    }
    if (call.method === 'pickDocumentFile') {
      const maxFilesObj: Object | null = call.argument('maxFiles');
      const maxFiles: number = typeof maxFilesObj === 'number'
        ? Math.max(1, Math.min(10, maxFilesObj))
        : 10;
      this.handlePickDocumentFile(maxFiles, result);
      return;
    }
    result.notImplemented();
  }

  private handlePickImageFromGallery(maxImages: number, result: MethodResult): void {
    try {
      const photoSelectOptions = new photoAccessHelper.PhotoSelectOptions();
      photoSelectOptions.MIMETypes = photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE;
      photoSelectOptions.maxSelectNumber = maxImages;
      const photoPicker = new photoAccessHelper.PhotoViewPicker();
      photoPicker
        .select(photoSelectOptions)
        .then((selectResult: photoAccessHelper.PhotoSelectResult) => {
          const uris: Array<string> = selectResult.photoUris ?? [];
          result.success(this.readUrisToPayloads(uris, 'photo.jpg'));
        })
        .catch(() => {
          result.success([]);
        });
    } catch (_) {
      result.success([]);
    }
  }

  private handlePickDocumentFile(maxFiles: number, result: MethodResult): void {
    const ctx = this.context;
    try {
      const docOptions = new picker.DocumentSelectOptions();
      docOptions.maxSelectNumber = maxFiles;
      const docPicker = ctx !== null
        ? new picker.DocumentViewPicker(ctx)
        : new picker.DocumentViewPicker();
      docPicker
        .select(docOptions)
        .then((uris: Array<string>) => {
          result.success(this.readUrisToPayloads(uris ?? [], 'document.pdf'));
        })
        .catch(() => {
          result.success([]);
        });
    } catch (_) {
      result.success([]);
    }
  }

  private readUrisToPayloads(
    uris: Array<string>,
    fallbackName: string,
  ): Array<Record<string, Object>> {
    const items: Array<Record<string, Object>> = [];
    for (let i = 0; i < uris.length; i++) {
      const uri: string = uris[i];
      if (!uri || uri.length === 0) {
        continue;
      }
      let file: fs.File | null = null;
      try {
        file = fs.openSync(uri, fs.OpenMode.READ_ONLY);
        const stat = fs.statSync(file.fd);
        const size: number = stat.size;
        if (size <= 0) {
          continue;
        }
        const buf = new ArrayBuffer(size);
        fs.readSync(file.fd, buf);
        const rawSeg = decodeURIComponent(uri.split('/').pop() ?? fallbackName);
        const fileName: string = rawSeg.length > 0 ? rawSeg : fallbackName;
        const item: Record<string, Object> = {
          'fileName': fileName,
          'sizeBytes': size,
          'bytes': new Uint8Array(buf),
        };
        items.push(item);
      } catch (_) {
        // 忽略单个读取异常，保证零崩溃返回
      } finally {
        if (file !== null) {
          try {
            fs.closeSync(file);
          } catch (_) {
          }
        }
      }
    }
    return items;
  }
}
