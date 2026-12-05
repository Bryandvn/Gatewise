import crypto from 'node:crypto';
import { admin, handler, HttpError, origin, readJson, requireUser } from './_lib.js';

// Starts a wallet top-up. With Paystack keys it returns a checkout URL.
// With ALLOW_TEST_TOPUP=true and no Paystack key, it credits the wallet at once (testing only).
export default handler(async (req) => {
  const { user } = await requireUser(req);
  const { amount } = await readJson(req);
  const naira = Math.round(Number(amount));
  if (!Number.isFinite(naira) || naira < 100 || naira > 1000000) throw new HttpError(400, 'Enter an amount between ₦100 and ₦1,000,000');
  const db = admin();
  const reference = 'gw_' + crypto.randomBytes(9).toString('hex');

  if (!process.env.PAYSTACK_SECRET_KEY) {
    if (process.env.ALLOW_TEST_TOPUP !== 'true') throw new HttpError(501, 'Top-ups are not switched on yet');
    const { error } = await db.from('wallet_tx').insert({ user_id: user.id, amount: naira, kind: 'topup', status: 'success', reference, description: 'Test top-up' });
    if (error) throw new HttpError(500, error.message);
    return { mode: 'test', credited: naira };
  }

  const { error } = await db.from('wallet_tx').insert({ user_id: user.id, amount: naira, kind: 'topup', status: 'pending', reference, description: 'Wallet top-up · Paystack' });
  if (error) throw new HttpError(500, error.message);

  // Paystack needs an email; phone sign-ups get a placeholder one.
  const email = user.email || `${(user.phone || user.id).replace(/\D/g, '') || user.id}@users.gatewise.app`;
  const r = await fetch('https://api.paystack.co/transaction/initialize', {
    method: 'POST',
    headers: { Authorization: `Bearer ${process.env.PAYSTACK_SECRET_KEY}`, 'Content-Type': 'application/json' },
    body: JSON.stringify({ email, amount: naira * 100, currency: 'NGN', reference, callback_url: `${origin(req)}/?topup=${reference}`, metadata: { user_id: user.id, purpose: 'wallet_topup' } })
  });
  const j = await r.json();
  if (!r.ok || !j.status) {
    await db.from('wallet_tx').update({ status: 'failed' }).eq('reference', reference);
    throw new HttpError(502, j.message || 'Paystack could not start the payment');
  }
  return { mode: 'paystack', url: j.data.authorization_url, reference };
});
