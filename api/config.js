// Tells the app which optional services are switched on.
export default function config(req, res) {
  res.status(200).json({
    paystack: Boolean(process.env.PAYSTACK_SECRET_KEY),
    testTopup: process.env.ALLOW_TEST_TOPUP === 'true',
    vtpass: Boolean(process.env.VTPASS_API_KEY && process.env.VTPASS_SECRET_KEY)
  });
}
