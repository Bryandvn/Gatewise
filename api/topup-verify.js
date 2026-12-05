import { admin, handler, HttpError, readJson, requireUser } from './_lib.js';

// Called when the app comes back from Paystack checkout.
export default handler(async (req) => {
  const { user } = await requireUser(req);
  const { reference } = await readJson(req);
  if (!reference || !/^gw_[a-f0-9]+$/.test(reference)) throw new HttpError(400, 'Bad reference');
  const db = admin();
  const { data: tx } = await db.from('wallet_tx').select('*').eq('reference', reference).eq('user_id', user.id).maybeSingle();
  if (!tx) throw new HttpError(404, 'Top-up not found');
  if (tx.status === 'success') return { status: 'success', amount: Number(tx.amount) };
  const r = await fetch(`https://api.paystack.co/transaction/verify/${encodeURIComponent(reference)}`, {
    headers: { Authorization: `Bearer ${process.env.PAYSTACK_SECRET_KEY}` }
  });
  const j = await r.json();
  const d = j.data || {};
  if (d.status === 'success' && d.currency === 'NGN' && d.amount === Math.round(Number(tx.amount) * 100)) {
    await db.rpc('server_credit_topup', { p_reference: reference, p_amount: tx.amount });
    return { status: 'success', amount: Number(tx.amount) };
  }
  if (['failed', 'abandoned', 'reversed'].includes(d.status)) {
    await db.from('wallet_tx').update({ status: 'failed' }).eq('reference', reference).eq('status', 'pending');
  }
  return { status: d.status || 'pending' };
});
