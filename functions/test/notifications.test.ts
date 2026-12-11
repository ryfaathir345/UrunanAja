import assert from 'node:assert/strict';
import test from 'node:test';

import {
  buildChoreReminderNotification,
  buildDebtReminderNotification,
  buildNewBillNotification,
  classifyDebtReminderMilestone,
  extractInvalidTokens,
  formatRupiah,
  getCurrentWibWeekKey,
} from '../src/notifications';

test('formatRupiah memformat angka utuh tanpa desimal', () => {
  assert.equal(formatRupiah(50000), 'Rp 50.000');
  assert.equal(formatRupiah(0), 'Rp 0');
});

test('getCurrentWibWeekKey menghitung hari Senin WIB secara konsisten', () => {
  // Minggu 2026-12-13 20:00 UTC = Senin 2026-12-14 03:00 WIB -> minggu 2026-12-14
  const mondayWibEarly = new Date('2026-12-13T20:00:00.000Z');
  assert.equal(getCurrentWibWeekKey(mondayWibEarly), '2026-12-14');

  // Minggu 2026-12-13 10:00 UTC = Minggu 2026-12-13 17:00 WIB -> masih minggu 2026-12-07
  const sundayWib = new Date('2026-12-13T10:00:00.000Z');
  assert.equal(getCurrentWibWeekKey(sundayWib), '2026-12-07');
});

test('classifyDebtReminderMilestone hanya memicu tepat di hari ke-3 dan hari ke-7', () => {
  const createdAt = new Date('2026-12-01T05:00:00.000Z'); // 1 Des 12:00 WIB

  assert.equal(
    classifyDebtReminderMilestone(
      { status: 'belum_bayar', createdAt },
      new Date('2026-12-03T02:00:00.000Z'), // hari ke-2 WIB
    ),
    null,
  );

  assert.equal(
    classifyDebtReminderMilestone(
      { status: 'belum_bayar', createdAt },
      new Date('2026-12-04T02:00:00.000Z'), // hari ke-3 WIB
    ),
    'day3',
  );

  assert.equal(
    classifyDebtReminderMilestone(
      {
        status: 'belum_bayar',
        createdAt,
        reminderDay3SentAt: 'already-sent',
      },
      new Date('2026-12-04T02:00:00.000Z'), // duplikat hari ke-3 dicegah
    ),
    null,
  );

  assert.equal(
    classifyDebtReminderMilestone(
      { status: 'menunggu_konfirmasi', createdAt },
      new Date('2026-12-08T02:00:00.000Z'), // hari ke-7 WIB
    ),
    'day7',
  );

  assert.equal(
    classifyDebtReminderMilestone(
      { status: 'lunas', createdAt },
      new Date('2026-12-04T02:00:00.000Z'), // lunas tidak dikirimi pengingat
    ),
    null,
  );
});

test('Pesan notifikasi memakai nada sopan bahasa Indonesia & data deep-link', () => {
  const newBill = buildNewBillNotification({
    householdId: 'kos_1',
    householdName: 'Kontrakan Melati',
    transactionId: 'tx_1',
    expenseTitle: 'Token Listrik',
    amount: 50000,
  });
  assert.match(newBill.body, /Rp 50\.000/);
  assert.match(newBill.body, /Kontrakan Melati/);
  assert.equal(newBill.data.transactionId, 'tx_1');

  const day3 = buildDebtReminderNotification({
    milestone: 'day3',
    householdId: 'kos_1',
    householdName: 'Kontrakan Melati',
    transactionId: 'tx_1',
    labelName: 'Indomaret',
    amount: 45000,
  });
  assert.match(day3.body, /sekadar mengingatkan dengan ramah/i);

  const chore = buildChoreReminderNotification({
    householdId: 'kos_1',
    householdName: 'Kontrakan Melati',
    weekKey: '2026-12-07',
    task: 'Buang sampah',
  });
  assert.equal(chore.data.type, 'chore_reminder');
  assert.match(chore.body, /Buang sampah/);
});

test('extractInvalidTokens mendeteksi token FCM kedaluwarsa untuk dibersihkan', () => {
  const invalid = extractInvalidTokens(
    ['tok_ok', 'tok_unreg', 'tok_bad'],
    [
      { success: true },
      {
        success: false,
        error: { code: 'messaging/registration-token-not-registered' },
      },
      {
        success: false,
        error: { code: 'messaging/invalid-registration-token' },
      },
    ],
  );
  assert.deepEqual(invalid, ['tok_unreg', 'tok_bad']);
});
