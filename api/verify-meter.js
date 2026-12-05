import { handler, HttpError, readJson, requireUser } from './_lib.js';

// Checks a meter number with VTpass and returns the customer name. Without VTpass keys it skips the check.
export default handler(async (req) => {
  await requireUser(req);
  const { meter_number, service } = await readJson(req);
  if (!/^\d{6,15}$/.test(String(meter_number || ''))) throw new HttpError(400, 'Meter numbers are 6 to 15 digits');
  if (!process.env.VTPASS_API_KEY) return { checked: false };
  const r = await fetch(`${process.env.VTPASS_BASE_URL || 'https://sandbox.vtpass.com'}/api/merchant-verify`, {
    method: 'POST',
    headers: { 'api-key': process.env.VTPASS_API_KEY, 'secret-key': process.env.VTPASS_SECRET_KEY, 'Content-Type': 'application/json' },
    body: JSON.stringify({ billersCode: meter_number, serviceID: service || 'eko-electric', type: 'prepaid' })
  });
  const j = await r.json();
  const c = j.content || {};
  if (j.code !== '000' || c.WrongBillersCode || c.error) throw new HttpError(400, c.error || 'Meter number not found');
  return { checked: true, name: c.Customer_Name || '', address: c.Address || '' };
});
