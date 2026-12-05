# Gatewise

Visitor codes, levy control and prepaid electricity for gated estates. It's a mobile web app that can be installed with "Add to Home Screen".

There is also a native Android/iPhone app built with Flutter in [`app/`](app/README.md). It uses the same Supabase database and server functions.

- **Residents** sign up with their phone number (SMS code), the estate code and their house number. They can:
  - top up a wallet
  - create one-time or timed visitor codes with a QR, and share them on WhatsApp
  - buy prepaid power tokens
  - pay the service charge
  - get notified when a visitor arrives
- **Guards** type or scan a code and see a big green **Valid** or a red **Expired / Used / Invalid**. They tap **Let in** or **Record exit**. Checks still work offline against a saved list, and entries upload when the network comes back.
- **Managers** can:
  - watch the gate log live
  - set what each house owes
  - block a house from making new codes
  - see power sales
  - make people guards or managers

Stack: Vite front end, Vercel serverless functions in `/api`, Supabase (Postgres, phone auth, realtime), Paystack (wallet top-up) and VTpass (electricity tokens).

---

## 1. Supabase (database and sign-in)

1. Create a project at [supabase.com](https://supabase.com). Pick a region close to Nigeria, such as EU West.
2. Go to **SQL Editor → New query**. Paste all of `supabase/schema.sql` and click **Run**. You can run it again safely.
   - This creates a sample estate: **Palm Grove Estate, Lekki** with the estate code **PALM2026**.
   - To rename it or change the code:
     `update estates set name = 'Your Estate', join_code = 'YOURCODE' where join_code = 'PALM2026';`
3. Go to **Authentication → Sign In / Providers → Phone** and turn it on. Pick an SMS provider (Twilio, MessageBird, Vonage or Textlocal) and paste its keys. Twilio is the easiest to set up for Nigerian numbers.
   - **Testing without paying for SMS:** on the same Phone settings page, add test numbers with fixed codes, for example `2348035550142=123456`. Signing in with that number then accepts `123456`, and no SMS is sent.
4. Go to **Project Settings → API** and copy these three values:
   - Project URL
   - `anon` public key
   - `service_role` secret key. Keep this one secret. It only goes into Vercel, never into the app code.

## 2. Vercel (hosting)

1. Go to [vercel.com](https://vercel.com) → **Add New → Project**. Import the `gatewise` GitHub repo. Vercel detects Vite on its own, so leave the build settings as they are.
2. Before you deploy, open **Environment Variables** and add these:

| Name | Value |
|---|---|
| `VITE_SUPABASE_URL` | Supabase Project URL |
| `VITE_SUPABASE_ANON_KEY` | Supabase anon key |
| `SUPABASE_URL` | Supabase Project URL (same as above) |
| `SUPABASE_SERVICE_ROLE_KEY` | Supabase service_role key |
| `ALLOW_TEST_TOPUP` | `true` lets testers add pretend money with no payment provider. Remove it before real use. |
| `PAYSTACK_SECRET_KEY` | Optional. Paystack **test** secret key (`sk_test_…`) |
| `VTPASS_BASE_URL` | Optional. `https://sandbox.vtpass.com` for testing, `https://vtpass.com` for live |
| `VTPASS_API_KEY` | Optional. VTpass API key |
| `VTPASS_SECRET_KEY` | Optional. VTpass secret key |

3. Click **Deploy**. The app is then live at `https://<project>.vercel.app`. If you change a variable later, use **Deployments → Redeploy** to apply it.

## 3. First manager and guard

1. Open the app on your phone and create an account with estate code **PALM2026** and a house number.
2. In Supabase **SQL Editor**, make yourself manager:
   `update profiles set role = 'manager' where phone = '2348035550142';`
   Use your own number, starting with 234 and without the plus sign.
3. Sign out and back in. You'll land on the manager screen. From **People**, you can turn anyone in the estate into a guard. A guard signs up like a resident, and can use any house name such as `Gatehouse`.

## 4. Payments: wallet top-up (Paystack)

- **No Paystack key, and `ALLOW_TEST_TOPUP=true`:** "Top up" adds pretend money straight away. This is the quickest way to test.
- **Paystack test key:** "Top up" opens Paystack checkout. Use Paystack's test card, `4084 0840 8408 4081`, any future expiry date, CVV `408`, PIN `0000`, OTP `123456`. The wallet is credited when you come back to the app.
- As a backup, set the webhook in Paystack under **Settings → API Keys & Webhooks**:
  `https://<your-domain>/api/paystack-webhook`

## 5. Electricity tokens (VTpass)

- **No VTpass keys:** purchases debit the wallet and return a simulated 20-digit token, labelled as a test token.
- **VTpass sandbox keys:** purchases go through VTpass. In sandbox, use prepaid meter number `1111111111111` (Eko DisCo) for a successful test token. If VTpass fails, the wallet is refunded automatically.
- To go live, switch to the live VTpass URL and keys, fund your VTpass wallet, and use real meter numbers.

## Run locally

```bash
cp .env.example .env.local   # fill in the values
npm install
npx vercel dev               # runs the app and /api together
```

## Security notes

- Every table uses row-level security. Residents only see their own wallet, passes and meters.
- Guards and managers see their own estate only.
- Money moves only inside database functions, which check the balance with a lock. Server-only functions can only be called with the service key.
- Never commit `.env` files or put the service_role key in front-end code.
