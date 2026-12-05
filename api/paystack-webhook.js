import crypto from 'node:crypto';
import { admin } from './_lib.js';

// Paystack calls this after a payment. Set it in Paystack > Settings > API Keys & Webhooks:
//   https://YOUR-DOMAIN/api/paystack-webhook
export const config = { api: { bodyParser: false } };

export default async function webhook(req, res) {
  if (req.method !== 'POST') return res.status(405).end();
  const chunks = [];
  for await (const c of req) chunks.push(c);
  const raw = Buffer.concat(chunks);
  const sig = crypto.createHmac('sha512', process.env.PAYSTACK_SECRET_KEY || '').update(raw).digest('hex');
  if (!process.env.PAYSTACK_SECRET_KEY || sig !== req.headers['x-paystack-signature']) return res.status(401).end();
  let ev = {};
  try { ev = JSON.parse(raw.toString('utf8')); } catch { return res.status(400).end(); }
  if (ev.event === 'charge.success' && ev.data?.reference?.startsWith('gw_') && ev.data.currency === 'NGN') {
    const db = admin();
    const { data: tx } = await db.from('wallet_tx').select('amount').eq('reference', ev.data.reference).maybeSingle();
    if (tx && Math.round(Number(tx.amount) * 100) === ev.data.amount) {
      await db.rpc('server_credit_topup', { p_reference: ev.data.reference, p_amount: tx.amount });
    }
  }
  res.status(200).end();
}
