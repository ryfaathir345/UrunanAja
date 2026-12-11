export type DebtReminderMilestone = 'day3' | 'day7';

export interface NotificationPayloadSpec {
  title: string;
  body: string;
  data: Record<string, string>;
}

const WIB_OFFSET_MS = 7 * 60 * 60 * 1000;
const MS_PER_DAY = 24 * 60 * 60 * 1000;

const INVALID_FCM_ERROR_CODES = new Set([
  'messaging/registration-token-not-registered',
  'messaging/invalid-registration-token',
]);

/** Memformat nominal rupiah utuh (tanpa desimal), mis. Rp 50.000. */
export function formatRupiah(amount: number): string {
  const safe = Math.trunc(amount);
  const abs = Math.abs(safe).toString();
  const formatted = abs.replace(/\B(?=(\d{3})+(?!\d))/g, '.');
  return safe < 0 ? `-Rp ${formatted}` : `Rp ${formatted}`;
}

/** Menghitung nomor hari kalender menurut zona waktu WIB (UTC+7). */
export function toWibDayNumber(date: Date): number {
  return Math.floor((date.getTime() + WIB_OFFSET_MS) / MS_PER_DAY);
}

/** Menghitung usia dokumen utang dalam hari kalender WIB. */
export function computeDebtAgeDaysWib(createdAt: Date, now: Date): number {
  return Math.max(0, toWibDayNumber(now) - toWibDayNumber(createdAt));
}

/** Menghitung weekKey Senin (YYYY-MM-DD) dalam zona waktu WIB, selaras dengan klien Flutter. */
export function getCurrentWibWeekKey(now: Date): string {
  const wibDate = new Date(now.getTime() + WIB_OFFSET_MS);
  const dayOfWeek = wibDate.getUTCDay(); // 0=Min, 1=Sen, ...
  const diffFromMonday = dayOfWeek === 0 ? 6 : dayOfWeek - 1;
  wibDate.setUTCDate(wibDate.getUTCDate() - diffFromMonday);
  const y = wibDate.getUTCFullYear();
  const m = String(wibDate.getUTCMonth() + 1).padStart(2, '0');
  const d = String(wibDate.getUTCDate()).padStart(2, '0');
  return `${y}-${m}-${d}`;
}

/**
 * Menentukan apakah utang memenuhi jadwal pengingat otomatis hari ke-3 atau hari ke-7
 * (PRD Bab 6.F & AGENTS.md: dilarang mengirim di luar jadwal hari ke-3 / ke-7).
 */
export function classifyDebtReminderMilestone(
  debt: {
    status?: string;
    createdAt?: Date | null;
    reminderDay3SentAt?: unknown;
    reminderDay7SentAt?: unknown;
  },
  now: Date,
): DebtReminderMilestone | null {
  if (
    debt.status !== 'belum_bayar' &&
    debt.status !== 'menunggu_konfirmasi'
  ) {
    return null;
  }
  if (!debt.createdAt) {
    return null;
  }

  const ageDays = computeDebtAgeDaysWib(debt.createdAt, now);
  if (ageDays === 3 && !debt.reminderDay3SentAt) {
    return 'day3';
  }
  if (ageDays === 7 && !debt.reminderDay7SentAt) {
    return 'day7';
  }
  return null;
}

export function buildNewBillNotification(params: {
  householdId: string;
  householdName: string;
  transactionId: string;
  expenseTitle: string;
  amount: number;
}): NotificationPayloadSpec {
  const nominal = formatRupiah(params.amount);
  return {
    title: `Tagihan Baru: ${params.expenseTitle}`,
    body: `Ada tagihan baru di rumah ${params.householdName}, sebesar ${nominal}. Mohon dicek ya, terima kasih.`,
    data: {
      type: 'new_bill',
      householdId: params.householdId,
      transactionId: params.transactionId,
    },
  };
}

export function buildDebtReminderNotification(params: {
  milestone: DebtReminderMilestone;
  householdId: string;
  householdName: string;
  transactionId: string;
  labelName: string;
  amount: number;
}): NotificationPayloadSpec {
  const nominal = formatRupiah(params.amount);
  const body =
    params.milestone === 'day3'
      ? `Halo, sekadar mengingatkan dengan ramah, tagihan ${params.labelName} sebesar ${nominal} di rumah ${params.householdName} belum tercatat lunas. Terima kasih atas perhatiannya.`
      : `Halo, mohon maaf mengganggu. Tagihan ${params.labelName} sebesar ${nominal} masih menunggu pelunasan. Mohon dicek kembali saat sempat, terima kasih.`;

  return {
    title:
      params.milestone === 'day3'
        ? `Pengingat Tagihan ${params.labelName}`
        : `Pengingat Pelunasan ${params.labelName}`,
    body,
    data: {
      type: `debt_reminder_${params.milestone}`,
      householdId: params.householdId,
      transactionId: params.transactionId,
    },
  };
}

export function buildChoreReminderNotification(params: {
  householdId: string;
  householdName: string;
  weekKey: string;
  task: string;
}): NotificationPayloadSpec {
  return {
    title: `Jadwal Piket: ${params.task}`,
    body: `Selamat pagi! Giliran tugas piket "${params.task}" di rumah ${params.householdName} minggu ini belum ditandai selesai. Semangat ya!`,
    data: {
      type: 'chore_reminder',
      householdId: params.householdId,
      weekKey: params.weekKey,
    },
  };
}

export function buildManualNudgeNotification(params: {
  householdId: string;
  householdName: string;
  transactionId: string;
  senderName: string;
  labelName: string;
  amount: number;
}): NotificationPayloadSpec {
  const nominal = formatRupiah(params.amount);
  return {
    title: `Pengingat dari ${params.senderName}`,
    body: `Halo, ${params.senderName} mengingatkan dengan ramah untuk tagihan ${params.labelName} sebesar ${nominal} di rumah ${params.householdName}. Terima kasih ya!`,
    data: {
      type: 'debt_nudge',
      householdId: params.householdId,
      transactionId: params.transactionId,
    },
  };
}

export function extractInvalidTokens(
  tokens: string[],
  responses: Array<{ success: boolean; error?: { code?: string } }>,
): string[] {
  const invalid: string[] = [];
  for (let i = 0; i < responses.length && i < tokens.length; i++) {
    const res = responses[i];
    const code = res.error?.code;
    if (!res.success && code && INVALID_FCM_ERROR_CODES.has(code)) {
      invalid.push(tokens[i]);
    }
  }
  return invalid;
}
