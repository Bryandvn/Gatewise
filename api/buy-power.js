import crypto from 'node:crypto';
import { admin, asUser, handler, HttpError, readJson, requireUser } from './_lib.js';

const DISCO_SERVICE = {
  'Eko DisCo': 'eko-electric', 'Ikeja Electric': 'ikeja-electric', 'Abuja DisCo': 'abuja-electric',
  'Ibadan DisCo': 'ibadan-electric', 'Enugu DisCo': 'enugu-electric', 'PH DisCo': 'portharcourt-electric',
  'Kano DisCo': 'kano-electric', 'Kaduna DisCo': 'kaduna-electric', 'Jos DisCo': 'jos-electric', 'Benin DisCo': 'benin-electric'
};

// VTpass wants request_id to start with the Lagos date and time: YYYYMMDDHHmm
function requestId() {
  const p = Object.fromEntries(new Intl.DateTimeFormat('en-GB', { timeZone: 'Africa/Lagos', year: 'numeric', month: '2-digit', day: '2-digit', hour: '2-digit', minute: '2-digit', hourCycle: 'h23' })
    .formatToParts(new Date()).map(x => [x.type, x.value]));
  return `${p.year}${p.month}${p.day}${p.hour}${p.minute}${crypto.randomBytes(5).toString('hex')}`;
}

export default handler(async (req) => {
  const { user, token } = await requireUser(req);
  const { meter_id, amount } = await readJson(req);
  const naira = Math.round(Number(amount));
  if (!meter_id || !Number.isFinite(naira)) throw new HttpError(400, 'Choose a meter and amount');

  // No vending provider yet: the database makes a simulated token.
  if (!process.env.VTPASS_API_KEY || !process.env.VTPASS_SECRET_KEY) {
    const { data, error } = await asUser(token).rpc('buy_power', { p_meter: meter_id, p_amount: naira });
    if (error) throw new HttpError(400, error.message);
    return { ...data, simulated: true };
  }

  const db = admin();
  const { data: meter } = await db.from('meters').select('*').eq('id', meter_id).eq('user_id', user.id).maybeSingle();
  if (!meter) throw new HttpError(404, 'Meter not found');
  const { data: txId, error: e1 } = await db.rpc('server_power_reserve', { p_user: user.id, p_meter: meter_id, p_amount: naira });
  if (e1) throw new HttpError(400, e1.message);

  const rid = requestId();
  let j = {};
  try {
    const r = await fetch(`${process.env.VTPASS_BASE_URL || 'https://sandbox.vtpass.com'}/api/pay`, {
      method: 'POST',
      headers: { 'api-key': process.env.VTPASS_API_KEY, 'secret-key': process.env.VTPASS_SECRET_KEY, 'Content-Type': 'application/json' },
      body: JSON.stringify({ request_id: rid, serviceID: DISCO_SERVICE[meter.disco] || 'eko-electric', billersCode: meter.meter_number, variation_code: 'prepaid', amount: naira, phone: (user.phone || '08000000000').replace(/^234/, '0') })
    });
    j = await r.json();
  } catch (e) { j = { code: 'network', response_description: e.message }; }

  const tokenRaw = j.mainToken || j.token || j.Token || (j.purchased_code || '').replace(/^\s*Token\s*:\s*/i, '');
  const ok = j.code === '000' && tokenRaw;
  if (!ok) {
    await db.rpc('server_power_finish', { p_tx: txId, p_ok: false, p_token: null, p_units: null, p_ref: rid });
    throw new HttpError(502, `Power purchase failed: ${j.response_description || 'provider error'}. Your wallet was refunded.`);
  }
  const units = Number(j.mainTokenUnits || j.units || j.Units) || Math.round(((naira - 100) / 1.075 / 209.5) * 10) / 10;
  const tok = String(tokenRaw).replace(/\D/g, '').replace(/(\d{4})(?=\d)/g, '$1 ');
  const { data: pp, error: e2 } = await db.rpc('server_power_finish', { p_tx: txId, p_ok: true, p_token: tok, p_units: units, p_ref: rid });
  if (e2) throw new HttpError(500, e2.message);
  return { ...pp, simulated: false };
});
