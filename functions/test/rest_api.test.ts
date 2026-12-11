import assert from 'node:assert/strict';
import test from 'node:test';

import {
  ApiDataGateway,
  ApiResponseLike,
  handleApiRequest,
} from '../src/rest_api';

function createMockRes() {
  let statusCode = 0;
  let body: unknown;
  const res: ApiResponseLike = {
    status(code: number) {
      statusCode = code;
      return res;
    },
    json(payload: unknown) {
      body = payload;
    },
  };
  return {
    res,
    get statusCode() {
      return statusCode;
    },
    get body() {
      return body as Record<string, unknown>;
    },
  };
}

function createFakeGateway(overrides?: Partial<ApiDataGateway>): ApiDataGateway {
  return {
    async verifyBearerToken(token) {
      return token === 'valid-jwt' ? 'u_bima' : null;
    },
    async getUserProfile(uid) {
      return {
        uid,
        displayName: 'Bima Prasetyo',
        email: 'bima@test.com',
        phone: '+6281234567890',
        householdId: 'kos_1',
      };
    },
    async saveUserFcmToken() {},
    async isHouseholdMember(hid, uid) {
      return hid === 'kos_1' && uid === 'u_bima';
    },
    async isHouseholdCoordinator(hid, uid) {
      return hid === 'kos_1' && uid === 'u_bima';
    },
    async getDebtForNudge() {
      return {
        debtId: 'tx1_u_dinda',
        householdId: 'kos_1',
        transactionId: 'tx1',
        fromUid: 'u_dinda',
        toUid: 'u_bima',
        amount: 50000,
        status: 'belum_bayar',
        lastNudgeAt: null,
      };
    },
    async sendDebtNudge() {},
    async listUnsettledDebts() {
      return [
        {
          debtId: 'tx1_u_dinda',
          transactionId: 'tx1',
          fromUid: 'u_dinda',
          toUid: 'u_bima',
          amount: 50000,
          status: 'belum_bayar',
        },
        {
          debtId: 'tx2_u_bima',
          transactionId: 'tx2',
          fromUid: 'u_bima',
          toUid: 'u_rizky',
          amount: 20000,
          status: 'menunggu_konfirmasi',
        },
        {
          debtId: 'tx3_settled',
          transactionId: 'tx3',
          fromUid: 'u_bima',
          toUid: 'u_dinda',
          amount: 99000,
          status: 'lunas',
        },
      ];
    },
    ...overrides,
  };
}

test('GET /v1/health dapat diakses publik tanpa token dan mengembalikan region asia-southeast2', async () => {
  const mock = createMockRes();
  await handleApiRequest(
    { method: 'GET', path: '/api/v1/health', headers: {} },
    mock.res,
    createFakeGateway(),
    () => new Date('2026-12-11T04:00:00.000Z'),
  );

  assert.equal(mock.statusCode, 200);
  assert.equal(mock.body.status, 'ok');
  assert.equal(mock.body.region, 'asia-southeast2');
});

test('Endpoint terproteksi menolak tanpa token atau token kedaluwarsa dengan HTTP 401', async () => {
  const mockMissing = createMockRes();
  await handleApiRequest(
    { method: 'GET', path: '/v1/users/me', headers: {} },
    mockMissing.res,
    createFakeGateway(),
  );
  assert.equal(mockMissing.statusCode, 401);

  const mockExpired = createMockRes();
  await handleApiRequest(
    {
      method: 'GET',
      path: '/v1/users/me',
      headers: { authorization: 'Bearer expired-jwt' },
    },
    mockExpired.res,
    createFakeGateway(),
  );
  assert.equal(mockExpired.statusCode, 401);
});

test('GET /v1/households/:hid/balances/me menghitung saldo utang-piutang & menolak non-anggota dengan 403', async () => {
  const forbidden = createMockRes();
  await handleApiRequest(
    {
      method: 'GET',
      path: '/v1/households/kos_lain/balances/me',
      headers: { authorization: 'Bearer valid-jwt' },
    },
    forbidden.res,
    createFakeGateway(),
  );
  assert.equal(forbidden.statusCode, 403);

  const ok = createMockRes();
  await handleApiRequest(
    {
      method: 'GET',
      path: '/v1/households/kos_1/balances/me',
      headers: { authorization: 'Bearer valid-jwt' },
    },
    ok.res,
    createFakeGateway(),
  );
  assert.equal(ok.statusCode, 200);
  assert.equal(ok.body.totalOwed, 20000);
  assert.equal(ok.body.totalReceivable, 50000);
});

test('PUT /v1/users/me/fcm-token memvalidasi DTO body & endpoint tidak dikenal mengembalikan 404', async () => {
  const bad = createMockRes();
  await handleApiRequest(
    {
      method: 'PUT',
      path: '/v1/users/me/fcm-token',
      headers: { authorization: 'Bearer valid-jwt' },
      body: { token: '   ' },
    },
    bad.res,
    createFakeGateway(),
  );
  assert.equal(bad.statusCode, 400);

  const notFound = createMockRes();
  await handleApiRequest(
    {
      method: 'GET',
      path: '/v1/tidak-ada',
      headers: { authorization: 'Bearer valid-jwt' },
    },
    notFound.res,
    createFakeGateway(),
  );
  assert.equal(notFound.statusCode, 404);
});

test('POST /v1/households/:hid/debts/:debtId/nudge mengirim nudge dan menegakkan batas 24 jam (HTTP 429)', async () => {
  let nudgeSent = false;
  const now = new Date('2026-12-11T10:00:00.000Z');

  const ok = createMockRes();
  await handleApiRequest(
    {
      method: 'POST',
      path: '/v1/households/kos_1/debts/tx1_u_dinda/nudge',
      headers: { authorization: 'Bearer valid-jwt' },
    },
    ok.res,
    createFakeGateway({
      async sendDebtNudge() {
        nudgeSent = true;
      },
    }),
    () => now,
  );
  assert.equal(ok.statusCode, 200);
  assert.equal(nudgeSent, true);
  assert.equal(ok.body.debtId, 'tx1_u_dinda');

  // Nudge kedua dalam < 24 jam ditolak dengan HTTP 429
  const rateLimited = createMockRes();
  await handleApiRequest(
    {
      method: 'POST',
      path: '/v1/households/kos_1/debts/tx1_u_dinda/nudge',
      headers: { authorization: 'Bearer valid-jwt' },
    },
    rateLimited.res,
    createFakeGateway({
      async getDebtForNudge() {
        return {
          debtId: 'tx1_u_dinda',
          householdId: 'kos_1',
          transactionId: 'tx1',
          fromUid: 'u_dinda',
          toUid: 'u_bima',
          amount: 50000,
          status: 'belum_bayar',
          lastNudgeAt: new Date('2026-12-11T04:00:00.000Z'),
        };
      },
    }),
    () => now,
  );
  assert.equal(rateLimited.statusCode, 429);

  // Anggota biasa yang bukan koordinator & bukan pembayar transaksi ditolak 403
  const forbidden = createMockRes();
  await handleApiRequest(
    {
      method: 'POST',
      path: '/v1/households/kos_1/debts/tx1_u_dinda/nudge',
      headers: { authorization: 'Bearer valid-jwt' },
    },
    forbidden.res,
    createFakeGateway({
      async isHouseholdCoordinator() {
        return false;
      },
      async getDebtForNudge() {
        return {
          debtId: 'tx1_u_dinda',
          householdId: 'kos_1',
          transactionId: 'tx1',
          fromUid: 'u_dinda',
          toUid: 'u_rizky',
          amount: 50000,
          status: 'belum_bayar',
          lastNudgeAt: null,
        };
      },
    }),
    () => now,
  );
  assert.equal(forbidden.statusCode, 403);
});
