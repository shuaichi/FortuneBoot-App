import common from '@ohos.app.ability.common';
import formProvider from '@ohos.app.form.formProvider';
import { BusinessError } from '@ohos.base';
import { FlutterEngine } from '@ohos/flutter_ohos';
import MethodCall from '@ohos/flutter_ohos/src/main/ets/plugin/common/MethodCall';
import MethodChannel, {
  MethodCallHandler,
  MethodResult,
} from '@ohos/flutter_ohos/src/main/ets/plugin/common/MethodChannel';
import {
  CalendarMonthAnchor,
  DesktopWidgetStore,
  FORM_NAME_DAY,
  PendingSnapshotMetaRecord,
  UpdateFormsResult,
  WidgetCursorRow,
} from './DesktopWidgetStore';

const CHANNEL_NAME: string = 'fortuneboot/ohos_desktop_widget';
const FORM_NOT_EXIST_CODE: number = 16501001;
const MANUAL_ADD_MESSAGE: string =
  '请长按桌面空白处，选择服务卡片 → 好记 →「统计收支日历」（6×4）';

class AddDesktopResult {
  ok: boolean = false;
  mode: string = 'manual';
  message: string = MANUAL_ADD_MESSAGE;
}

/**
 * 鸿蒙主进程 `MethodChannel('fortuneboot/ohos_desktop_widget')` 原生桥接处理器
 * （1:1 对齐 Flutter L4B `MethodChannelOhosWidgetNativeDriver` 与 UML 图 7F 场景 A/C）。
 */
export class DesktopWidgetChannel implements MethodCallHandler {
  private static active: DesktopWidgetChannel | null = null;
  private channel: MethodChannel | null = null;
  private context: common.Context | null = null;

  static register(engine: FlutterEngine, context: common.Context): DesktopWidgetChannel {
    const bridge = new DesktopWidgetChannel();
    bridge.context = context;
    bridge.channel = new MethodChannel(engine.getDartExecutor(), CHANNEL_NAME);
    bridge.channel.setMethodCallHandler(bridge);
    DesktopWidgetChannel.active = bridge;
    return bridge;
  }

  static notifyMonthChanged(year: number, month: number): void {
    const bridge = DesktopWidgetChannel.active;
    if (bridge === null || bridge.channel === null) {
      return;
    }
    try {
      const payload = new CalendarMonthAnchor();
      payload.year = year;
      payload.month = month;
      bridge.channel.invokeMethod('onCalendarMonthChanged', payload);
    } catch (e) {
      console.error(`DesktopWidgetChannel.notifyMonthChanged failed: ${String(e)}`);
    }
  }

  onMethodCall(call: MethodCall, result: MethodResult): void {
    const context = this.context;
    if (context === null) {
      result.error('no_context', 'Ability context unavailable', null);
      return;
    }

    switch (call.method) {
      case 'readClearRequired':
        DesktopWidgetStore.readClearRequired(context)
          .then((val: boolean) => result.success(val))
          .catch((e: Object) => result.error('read_tombstone_failed', String(e), null));
        return;

      case 'writeClearRequired': {
        const flagRaw: boolean | string | number | null = call.argument('clearRequired');
        const flag = flagRaw === true || flagRaw === 'true' || flagRaw === 1;
        DesktopWidgetStore.writeClearRequired(context, flag)
          .then(() => result.success(null))
          .catch((e: Object) => result.error('write_tombstone_failed', String(e), null));
        return;
      }

      case 'readPendingSnapshotMeta':
        DesktopWidgetStore.readPendingSnapshotMeta(context)
          .then((meta: PendingSnapshotMetaRecord) => {
            const out: Record<string, Object> = {
              'snapshotCaptured': meta.snapshotCaptured,
              'pendingFormIds': meta.pendingFormIds,
              'widgetGeneration': meta.widgetGeneration,
              'clearedTombstone': meta.clearedTombstone,
            };
            result.success(out);
          })
          .catch((e: Object) => result.error('read_meta_failed', String(e), null));
        return;

      case 'writePendingSnapshotMeta': {
        const meta = new PendingSnapshotMetaRecord();
        meta.snapshotCaptured = call.argument('snapshotCaptured') === true;
        const rawIds: Object | null = call.argument('pendingFormIds');
        if (Array.isArray(rawIds)) {
          const parsedIds: string[] = [];
          for (let i = 0; i < rawIds.length; i++) {
            const idStr = String(rawIds[i]).trim();
            if (idStr.length > 0) {
              parsedIds.push(idStr);
            }
          }
          meta.pendingFormIds = parsedIds;
        }
        const genRaw: number | string | null = call.argument('widgetGeneration');
        meta.widgetGeneration = typeof genRaw === 'number' ? genRaw : (Number(genRaw) || 0);
        meta.clearedTombstone = call.argument('clearedTombstone') === true;
        DesktopWidgetStore.writePendingSnapshotMeta(context, meta)
          .then(() => result.success(null))
          .catch((e: Object) => result.error('write_meta_failed', String(e), null));
        return;
      }

      case 'tryAcquireFlock': {
        const timeoutRaw: number | string | null = call.argument('timeoutMs');
        const timeoutMs = typeof timeoutRaw === 'number'
          ? timeoutRaw
          : (Number(timeoutRaw) || 1500);
        DesktopWidgetStore.tryAcquireCrossProcessLock(context, timeoutMs)
          .then((acquired: boolean) => result.success(acquired))
          .catch(() => result.success(false));
        return;
      }

      case 'releaseFlock':
        DesktopWidgetStore.releaseCrossProcessLock(context)
          .then(() => result.success(null))
          .catch(() => result.success(null));
        return;

      case 'readLegacy23Preferences':
        DesktopWidgetStore.readLegacy23Preferences(context)
          .then((prefsMap: Record<string, Object | null>) => result.success(prefsMap))
          .catch((e: Object) => result.error('read_legacy_failed', String(e), null));
        return;

      case 'deleteLegacy23Preferences':
        DesktopWidgetStore.deleteLegacy23Preferences(context)
          .then(() => result.success(null))
          .catch((e: Object) => result.error('delete_legacy_failed', String(e), null));
        return;

      case 'queryHostActiveFormIds':
        DesktopWidgetStore.queryHostActiveFormIds()
          .then((ids: string[]) => result.success(ids))
          .catch(() => result.success([]));
        return;

      case 'clearRdbThreeTables': {
        const genRaw: number | string | null = call.argument('widgetGeneration');
        const gen = typeof genRaw === 'number' ? genRaw : (Number(genRaw) || 1);
        const tomb = call.argument('clearedTombstone') !== false;
        DesktopWidgetStore.clearRdbThreeTablesEl2(context, gen, tomb)
          .then(() => result.success(null))
          .catch((e: Object) => result.error('clear_rdb_failed', String(e), null));
        return;
      }

      case 'readRdbThreeTableRowCounts':
        DesktopWidgetStore.readRdbThreeTableBusinessRowCountsEl2(context)
          .then((counts: Record<string, number>) => result.success(counts))
          .catch((e: Object) => result.error('read_counts_failed', String(e), null));
        return;

      case 'writeDesensitizedSnapshot': {
        const genRaw: number | string | null = call.argument('widgetGeneration');
        const gen = typeof genRaw === 'number' ? genRaw : (Number(genRaw) || 1);
        const payloadObj: Object | null = call.argument('payload');
        const payloadMap = (payloadObj !== null && typeof payloadObj === 'object')
          ? (payloadObj as Record<string, Object>)
          : ({} as Record<string, Object>);
        DesktopWidgetStore.writeDesensitizedSnapshotEl2(context, gen, payloadMap)
          .then(() => result.success(null))
          .catch((e: Object) => result.error('write_snapshot_failed', String(e), null));
        return;
      }

      case 'readDesensitizedSnapshot':
        DesktopWidgetStore.readDesensitizedSnapshotMapEl2(context)
          .then((snapMap: Record<string, Object> | null) => result.success(snapMap))
          .catch(() => result.success(null));
        return;

      case 'readWidgetCursors':
        DesktopWidgetStore.readWidgetCursorsEl2(context)
          .then((cursors: Record<string, WidgetCursorRow>) => {
            const out: Record<string, Object> = {};
            const keys = Object.keys(cursors);
            for (let i = 0; i < keys.length; i++) {
              const c = cursors[keys[i]];
              const item: Record<string, Object> = {
                'formId': c.formId,
                'formName': c.formName,
                'calendarYear': c.calendarYear,
                'calendarMonth': c.calendarMonth,
                'yearViewYear': c.yearViewYear,
                'selectedOrderId': c.selectedOrderId,
              };
              out[keys[i]] = item;
            }
            result.success(out);
          })
          .catch(() => result.success({}));
        return;

      case 'upsertWidgetCursorOnly': {
        const cursor = new WidgetCursorRow();
        const formIdRaw: string | null = call.argument('formId');
        cursor.formId = formIdRaw !== null ? String(formIdRaw).trim() : '';
        const formNameRaw: string | null = call.argument('formName');
        cursor.formName = formNameRaw !== null && String(formNameRaw).length > 0
          ? String(formNameRaw)
          : FORM_NAME_DAY;
        cursor.calendarYear = Number(call.argument('calendarYear')) || 0;
        cursor.calendarMonth = Number(call.argument('calendarMonth')) || 0;
        cursor.yearViewYear = Number(call.argument('yearViewYear')) || 0;
        cursor.selectedOrderId = Number(call.argument('selectedOrderId')) || 0;
        DesktopWidgetStore.upsertWidgetCursorOnlyEl2(context, cursor)
          .then(() => result.success(null))
          .catch((e: Object) => result.error('upsert_cursor_failed', String(e), null));
        return;
      }

      case 'updateForm':
        this.handleSingleFormIpcUpdate(context, call, result);
        return;

      case 'publishNow':
        DesktopWidgetStore.publishToForms(context)
          .then((updated: number) => {
            const payload = new UpdateFormsResult();
            payload.updated = updated;
            result.success(payload);
          })
          .catch((e: Object) => result.error('publish_failed', String(e), null));
        return;

      case 'requestAddToDesktop': {
        const payload = new AddDesktopResult();
        result.success(payload);
        return;
      }

      case 'isSupported':
        result.success(true);
        return;

      default:
        result.notImplemented();
    }
  }

  private handleSingleFormIpcUpdate(
    context: common.Context,
    call: MethodCall,
    result: MethodResult,
  ): void {
    const formIdRaw: string | number | null = call.argument('formId');
    const formId = formIdRaw !== null ? String(formIdRaw).trim() : '';
    if (formId.length === 0) {
      result.error('invalid_form_id', 'formId is empty', null);
      return;
    }
    const payloadObj: Object | null = call.argument('payload');
    const payloadMap = (payloadObj !== null && typeof payloadObj === 'object')
      ? (payloadObj as Record<string, Object>)
      : ({} as Record<string, Object>);

    const isEmptyCard = payloadMap['state'] === 'loggedOutEmptyCard' ||
      payloadMap['clearedTombstone'] === true;

    DesktopWidgetStore.resolveFormName(context, formId)
      .then(async (formName: string) => {
        const binding = isEmptyCard
          ? DesktopWidgetStore.createLoggedOutEmptyBinding(formName)
          : DesktopWidgetStore.bindingForFormName(
              DesktopWidgetStore.snapshotFromMap(payloadMap),
              formName,
            );
        await formProvider.updateForm(formId, binding);
        result.success(0);
      })
      .catch((err: Object) => {
        const bizErr = err as BusinessError;
        if (bizErr && bizErr.code === FORM_NOT_EXIST_CODE) {
          DesktopWidgetStore.removeFormCursorEl2(context, formId).catch(() => {});
          result.success(FORM_NOT_EXIST_CODE);
          return;
        }
        const errMsg = String(err);
        if (errMsg.indexOf(`${FORM_NOT_EXIST_CODE}`) >= 0) {
          DesktopWidgetStore.removeFormCursorEl2(context, formId).catch(() => {});
          result.success(FORM_NOT_EXIST_CODE);
          return;
        }
        result.error('ipc_update_failed', errMsg, null);
      });
  }
}
