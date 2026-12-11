export interface ApiRequestLike {
  method: string;
  path: string;
  headers: Record<string, string | string[] | undefined>;
  body?: unknown;
}

export interface ApiResponseLike {
  status(code: number): ApiResponseLike;
  json(payload: unknown): void;
}

export interface DebtItemSummary {
  debtId: string;
  transactionId: string;
  fromUid: string;
  toUid: string;
  amount: number;
  status: string;
}

export interface DebtNudgeRecord {
  debtId: string;
  householdId: string;
  transactionId: string;
  fromUid: string;
  toUid: string;
  amount: number;
  status: string;
  lastNudgeAt: Date | null;
}

export interface ApiDataGateway {
  verifyBearerToken(token: string): Promise<string | null>;
  getUserProfile(uid: string): Promise<{
    uid: string;
    displayName: string;
    email: string;
    phone: string | null;
    householdId: string | null;
  } | null>;
  saveUserFcmToken(uid: string, token: string): Promise<void>;
  isHouseholdMember(householdId: string, uid: string): Promise<boolean>;
  isHouseholdCoordinator(householdId: string, uid: string): Promise<boolean>;
  listUnsettledDebts(householdId: string): Promise<DebtItemSummary[]>;
  getDebtForNudge(
    householdId: string,
    debtId: string,
  ): Promise<DebtNudgeRecord | null>;
  sendDebtNudge(params: {
    debt: DebtNudgeRecord;
    actorUid: string;
    actorName: string;
    sentAt: Date;
  }): Promise<void>;
}

const NUDGE_COOLDOWN_MS = 24 * 60 * 60 * 1000;

function normalizeRoutePath(rawPath: string): string {
  let clean = rawPath.split('?')[0] || '/';
  if (clean.startsWith('/api/')) {
    clean = clean.slice(4);
  } else if (clean === '/api') {
    clean = '/';
  }
  if (clean.length > 1 && clean.endsWith('/')) {
    clean = clean.slice(0, -1);
  }
  return clean;
}

function getHeader(
  headers: Record<string, string | string[] | undefined>,
  name: string,
): string | undefined {
  const target = name.toLowerCase();
  for (const [k, v] of Object.entries(headers)) {
    if (k.toLowerCase() === target) {
      return Array.isArray(v) ? v[0] : v;
    }
  }
  return undefined;
}

function sendError(
  res: ApiResponseLike,
  statusCode: number,
  code: string,
  message: string,
): void {
  res.status(statusCode).json({ error: { code, message } });
}

export async function handleApiRequest(
  req: ApiRequestLike,
  res: ApiResponseLike,
  gateway: ApiDataGateway,
  nowProvider: () => Date = () => new Date(),
): Promise<void> {
  try {
    const method = req.method.toUpperCase();
    const path = normalizeRoutePath(req.path);

    if (method === 'GET' && path === '/v1/health') {
      res.status(200).json({
        status: 'ok',
        region: 'asia-southeast2',
        timestamp: nowProvider().toISOString(),
      });
      return;
    }

    const authHeader = getHeader(req.headers, 'authorization') ?? '';
    if (!authHeader.startsWith('Bearer ')) {
      sendError(res, 401, 'UNAUTHORIZED', 'Token autentikasi diperlukan.');
      return;
    }
    const idToken = authHeader.slice('Bearer '.length).trim();
    if (!idToken) {
      sendError(res, 401, 'UNAUTHORIZED', 'Token autentikasi kosong.');
      return;
    }

    const uid = await gateway.verifyBearerToken(idToken);
    if (!uid) {
      sendError(
        res,
        401,
        'UNAUTHORIZED',
        'Token tidak valid atau telah kedaluwarsa.',
      );
      return;
    }

    if (method === 'GET' && path === '/v1/users/me') {
      const profile = await gateway.getUserProfile(uid);
      if (!profile) {
        sendError(res, 404, 'NOT_FOUND', 'Profil pengguna tidak ditemukan.');
        return;
      }
      res.status(200).json(profile);
      return;
    }

    if (method === 'PUT' && path === '/v1/users/me/fcm-token') {
      const bodyObj =
        req.body && typeof req.body === 'object'
          ? (req.body as Record<string, unknown>)
          : {};
      const token =
        typeof bodyObj.token === 'string' ? bodyObj.token.trim() : '';
      if (!token) {
        sendError(res, 400, 'BAD_REQUEST', 'Field token FCM wajib diisi.');
        return;
      }
      await gateway.saveUserFcmToken(uid, token);
      res.status(200).json({ ok: true });
      return;
    }

    const balancesMatch = path.match(/^\/v1\/households\/([^/]+)\/balances\/me$/);
    if (method === 'GET' && balancesMatch) {
      const householdId = decodeURIComponent(balancesMatch[1]);
      const isMember = await gateway.isHouseholdMember(householdId, uid);
      if (!isMember) {
        sendError(
          res,
          403,
          'FORBIDDEN',
          'Anda bukan anggota rumah ini.',
        );
        return;
      }

      const unsettled = await gateway.listUnsettledDebts(householdId);
      const owed: DebtItemSummary[] = [];
      const receivable: DebtItemSummary[] = [];
      let totalOwed = 0;
      let totalReceivable = 0;

      for (const item of unsettled) {
        if (item.status === 'lunas') continue;
        if (item.fromUid === uid) {
          owed.push(item);
          totalOwed += Math.trunc(item.amount);
        } else if (item.toUid === uid) {
          receivable.push(item);
          totalReceivable += Math.trunc(item.amount);
        }
      }

      res.status(200).json({
        householdId,
        totalOwed,
        totalReceivable,
        owed,
        receivable,
      });
      return;
    }

    const nudgeMatch = path.match(
      /^\/v1\/households\/([^/]+)\/debts\/([^/]+)\/nudge$/,
    );
    if (method === 'POST' && nudgeMatch) {
      const householdId = decodeURIComponent(nudgeMatch[1]);
      const debtId = decodeURIComponent(nudgeMatch[2]);
      const isMember = await gateway.isHouseholdMember(householdId, uid);
      if (!isMember) {
        sendError(res, 403, 'FORBIDDEN', 'Anda bukan anggota rumah ini.');
        return;
      }

      const debt = await gateway.getDebtForNudge(householdId, debtId);
      if (!debt) {
        sendError(res, 404, 'NOT_FOUND', 'Tagihan tidak ditemukan.');
        return;
      }

      if (debt.fromUid === uid) {
        sendError(
          res,
          403,
          'FORBIDDEN',
          'Anda tidak dapat mengirim pengingat untuk utang Anda sendiri.',
        );
        return;
      }

      const isCoord = await gateway.isHouseholdCoordinator(householdId, uid);
      if (!isCoord && debt.toUid !== uid) {
        sendError(
          res,
          403,
          'FORBIDDEN',
          'Hanya koordinator atau pembayar utama transaksi yang dapat mengirim pengingat.',
        );
        return;
      }

      if (debt.status === 'lunas') {
        sendError(
          res,
          409,
          'CONFLICT',
          'Tagihan ini sudah berstatus lunas.',
        );
        return;
      }

      const now = nowProvider();
      if (
        debt.lastNudgeAt &&
        now.getTime() - debt.lastNudgeAt.getTime() < NUDGE_COOLDOWN_MS
      ) {
        sendError(
          res,
          429,
          'RATE_LIMITED',
          'Pengingat sudah dikirim hari ini, mohon tunggu sebentar.',
        );
        return;
      }

      const senderProfile = await gateway.getUserProfile(uid);
      await gateway.sendDebtNudge({
        debt,
        actorUid: uid,
        actorName: senderProfile?.displayName || 'Teman Serumah',
        sentAt: now,
      });

      res.status(200).json({
        debtId: debt.debtId,
        sentAt: now.toISOString(),
      });
      return;
    }

    sendError(res, 404, 'NOT_FOUND', 'Endpoint tidak ditemukan.');
  } catch (err) {
    const detail = err instanceof Error ? err.message : 'Kesalahan server';
    sendError(res, 500, 'INTERNAL', detail);
  }
}
