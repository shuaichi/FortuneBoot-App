import common from '@ohos.app.ability.common';
import contextConstant from '@ohos.app.ability.contextConstant';
import formBindingData from '@ohos.app.form.formBindingData';
import formInfo from '@ohos.app.form.formInfo';
import formProvider from '@ohos.app.form.formProvider';
import Want from '@ohos.app.ability.Want';
import dataPreferences from '@ohos.data.preferences';
import relationalStore from '@ohos.data.relationalStore';
import fs from '@ohos.file.fs';

/**
 * 【安全红线 / v3.0 图 7F 架构升级】
 * 1. 旧版明文 Preferences 库 `'fortuneboot_desktop_widget'`（23 键）仅保留只读采集与物理销毁接口，严禁再向其写入任何财务数据；
 * 2. v3.0 全面切换至 `AreaMode.EL2` 加密分区 `RdbStore`（开启 `WAL` 日志模式）三张物理隔离表：
 *    - `widget_snapshot_v3`：仅主进程场景 A 写入经 256-bit 钉扎 HTTPS 拉取并预脱敏的财务快照；
 *    - `widget_meta_v3`：维护单调递增 `generation`、`cleared_tombstone` 墓碑位与更新时间；
 *    - `widget_cursors_v3`：仅记录各 `formId` 的卡片类型、当前浏览年月与选中单据游标（场景 B 仅允许更新本表）；
 * 3. 跨进程互斥采用 `1.5s` 预算非阻塞退避文件锁（`widget_ipc.lock`），获锁超时立即降级或延迟补推，零主线程阻塞。
 */
export const LEGACY_PREFERENCES_NAME: string = 'fortuneboot_desktop_widget';
export const FORM_NOT_EXIST_ERROR_CODE: number = 16501001;
export const WIDGET_WIPE_CONFIRMED_TAG: string = 'WIDGET_WIPE_CONFIRMED';
const TOMBSTONE_PREFERENCES_NAME: string = 'fortuneboot_widget_tombstone_v3';
const RDB_DB_NAME: string = 'fortuneboot_widget_el2_v3.db';
const IPC_LOCK_DIR_NAME: string = 'fortuneboot_widget_ipc_v3.lockdir';

const KEY_TOMBSTONE_CLEAR_REQUIRED: string = 'clearRequired';
const KEY_TOMBSTONE_SNAPSHOT_CAPTURED: string = 'snapshotCaptured';
const KEY_TOMBSTONE_PENDING_IDS: string = 'pendingFormIdsJson';
const KEY_TOMBSTONE_GENERATION: string = 'widgetGeneration';
const KEY_TOMBSTONE_CLEARED_FLAG: string = 'clearedTombstone';

export const LEGACY_23_KEYS: string[] = [
  'formIds',
  'subtitle',
  'hideAmounts',
  'updatedAt',
  'bookId',
  'monthTitle',
  'weekdays',
  'cellsJson',
  'monthIncomeText',
  'monthExpenseText',
  'netAssetsText',
  'groupId',
  'calendarYear',
  'calendarMonth',
  'yearTitle',
  'yearCellsJson',
  'yearIncomeText',
  'yearExpenseText',
  'yearViewYear',
  'ordersPacked',
  'orderSelections',
  'defaultOrderId',
  'formNames',
];

export const FORM_NAME_DAY: string = 'income_expense_calendar_card';
export const FORM_NAME_STATS_DAY: string = 'stats_income_expense_calendar_card';
export const FORM_NAME_MONTH: string = 'month_income_expense_calendar_card';
export const FORM_NAME_ORDER: string = 'reimbursement_order_card';

export class DesktopWidgetSnapshot {
  subtitle: string = '未登录 · 点击打开好记完成安全验证';
  hideAmounts: boolean = true;
  updatedAt: string = '';
  bookId: number = 0;
  groupId: number = 0;
  monthTitle: string = '收支日历';
  weekdays: string = '一二三四五六日';
  cellsJson: string = '[]';
  monthIncomeText: string = '¥ ••••';
  monthExpenseText: string = '¥ ••••';
  netAssetsText: string = '¥ ••••';
  calendarYear: number = 0;
  calendarMonth: number = 0;
  yearTitle: string = '年度收支';
  yearCellsJson: string = '[]';
  yearIncomeText: string = '¥ ••••';
  yearExpenseText: string = '¥ ••••';
  yearViewYear: number = 0;
  ordersPacked: string = '';
  orderSelections: string = '';
  defaultOrderId: number = 0;
}

export class WidgetCursorRow {
  formId: string = '';
  formName: string = FORM_NAME_DAY;
  calendarYear: number = 0;
  calendarMonth: number = 0;
  yearViewYear: number = 0;
  selectedOrderId: number = 0;
}

export class PendingSnapshotMetaRecord {
  snapshotCaptured: boolean = false;
  pendingFormIds: string[] = [];
  widgetGeneration: number = 0;
  clearedTombstone: boolean = false;
}

export class CalendarMonthAnchor {
  year: number = 0;
  month: number = 0;
}

export class UpdateFormsResult {
  updated: number = 0;
}

const CREATE_TABLE_SNAPSHOT_V3: string =
  'CREATE TABLE IF NOT EXISTS widget_snapshot_v3 (' +
  'slot_id INTEGER PRIMARY KEY, ' +
  'payload_json TEXT NOT NULL, ' +
  'hide_amounts INTEGER NOT NULL DEFAULT 1, ' +
  'updated_at TEXT NOT NULL DEFAULT \'\'' +
  ')';

const CREATE_TABLE_META_V3: string =
  'CREATE TABLE IF NOT EXISTS widget_meta_v3 (' +
  'meta_id INTEGER PRIMARY KEY, ' +
  'generation INTEGER NOT NULL DEFAULT 0, ' +
  'cleared_tombstone INTEGER NOT NULL DEFAULT 1, ' +
  'updated_at TEXT NOT NULL DEFAULT \'\'' +
  ')';

const CREATE_TABLE_CURSORS_V3: string =
  'CREATE TABLE IF NOT EXISTS widget_cursors_v3 (' +
  'form_id TEXT PRIMARY KEY, ' +
  'form_name TEXT NOT NULL, ' +
  'calendar_year INTEGER NOT NULL DEFAULT 0, ' +
  'calendar_month INTEGER NOT NULL DEFAULT 0, ' +
  'year_view_year INTEGER NOT NULL DEFAULT 0, ' +
  'selected_order_id INTEGER NOT NULL DEFAULT 0' +
  ')';

export class DesktopWidgetStore {
  private static heldLockPath: string = '';

  static monthPacked(year: number, month: number, now: Date = new Date()): string {
    const mm = month < 10 ? `0${month}` : `${month}`;
    const isCurrent = now.getFullYear() === year && (now.getMonth() + 1) === month;
    const todayDay = isCurrent ? now.getDate() : 0;
    return `${year}-${mm}|${todayDay}|`;
  }

  static monthTitle(year: number, month: number): string {
    return `${year}年${month}月`;
  }

  static yearTitleOf(year: number): string {
    return `${year}年`;
  }

  static yearPacked(year: number, now: Date = new Date()): string {
    const currentMonth = now.getFullYear() === year ? now.getMonth() + 1 : 0;
    return `${year}|${currentMonth}|`;
  }

  /**
   * 构造零财务数值、零账本/单据标题残留的未登录脱敏空卡快照（`loggedOutEmptyCard`）。
   */
  static createLoggedOutEmptySnapshot(): DesktopWidgetSnapshot {
    const empty = new DesktopWidgetSnapshot();
    const now = new Date();
    empty.calendarYear = now.getFullYear();
    empty.calendarMonth = now.getMonth() + 1;
    empty.yearViewYear = now.getFullYear();
    empty.hideAmounts = true;
    empty.subtitle = '未登录 · 点击打开好记完成安全验证';
    empty.monthTitle = '收支日历';
    empty.yearTitle = '年度收支';
    empty.cellsJson = '[]';
    empty.yearCellsJson = '[]';
    empty.ordersPacked = '';
    empty.orderSelections = '';
    empty.monthIncomeText = '¥ ••••';
    empty.monthExpenseText = '¥ ••••';
    empty.yearIncomeText = '¥ ••••';
    empty.yearExpenseText = '¥ ••••';
    empty.netAssetsText = '¥ ••••';
    empty.updatedAt = '';
    return empty;
  }

  static createLoggedOutEmptyBinding(formName: string): formBindingData.FormBindingData {
    const empty = DesktopWidgetStore.createLoggedOutEmptySnapshot();
    if (DesktopWidgetStore.isOrderForm(formName)) {
      const json =
        '{"orderTitle":"报销与借贷单据"' +
        ',"orderOutText":"¥ ••••"' +
        ',"orderInText":"¥ ••••"' +
        ',"updatedAt":""' +
        ',"subtitle":' + JSON.stringify(empty.subtitle) +
        '}';
      return formBindingData.createFormBindingData(json);
    }
    if (DesktopWidgetStore.isMonthForm(formName)) {
      return DesktopWidgetStore.toYearBindingData(empty);
    }
    return DesktopWidgetStore.toDayBindingData(empty);
  }

  private static resolveEl2Context(context: common.Context): common.Context {
    let resolved: common.Context = context;
    try {
      const appCtx = context.getApplicationContext();
      if (appCtx) {
        resolved = appCtx;
      }
    } catch (_e) {
      resolved = context;
    }
    try {
      resolved.area = contextConstant.AreaMode.EL2;
    } catch (_e) {
      // 宿主已锁定 EL2 分区时保持原值
    }
    return resolved;
  }

  private static async openTombstonePreferences(
    context: common.Context,
  ): Promise<dataPreferences.Preferences> {
    const el2 = DesktopWidgetStore.resolveEl2Context(context);
    try {
      await dataPreferences.removePreferencesFromCache(el2, TOMBSTONE_PREFERENCES_NAME);
    } catch (_e) {
      // ignore cache miss
    }
    return await dataPreferences.getPreferences(el2, TOMBSTONE_PREFERENCES_NAME);
  }

  private static async openRdbStoreEl2(
    context: common.Context,
  ): Promise<relationalStore.RdbStore> {
    const el2 = DesktopWidgetStore.resolveEl2Context(context);
    const config: relationalStore.StoreConfig = {
      name: RDB_DB_NAME,
      securityLevel: relationalStore.SecurityLevel.S2,
    };
    const store = await relationalStore.getRdbStore(el2, config);
    try {
      await store.executeSql('PRAGMA journal_mode = WAL');
    } catch (_e) {
      // WAL 已开启
    }
    await store.executeSql(CREATE_TABLE_SNAPSHOT_V3);
    await store.executeSql(CREATE_TABLE_META_V3);
    await store.executeSql(CREATE_TABLE_CURSORS_V3);
    return store;
  }

  // ===========================================================================
  // 跨进程 1.5s 非阻塞退避锁（widget_ipc.lock）
  // ===========================================================================

  private static resolveLockDirPath(context: common.Context): string {
    const el2 = DesktopWidgetStore.resolveEl2Context(context);
    return `${el2.filesDir}/${IPC_LOCK_DIR_NAME}`;
  }

  static async tryAcquireCrossProcessLock(
    context: common.Context,
    timeoutMs: number = 1500,
  ): Promise<boolean> {
    const lockPath = DesktopWidgetStore.resolveLockDirPath(context);
    const deadline = Date.now() + Math.max(50, Math.min(timeoutMs, 1500));
    let backoffMs = 20;
    while (Date.now() <= deadline) {
      try {
        // POSIX mkdir 在同一文件系统下具备跨进程原子互斥语义
        fs.mkdirSync(lockPath);
        DesktopWidgetStore.heldLockPath = lockPath;
        return true;
      } catch (_e) {
        if (Date.now() + backoffMs > deadline) {
          break;
        }
        await DesktopWidgetStore.sleepNonBlocking(backoffMs);
        backoffMs = Math.min(150, backoffMs * 2);
      }
    }
    return false;
  }

  static async releaseCrossProcessLock(context: common.Context): Promise<void> {
    const lockPath = DesktopWidgetStore.heldLockPath.length > 0
      ? DesktopWidgetStore.heldLockPath
      : DesktopWidgetStore.resolveLockDirPath(context);
    DesktopWidgetStore.heldLockPath = '';
    try {
      fs.rmdirSync(lockPath);
    } catch (_e) {
      // 未持有或已释放
    }
  }

  private static sleepNonBlocking(ms: number): Promise<void> {
    return new Promise<void>((resolve) => {
      setTimeout(() => resolve(), ms);
    });
  }

  // ===========================================================================
  // 图 7F 原子墓碑 clearRequired 与删前 pendingFormIdsSnapshot 持久化
  // ===========================================================================

  static async readClearRequired(context: common.Context): Promise<boolean> {
    const prefs = await DesktopWidgetStore.openTombstonePreferences(context);
    const val = await prefs.get(KEY_TOMBSTONE_CLEAR_REQUIRED, false);
    return val === true || val === 'true' || val === 1;
  }

  static async writeClearRequired(context: common.Context, value: boolean): Promise<void> {
    const prefs = await DesktopWidgetStore.openTombstonePreferences(context);
    await prefs.put(KEY_TOMBSTONE_CLEAR_REQUIRED, value);
    await prefs.flush();
  }

  static async readPendingSnapshotMeta(
    context: common.Context,
  ): Promise<PendingSnapshotMetaRecord> {
    const prefs = await DesktopWidgetStore.openTombstonePreferences(context);
    const rec = new PendingSnapshotMetaRecord();
    const captured = await prefs.get(KEY_TOMBSTONE_SNAPSHOT_CAPTURED, false);
    rec.snapshotCaptured = captured === true || captured === 'true';
    const rawIds = await prefs.get(KEY_TOMBSTONE_PENDING_IDS, '[]');
    if (typeof rawIds === 'string' && rawIds.length > 0) {
      try {
        const parsed: Object = JSON.parse(rawIds) as Object;
        if (Array.isArray(parsed)) {
          const ids: string[] = [];
          for (let i = 0; i < parsed.length; i++) {
            const item = String(parsed[i]).trim();
            if (item.length > 0) {
              ids.push(item);
            }
          }
          rec.pendingFormIds = ids;
        }
      } catch (_e) {
        rec.pendingFormIds = [];
      }
    }
    const gen = await prefs.get(KEY_TOMBSTONE_GENERATION, 0);
    rec.widgetGeneration = typeof gen === 'number' ? gen : Number(gen) || 0;
    const cleared = await prefs.get(KEY_TOMBSTONE_CLEARED_FLAG, false);
    rec.clearedTombstone = cleared === true || cleared === 'true';

    // 同步合并 RdbStore widget_meta_v3 中的 cleared_tombstone 与 generation
    try {
      const store = await DesktopWidgetStore.openRdbStoreEl2(context);
      const predicates = new relationalStore.RdbPredicates('widget_meta_v3');
      predicates.equalTo('meta_id', 1);
      const rs = await store.query(predicates);
      try {
        if (rs.goToFirstRow()) {
          const rdbGen = rs.getLong(rs.getColumnIndex('generation'));
          const rdbTomb = rs.getLong(rs.getColumnIndex('cleared_tombstone'));
          if (rdbGen > rec.widgetGeneration) {
            rec.widgetGeneration = rdbGen;
          }
          if (rdbTomb === 1) {
            rec.clearedTombstone = true;
          }
        }
      } finally {
        rs.close();
      }
    } catch (_e) {
      // Rdb 尚未初始化时以 Tombstone Preferences 为准
    }
    return rec;
  }

  static async writePendingSnapshotMeta(
    context: common.Context,
    meta: PendingSnapshotMetaRecord,
  ): Promise<void> {
    const prefs = await DesktopWidgetStore.openTombstonePreferences(context);
    await prefs.put(KEY_TOMBSTONE_SNAPSHOT_CAPTURED, meta.snapshotCaptured);
    await prefs.put(KEY_TOMBSTONE_PENDING_IDS, JSON.stringify(meta.pendingFormIds));
    await prefs.put(KEY_TOMBSTONE_GENERATION, meta.widgetGeneration);
    await prefs.put(KEY_TOMBSTONE_CLEARED_FLAG, meta.clearedTombstone);
    await prefs.flush();
  }

  /**
   * 场景 B 首步门禁：只要 `clearRequired` 或 `widget_meta_v3.cleared_tombstone` 任一为 `true`，立即判定墓碑激活。
   */
  static async isTombstoneActive(context: common.Context): Promise<boolean> {
    if (await DesktopWidgetStore.readClearRequired(context)) {
      return true;
    }
    const meta = await DesktopWidgetStore.readPendingSnapshotMeta(context);
    return meta.clearedTombstone;
  }

  // ===========================================================================
  // 旧版 'fortuneboot_desktop_widget' 23 键只读采集与物理清零（场景 C 专用）
  // ===========================================================================

  static async readLegacy23Preferences(
    context: common.Context,
  ): Promise<Record<string, Object | null>> {
    const out: Record<string, Object | null> = {};
    const el2 = DesktopWidgetStore.resolveEl2Context(context);
    try {
      await dataPreferences.removePreferencesFromCache(el2, LEGACY_PREFERENCES_NAME);
    } catch (_e) {
      // ignore
    }
    try {
      const prefs = await dataPreferences.getPreferences(el2, LEGACY_PREFERENCES_NAME);
      for (let i = 0; i < LEGACY_23_KEYS.length; i++) {
        const key = LEGACY_23_KEYS[i];
        const hasKey = await prefs.has(key);
        if (hasKey) {
          const val = await prefs.get(key, '');
          out[key] = val as Object;
        } else {
          out[key] = null;
        }
      }
    } catch (_e) {
      for (let i = 0; i < LEGACY_23_KEYS.length; i++) {
        out[LEGACY_23_KEYS[i]] = null;
      }
    }
    return out;
  }

  static async deleteLegacy23Preferences(context: common.Context): Promise<void> {
    const el2 = DesktopWidgetStore.resolveEl2Context(context);
    try {
      const prefs = await dataPreferences.getPreferences(el2, LEGACY_PREFERENCES_NAME);
      for (let i = 0; i < LEGACY_23_KEYS.length; i++) {
        await prefs.delete(LEGACY_23_KEYS[i]);
      }
      await prefs.clear();
      await prefs.flush();
    } catch (_e) {
      // ignore if file already deleted
    }
    try {
      await dataPreferences.deletePreferences(el2, LEGACY_PREFERENCES_NAME);
    } catch (_e) {
      // ignore
    }
  }

  // ===========================================================================
  // EL2 RdbStore 三表物理隔离读写（widget_snapshot_v3 / widget_meta_v3 / widget_cursors_v3）
  // ===========================================================================

  /**
   * 场景 A（主进程独占）：在事务内写入预脱敏快照至 `widget_snapshot_v3` 并推进 `widget_meta_v3(generation++, cleared_tombstone=0)`。
   */
  static async writeDesensitizedSnapshotEl2(
    context: common.Context,
    generation: number,
    payload: Record<string, Object>,
  ): Promise<void> {
    const store = await DesktopWidgetStore.openRdbStoreEl2(context);
    const hideFlag = payload['hideAmounts'] === true ? 1 : 0;
    const nowStr = new Date().toISOString();
    store.beginTransaction();
    try {
      const snapPred = new relationalStore.RdbPredicates('widget_snapshot_v3');
      await store.delete(snapPred);
      const snapValues: relationalStore.ValuesBucket = {
        'slot_id': 1,
        'payload_json': JSON.stringify(payload),
        'hide_amounts': hideFlag,
        'updated_at': nowStr,
      };
      await store.insert('widget_snapshot_v3', snapValues);

      const metaPred = new relationalStore.RdbPredicates('widget_meta_v3');
      await store.delete(metaPred);
      const metaValues: relationalStore.ValuesBucket = {
        'meta_id': 1,
        'generation': generation,
        'cleared_tombstone': 0,
        'updated_at': nowStr,
      };
      await store.insert('widget_meta_v3', metaValues);
      store.commit();
    } catch (e) {
      store.rollBack();
      throw e as Error;
    }
  }

  /**
   * 只读读取 `widget_snapshot_v3` 当前脱敏快照（无记录或处于墓碑态时返回 `null`）。
   */
  static async readDesensitizedSnapshotMapEl2(
    context: common.Context,
  ): Promise<Record<string, Object> | null> {
    const store = await DesktopWidgetStore.openRdbStoreEl2(context);
    const pred = new relationalStore.RdbPredicates('widget_snapshot_v3');
    pred.equalTo('slot_id', 1);
    const rs = await store.query(pred);
    try {
      if (!rs.goToFirstRow()) {
        return null;
      }
      const rawJson = rs.getString(rs.getColumnIndex('payload_json'));
      if (!rawJson || rawJson.length === 0) {
        return null;
      }
      return JSON.parse(rawJson) as Record<string, Object>;
    } catch (_e) {
      return null;
    } finally {
      rs.close();
    }
  }

  /**
   * 场景 C（清表与置墓碑）：在事务内清空 `widget_snapshot_v3` 与 `widget_cursors_v3`，并在 `widget_meta_v3` 记录 `cleared_tombstone = 1`。
   */
  static async clearRdbThreeTablesEl2(
    context: common.Context,
    generation: number,
    clearedTombstone: boolean,
  ): Promise<void> {
    const store = await DesktopWidgetStore.openRdbStoreEl2(context);
    const nowStr = new Date().toISOString();
    store.beginTransaction();
    try {
      await store.delete(new relationalStore.RdbPredicates('widget_snapshot_v3'));
      await store.delete(new relationalStore.RdbPredicates('widget_cursors_v3'));
      await store.delete(new relationalStore.RdbPredicates('widget_meta_v3'));
      const metaValues: relationalStore.ValuesBucket = {
        'meta_id': 1,
        'generation': generation,
        'cleared_tombstone': clearedTombstone ? 1 : 0,
        'updated_at': nowStr,
      };
      await store.insert('widget_meta_v3', metaValues);
      store.commit();
    } catch (e) {
      store.rollBack();
      throw e as Error;
    }
  }

  /**
   * 三重回读核验项 ②：返回三张表残留的非墓碑业务数据行数（`widget_meta_v3` 仅统计 `cleared_tombstone == 0` 的活跃元数据行）。
   */
  static async readRdbThreeTableBusinessRowCountsEl2(
    context: common.Context,
  ): Promise<Record<string, number>> {
    const store = await DesktopWidgetStore.openRdbStoreEl2(context);
    const counts: Record<string, number> = {
      'widget_snapshot_v3': 0,
      'widget_meta_v3': 0,
      'widget_cursors_v3': 0,
    };

    const snapRs = await store.query(new relationalStore.RdbPredicates('widget_snapshot_v3'));
    try {
      counts['widget_snapshot_v3'] = snapRs.rowCount;
    } finally {
      snapRs.close();
    }

    const curRs = await store.query(new relationalStore.RdbPredicates('widget_cursors_v3'));
    try {
      counts['widget_cursors_v3'] = curRs.rowCount;
    } finally {
      curRs.close();
    }

    const metaPred = new relationalStore.RdbPredicates('widget_meta_v3');
    metaPred.equalTo('cleared_tombstone', 0);
    const metaRs = await store.query(metaPred);
    try {
      counts['widget_meta_v3'] = metaRs.rowCount;
    } finally {
      metaRs.close();
    }
    return counts;
  }

  /**
   * 场景 B 专属：**仅更新 `widget_cursors_v3` 游标表**，绝对不触碰 `widget_snapshot_v3`！
   */
  static async upsertWidgetCursorOnlyEl2(
    context: common.Context,
    cursor: WidgetCursorRow,
  ): Promise<void> {
    if (!cursor.formId || cursor.formId.trim().length === 0) {
      return;
    }
    const store = await DesktopWidgetStore.openRdbStoreEl2(context);
    const pred = new relationalStore.RdbPredicates('widget_cursors_v3');
    pred.equalTo('form_id', cursor.formId.trim());
    await store.delete(pred);
    const values: relationalStore.ValuesBucket = {
      'form_id': cursor.formId.trim(),
      'form_name': cursor.formName.length > 0 ? cursor.formName : FORM_NAME_DAY,
      'calendar_year': cursor.calendarYear,
      'calendar_month': cursor.calendarMonth,
      'year_view_year': cursor.yearViewYear,
      'selected_order_id': cursor.selectedOrderId,
    };
    await store.insert('widget_cursors_v3', values);
  }

  static async readWidgetCursorsEl2(
    context: common.Context,
  ): Promise<Record<string, WidgetCursorRow>> {
    const store = await DesktopWidgetStore.openRdbStoreEl2(context);
    const out: Record<string, WidgetCursorRow> = {};
    const rs = await store.query(new relationalStore.RdbPredicates('widget_cursors_v3'));
    try {
      while (rs.goToNextRow()) {
        const row = new WidgetCursorRow();
        row.formId = rs.getString(rs.getColumnIndex('form_id'));
        row.formName = rs.getString(rs.getColumnIndex('form_name'));
        row.calendarYear = rs.getLong(rs.getColumnIndex('calendar_year'));
        row.calendarMonth = rs.getLong(rs.getColumnIndex('calendar_month'));
        row.yearViewYear = rs.getLong(rs.getColumnIndex('year_view_year'));
        row.selectedOrderId = rs.getLong(rs.getColumnIndex('selected_order_id'));
        if (row.formId.length > 0) {
          out[row.formId] = row;
        }
      }
    } finally {
      rs.close();
    }
    return out;
  }

  static async removeFormCursorEl2(context: common.Context, formId: string): Promise<void> {
    if (!formId || formId.trim().length === 0) {
      return;
    }
    const store = await DesktopWidgetStore.openRdbStoreEl2(context);
    const pred = new relationalStore.RdbPredicates('widget_cursors_v3');
    pred.equalTo('form_id', formId.trim());
    await store.delete(pred);
  }

  static async queryHostActiveFormIds(): Promise<string[]> {
    const ids: string[] = [];
    try {
      const running = await formProvider.getPublishedRunningFormInfos();
      for (let i = 0; i < running.length; i++) {
        const id = running[i].formId;
        if (id && ids.indexOf(id) < 0) {
          ids.push(id);
        }
      }
    } catch (_e) {
      // 宿主无驻留卡片或权限未激活时返回空数组
    }
    return ids;
  }

  static async resolveFormName(context: common.Context, formId: string): Promise<string> {
    try {
      const cursors = await DesktopWidgetStore.readWidgetCursorsEl2(context);
      const existing = cursors[formId];
      if (existing !== undefined && existing.formName.length > 0) {
        return existing.formName;
      }
    } catch (_e) {
      // fallback to formProvider
    }
    try {
      const running = await formProvider.getPublishedRunningFormInfos();
      for (let i = 0; i < running.length; i++) {
        if (running[i].formId === formId && running[i].formName) {
          return running[i].formName;
        }
      }
    } catch (_e) {
      // ignore
    }
    return FORM_NAME_DAY;
  }

  /**
   * 结合 `widget_snapshot_v3`（只读快照）与 `widget_cursors_v3`（单卡游标）合成渲染模型。
   */
  static async readCombinedSnapshotForForm(
    context: common.Context,
    formId: string,
  ): Promise<DesktopWidgetSnapshot> {
    if (await DesktopWidgetStore.isTombstoneActive(context)) {
      return DesktopWidgetStore.createLoggedOutEmptySnapshot();
    }
    const rawMap = await DesktopWidgetStore.readDesensitizedSnapshotMapEl2(context);
    if (rawMap === null) {
      return DesktopWidgetStore.createLoggedOutEmptySnapshot();
    }
    const snap = DesktopWidgetStore.snapshotFromMap(rawMap);
    const cursors = await DesktopWidgetStore.readWidgetCursorsEl2(context);
    const cursor = cursors[formId];
    if (cursor !== undefined) {
      if (cursor.calendarYear >= 1900 && cursor.calendarMonth >= 1 && cursor.calendarMonth <= 12) {
        if (cursor.calendarYear !== snap.calendarYear || cursor.calendarMonth !== snap.calendarMonth) {
          snap.calendarYear = cursor.calendarYear;
          snap.calendarMonth = cursor.calendarMonth;
          snap.monthTitle = DesktopWidgetStore.monthTitle(cursor.calendarYear, cursor.calendarMonth);
          snap.cellsJson = DesktopWidgetStore.monthPacked(cursor.calendarYear, cursor.calendarMonth);
          snap.monthIncomeText = snap.hideAmounts ? '¥ ••••' : '—';
          snap.monthExpenseText = snap.hideAmounts ? '¥ ••••' : '—';
          snap.subtitle = '打开好记同步该月明细';
        }
      }
      if (cursor.yearViewYear >= 1900 && cursor.yearViewYear !== snap.yearViewYear) {
        snap.yearViewYear = cursor.yearViewYear;
        snap.yearTitle = DesktopWidgetStore.yearTitleOf(cursor.yearViewYear);
        snap.yearCellsJson = DesktopWidgetStore.yearPacked(cursor.yearViewYear);
        snap.yearIncomeText = snap.hideAmounts ? '¥ ••••' : '—';
        snap.yearExpenseText = snap.hideAmounts ? '¥ ••••' : '—';
        snap.subtitle = '打开好记同步该年明细';
      }
      if (cursor.selectedOrderId > 0) {
        snap.defaultOrderId = cursor.selectedOrderId;
      }
    }
    return snap;
  }

  static snapshotFromMap(map: Record<string, Object>): DesktopWidgetSnapshot {
    const snap = DesktopWidgetStore.createLoggedOutEmptySnapshot();
    snap.hideAmounts = map['hideAmounts'] === true || map['hideAmounts'] === 'true';
    if (typeof map['subtitle'] === 'string') {
      snap.subtitle = String(map['subtitle']);
    }
    if (typeof map['updatedAt'] === 'string') {
      snap.updatedAt = String(map['updatedAt']);
    }
    if (typeof map['monthTitle'] === 'string' && String(map['monthTitle']).length > 0) {
      snap.monthTitle = String(map['monthTitle']);
    }
    if (typeof map['weekdays'] === 'string' && String(map['weekdays']).length > 0) {
      snap.weekdays = String(map['weekdays']);
    }
    if (typeof map['cellsJson'] === 'string') {
      snap.cellsJson = String(map['cellsJson']);
    }
    if (typeof map['monthIncomeText'] === 'string') {
      snap.monthIncomeText = snap.hideAmounts ? '¥ ••••' : String(map['monthIncomeText']);
    }
    if (typeof map['monthExpenseText'] === 'string') {
      snap.monthExpenseText = snap.hideAmounts ? '¥ ••••' : String(map['monthExpenseText']);
    }
    if (typeof map['netAssetsText'] === 'string') {
      snap.netAssetsText = snap.hideAmounts ? '¥ ••••' : String(map['netAssetsText']);
    }
    if (typeof map['yearTitle'] === 'string' && String(map['yearTitle']).length > 0) {
      snap.yearTitle = String(map['yearTitle']);
    }
    if (typeof map['yearCellsJson'] === 'string') {
      snap.yearCellsJson = String(map['yearCellsJson']);
    }
    if (typeof map['yearIncomeText'] === 'string') {
      snap.yearIncomeText = snap.hideAmounts ? '¥ ••••' : String(map['yearIncomeText']);
    }
    if (typeof map['yearExpenseText'] === 'string') {
      snap.yearExpenseText = snap.hideAmounts ? '¥ ••••' : String(map['yearExpenseText']);
    }
    if (typeof map['ordersPacked'] === 'string') {
      snap.ordersPacked = String(map['ordersPacked']);
    }
    const calY = Number(map['calendarYear']);
    if (!Number.isNaN(calY) && calY >= 1900) {
      snap.calendarYear = calY;
    }
    const calM = Number(map['calendarMonth']);
    if (!Number.isNaN(calM) && calM >= 1 && calM <= 12) {
      snap.calendarMonth = calM;
    }
    const viewY = Number(map['yearViewYear']);
    if (!Number.isNaN(viewY) && viewY >= 1900) {
      snap.yearViewYear = viewY;
    }
    const defOrd = Number(map['defaultOrderId'] ?? map['selectedOrderId']);
    if (!Number.isNaN(defOrd) && defOrd > 0) {
      snap.defaultOrderId = defOrd;
    }
    return snap;
  }

  static isDayForm(formName: string): boolean {
    return formName === FORM_NAME_DAY ||
      formName === FORM_NAME_STATS_DAY ||
      formName.indexOf('stats_income_expense_calendar') >= 0;
  }

  static isMonthForm(formName: string): boolean {
    return formName === FORM_NAME_MONTH || formName.indexOf('month_income_expense') >= 0;
  }

  static isOrderForm(formName: string): boolean {
    return formName === FORM_NAME_ORDER || formName.indexOf('reimbursement_order') >= 0;
  }

  static toDayBindingData(snapshot: DesktopWidgetSnapshot): formBindingData.FormBindingData {
    const monthIncome = snapshot.hideAmounts ? '¥ ••••' : snapshot.monthIncomeText;
    const monthExpense = snapshot.hideAmounts ? '¥ ••••' : snapshot.monthExpenseText;
    const netAssets = snapshot.hideAmounts ? '¥ ••••' : snapshot.netAssetsText;
    const json =
      '{"monthTitle":' + JSON.stringify(snapshot.monthTitle) +
      ',"weekdays":' + JSON.stringify(snapshot.weekdays) +
      ',"cellsJson":' + JSON.stringify(snapshot.cellsJson) +
      ',"monthIncomeText":' + JSON.stringify(monthIncome) +
      ',"monthExpenseText":' + JSON.stringify(monthExpense) +
      ',"netAssetsText":' + JSON.stringify(netAssets) +
      ',"updatedAt":' + JSON.stringify(snapshot.updatedAt) +
      ',"subtitle":' + JSON.stringify(snapshot.subtitle) +
      '}';
    return formBindingData.createFormBindingData(json);
  }

  static toYearBindingData(snapshot: DesktopWidgetSnapshot): formBindingData.FormBindingData {
    const yearIncome = snapshot.hideAmounts ? '¥ ••••' : snapshot.yearIncomeText;
    const yearExpense = snapshot.hideAmounts ? '¥ ••••' : snapshot.yearExpenseText;
    const netAssets = snapshot.hideAmounts ? '¥ ••••' : snapshot.netAssetsText;
    const json =
      '{"yearTitle":' + JSON.stringify(snapshot.yearTitle) +
      ',"yearCellsJson":' + JSON.stringify(snapshot.yearCellsJson) +
      ',"yearIncomeText":' + JSON.stringify(yearIncome) +
      ',"yearExpenseText":' + JSON.stringify(yearExpense) +
      ',"netAssetsText":' + JSON.stringify(netAssets) +
      ',"updatedAt":' + JSON.stringify(snapshot.updatedAt) +
      ',"subtitle":' + JSON.stringify(snapshot.subtitle) +
      '}';
    return formBindingData.createFormBindingData(json);
  }

  static toOrderBindingData(snapshot: DesktopWidgetSnapshot): formBindingData.FormBindingData {
    let title = '报销与借贷单据';
    let outText = snapshot.hideAmounts ? '¥ ••••' : '—';
    let inText = snapshot.hideAmounts ? '¥ ••••' : '—';
    const packed = snapshot.ordersPacked;
    if (!snapshot.hideAmounts && packed.length > 0) {
      const parts = packed.split(';');
      for (let i = 0; i < parts.length; i++) {
        const fields = parts[i].split('|');
        if (fields.length < 4) {
          continue;
        }
        const id = Number(fields[0]);
        if (i === 0 || id === snapshot.defaultOrderId) {
          title = fields[1].length > 0 ? fields[1] : '报销与借贷单据';
          outText = fields[2] === '*' ? '¥ ••••' : DesktopWidgetStore.centsToText(Number(fields[2]));
          inText = fields[3] === '*' ? '¥ ••••' : DesktopWidgetStore.centsToText(Number(fields[3]));
          if (id === snapshot.defaultOrderId) {
            break;
          }
        }
      }
    }
    const json =
      '{"orderTitle":' + JSON.stringify(title) +
      ',"orderOutText":' + JSON.stringify(outText) +
      ',"orderInText":' + JSON.stringify(inText) +
      ',"updatedAt":' + JSON.stringify(snapshot.updatedAt) +
      ',"subtitle":' + JSON.stringify(snapshot.subtitle) +
      '}';
    return formBindingData.createFormBindingData(json);
  }

  private static centsToText(cents: number): string {
    if (Number.isNaN(cents)) {
      return '—';
    }
    return (cents / 100).toFixed(2);
  }

  static bindingForFormName(
    snapshot: DesktopWidgetSnapshot,
    formName: string,
  ): formBindingData.FormBindingData {
    if (DesktopWidgetStore.isOrderForm(formName)) {
      return DesktopWidgetStore.toOrderBindingData(snapshot);
    }
    if (DesktopWidgetStore.isMonthForm(formName)) {
      return DesktopWidgetStore.toYearBindingData(snapshot);
    }
    return DesktopWidgetStore.toDayBindingData(snapshot);
  }

  /**
   * 仅在墓碑非激活时向宿主在册卡片推送 `EL2 RdbStore` 当前脱敏快照；若墓碑激活则统一推送 `loggedOutEmptyCard`。
   */
  static async publishToForms(context: common.Context): Promise<number> {
    const tombstone = await DesktopWidgetStore.isTombstoneActive(context);
    const activeIds = await DesktopWidgetStore.queryHostActiveFormIds();
    let updated = 0;
    for (let i = 0; i < activeIds.length; i++) {
      const formId = activeIds[i];
      const formName = await DesktopWidgetStore.resolveFormName(context, formId);
      try {
        const binding = tombstone
          ? DesktopWidgetStore.createLoggedOutEmptyBinding(formName)
          : DesktopWidgetStore.bindingForFormName(
              await DesktopWidgetStore.readCombinedSnapshotForForm(context, formId),
              formName,
            );
        await formProvider.updateForm(formId, binding);
        updated++;
      } catch (e) {
        const msg = String(e);
        if (msg.indexOf(String(FORM_NOT_EXIST_ERROR_CODE)) >= 0) {
          await DesktopWidgetStore.removeFormCursorEl2(context, formId);
        }
        console.error(`DesktopWidgetStore.publishToForms failed for ${formId}: ${msg}`);
      }
    }
    return updated;
  }

  static formIdFromWant(want: Want): string {
    const params = want.parameters;
    if (!params) {
      return '';
    }
    let identity: Object | string | number | undefined =
      params[formInfo.FormParam.IDENTITY_KEY];
    if (identity === undefined || identity === null) {
      identity = params['ohos.extra.param.key.form_identity'];
    }
    if (identity === undefined || identity === null) {
      return '';
    }
    return String(identity);
  }

  static formNameFromWant(want: Want): string {
    const params = want.parameters;
    if (!params) {
      return FORM_NAME_DAY;
    }
    let name: Object | string | number | undefined = params[formInfo.FormParam.NAME_KEY];
    if (name === undefined || name === null) {
      name = params['ohos.extra.param.key.form_name'];
    }
    if (name === undefined || name === null) {
      return FORM_NAME_DAY;
    }
    return String(name);
  }
}
