import common from '@ohos.app.ability.common';
import { DesktopWidgetChannel } from './DesktopWidgetChannel';
import { DesktopWidgetEvents } from './DesktopWidgetEvents';
import {
  DesktopWidgetSnapshot,
  DesktopWidgetStore,
  FORM_NAME_DAY,
  FORM_NAME_MONTH,
  WidgetCursorRow,
} from './DesktopWidgetStore';

/**
 * 【安全红线 / v3.0 图 7F 架构升级】
 * 已彻底移除旧版从共享偏好读取明文会话令牌及在卡片扩展进程中直接发起未钉扎原生网络请求的代码！
 * 一切服务端通信唯一由主进程经 256-bit DER 指纹钉扎的 `AUTHENTICATED_HTTPS` 隧道完成后，
 * 将预脱敏快照写入 `EL2 RdbStore` 的 `widget_snapshot_v3` 表；
 * `FormExtensionAbility` 独立进程翻月/翻年（场景 B）**仅允许更新 `widget_cursors_v3` 游标表**，
 * 并通过事件总线通知主进程在下次活跃时经钉扎信道补推对应账期快照，严禁反向篡改 `widget_snapshot_v3`。
 */
export class DesktopWidgetCalendarSync {
  static async shiftMonthCursorOnly(
    context: common.Context,
    formId: string,
    formName: string,
    delta: number,
  ): Promise<DesktopWidgetSnapshot> {
    const cursors = await DesktopWidgetStore.readWidgetCursorsEl2(context);
    const snapMap = await DesktopWidgetStore.readDesensitizedSnapshotMapEl2(context);
    const now = new Date();
    const existing = cursors[formId];

    let baseYear = existing !== undefined && existing.calendarYear >= 1900
      ? existing.calendarYear
      : (snapMap !== null && Number(snapMap['calendarYear']) >= 1900
          ? Number(snapMap['calendarYear'])
          : now.getFullYear());
    let baseMonth = existing !== undefined && existing.calendarMonth >= 1 && existing.calendarMonth <= 12
      ? existing.calendarMonth
      : (snapMap !== null && Number(snapMap['calendarMonth']) >= 1
          ? Number(snapMap['calendarMonth'])
          : (now.getMonth() + 1));

    baseMonth += delta;
    while (baseMonth < 1) {
      baseMonth += 12;
      baseYear -= 1;
    }
    while (baseMonth > 12) {
      baseMonth -= 12;
      baseYear += 1;
    }
    if (baseYear < 1900) {
      baseYear = 1900;
    }
    if (baseYear > 2100) {
      baseYear = 2100;
    }

    const nextCursor = new WidgetCursorRow();
    nextCursor.formId = formId;
    nextCursor.formName = formName.length > 0 ? formName : FORM_NAME_DAY;
    nextCursor.calendarYear = baseYear;
    nextCursor.calendarMonth = baseMonth;
    nextCursor.yearViewYear = existing !== undefined && existing.yearViewYear >= 1900
      ? existing.yearViewYear
      : baseYear;
    nextCursor.selectedOrderId = existing !== undefined ? existing.selectedOrderId : 0;

    // 严格仅写 widget_cursors_v3，绝不写 widget_snapshot_v3
    await DesktopWidgetStore.upsertWidgetCursorOnlyEl2(context, nextCursor);
    DesktopWidgetEvents.publishMonthChanged(baseYear, baseMonth);
    DesktopWidgetChannel.notifyMonthChanged(baseYear, baseMonth);

    return await DesktopWidgetStore.readCombinedSnapshotForForm(context, formId);
  }

  static async shiftYearCursorOnly(
    context: common.Context,
    formId: string,
    formName: string,
    delta: number,
  ): Promise<DesktopWidgetSnapshot> {
    const cursors = await DesktopWidgetStore.readWidgetCursorsEl2(context);
    const snapMap = await DesktopWidgetStore.readDesensitizedSnapshotMapEl2(context);
    const now = new Date();
    const existing = cursors[formId];

    let baseYear = existing !== undefined && existing.yearViewYear >= 1900
      ? existing.yearViewYear
      : (snapMap !== null && Number(snapMap['yearViewYear']) >= 1900
          ? Number(snapMap['yearViewYear'])
          : now.getFullYear());
    baseYear = Math.max(1900, Math.min(2100, baseYear + delta));

    const nextCursor = new WidgetCursorRow();
    nextCursor.formId = formId;
    nextCursor.formName = formName.length > 0 ? formName : FORM_NAME_MONTH;
    nextCursor.calendarYear = existing !== undefined && existing.calendarYear >= 1900
      ? existing.calendarYear
      : baseYear;
    nextCursor.calendarMonth = existing !== undefined && existing.calendarMonth >= 1
      ? existing.calendarMonth
      : 1;
    nextCursor.yearViewYear = baseYear;
    nextCursor.selectedOrderId = existing !== undefined ? existing.selectedOrderId : 0;

    // 严格仅写 widget_cursors_v3，绝不写 widget_snapshot_v3
    await DesktopWidgetStore.upsertWidgetCursorOnlyEl2(context, nextCursor);
    DesktopWidgetEvents.publishMonthChanged(baseYear, 1);
    DesktopWidgetChannel.notifyMonthChanged(baseYear, 1);

    return await DesktopWidgetStore.readCombinedSnapshotForForm(context, formId);
  }
}
