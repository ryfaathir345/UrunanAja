import * as admin from 'firebase-admin';
import { FieldValue, Timestamp } from 'firebase-admin/firestore';
import { setGlobalOptions } from 'firebase-functions/v2';
import { onDocumentCreated } from 'firebase-functions/v2/firestore';
import { onRequest } from 'firebase-functions/v2/https';
import { onSchedule } from 'firebase-functions/v2/scheduler';

import {
  buildChoreReminderNotification,
  buildDebtReminderNotification,
  buildManualNudgeNotification,
  buildNewBillNotification,
  classifyDebtReminderMilestone,
  extractInvalidTokens,
  getCurrentWibWeekKey,
  NotificationPayloadSpec,
} from './notifications';
import {
  ApiDataGateway,
  DebtItemSummary,
  DebtNudgeRecord,
  handleApiRequest,
} from './rest_api';

if (admin.apps.length === 0) {
  admin.initializeApp();
}

setGlobalOptions({ region: 'asia-southeast2' });

const db = admin.firestore();

async function sendMulticastAndPruneTokens(
  uid: string,
  payload: NotificationPayloadSpec,
): Promise<boolean> {
  const userRef = db.collection('users').doc(uid);
  const userSnap = await userRef.get();
  if (!userSnap.exists) return false;

  const userData = userSnap.data() ?? {};
  const rawTokens = Array.isArray(userData.fcmTokens)
    ? userData.fcmTokens.filter((t): t is string => typeof t === 'string' && t.length > 0)
    : [];
  const tokens = Array.from(new Set(rawTokens));
  if (tokens.length === 0) return false;

  const batchResult = await admin.messaging().sendEachForMulticast({
    tokens,
    notification: {
      title: payload.title,
      body: payload.body,
    },
    data: payload.data,
    android: {
      priority: 'high',
      notification: {
        channelId: 'urunanaja_reminders',
      },
    },
  });

  const invalidTokens = extractInvalidTokens(tokens, batchResult.responses);
  if (invalidTokens.length > 0) {
    await userRef.update({
      fcmTokens: FieldValue.arrayRemove(...invalidTokens),
    });
  }

  return batchResult.successCount > 0;
}

const firestoreApiGateway: ApiDataGateway = {
  async verifyBearerToken(token: string): Promise<string | null> {
    try {
      const decoded = await admin.auth().verifyIdToken(token);
      return decoded.uid;
    } catch {
      return null;
    }
  },

  async getUserProfile(uid: string) {
    const snap = await db.collection('users').doc(uid).get();
    if (!snap.exists) return null;
    const data = snap.data() ?? {};
    return {
      uid,
      displayName: String(data.displayName ?? ''),
      email: String(data.email ?? ''),
      phone: typeof data.phone === 'string' ? data.phone : null,
      householdId: typeof data.householdId === 'string' ? data.householdId : null,
    };
  },

  async saveUserFcmToken(uid: string, token: string): Promise<void> {
    await db
      .collection('users')
      .doc(uid)
      .set(
        {
          fcmTokens: FieldValue.arrayUnion(token),
          updatedAt: FieldValue.serverTimestamp(),
        },
        { merge: true },
      );
  },

  async isHouseholdMember(householdId: string, uid: string): Promise<boolean> {
    const memberSnap = await db
      .collection('households')
      .doc(householdId)
      .collection('members')
      .doc(uid)
      .get();
    return memberSnap.exists;
  },

  async isHouseholdCoordinator(
    householdId: string,
    uid: string,
  ): Promise<boolean> {
    const [memberSnap, householdSnap] = await Promise.all([
      db
        .collection('households')
        .doc(householdId)
        .collection('members')
        .doc(uid)
        .get(),
      db.collection('households').doc(householdId).get(),
    ]);
    return (
      memberSnap.data()?.role === 'koordinator' ||
      householdSnap.data()?.createdBy === uid
    );
  },

  async listUnsettledDebts(householdId: string): Promise<DebtItemSummary[]> {
    const snap = await db
      .collection('households')
      .doc(householdId)
      .collection('debts')
      .where('status', 'in', ['belum_bayar', 'menunggu_konfirmasi'])
      .get();

    return snap.docs.map((doc) => {
      const data = doc.data();
      return {
        debtId: String(data.id ?? doc.id),
        transactionId: String(data.transactionId ?? ''),
        fromUid: String(data.fromUid ?? ''),
        toUid: String(data.toUid ?? ''),
        amount: Number(data.amount ?? 0),
        status: String(data.status ?? 'belum_bayar'),
      };
    });
  },

  async getDebtForNudge(
    householdId: string,
    debtId: string,
  ): Promise<DebtNudgeRecord | null> {
    const snap = await db
      .collection('households')
      .doc(householdId)
      .collection('debts')
      .doc(debtId)
      .get();
    if (!snap.exists) return null;
    const data = snap.data() ?? {};
    const lastNudge =
      data.lastNudgeAt instanceof Timestamp ? data.lastNudgeAt.toDate() : null;
    return {
      debtId: String(data.id ?? snap.id),
      householdId: String(data.householdId ?? householdId),
      transactionId: String(data.transactionId ?? ''),
      fromUid: String(data.fromUid ?? ''),
      toUid: String(data.toUid ?? ''),
      amount: Number(data.amount ?? 0),
      status: String(data.status ?? 'belum_bayar'),
      lastNudgeAt: lastNudge,
    };
  },

  async sendDebtNudge({ debt, actorName }): Promise<void> {
    const [householdSnap, txSnap] = await Promise.all([
      db.collection('households').doc(debt.householdId).get(),
      debt.transactionId
        ? db
            .collection('households')
            .doc(debt.householdId)
            .collection('transactions')
            .doc(debt.transactionId)
            .get()
        : Promise.resolve(null),
    ]);

    const householdName = String(householdSnap.data()?.name ?? 'Rumah Bersama');
    const labelName = String(
      txSnap?.data()?.storeName || txSnap?.data()?.title || 'Tagihan Patungan',
    );

    const payload = buildManualNudgeNotification({
      householdId: debt.householdId,
      householdName,
      transactionId: debt.transactionId,
      senderName: actorName,
      labelName,
      amount: debt.amount,
    });

    await sendMulticastAndPruneTokens(debt.fromUid, payload);
    await db
      .collection('households')
      .doc(debt.householdId)
      .collection('debts')
      .doc(debt.debtId)
      .update({
        lastNudgeAt: FieldValue.serverTimestamp(),
      });
  },
};

/** REST API P1-1 di region asia-southeast2 (`/v1/health`, `/v1/users/me`, `/v1/households/:hid/balances/me`). */
export const api = onRequest({ cors: true }, async (req, res) => {
  await handleApiRequest(req, res, firestoreApiGateway);
});

/** Trigger FCM P0-7 saat dokumen utang baru dibuat di `households/{householdId}/debts/{debtId}`. */
export const onDebtCreatedNotify = onDocumentCreated(
  'households/{householdId}/debts/{debtId}',
  async (event) => {
    const snap = event.data;
    if (!snap) return;

    const debt = snap.data();
    const householdId = event.params.householdId;
    const fromUid = String(debt.fromUid ?? '');
    const transactionId = String(debt.transactionId ?? '');
    const amount = Number(debt.amount ?? 0);
    const status = String(debt.status ?? 'belum_bayar');

    if (!fromUid || amount <= 0 || status === 'lunas') {
      return;
    }

    const [householdSnap, txSnap] = await Promise.all([
      db.collection('households').doc(householdId).get(),
      transactionId
        ? db
            .collection('households')
            .doc(householdId)
            .collection('transactions')
            .doc(transactionId)
            .get()
        : Promise.resolve(null),
    ]);

    const householdName = String(householdSnap.data()?.name ?? 'Rumah Bersama');
    const expenseTitle = String(
      txSnap?.data()?.storeName ||
        txSnap?.data()?.title ||
        'Pengeluaran Bersama',
    );

    const payload = buildNewBillNotification({
      householdId,
      householdName,
      transactionId,
      expenseTitle,
      amount,
    });

    await sendMulticastAndPruneTokens(fromUid, payload);
  },
);

/** Scheduler harian P0-7 pengingat tagihan sopan tepat di hari ke-3 & hari ke-7 (09.00 WIB). */
export const sendOverdueDebtReminders = onSchedule(
  {
    schedule: '0 9 * * *',
    timeZone: 'Asia/Jakarta',
  },
  async () => {
    const now = new Date();
    const unsettledSnap = await db
      .collectionGroup('debts')
      .where('status', 'in', ['belum_bayar', 'menunggu_konfirmasi'])
      .get();

    for (const doc of unsettledSnap.docs) {
      const data = doc.data();
      const createdAt =
        data.createdAt instanceof Timestamp
          ? data.createdAt.toDate()
          : null;
      const milestone = classifyDebtReminderMilestone(
        {
          status: String(data.status ?? ''),
          createdAt,
          reminderDay3SentAt: data.reminderDay3SentAt,
          reminderDay7SentAt: data.reminderDay7SentAt,
        },
        now,
      );
      if (!milestone) continue;

      const householdId = String(data.householdId ?? '');
      const transactionId = String(data.transactionId ?? '');
      const fromUid = String(data.fromUid ?? '');
      const amount = Number(data.amount ?? 0);
      if (!householdId || !fromUid || amount <= 0) continue;

      const [householdSnap, txSnap] = await Promise.all([
        db.collection('households').doc(householdId).get(),
        transactionId
          ? db
              .collection('households')
              .doc(householdId)
              .collection('transactions')
              .doc(transactionId)
              .get()
          : Promise.resolve(null),
      ]);

      const householdName = String(householdSnap.data()?.name ?? 'Rumah Bersama');
      const labelName = String(
        txSnap?.data()?.storeName ||
          txSnap?.data()?.title ||
          'Tagihan Patungan',
      );

      const payload = buildDebtReminderNotification({
        milestone,
        householdId,
        householdName,
        transactionId,
        labelName,
        amount,
      });

      const delivered = await sendMulticastAndPruneTokens(fromUid, payload);
      if (delivered) {
        const sentField =
          milestone === 'day3' ? 'reminderDay3SentAt' : 'reminderDay7SentAt';
        await doc.ref.update({
          [sentField]: FieldValue.serverTimestamp(),
        });
      }
    }
  },
);

/** Scheduler harian pengingat piket pukul 07.00 WIB sesuai DEC-023 (resolusi OPN-004). */
export const sendDailyChoreReminders = onSchedule(
  {
    schedule: '0 7 * * *',
    timeZone: 'Asia/Jakarta',
  },
  async () => {
    const now = new Date();
    const weekKey = getCurrentWibWeekKey(now);
    const pendingChoresSnap = await db
      .collectionGroup('chores')
      .where('weekKey', '==', weekKey)
      .where('status', '==', 'belum')
      .get();

    const householdNameCache = new Map<string, string>();

    for (const doc of pendingChoresSnap.docs) {
      const data = doc.data();
      const householdId = String(data.householdId ?? '');
      const assigneeUid = String(data.assigneeUid ?? '');
      const task = String(data.task ?? 'Tugas Piket');
      if (!householdId || !assigneeUid) continue;

      let householdName = householdNameCache.get(householdId);
      if (!householdName) {
        const householdSnap = await db
          .collection('households')
          .doc(householdId)
          .get();
        householdName = String(householdSnap.data()?.name ?? 'Rumah Bersama');
        householdNameCache.set(householdId, householdName);
      }

      const payload = buildChoreReminderNotification({
        householdId,
        householdName,
        weekKey,
        task,
      });

      await sendMulticastAndPruneTokens(assigneeUid, payload);
    }
  },
);
