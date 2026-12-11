import assert from 'node:assert/strict';

const PROJECT = 'demo-urunanaja';
const FN_BASE = `http://127.0.0.1:5001/${PROJECT}/asia-southeast2/api`;
const AUTH_URL =
  'http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/accounts:signUp?key=demo-api-key';

async function main() {
  const healthRes = await fetch(`${FN_BASE}/v1/health`);
  assert.equal(healthRes.status, 200);
  const healthJson = await healthRes.json();
  assert.equal(healthJson.status, 'ok');
  assert.equal(healthJson.region, 'asia-southeast2');

  const unauthRes = await fetch(`${FN_BASE}/v1/users/me`);
  assert.equal(unauthRes.status, 401);

  const authRes = await fetch(AUTH_URL, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      email: `emu_${Date.now()}@urunanaja.app`,
      password: 'Password123!',
      returnSecureToken: true,
    }),
  });
  assert.equal(authRes.status, 200);
  const { localId, idToken } = await authRes.json();

  const fcmRes = await fetch(`${FN_BASE}/v1/users/me/fcm-token`, {
    method: 'PUT',
    headers: {
      'Content-Type': 'application/json',
      Authorization: `Bearer ${idToken}`,
    },
    body: JSON.stringify({ token: 'emu_fcm_tok_1' }),
  });
  const fcmBody = await fcmRes.text();
  assert.equal(fcmRes.status, 200, `fcm PUT failed (${fcmRes.status}): ${fcmBody}`);
  const fcmJson = JSON.parse(fcmBody);
  assert.equal(fcmJson.ok, true);

  const meRes = await fetch(`${FN_BASE}/v1/users/me`, {
    headers: { Authorization: `Bearer ${idToken}` },
  });
  assert.equal(meRes.status, 200);
  const meJson = await meRes.json();
  assert.equal(meJson.uid, localId);

  console.log('EMU_FUNCTIONS_SMOKE_PASS', {
    uid: localId,
    region: healthJson.region,
  });
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
