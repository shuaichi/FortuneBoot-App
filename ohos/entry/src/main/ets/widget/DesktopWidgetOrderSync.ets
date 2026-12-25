import common from '@ohos.app.ability.common';
import {
  DesktopWidgetSnapshot,
  DesktopWidgetStore,
  FORM_NAME_ORDER,
  WidgetCursorRow,
} from './DesktopWidgetStore';

/**
 * 【安全红线 / v3.0 图 7F 架构升级】
 * 已彻底移除旧版从共享偏好读取明文会话令牌及在卡片扩展进程中直接发起未钉扎原生网络请求的代码！
 * 报销与借贷单据卡片的数据唯一源自 Flutter 主进程经 256-bit DER 指纹钉扎的 `AUTHENTICATED_HTTPS` 隧道拉取后
 * 写入 `EL2 RdbStore` `widget_snapshot_v3` 的预脱敏快照；
 * 卡片侧左右切换单据（场景 B）**仅更新 `widget_cursors_v3` 中的 `selected_order_id` 游标**，绝不反向修改 `widget_snapshot_v3`。
 */
export class DesktopWidgetOrderSync {
  static async cycleOrderCursorOnly(
    context: common.Context,
    formId: string,
    delta: number = 1,
  ): Promise<DesktopWidgetSnapshot> {
    const snapMap = await DesktopWidgetStore.readDesensitizedSnapshotMapEl2(context);
    if (snapMap === null) {
      return DesktopWidgetStore.createLoggedOutEmptySnapshot();
    }

    const packed = typeof snapMap['ordersPacked'] === 'string'
      ? String(snapMap['ordersPacked'])
      : '';
    const orderIds = DesktopWidgetOrderSync.extractOrderIds(packed);
    const cursors = await DesktopWidgetStore.readWidgetCursorsEl2(context);
    const existing = cursors[formId];
    const now = new Date();

    let nextOrderId = existing !== undefined && existing.selectedOrderId > 0
      ? existing.selectedOrderId
      : (Number(snapMap['defaultOrderId']) || 0);

    if (orderIds.length > 0) {
      let currentIdx = orderIds.indexOf(nextOrderId);
      if (currentIdx < 0) {
        currentIdx = 0;
      }
      let nextIdx = (currentIdx + delta) % orderIds.length;
      if (nextIdx < 0) {
        nextIdx += orderIds.length;
      }
      nextOrderId = orderIds[nextIdx];
    }

    const nextCursor = new WidgetCursorRow();
    nextCursor.formId = formId;
    nextCursor.formName = FORM_NAME_ORDER;
    nextCursor.calendarYear = existing !== undefined && existing.calendarYear >= 1900
      ? existing.calendarYear
      : now.getFullYear();
    nextCursor.calendarMonth = existing !== undefined && existing.calendarMonth >= 1
      ? existing.calendarMonth
      : (now.getMonth() + 1);
    nextCursor.yearViewYear = existing !== undefined && existing.yearViewYear >= 1900
      ? existing.yearViewYear
      : now.getFullYear();
    nextCursor.selectedOrderId = nextOrderId;

    // 严格仅写 widget_cursors_v3，绝不修改 widget_snapshot_v3
    await DesktopWidgetStore.upsertWidgetCursorOnlyEl2(context, nextCursor);
    return await DesktopWidgetStore.readCombinedSnapshotForForm(context, formId);
  }

  private static extractOrderIds(packed: string): number[] {
    const ids: number[] = [];
    if (!packed || packed.length === 0) {
      return ids;
    }
    const rows = packed.split(';');
    for (let i = 0; i < rows.length; i++) {
      const fields = rows[i].split('|');
      if (fields.length < 2) {
        continue;
      }
      const id = Number(fields[0]);
      if (!Number.isNaN(id) && id > 0 && ids.indexOf(id) < 0) {
        ids.push(id);
      }
    }
    return ids;
  }
}
