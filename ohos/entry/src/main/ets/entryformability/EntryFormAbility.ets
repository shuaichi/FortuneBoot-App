import formBindingData from '@ohos.app.form.formBindingData';
import FormExtensionAbility from '@ohos.app.form.FormExtensionAbility';
import formProvider from '@ohos.app.form.formProvider';
import Want from '@ohos.app.ability.Want';
import { DesktopWidgetCalendarSync } from '../widget/DesktopWidgetCalendarSync';
import { DesktopWidgetOrderSync } from '../widget/DesktopWidgetOrderSync';
import {
  DesktopWidgetStore,
  WidgetCursorRow,
} from '../widget/DesktopWidgetStore';

/**
 * 鸿蒙桌面卡片独立扩展进程 `EntryFormAbility`（严格对齐《卷 C-01 §7.6 UML 图 7F 场景 B》）：
 * 1. `onAddForm` / `onUpdateForm` / `onFormEvent` 首步必查原子墓碑 `clearRequired` 与 `widget_meta_v3.cleared_tombstone`：
 *    只要任一为 `true`，立即无条件刷新并返回 `loggedOutEmptyCard`（零财务数值、零账本/单据标题残留）；
 * 2. 跨进程操作均在 `1.5s` 非阻塞退避锁内执行：一旦 `1.5s` 获锁超时，立即降级渲染 `loggedOutEmptyCard`；
 * 3. 翻月 / 翻年 / 切单据交互**仅允许更新 `widget_cursors_v3` 游标表**，严禁写入 `widget_snapshot_v3` 或发起任何网络请求！
 */
export default class EntryFormAbility extends FormExtensionAbility {
  onAddForm(want: Want): formBindingData.FormBindingData {
    const formId = DesktopWidgetStore.formIdFromWant(want);
    const formName = DesktopWidgetStore.formNameFromWant(want);
    console.info(`EntryFormAbility.onAddForm formId=${formId} formName=${formName}`);

    // 同步首帧默认先返回零数值脱敏空卡防止未校验前闪现旧文本，随后异步走图 7F 场景 B 校验填充
    const safeInitialBinding = DesktopWidgetStore.createLoggedOutEmptyBinding(formName);
    this.renderWithTombstoneAndLockGuard(formId, formName, new NavDelta());
    return safeInitialBinding;
  }

  onUpdateForm(formId: string): void {
    console.info(`EntryFormAbility.onUpdateForm formId=${formId}`);
    this.renderWithTombstoneAndLockGuard(formId, '', new NavDelta());
  }

  onFormEvent(formId: string, message: string): void {
    console.info(`EntryFormAbility.onFormEvent formId=${formId} message=${message}`);
    const nav = EntryFormAbility.parseNav(message);
    this.renderWithTombstoneAndLockGuard(formId, '', nav);
  }

  onRemoveForm(formId: string): void {
    DesktopWidgetStore.tryAcquireCrossProcessLock(this.context, 1500)
      .then(async (acquired: boolean) => {
        if (!acquired) {
          return;
        }
        try {
          await DesktopWidgetStore.removeFormCursorEl2(this.context, formId);
        } finally {
          await DesktopWidgetStore.releaseCrossProcessLock(this.context);
        }
      })
      .catch((e: Object) => {
        console.error(`EntryFormAbility.onRemoveForm failed: ${String(e)}`);
      });
  }

  private renderWithTombstoneAndLockGuard(
    formId: string,
    knownFormName: string,
    nav: NavDelta,
  ): void {
    if (!formId || formId.trim().length === 0) {
      return;
    }
    this.executeScenarioBAsync(formId.trim(), knownFormName, nav).catch((e: Object) => {
      console.error(`EntryFormAbility.executeScenarioBAsync failed: ${String(e)}`);
    });
  }

  private async executeScenarioBAsync(
    formId: string,
    knownFormName: string,
    nav: NavDelta,
  ): Promise<void> {
    const formName = knownFormName.length > 0
      ? knownFormName
      : await DesktopWidgetStore.resolveFormName(this.context, formId);

    // 场景 B 第 1 步：首步读取 clearRequired 与 cleared_tombstone，任一为 true 立即无条件刷为未登录脱敏空卡！
    if (await DesktopWidgetStore.isTombstoneActive(this.context)) {
      await formProvider.updateForm(
        formId,
        DesktopWidgetStore.createLoggedOutEmptyBinding(formName),
      );
      return;
    }

    // 场景 B 第 2 步：1.5s 非阻塞退避获锁，超时立即降级渲染未登录脱敏引导空卡
    const lockAcquired = await DesktopWidgetStore.tryAcquireCrossProcessLock(this.context, 1500);
    if (!lockAcquired) {
      await formProvider.updateForm(
        formId,
        DesktopWidgetStore.createLoggedOutEmptyBinding(formName),
      );
      return;
    }

    try {
      // 获锁后二次复核墓碑，防止等锁期间主进程刚触发登出/改密/注销
      if (await DesktopWidgetStore.isTombstoneActive(this.context)) {
        await formProvider.updateForm(
          formId,
          DesktopWidgetStore.createLoggedOutEmptyBinding(formName),
        );
        return;
      }

      // 场景 B 第 3 步：仅登记/更新 widget_cursors_v3 游标表，严禁写入 widget_snapshot_v3
      if (nav.kind === 'month') {
        const snapshot = await DesktopWidgetCalendarSync.shiftMonthCursorOnly(
          this.context,
          formId,
          formName,
          nav.delta,
        );
        await formProvider.updateForm(
          formId,
          DesktopWidgetStore.toDayBindingData(snapshot),
        );
      } else if (nav.kind === 'year') {
        const snapshot = await DesktopWidgetCalendarSync.shiftYearCursorOnly(
          this.context,
          formId,
          formName,
          nav.delta,
        );
        await formProvider.updateForm(
          formId,
          DesktopWidgetStore.toYearBindingData(snapshot),
        );
      } else if (nav.kind === 'order') {
        const snapshot = await DesktopWidgetOrderSync.cycleOrderCursorOnly(
          this.context,
          formId,
          nav.delta,
        );
        await formProvider.updateForm(
          formId,
          DesktopWidgetStore.toOrderBindingData(snapshot),
        );
      } else {
        const cursors = await DesktopWidgetStore.readWidgetCursorsEl2(this.context);
        if (cursors[formId] === undefined) {
          const initCursor = new WidgetCursorRow();
          initCursor.formId = formId;
          initCursor.formName = formName;
          await DesktopWidgetStore.upsertWidgetCursorOnlyEl2(this.context, initCursor);
        }
        const combined = await DesktopWidgetStore.readCombinedSnapshotForForm(this.context, formId);
        await formProvider.updateForm(
          formId,
          DesktopWidgetStore.bindingForFormName(combined, formName),
        );
      }
    } finally {
      await DesktopWidgetStore.releaseCrossProcessLock(this.context);
    }
  }

  private static parseNav(message: string): NavDelta {
    const result = new NavDelta();
    if (!message || message.length === 0) {
      return result;
    }
    try {
      const parsed: Object = JSON.parse(message) as Object;
      const record = parsed as Record<string, Object>;
      let typeValue: Object | undefined = record['type'];
      if (typeValue === undefined) {
        const params = record['params'];
        if (params !== undefined && typeof params === 'object' && params !== null) {
          typeValue = (params as Record<string, Object>)['type'];
        }
      }
      const type = typeValue !== undefined ? String(typeValue) : '';
      if (type === 'prevMonth') {
        result.kind = 'month';
        result.delta = -1;
        return result;
      }
      if (type === 'nextMonth') {
        result.kind = 'month';
        result.delta = 1;
        return result;
      }
      if (type === 'prevYear') {
        result.kind = 'year';
        result.delta = -1;
        return result;
      }
      if (type === 'nextYear') {
        result.kind = 'year';
        result.delta = 1;
        return result;
      }
      if (type === 'nextOrder' || type === 'prevOrder') {
        result.kind = 'order';
        result.delta = type === 'prevOrder' ? -1 : 1;
        return result;
      }
    } catch (_e) {
      if (message.indexOf('prevMonth') >= 0) {
        result.kind = 'month';
        result.delta = -1;
      } else if (message.indexOf('nextMonth') >= 0) {
        result.kind = 'month';
        result.delta = 1;
      } else if (message.indexOf('prevYear') >= 0) {
        result.kind = 'year';
        result.delta = -1;
      } else if (message.indexOf('nextYear') >= 0) {
        result.kind = 'year';
        result.delta = 1;
      } else if (message.indexOf('prevOrder') >= 0) {
        result.kind = 'order';
        result.delta = -1;
      } else if (message.indexOf('nextOrder') >= 0) {
        result.kind = 'order';
        result.delta = 1;
      }
    }
    return result;
  }
}

class NavDelta {
  kind: string = 'none';
  delta: number = 0;
}
