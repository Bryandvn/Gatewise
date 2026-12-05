# Gatewise mobile app (Flutter)

The Android and iPhone app for Gatewise. It uses the same Supabase database as the web app
(`../supabase/schema.sql`) and the same server functions (`../api`, hosted on Vercel) for wallet
top-ups and power purchases.

| Who | What they see |
| --- | --- |
| Resident | Wallet, visitor codes with QR and WhatsApp share, buy power tokens, pay service charge |
| Guard | Keypad and QR scanner, big green/red result, works offline, today's gate log |
| Manager | Live gate log, levy control and blocking, power sales, people and roles |

The screen each person gets depends on their `role` in the `profiles` table.

---

## First-time setup on Windows

You do this once. It takes about an hour, mostly downloads.

### 1. Install Git

Download from https://git-scm.com/download/win and install with the default options.

### 2. Install the Flutter SDK

1. Download the latest **stable** Flutter zip for Windows from https://docs.flutter.dev/install/manual
2. Make a folder `C:\src` and unzip it there, so you have `C:\src\flutter\bin`.
   (Don't put it in `C:\Program Files`, it needs a folder without spaces or admin rights.)
3. Add Flutter to your PATH:
   press the Windows key, type **env**, open *Edit environment variables for your account*,
   select **Path**, click **Edit**, **New**, and paste `C:\src\flutter\bin`. Click OK on every window.
4. Close and reopen PowerShell, then run:
   ```powershell
   flutter --version
   ```

### 3. Install Android Studio

1. Download it from https://developer.android.com/studio and install with the defaults.
2. Open it. The setup wizard downloads the Android SDK; let it finish.
3. Go to **More Actions > SDK Manager > SDK Tools** and tick **Android SDK Command-line Tools**. Apply.
4. Go to **Plugins** (left side of the welcome screen), search **Flutter**, install it (it also installs Dart), restart.
5. In PowerShell run these and answer `y` to every licence:
   ```powershell
   flutter doctor --android-licenses
   flutter doctor
   ```
   You want green ticks for Flutter and Android toolchain. Visual Studio and Chrome warnings don't matter for this app.

### 4. Create the emulator (the phone beside your code)

1. In Android Studio: **More Actions > Virtual Device Manager > Create device** (the **+** button).
2. Pick **Pixel 8** (any Pixel is fine), Next.
3. Pick the newest system image with a **Google Play** or **Google APIs** label, download it, Next, Finish.
4. Press the ▶ next to it. A phone appears.

If the emulator is very slow, turn on virtualisation: Windows key, type **Turn Windows features on or off**, tick
**Windows Hypervisor Platform**, restart the PC.

---

## Run the app

### 1. Get the code

```powershell
cd C:\src
git clone https://github.com/Bryandvn/gatewise.git
cd gatewise\app
flutter pub get
```

### 2. Add your Supabase keys (stay on your computer, never in GitHub)

Copy `env.example.json` to `env.json` in this `app` folder and fill it in:

```json
{
  "SUPABASE_URL": "https://pqlinelqoaaklyvqdbmy.supabase.co",
  "SUPABASE_ANON_KEY": "the anon public key",
  "API_BASE": "https://gatewise-snowy.vercel.app"
}
```

The URL and anon key are in Supabase under **Project Settings > API** (they are the same values as
`VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY` in Vercel). `env.json` is in `.gitignore`.

### 3. Run it

**Android Studio:** File > Open > choose the `app` folder. Wait for it to index. At the top pick your emulator
in the device list and the **Gatewise** run configuration, then press the green ▶. The first build takes a few
minutes; after that it's fast.

**VS Code:** open the `app` folder, install the *Flutter* extension, choose the emulator in the bottom-right
corner, then press F5 (it uses `.vscode/launch.json`).

**Terminal:**

```powershell
flutter run --dart-define-from-file=env.json
```

### Hot reload

Change some code and save. In Android Studio or VS Code the emulator updates in about a second
without losing your place. In the terminal press `r` (hot reload) or `R` (full restart).

---

## Signing in while testing

Real SMS needs a real Twilio or Termii account in Supabase (**Authentication > Sign In / Providers > Phone**).
Until then use the test number you added there: enter it on the sign-in screen and type its fixed code.
Sign up with estate code `PALM2026`.

On the emulator you can type the OTP and guard codes with your computer keyboard.

To try the guard and manager screens, change your role in Supabase (SQL Editor):

```sql
update profiles set role = 'manager' where phone = '234XXXXXXXXXX';
```

A manager can then make other people guards from the **People** tab.

## How payments work

Wallet top-ups and electricity tokens go through the web project's server functions
(`/api/topup-init`, `/api/topup-verify`, `/api/buy-power`, `/api/verify-meter`) at `API_BASE`. They hold the
Paystack, VTpass and Supabase service keys, so the phone app never has them. With `ALLOW_TEST_TOPUP=true` in
Vercel, top-ups add pretend money. With Paystack keys, the app opens Paystack checkout in the browser and checks
the payment when you come back to the app.

Everything else (visitor codes, guard checks, levy) talks to Supabase directly, protected by row level security.

## Project layout

```
lib/
  main.dart                 start-up, picks the screen for the person's role
  core/                     env settings, colours and fonts, formatting
  data/                     models, Supabase + server calls, app state
  widgets/ui.dart           buttons, cards, sheets, toasts
  screens/onboarding/       splash, welcome, intro, sign up, sign in, OTP, join estate
  screens/resident/         home, passes, power, profile, wallet sheets
  screens/guard/            gate keypad, result, QR scanner, offline store
  screens/manager/          log, levy, power, people
assets/google_fonts/        Archivo font (bundled so it works offline)
```

## Building an APK to share

```powershell
flutter build apk --release --dart-define-from-file=env.json
```

The file is at `build\app\outputs\flutter-apk\app-release.apk`. Send it to an Android phone and install it
(allow "install unknown apps"). For the Play Store and App Store you will need signing keys and, for iPhone, a Mac.
