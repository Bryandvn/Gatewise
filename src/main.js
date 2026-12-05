import './style.css';
import { createClient } from '@supabase/supabase-js';
import QRCode from 'qrcode';
import jsQR from 'jsqr';

/* ---------- setup ---------- */
const SB_URL = import.meta.env.VITE_SUPABASE_URL;
const SB_KEY = import.meta.env.VITE_SUPABASE_ANON_KEY;
const sb = SB_URL && SB_KEY ? createClient(SB_URL, SB_KEY, { auth: { persistSession: true, autoRefreshToken: true } }) : null;

const $ = s => document.querySelector(s);
const app = $('#app');
const esc = v => String(v ?? '').replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const N = n => '₦' + Math.round(Number(n) || 0).toLocaleString('en-NG');
const D = v => (v instanceof Date ? v : new Date(v));
const tm = d => D(d).toLocaleTimeString('en-NG', { hour: 'numeric', minute: '2-digit' });
const dt = d => D(d).toLocaleDateString('en-NG', { day: 'numeric', month: 'short' }) + ', ' + tm(d);
const dayStart = () => { const d = new Date(); d.setHours(0, 0, 0, 0); return d; };
const TARIFF = 209.5, FEE = 100, VAT = 0.075;
const DISCOS = ['Eko DisCo', 'Ikeja Electric', 'Abuja DisCo', 'Ibadan DisCo', 'Enugu DisCo', 'PH DisCo', 'Kano DisCo', 'Kaduna DisCo', 'Jos DisCo', 'Benin DisCo'];
const DISCO_SERVICE = { 'Eko DisCo': 'eko-electric', 'Ikeja Electric': 'ikeja-electric', 'Abuja DisCo': 'abuja-electric', 'Ibadan DisCo': 'ibadan-electric', 'Enugu DisCo': 'enugu-electric', 'PH DisCo': 'portharcourt-electric', 'Kano DisCo': 'kano-electric', 'Kaduna DisCo': 'kaduna-electric', 'Jos DisCo': 'jos-electric', 'Benin DisCo': 'benin-electric' };

const ICON = {
  home: '<path d="M3 11l9-7 9 7v9a1 1 0 0 1-1 1h-5v-6h-6v6H4a1 1 0 0 1-1-1z"/>',
  key: '<circle cx="8" cy="15" r="4"/><path d="M11 12l9-9M17 6l3 3M15 8l2 2"/>',
  bolt: '<path d="M13 2L4 14h7l-1 8 9-12h-7z"/>',
  user: '<circle cx="12" cy="8" r="4"/><path d="M4 21a8 8 0 0 1 16 0"/>',
  plus: '<path d="M12 5v14M5 12h14"/>',
  card: '<rect x="2" y="6" width="20" height="12" rx="3"/><circle cx="12" cy="12" r="2.5"/>',
  bell: '<path d="M6 9a6 6 0 0 1 12 0c0 6 2 7 2 7H4s2-1 2-7M10 20a2 2 0 0 0 4 0"/>',
  clock: '<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/>',
  staff: '<rect x="4" y="3" width="16" height="18" rx="3"/><circle cx="12" cy="10" r="3"/><path d="M8 17h8"/>',
  back: '<path d="M19 12H5M11 6l-6 6 6 6"/>',
  arrow: '<path d="M5 12h14M13 6l6 6-6 6"/>',
  eye: '<path d="M2 12s4-7 10-7 10 7 10 7-4 7-10 7S2 12 2 12z"/><circle cx="12" cy="12" r="3"/>',
  scan: '<path d="M4 8V5a1 1 0 0 1 1-1h3M16 4h3a1 1 0 0 1 1 1v3M20 16v3a1 1 0 0 1-1 1h-3M8 20H5a1 1 0 0 1-1-1v-3M7 12h10"/>',
  check: '<path d="M5 12l5 5 9-10"/>', x: '<path d="M6 6l12 12M18 6L6 18"/>',
  wa: '<path d="M3 21l1.6-4.6A8.5 8.5 0 1 1 8 19.6z"/>',
  shield: '<path d="M12 3l8 3v6c0 5-3.5 8-8 9-4.5-1-8-4-8-9V6z"/>',
  list: '<path d="M8 6h13M8 12h13M8 18h13M3 6h.01M3 12h.01M3 18h.01"/>',
  out: '<path d="M15 4h4a1 1 0 0 1 1 1v14a1 1 0 0 1-1 1h-4M10 17l5-5-5-5M15 12H3"/>'
};
const ic = (n, s = 22, w = 2) => `<svg width="${s}" height="${s}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${ICON[n]}</svg>`;

/* ---------- state ---------- */
const S = {
  scr: 'splash', booted: false, cfg: { paystack: false, testTopup: false, vtpass: false },
  session: null, profile: null, estate: null, house: null,
  draft: JSON.parse(localStorage.getItem('gw_draft') || 'null') || { name: '', phone: '', house: '', code: '' },
  phone: '', otp: '', otpErr: '', mode: 'signin', resendAt: 0,
  wallet: { bal: 0, top: 0 }, tx: [], passes: [], meters: [], buys: [], visits: [],
  type: 'once', win: 'today', meter: 0, amt: 10000, last: null, lastTok: null,
  entry: '', gtab: 'verify', glog: [], online: navigator.onLine,
  mtab: 'log', mlog: [], houses: [], people: [], stats: []
};
const first = () => (S.profile?.full_name || '').trim().split(/\s+/)[0] || 'there';
const initials = () => (S.profile?.full_name || '').trim().split(/\s+/).map(w => w[0]).slice(0, 2).join('').toUpperCase() || 'G';
const estateShort = () => (S.estate?.name || '').split(',')[0];
const passState = p => p.revoked ? ['Revoked', 't-mute'] : p.used_at && p.kind === 'once' ? ['Used', 't-mute'] : new Date() > D(p.valid_until) ? ['Expired', 't-bad'] : ['Active', 't-ok'];
const isStaff = () => ['guard', 'manager'].includes(S.profile?.role);

/* ---------- data helpers ---------- */
const must = ({ data, error }) => { if (error) throw new Error(error.message); return data; };
const rpc = async (fn, args) => must(await sb.rpc(fn, args));
async function api(path, body) {
  const { data } = await sb.auth.getSession();
  const token = data.session?.access_token;
  const r = await fetch('/api/' + path, { method: 'POST', headers: { 'Content-Type': 'application/json', ...(token ? { Authorization: 'Bearer ' + token } : {}) }, body: JSON.stringify(body || {}) });
  let j = {};
  try { j = await r.json(); } catch { /* not json */ }
  if (!r.ok) throw new Error(j.error || 'Server error (' + r.status + ')');
  return j;
}
function toPhone(raw) {
  let d = String(raw || '').replace(/\D/g, '');
  if (d.startsWith('234')) d = d.slice(3);
  if (d.startsWith('0')) d = d.slice(1);
  if (d.length !== 10) return null;
  return '+234' + d;
}
const prettyPhone = p => { const d = String(p || '').replace(/\D/g, '').replace(/^234/, ''); return d ? '+234 ' + d.replace(/(\d{3})(\d{3})(\d+)/, '$1 $2 $3') : ''; };

/* ---------- ui helpers ---------- */
let tt;
function toast(m) { app.querySelector('.toast')?.remove(); const d = document.createElement('div'); d.className = 'toast'; d.textContent = m; app.appendChild(d); clearTimeout(tt); tt = setTimeout(() => d.remove(), 3200); }
async function copy(t, l) { try { await navigator.clipboard.writeText(t); toast(l + ' copied'); } catch { toast('Copy blocked here. Press and hold the number to copy.'); } }
function sheet(html) { app.querySelector('.sheet')?.remove(); const d = document.createElement('div'); d.className = 'sheet'; d.innerHTML = `<div>${html}</div>`; app.appendChild(d); d.onclick = e => { if (e.target === d) d.remove(); }; return d; }
async function busy(btn, fn) {
  if (btn?.disabled) return;
  const old = btn?.innerHTML;
  if (btn) { btn.disabled = true; btn.innerHTML = '<span class="spin" style="width:20px;height:20px;margin:0;border-width:3px"></span>'; }
  try { return await fn(); }
  catch (e) { toast(e.message || 'Something went wrong'); }
  finally { if (btn && btn.isConnected) { btn.disabled = false; btn.innerHTML = old; } }
}
function fillQr() {
  app.querySelectorAll('[data-qr]').forEach(el => {
    QRCode.toString(el.dataset.qr, { type: 'svg', margin: 0, errorCorrectionLevel: 'M', color: { dark: '#0a3326', light: '#0000' } })
      .then(svg => { el.innerHTML = svg; el.querySelector('svg')?.setAttribute('aria-label', 'QR code for ' + el.dataset.qr); });
  });
}

/* ---------- onboarding screens ---------- */
const V = {};
V.setup = () => `<div class="pad" style="justify-content:center"><div style="font-size:40px;font-weight:800;letter-spacing:-.04em;color:var(--em)">Gatewise</div>
 <h2 style="margin-top:18px">Almost there</h2><p class="mute">The app is not connected to its database yet. Add <b>VITE_SUPABASE_URL</b> and <b>VITE_SUPABASE_ANON_KEY</b> in the hosting settings, then redeploy.</p></div>`;
V.splash = () => `<div class="splash" ${S.booted ? 'data-go="welcome"' : ''} role="button" aria-label="Open Gatewise">
 <div class="haze" style="width:620px;height:190px;left:-60px;top:16%;transform:rotate(-16deg);background:linear-gradient(90deg,transparent,rgba(214,232,222,.9) 45%,rgba(236,244,239,.6) 70%,transparent)"></div>
 <div class="haze" style="width:540px;height:150px;left:-190px;top:58%;transform:rotate(12deg);background:linear-gradient(90deg,transparent,rgba(236,242,224,.95) 50%,transparent)"></div>
 <div style="position:relative;text-align:center"><div style="font-size:48px;font-weight:800;letter-spacing:-.04em;color:var(--em);line-height:1">Gatewise</div><div style="font-size:12px;letter-spacing:.32em;color:#62756c;margin-top:10px;padding-left:4px">SMART ESTATE LIVING</div></div>
 <div style="position:absolute;bottom:calc(env(safe-area-inset-bottom,0px) + 40px);font-size:13px;color:#86968e">${S.booted ? 'Tap to start' : 'Loading…'}</div></div>`;
V.welcome = () => `<div class="pad">
 <h2 style="text-align:center;font-size:27px;line-height:1.22">Your estate gate,<br>in your pocket</h2>
 <p class="mute" style="text-align:center;font-size:15px;margin:12px auto 0;max-width:290px">Invite visitors with a code, pay your levy and buy electricity, all from one app.</p>
 <div style="flex:1;position:relative;min-height:330px">
  <div style="position:absolute;left:50%;top:50%;width:260px;height:260px;margin:-115px 0 0 -130px;border-radius:50%;background:radial-gradient(circle at 50% 40%,#eef6f2,#e2efe8)"></div>
  <div style="position:absolute;left:50%;bottom:22px;width:150px;height:290px;margin-left:-75px;border-radius:28px;background:var(--ink);padding:7px;box-shadow:0 24px 40px -22px rgba(10,51,38,.55)">
   <div style="height:100%;border-radius:22px;background:#fff;display:flex;flex-direction:column;padding:12px 10px;gap:8px">
    <div style="width:46px;height:6px;border-radius:3px;background:var(--ink);align-self:center"></div>
    <div style="font-size:10px;font-weight:800;color:var(--em)">Gatewise</div>
    <div style="border-radius:14px;background:var(--em);color:#fff;padding:10px;text-align:center"><div style="font-size:8px;color:#bcdccd">Gate pass · Tunde</div><div style="font-size:19px;font-weight:800;letter-spacing:.06em;margin:4px 0">482 913</div><span style="font-size:7.5px;font-weight:700;background:var(--gold);color:#1d1600;border-radius:99px;padding:2px 7px">VALID TODAY</span></div>
    <div style="height:7px;border-radius:4px;background:var(--mint)"></div><div style="height:7px;width:70%;border-radius:4px;background:var(--mint)"></div>
    <div style="flex:1"></div><div style="border-radius:9px;background:#1fa855;color:#fff;font-size:8.5px;font-weight:700;text-align:center;padding:7px 0">Share on WhatsApp</div></div></div>
  <div style="position:absolute;left:0;top:40px;background:#fff;border-radius:14px;padding:9px 12px;box-shadow:0 12px 24px -12px rgba(10,51,38,.35);display:flex;gap:8px;align-items:center;font-size:12px;line-height:1.3"><span style="width:26px;height:26px;border-radius:50%;background:#12a150;color:#fff;display:grid;place-items:center">${ic('check', 14, 3.4)}</span><span><b>Access granted</b><br><span class="mute" style="font-size:12px">Main gate · 2:58 pm</span></span></div>
  <div style="position:absolute;right:0;top:130px;background:#fff;border-radius:14px;padding:9px 12px;box-shadow:0 12px 24px -12px rgba(10,51,38,.35);display:flex;gap:8px;align-items:center;font-size:12px;line-height:1.3"><span style="width:26px;height:26px;border-radius:50%;background:#fff3c4;color:#c08f00;display:grid;place-items:center">${ic('bolt', 14)}</span><span><b>44.0 kWh token</b><br><span class="mute" style="font-size:12px">Paid ₦10,000</span></span></div>
  <div style="position:absolute;left:16px;bottom:56px;background:var(--em);color:#fff;border-radius:12px;padding:8px 12px;font-size:12px;font-weight:600">Levy paid ✓</div>
 </div>
 <div class="dots" style="margin-bottom:18px"><i class="on"></i><i></i><i></i></div>
 <button class="btn" data-go="ob1" style="letter-spacing:.06em">CONTINUE</button>
 <p class="mute" style="text-align:center;margin:14px 0 0;font-size:15px">Already a resident? <a href="#" data-go="signin" style="font-weight:700;text-decoration:none">Sign in</a></p></div>`;
const ob = (n, bg, art, title, text, next) => `<div class="pad" style="padding-top:calc(env(safe-area-inset-top,0px) + 16px)">
 <div style="display:flex;justify-content:flex-end"><button data-go="signup" style="font-weight:600;color:var(--em);padding:10px 6px">Skip</button></div>
 <div style="flex:1;min-height:300px;border-radius:32px;background:${bg};display:grid;place-items:center;position:relative;overflow:hidden;margin-top:6px">${art}</div>
 <div class="dots" style="justify-content:flex-start;margin:24px 0 12px"><i></i><i class="${n === 1 ? 'on' : ''}"></i><i class="${n === 2 ? 'on' : ''}"></i></div>
 <h2>${title}</h2><p class="mute" style="font-size:16px;margin:10px 0 20px">${text}</p>
 <button class="btn" data-go="${next}">${n === 2 ? 'Get started' : 'Next ' + ic('arrow', 20, 2.4)}</button></div>`;
V.ob1 = () => ob(1, 'var(--mint)', `<div style="width:210px;background:var(--em);border-radius:26px;padding:20px 18px;color:#fff;text-align:center;transform:rotate(-4deg);box-shadow:0 18px 30px -18px rgba(14,94,69,.7)"><div style="font-size:12px;color:#bcdccd">Gate pass for</div><div style="font-weight:700">Tunde Adebayo</div><div style="font-size:34px;font-weight:800;letter-spacing:.08em;margin:8px 0">482 913</div><div style="font-size:12px;color:#bcdccd">One-time · until 11:59 pm</div></div>
 <div style="position:absolute;right:20px;bottom:40px;background:#fff;border-radius:18px 18px 4px 18px;padding:10px 14px;font-size:13px;box-shadow:0 10px 20px -12px rgba(0,0,0,.3)"><b>Sent to Tunde</b><br><span class="mute" style="font-size:12px">via WhatsApp</span></div>
 <div style="position:absolute;left:20px;top:30px;background:var(--gold);color:#1d1600;border-radius:99px;padding:6px 12px;font-size:13px;font-weight:700">No more gate calls</div>`, 'Invite guests in seconds', 'Make a one-time or timed code, share it on WhatsApp, and the guard checks it at the gate, even with no network.', 'ob2');
V.ob2 = () => ob(2, '#fff3c4', `<div style="width:230px;background:#16120a;border-radius:26px;padding:20px 18px;color:#fff;transform:rotate(3deg);box-shadow:0 18px 30px -18px rgba(0,0,0,.6)"><div style="font-size:12px;color:#cbb98a">⚡ Token ready · Main house</div><div style="font-size:21px;font-weight:800;line-height:1.35;margin:10px 0">3816 0472 9951<br>2208 6634</div><div style="display:flex;justify-content:space-between;font-size:13px"><b style="color:var(--gold)">44.0 kWh</b><span style="color:#cbb98a">₦10,000</span></div></div>
 <div style="position:absolute;left:20px;bottom:36px;background:#fff;border-radius:16px;padding:10px 14px;font-size:13px;box-shadow:0 10px 20px -12px rgba(0,0,0,.3)"><b>Paid from wallet</b><br><span class="mute" style="font-size:12px">In seconds</span></div>`, 'Buy power, get your token instantly', 'Top up any prepaid meter in your home. The 20-digit token lands in the app, ready to share.', 'signup');
const phoneField = (id, val) => `<div class="ph"><div class="cc"><span class="flag"></span>+234</div><input id="${id}" inputmode="tel" autocomplete="tel-national" placeholder="803 555 0142" value="${esc(val)}" required></div>`;
V.signup = () => { const d = S.draft; return `<div class="pad" style="padding-top:calc(env(safe-area-inset-top,0px) + 20px)">
 <div class="hd"><button class="back" data-go="welcome" aria-label="Back">${ic('back', 20, 2.4)}</button><span class="mute" style="font-weight:600">Step 1 of 2</span></div>
 <h2 style="margin-top:20px">Create your account</h2><p class="mute" style="margin:6px 0 4px">Use the estate code from your estate office.</p>
 <form id="suf"><label for="su-n">Full name</label><input id="su-n" value="${esc(d.name)}" autocomplete="name" placeholder="e.g. Adaeze Okafor" required>
 <label for="su-p">Phone number</label>${phoneField('su-p', d.phone)}
 <div style="display:grid;grid-template-columns:1fr 1.4fr;gap:10px"><div><label for="su-h">House no.</label><input id="su-h" value="${esc(d.house)}" placeholder="12" required></div><div><label for="su-c">Estate code</label><input id="su-c" value="${esc(d.code)}" placeholder="From the office" autocapitalize="characters" required></div></div>
 <button class="btn" type="submit" style="margin-top:22px">Send verification code</button></form>
 <p class="mute" style="text-align:center;margin:14px 0 0;font-size:15px">Already have an account? <a href="#" data-go="signin" style="font-weight:700;text-decoration:none">Sign in</a></p></div>`; };
V.signin = () => `<div class="pad" style="padding-top:calc(env(safe-area-inset-top,0px) + 20px)">
 <button class="back" data-go="welcome" aria-label="Back">${ic('back', 20, 2.4)}</button>
 <div style="margin-top:28px;font-size:26px;font-weight:800;letter-spacing:-.04em;color:var(--em)">Gatewise</div>
 <h2 style="margin-top:16px">Welcome back</h2><p class="mute" style="margin:6px 0 8px">Sign in with your phone number. We'll text you a 6-digit code.</p>
 <form id="sif"><label for="si-p">Phone number</label>${phoneField('si-p', S.phone.replace(/^\+234/, ''))}
 <button class="btn" type="submit" style="margin-top:26px">Continue</button></form>
 <p class="mute" style="text-align:center;margin:14px 0 0;font-size:15px">New to Gatewise? <a href="#" data-go="signup" style="font-weight:700;text-decoration:none">Create account</a></p></div>`;
V.otp = () => { const o = S.otp.padEnd(6, ' ').split(''); const wait = Math.max(0, Math.ceil((S.resendAt - Date.now()) / 1000)); return `<div class="scr"><div class="pad" style="padding-top:calc(env(safe-area-inset-top,0px) + 20px);flex:none">
 <button class="back" data-go="${S.mode === 'signup' ? 'signup' : 'signin'}" aria-label="Back">${ic('back', 20, 2.4)}</button>
 <h2 style="margin-top:22px">Enter your code</h2><p class="mute" style="margin:8px 0 0;font-size:15px">We sent a 6-digit code by SMS to <b style="color:var(--ink)">${esc(prettyPhone(S.phone))}</b>.</p>
 <div class="otp" aria-live="polite">${o.map((d, i) => `<div class="${d.trim() ? 'f' : ''} ${i === S.otp.length ? 'c' : ''}">${esc(d)}</div>`).join('')}</div>
 ${S.otpErr ? `<div class="err">${esc(S.otpErr)}</div>` : ''}
 <button class="btn" id="verify" style="margin-top:18px" ${S.otp.length < 6 ? 'disabled' : ''}>Verify and continue</button>
 <button class="btn ghost" data-act="resend" style="margin-top:6px" ${wait ? 'disabled' : ''}>${wait ? 'Resend code in ' + wait + 's' : 'Resend code'}</button></div>
 <div style="flex:1"></div>
 <div class="pad3" style="background:var(--soft);padding:10px 8px calc(env(safe-area-inset-bottom,0px) + 14px)">${['1', '2', '3', '4', '5', '6', '7', '8', '9', '', '0', '⌫'].map(k => k ? `<button class="key" data-otp="${k}" aria-label="${k === '⌫' ? 'Delete' : k}">${k}</button>` : '<span></span>').join('')}</div></div>`; };
V.finish = () => { const d = S.draft; return `<div class="pad" style="padding-top:calc(env(safe-area-inset-top,0px) + 20px)">
 <div class="hd"><span></span><span class="mute" style="font-weight:600">Step 2 of 2</span></div>
 <h2 style="margin-top:20px">Join your estate</h2><p class="mute" style="margin:6px 0 4px">Tell us where you live. Your estate office gives you the estate code.</p>
 <form id="fpf"><label for="fp-n">Full name</label><input id="fp-n" value="${esc(d.name || S.profile?.full_name)}" autocomplete="name" required>
 <div style="display:grid;grid-template-columns:1fr 1.4fr;gap:10px"><div><label for="fp-h">House no.</label><input id="fp-h" value="${esc(d.house)}" required></div><div><label for="fp-c">Estate code</label><input id="fp-c" value="${esc(d.code)}" autocapitalize="characters" required></div></div>
 <button class="btn" type="submit" style="margin-top:22px">Finish</button></form>
 <button class="btn ghost" data-act="signout" style="margin-top:8px">Sign out</button></div>`; };

/* ---------- resident app ---------- */
function shell(tab, inner) {
  return `<div class="scr"><div class="body" id="body">${inner}</div>
 <nav class="nav">${[['home', 'home', 'Home'], ['passes', 'key', 'Passes']].map(([s, i, l]) => `<button data-go="${s}" aria-current="${tab === s}">${ic(i)}${l}</button>`).join('')}
 <button class="fab" data-act="newpass" aria-label="New visitor code">${ic('plus', 28, 2.6)}</button>
 ${[['power', 'bolt', 'Power'], ['profile', 'user', 'Profile']].map(([s, i, l]) => `<button data-go="${s}" aria-current="${tab === s}">${ic(i)}${l}</button>`).join('')}</nav></div>`;
}
const hdr = () => `<div class="hd"><div style="display:flex;gap:10px;align-items:center"><div class="av">${esc(initials())}</div><div><div class="mute" style="font-size:12px">House ${esc(S.house?.number)} · ${esc(estateShort())}</div><div style="font-size:18px;font-weight:700;letter-spacing:-.02em">Hi, ${esc(first())}</div></div></div><button class="icob" aria-label="Gate activity" data-act="visits">${ic('bell', 20)}${S.visits.some(v => D(v.created_at) > dayStart()) ? '<span style="position:absolute;top:9px;right:10px;width:8px;height:8px;border-radius:50%;background:#ff5a3c"></span>' : ''}</button></div>`;
const txKind = t => t.kind === 'topup' ? 'in' : t.kind === 'levy' ? 'levy' : 'pow';
const txTitle = t => t.kind === 'topup' ? 'Wallet top-up' : t.kind === 'levy' ? 'Service charge' : 'Power token';
const txh = t => { const k = txKind(t), a = Number(t.amount); return `<div class="tx"><span class="ic" style="background:${k === 'in' ? '#e3f6ea' : k === 'levy' ? '#ffe6d1' : '#fff3c4'};color:${k === 'in' ? '#0b7a3e' : k === 'levy' ? '#8a4a10' : '#a37800'}">${ic(k === 'in' ? 'plus' : k === 'levy' ? 'card' : 'bolt', 18)}</span><div class="t"><b>${esc(txTitle(t))}</b><span>${esc(t.description || '')}${t.description ? ' · ' : ''}${dt(t.created_at)}${t.status !== 'success' ? ' · ' + (t.status === 'pending' ? 'Pending' : 'Failed, refunded') : ''}</span></div><div class="amt ${a > 0 ? 'pos' : ''}" style="${t.status !== 'success' ? 'opacity:.45;text-decoration:line-through' : ''}">${a > 0 ? '+' : '−'}${N(Math.abs(a))}</div></div>`; };
const blockedNote = () => S.house?.blocked ? `<div style="margin-top:14px;border-radius:18px;background:#ffe9e4;border:1.5px solid #ff5a3c;padding:12px 14px;font-size:14px"><b style="color:#b02a15">Visitor codes paused.</b> ${Number(S.house.levy_owed) > 0 ? 'Service charge of ' + N(S.house.levy_owed) + ' is due. <a href="#" data-act="paylevy" style="font-weight:700">Pay now</a>' : 'Contact your estate office.'}</div>` : '';
V.home = () => { const w = S.wallet, act = S.passes.filter(p => passState(p)[0] === 'Active').length, owed = Number(S.house?.levy_owed || 0); return shell('home', `${hdr()}
 <div class="wallet"><svg width="150" height="150" viewBox="0 0 24 24" fill="none" stroke="#fff" stroke-width=".8" style="position:absolute;right:-30px;top:-30px;opacity:.08" aria-hidden="true">${ICON.shield}</svg>
  <div style="display:flex;align-items:center;gap:6px;font-size:13px;color:#bcdccd">Wallet balance ${ic('eye', 15)}</div>
  <div class="bal">${N(Math.floor(w.bal))}<span style="font-size:20px;color:#8cc5ab">.${String(Math.round((w.bal % 1) * 100)).padStart(2, '0')}</span></div>
  <span class="chip">${ic('plus', 13)} Topped up ${N(w.top)} this month</span>
  <div class="row2"><button class="btn gold" data-act="topup">${ic('plus', 18)} Top up</button><button class="btn" data-act="history" style="background:rgba(255,255,255,.14)">${ic('clock', 18)} History</button></div></div>
 ${blockedNote()}
 <div class="tiles">
  <button class="tile" data-act="newpass" style="background:var(--gold);color:#1d1600"><span class="ti">${ic('key', 20)}</span><b>Visitor access</b><span>Generate code →</span></button>
  <button class="tile" data-go="power" style="background:var(--tile);color:var(--ink)"><span class="ti">${ic('bolt', 20)}</span><b>Buy power</b><span>Pay from wallet →</span></button>
  <button class="tile" data-go="profile" style="background:var(--peach);color:#3d1f00"><span class="ti">${ic('card', 20)}</span><b>Levy and bills</b><span style="font-weight:600;color:${owed ? '#b02a15' : '#0b6b35'}">${owed ? N(owed) + ' due' : 'Paid up'}</span></button>
  <button class="tile" data-go="passes" style="background:var(--sage);color:#2f3b12"><span class="ti">${ic('staff', 20)}</span><b>Visitor passes</b><span>${act} active</span></button></div>
 <div class="sect"><span class="mute" style="font-weight:600">Latest</span>${S.tx.length ? '<a href="#" data-act="history" style="font-weight:700;text-decoration:none">View all</a>' : ''}</div>
 ${S.tx.length ? S.tx.slice(0, 3).map(txh).join('') : '<div class="empty">No transactions yet. Top up your wallet to get started.</div>'}`); };
const waText = p => `Hi ${p.visitor_name.split(' ')[0]}, here is your gate pass for ${S.estate?.name || 'the estate'}.\n\nCode: ${p.code}\nHost: House ${S.house?.number} (${S.profile?.full_name})\n${p.kind === 'once' ? 'One-time entry, valid until ' : 'Valid until '}${dt(p.valid_until)}\n\nShow this code to the guard at the gate.`;
V.passes = () => { const L = S.last, blocked = S.house?.blocked; return shell('passes', `<h2 style="font-size:24px">Visitor passes</h2>
 ${blocked ? blockedNote() : ''}
 ${L ? `<div class="pass"><div style="font-size:13px;color:#bcdccd">Gate pass for</div><div style="font-size:19px;font-weight:700">${esc(L.visitor_name)}</div><div class="code">${L.code}</div><div class="qr" data-qr="${L.code}"></div><div style="font-size:13px;color:#bcdccd">${L.kind === 'once' ? 'One-time entry · ' : ''}valid until ${dt(L.valid_until)}</div>
  <a class="btn wa" style="margin-top:12px" href="https://wa.me/?text=${encodeURIComponent(waText(L))}" target="_blank" rel="noopener">${ic('wa', 20)} Share on WhatsApp</a>
  <div class="row2" style="margin-top:8px"><button class="btn" style="background:rgba(255,255,255,.16)" data-copy="${L.code}">Copy code</button><button class="btn" style="background:rgba(255,255,255,.16)" data-act="newpass">New pass</button></div></div>`
  : `<form class="card" id="genf"><h3>Invite a visitor</h3>
  <label for="vn">Visitor name</label><input id="vn" placeholder="e.g. Tunde Adebayo" autocomplete="off" ${blocked ? 'disabled' : ''}>
  <label>Pass type</label><div class="seg"><button type="button" data-type="once" aria-pressed="${S.type === 'once'}">One-time</button><button type="button" data-type="window" aria-pressed="${S.type === 'window'}">Time window</button></div>
  <label>${S.type === 'once' ? 'Expires' : 'Valid for'}</label><div class="seg">${[['2h', '2 hours'], ['today', 'Today'], ['3d', '3 days'], ['7d', '7 days']].map(([k, l]) => `<button type="button" data-win="${k}" aria-pressed="${S.win === k}">${l}</button>`).join('')}</div>
  <button class="btn gold" type="submit" style="margin-top:16px" ${blocked ? 'disabled' : ''}>${ic('key', 20)} Generate code</button></form>`}
 <div class="card"><h3>Your passes</h3>${S.passes.length ? S.passes.map(p => { const [s, k] = passState(p); return `<button class="tx" data-pass="${p.id}" style="width:100%;text-align:left"><div class="t"><b>${esc(p.visitor_name)}</b><span>${p.code} · ${p.kind === 'once' ? 'One-time' : 'Window'} · until ${dt(p.valid_until)}</span></div><span class="tag ${k}">${s}</span></button>`; }).join('') : '<div class="empty">No passes yet.</div>'}</div>`); };
const calc = a => { const e = Math.max(0, (a - FEE) / (1 + VAT)); return { e, vat: e * VAT, u: e / TARIFF }; };
const sumH = a => { const c = calc(a); return `<span>Energy at about ₦${TARIFF.toFixed(2)}/kWh</span><span>${N(c.e)}</span><span>VAT 7.5%</span><span>${N(c.vat)}</span><span>Service fee</span><span>${N(a ? FEE : 0)}</span><span class="tot">You get about ${c.u.toFixed(1)} kWh</span><span class="tot">${N(a)}</span>`; };
const meterName = id => S.meters.find(m => m.id === id)?.label || 'Meter';
V.power = () => { const a = +S.amt || 0, T = S.lastTok, m = S.meters[S.meter]; return shell('power', `<div class="hd"><h2 style="font-size:24px">Buy power</h2><span class="chip" style="background:var(--mint);color:var(--em)">Wallet ${N(S.wallet.bal)}</span></div>
 ${T ? `<div class="tok"><div style="font-size:13px">Token ready · ${esc(meterName(T.meter_id))}</div><div class="d">${esc(T.token)}</div><div style="font-size:13px;color:var(--gold);font-weight:600">${Number(T.units).toFixed(1)} kWh · ${N(T.amount)} · ${dt(T.created_at)}</div>
  <div class="row2"><button class="btn gold" data-copy="${esc(T.token.replace(/ /g, ''))}">Copy token</button><a class="btn wa" href="https://wa.me/?text=${encodeURIComponent('Electricity token for ' + meterName(T.meter_id) + ':\n' + T.token + '\n' + Number(T.units).toFixed(1) + ' kWh')}" target="_blank" rel="noopener">${ic('wa', 18)} Send</a></div>
  <div style="font-size:12px;margin-top:10px">${T.simulated ? 'Test token: it will not load on a real meter.' : 'Type the 20 digits on your meter keypad and press Enter.'}</div></div>` : ''}
 <div class="card"><div class="hd" style="margin-bottom:8px"><h3>Meter</h3><button class="small" data-act="addmeter" style="font-weight:700;color:var(--em)">+ Add meter</button></div>
  ${S.meters.length ? `<div class="meters">${S.meters.map((x, i) => `<button data-meter="${i}" aria-pressed="${S.meter === i}"><b>${esc(x.label)}</b><span>${esc(x.meter_number)}</span><br><span>${esc(x.disco)}</span></button>`).join('')}</div>` : '<div class="empty">Add your prepaid meter number to buy power.</div>'}
  <label for="amt">Amount (₦)</label><input id="amt" inputmode="numeric" value="${a || ''}" placeholder="Minimum ₦1,000">
  <div class="seg" style="margin-top:8px">${[5000, 10000, 20000, 50000].map(v => `<button type="button" data-amt="${v}" aria-pressed="${a === v}">₦${v / 1000}k</button>`).join('')}</div>
  <div class="sum" id="sum">${sumH(a)}</div>
  <button class="btn gold" id="buy" style="margin-top:14px" ${a < 1000 || !m ? 'disabled' : ''}>${ic('bolt', 20)} <span>Pay ${N(a)} from wallet</span></button></div>
 <div class="card"><h3>Purchase history</h3>${S.buys.length ? S.buys.map(t => `<div class="tx"><div class="t"><b class="num">${esc(t.token)}</b><span>${esc(meterName(t.meter_id))} · ${dt(t.created_at)}${t.simulated ? ' · test' : ''}</span></div><div style="text-align:right"><div class="amt">${N(t.amount)}</div><span class="mute" style="font-size:12px">${Number(t.units).toFixed(1)} kWh</span></div></div>`).join('') : '<div class="empty">No tokens yet.</div>'}</div>`); };
V.profile = () => { const owed = Number(S.house?.levy_owed || 0), role = S.profile?.role; return shell('profile', `<div class="hd"><div style="display:flex;gap:12px;align-items:center"><div class="av" style="width:52px;height:52px;font-size:17px">${esc(initials())}</div><div><div style="font-size:20px;font-weight:700">${esc(S.profile?.full_name)}</div><div class="mute">House ${esc(S.house?.number)} · ${esc(prettyPhone(S.profile?.phone))}</div></div></div></div>
 <div class="card"><h3>Service charge</h3>${owed ? `<p style="margin:6px 0 0">Outstanding <b style="color:#b02a15">${N(owed)}</b></p><button class="btn" data-act="paylevy" style="margin-top:12px">Pay ${N(owed)} from wallet</button>` : `<p style="margin:6px 0 0"><span class="tag t-ok">Paid up</span> Nothing due right now</p>`}</div>
 <div class="card"><h3>Your estate</h3><div class="tx"><div class="t"><b>${esc(S.estate?.name)}</b><span>House ${esc(S.house?.number)}</span></div><span class="tag ${role === 'resident' ? 't-ok' : ''}" style="${role !== 'resident' ? 'background:#fff3c4;color:#8a6400' : ''}">${role === 'manager' ? 'Manager' : role === 'guard' ? 'Guard' : 'Resident'}</span></div></div>
 ${isStaff() ? `<div class="card" style="background:var(--soft)"><h3>Staff tools</h3>
  <button class="btn" data-go="guard" style="margin-top:8px">${ic('shield', 20)} Open guard app</button>
  ${role === 'manager' ? `<button class="btn line" data-go="manager" style="margin-top:8px">${ic('list', 20)} Open estate manager</button>` : ''}</div>` : ''}
 <button class="btn ghost" data-act="signout" style="margin-top:12px">${ic('out', 20)} Sign out</button>`); };

/* ---------- guard ---------- */
const OFF_KEY = 'gw_offline', Q_KEY = 'gw_queue';
const offList = () => JSON.parse(localStorage.getItem(OFF_KEY) || '[]');
const queue = () => JSON.parse(localStorage.getItem(Q_KEY) || '[]');
const saveQ = q => localStorage.setItem(Q_KEY, JSON.stringify(q));
async function guardRefresh() {
  try {
    const list = await rpc('guard_offline_list');
    localStorage.setItem(OFF_KEY, JSON.stringify(list));
    await syncQueue();
    S.glog = must(await sb.from('gate_events').select('*, houses(number)').gte('created_at', dayStart().toISOString()).order('created_at', { ascending: false }).limit(100));
    S.online = true;
  } catch (e) { if (!navigator.onLine || /fetch|network/i.test(e.message)) S.online = false; else toast(e.message); }
}
async function syncQueue() {
  const q = queue(); if (!q.length) return;
  const left = [];
  for (const it of q) {
    try { await rpc('record_entry', { p_pass: it.pass_id, p_direction: it.dir, p_gate: 'Main gate', p_offline: true, p_at: it.at }); }
    catch (e) { if (/fetch|network/i.test(e.message)) left.push(it); }
  }
  saveQ(left);
  if (q.length > left.length) toast(`${q.length - left.length} offline ${q.length - left.length === 1 ? 'entry' : 'entries'} uploaded`);
}
V.guard = () => { const ins = S.glog.filter(l => l.direction === 'in').length, qn = queue().length; let inner;
  if (S.gtab === 'log') inner = `<div class="hd"><h2 style="font-size:24px">Today at the gate</h2><span style="color:#86a094">${ins} in</span></div>${S.glog.length ? S.glog.map(l => `<div class="tx" style="border-color:#23302c"><span class="dir ${l.direction === 'in' ? 'd-in' : 'd-out'}">${l.direction === 'in' ? 'In' : 'Out'}</span><div class="t"><b>${esc(l.visitor_name)}</b><span style="color:#86a094">House ${esc(l.houses?.number || '?')} · ${esc(l.gate)}${l.offline ? ' · offline' : ''}</span></div><span style="color:#86a094;font-size:13px">${tm(l.created_at)}</span></div>`).join('') : '<div class="empty" style="color:#86a094">No entries yet today.</div>'}`;
  else { const e = S.entry; inner = `<div class="hd"><div><div style="font-size:20px;font-weight:700">Main gate</div><div style="color:#86a094;font-size:13px">Guard: ${esc(S.profile?.full_name)}</div></div><button class="pill ${S.online ? 'on' : 'off'}" data-act="net">● ${S.online ? 'Online' : 'Offline'}</button></div>
  ${!S.online ? `<p style="margin:10px 0 0;color:var(--gold);font-size:14px">No network. Checking against ${offList().length} saved passes. ${qn ? qn + ' entries will upload when back online.' : 'Entries upload when back online.'}</p>` : qn ? `<p style="margin:10px 0 0;color:var(--gold);font-size:14px">${qn} offline entries waiting to upload.</p>` : ''}
  <div class="disp" style="margin-top:14px;${e ? '' : 'color:#4b5955'}" aria-live="polite">${e ? e.padEnd(6, '·') : '······'}</div>
  <div class="gk">${['1', '2', '3', '4', '5', '6', '7', '8', '9', 'C', '0', '⌫'].map(k => `<button data-k="${k}" aria-label="${k === '⌫' ? 'Delete' : k === 'C' ? 'Clear' : k}">${k}</button>`).join('')}</div>
  <button class="gb" data-act="check" style="background:var(--gold);color:#1d1600" ${e.length < 6 ? 'disabled' : ''}>Check code</button>
  <button class="gb" data-act="scan" style="background:#1d2624;color:#fff;margin-top:8px">${ic('scan', 24)} Scan QR</button>`; }
  return `<div class="scr g"><div class="body">${inner}</div><nav class="gnav"><button data-gtab="verify" aria-current="${S.gtab === 'verify'}">Verify</button><button data-gtab="log" aria-current="${S.gtab === 'log'}">Today's log</button><button data-act="gexit">${S.profile?.role === 'manager' ? 'Manager' : 'Sign out'}</button></nav></div>`; };
function localVerify(code) {
  const p = offList().find(x => x.code === code);
  if (!p) return { status: 'invalid' };
  const usedQ = queue().find(q => q.pass_id === p.pass_id && q.dir === 'in');
  const used_at = p.used_at || usedQ?.at || null;
  const status = p.kind === 'once' && used_at ? 'used' : new Date() > D(p.valid_until) ? 'expired' : 'valid';
  return { ...p, used_at, status, offline: true };
}
async function verify(code) {
  let r;
  if (S.online && navigator.onLine) {
    try { const rows = await rpc('verify_pass', { p_code: code }); r = rows[0] || { status: 'invalid' }; }
    catch (e) { if (/fetch|network/i.test(e.message)) { S.online = false; r = localVerify(code); } else { toast(e.message); return; } }
  } else r = localVerify(code);
  const ok = r.status === 'valid';
  const big = { valid: 'Valid', used: 'Used', expired: 'Expired', revoked: 'Revoked', invalid: 'Invalid' }[r.status];
  const why = { used: 'One-time pass already used' + (r.used_at ? ' at ' + tm(r.used_at) : '') + '.', expired: 'Pass ended ' + (r.valid_until ? dt(r.valid_until) : '') + '.', revoked: 'The host cancelled this pass.', invalid: 'This code is not on the estate list.' }[r.status];
  const d = document.createElement('div'); d.className = 'res ' + (ok ? 'ok' : 'no');
  d.innerHTML = `<div class="ring">${ic(ok ? 'check' : 'x', 64, 3)}</div><div style="align-self:center;font-size:14px;font-weight:600;padding:6px 14px;border-radius:99px;background:rgba(255,255,255,.18)">${ok ? 'Access granted' : 'Access denied'}</div><div class="big">${big}</div>
  ${r.visitor_name ? `<div style="font-size:26px;font-weight:700;margin-top:12px">${esc(r.visitor_name)}</div><div style="font-size:19px">Visiting House ${esc(r.house_number)} · ${esc(r.host_name)}</div>` : `<div style="font-size:24px;font-weight:700;margin-top:12px">Code ${esc(code)}</div>`}
  <div style="font-size:15px;opacity:.9">${ok ? (r.kind === 'once' ? 'One-time pass' : 'Valid until ' + dt(r.valid_until)) : esc(why)}${r.offline ? ' · checked offline' : ''}</div>
  ${ok ? `<button class="gb" id="letin" style="background:#fff;color:#0b6b35;margin-top:22px">Let in</button>` : r.status === 'used' || (r.kind === 'window' && r.pass_id) ? `<button class="gb" id="exit" style="background:#fff;color:#b51d21;margin-top:22px">Record exit</button>` : `<div style="margin-top:22px"></div>`}
  <button class="gb" id="gback" style="background:rgba(0,0,0,.2);color:#fff">Back</button>`;
  app.appendChild(d);
  const close = () => { d.remove(); S.entry = ''; render(); };
  d.querySelector('#gback').onclick = close;
  const log = async (dir, btn) => busy(btn, async () => {
    const at = new Date().toISOString();
    if (S.online && navigator.onLine) {
      try { await rpc('record_entry', { p_pass: r.pass_id, p_direction: dir }); }
      catch (e) { if (!/fetch|network/i.test(e.message)) throw e; S.online = false; saveQ([...queue(), { pass_id: r.pass_id, dir, at }]); }
    } else saveQ([...queue(), { pass_id: r.pass_id, dir, at }]);
    if (dir === 'in' && r.kind === 'once') localStorage.setItem(OFF_KEY, JSON.stringify(offList().map(x => x.pass_id === r.pass_id ? { ...x, used_at: x.used_at || at } : x)));
    S.glog.unshift({ visitor_name: r.visitor_name, direction: dir, gate: 'Main gate', created_at: at, houses: { number: r.house_number }, offline: !S.online });
    close(); toast(dir === 'in' ? `${r.visitor_name} let in. Host notified in the app.` : `${r.visitor_name} exit recorded.`);
  });
  const li = d.querySelector('#letin'); if (li) li.onclick = () => log('in', li);
  const ex = d.querySelector('#exit'); if (ex) ex.onclick = () => log('out', ex);
}
let scanStream = null;
function stopScan() { scanStream?.getTracks().forEach(t => t.stop()); scanStream = null; app.querySelector('.scanner')?.remove(); }
async function scan() {
  if (!navigator.mediaDevices?.getUserMedia) { toast('Camera not available here. Type the code.'); return; }
  const d = document.createElement('div'); d.className = 'res scanner'; d.style.background = '#000';
  d.innerHTML = `<div style="font-size:18px;font-weight:700">Point at the visitor's QR code</div><video playsinline muted style="width:100%;border-radius:20px;margin:16px 0;background:#111"></video><button class="gb" id="sclose" style="background:#1d2624;color:#fff">Cancel</button>`;
  app.appendChild(d);
  d.querySelector('#sclose').onclick = stopScan;
  try { scanStream = await navigator.mediaDevices.getUserMedia({ video: { facingMode: 'environment' } }); }
  catch { stopScan(); toast('Camera permission was blocked. Type the code instead.'); return; }
  const v = d.querySelector('video'); v.srcObject = scanStream; await v.play().catch(() => {});
  const c = document.createElement('canvas'), ctx = c.getContext('2d', { willReadFrequently: true });
  const tick = () => {
    if (!scanStream) return;
    if (v.readyState >= 2 && v.videoWidth) {
      c.width = v.videoWidth; c.height = v.videoHeight; ctx.drawImage(v, 0, 0);
      const res = jsQR(ctx.getImageData(0, 0, c.width, c.height).data, c.width, c.height, { inversionAttempts: 'dontInvert' });
      const m = res?.data?.match(/\b(\d{6})\b/);
      if (m) { stopScan(); S.entry = m[1]; render(); verify(m[1]); return; }
    }
    requestAnimationFrame(tick);
  };
  tick();
}

/* ---------- manager ---------- */
let mChan = null, rChan = null;
async function managerLoad() {
  const [log, houses, people, stats] = await Promise.all([
    sb.from('gate_events').select('*, houses(number)').gte('created_at', dayStart().toISOString()).order('created_at', { ascending: false }).limit(200),
    sb.from('houses').select('*').order('number'),
    sb.from('profiles').select('id, full_name, phone, role, house_id').order('created_at'),
    sb.rpc('manager_power_stats')
  ]);
  S.mlog = must(log); S.houses = must(houses).sort((a, b) => a.number.localeCompare(b.number, undefined, { numeric: true })); S.people = must(people); S.stats = must(stats) || [];
  if (!mChan && S.profile?.estate_id) {
    mChan = sb.channel('gate-' + S.profile.estate_id).on('postgres_changes', { event: 'INSERT', schema: 'public', table: 'gate_events', filter: 'estate_id=eq.' + S.profile.estate_id }, ({ new: ev }) => {
      const h = S.houses.find(x => x.id === ev.house_id);
      if (S.mlog.some(x => x.id === ev.id)) return;
      S.mlog.unshift({ ...ev, houses: { number: h?.number } });
      if (S.scr === 'manager' && S.mtab === 'log') render();
    }).subscribe();
  }
}
const namesFor = hid => S.people.filter(p => p.house_id === hid && p.role !== 'guard').map(p => p.full_name).join(', ');
V.manager = () => { const ins = S.mlog.filter(l => l.direction === 'in').length, inside = Math.max(0, ins - S.mlog.filter(l => l.direction === 'out').length), owing = S.houses.filter(h => Number(h.levy_owed) > 0), totals = S.stats.map(s => Number(s.total)), wk = totals.reduce((a, b) => a + b, 0); let inner;
  const head = t => `<div class="mute" style="font-size:12px">${esc(S.estate?.name)} · Manager</div><h2 style="font-size:24px">${t}</h2>`;
  if (S.mtab === 'log') inner = `${head('Live gate log')}<div class="kp"><div><b>${ins}</b><span>Entries today</span></div><div><b>${inside}</b><span>Visitors inside now</span></div><div><b>${N(owing.reduce((a, h) => a + Number(h.levy_owed), 0))}</b><span>Levy owed · ${owing.length} homes</span></div><div><b>${N(totals[totals.length - 1] || 0)}</b><span>Power sold today</span></div></div>
  <div class="card">${S.mlog.length ? S.mlog.map(l => `<div class="tx"><span class="dir ${l.direction === 'in' ? 'd-in' : 'd-out'}">${l.direction === 'in' ? 'In' : 'Out'}</span><div class="t"><b>${esc(l.visitor_name)}</b><span>House ${esc(l.houses?.number || '?')} · ${esc(l.gate)}${l.offline ? ' · offline' : ''}</span></div><span class="mute" style="font-size:13px">${tm(l.created_at)}</span></div>`).join('') : '<div class="empty">No entries yet today. New entries appear here live.</div>'}</div>`;
  else if (S.mtab === 'levy') inner = `${head('Levy control')}<p class="mute" style="margin:6px 0 0">Set what each house owes. Switch on to stop a household making new visitor codes.</p>
  <div class="card">${S.houses.length ? S.houses.map(h => `<div class="tx"><div class="t"><b>House ${esc(h.number)}</b><span>${esc(namesFor(h.id) || 'No resident yet')}</span></div><input class="owed" inputmode="numeric" data-owed="${h.id}" value="${Math.round(Number(h.levy_owed)) || ''}" placeholder="₦0" aria-label="Amount House ${esc(h.number)} owes"><button class="toggle" role="switch" aria-checked="${h.blocked}" aria-label="Block House ${esc(h.number)}" data-block="${h.id}"></button></div>`).join('') : '<div class="empty">No houses yet. They appear when residents sign up.</div>'}</div>
  ${S.houses.length ? `<button class="btn line" data-act="chargeall" style="margin-top:12px">Charge ${N(S.estate?.levy_amount)} levy to every house</button>` : ''}`;
  else if (S.mtab === 'pw') { const mx = Math.max(1, ...totals), cnt = S.stats.reduce((a, s) => a + Number(s.purchases), 0); inner = `${head('Power vending')}<div class="kp"><div><b>${N(wk)}</b><span>Sold this week</span></div><div><b>${cnt}</b><span>Tokens bought</span></div></div>
  <div class="card"><h3>Daily sales</h3>${S.stats.map((s, i) => `<div class="bar"><span>${i === S.stats.length - 1 ? 'Today' : new Date(s.day + 'T12:00').toLocaleDateString('en-NG', { weekday: 'short' })}</span><div><i style="width:${(Number(s.total) / mx * 100).toFixed(1)}%"></i></div><span style="text-align:right">${N(s.total)}</span></div>`).join('')}</div>`; }
  else inner = `${head('People')}<div class="card" style="background:var(--mint)"><h3>Estate code</h3><div style="font-size:30px;font-weight:800;letter-spacing:.08em;color:var(--em);margin:6px 0">${esc(S.estate?.join_code)}</div><p class="mute small" style="margin:0 0 10px">Residents enter this code when they sign up.</p>
   <a class="btn wa" href="https://wa.me/?text=${encodeURIComponent(`Join ${S.estate?.name} on Gatewise: ${location.origin}\nSign up with estate code ${S.estate?.join_code} and your house number.`)}" target="_blank" rel="noopener">${ic('wa', 20)} Invite residents</a></div>
  <div class="card"><h3>Everyone</h3>${S.people.map(p => { const h = S.houses.find(x => x.id === p.house_id); return `<div class="tx"><div class="t"><b>${esc(p.full_name || 'No name yet')}</b><span>${h ? 'House ' + esc(h.number) + ' · ' : ''}${esc(prettyPhone(p.phone))}</span></div>${p.id === S.profile.id ? '<span class="tag t-ok">You</span>' : `<select data-role="${p.id}" style="width:auto;min-height:40px;font-size:14px">${['resident', 'guard', 'manager'].map(r => `<option value="${r}" ${p.role === r ? 'selected' : ''}>${r[0].toUpperCase() + r.slice(1)}</option>`).join('')}</select>`}</div>`; }).join('')}</div>
  <button class="btn" data-go="guard" style="margin-top:12px">${ic('shield', 20)} Open guard app</button>
  ${S.house ? `<button class="btn line" data-go="home" style="margin-top:8px">${ic('home', 20)} My resident app</button>` : ''}
  <button class="btn ghost" data-act="signout" style="margin-top:8px">Sign out</button>`;
  return `<div class="scr"><div class="body" id="body">${inner}</div><nav class="gnav" style="grid-template-columns:repeat(4,1fr);background:#fff;border-color:#eaf1ed">${[['log', 'Log'], ['levy', 'Levy'], ['pw', 'Power'], ['people', 'People']].map(([k, l]) => `<button data-mtab="${k}" aria-current="${S.mtab === k}" style="color:${S.mtab === k ? 'var(--em)' : '#72827a'}">${l}</button>`).join('')}</nav></div>`; };

/* ---------- loading ---------- */
async function loadProfile() {
  const uid = S.session.user.id;
  S.profile = must(await sb.from('profiles').select('*').eq('id', uid).maybeSingle());
  if (!S.profile) { await new Promise(r => setTimeout(r, 800)); S.profile = must(await sb.from('profiles').select('*').eq('id', uid).maybeSingle()); }
  if (!S.profile?.estate_id) { S.estate = S.house = null; return; }
  const [e, h] = await Promise.all([
    sb.from('estates').select('*').eq('id', S.profile.estate_id).maybeSingle(),
    S.profile.house_id ? sb.from('houses').select('*').eq('id', S.profile.house_id).maybeSingle() : Promise.resolve({ data: null })
  ]);
  S.estate = must(e); S.house = must(h);
}
async function loadResident() {
  if (!S.profile?.house_id) return;
  const [w, tx, ps, ms, bs, hs, vs] = await Promise.all([
    sb.rpc('wallet_summary'),
    sb.from('wallet_tx').select('*').order('created_at', { ascending: false }).limit(50),
    sb.from('passes').select('*').eq('house_id', S.profile.house_id).order('created_at', { ascending: false }).limit(40),
    sb.from('meters').select('*').order('created_at'),
    sb.from('power_purchases').select('*').order('created_at', { ascending: false }).limit(20),
    sb.from('houses').select('*').eq('id', S.profile.house_id).maybeSingle(),
    sb.from('gate_events').select('*').eq('house_id', S.profile.house_id).order('created_at', { ascending: false }).limit(20)
  ]);
  const ws = must(w)?.[0] || {};
  S.wallet = { bal: Number(ws.balance || 0), top: Number(ws.topped_up_month || 0) };
  S.tx = must(tx).filter(t => t.status !== 'pending' || Date.now() - D(t.created_at) < 3600e3);
  S.passes = must(ps); S.meters = must(ms); S.buys = must(bs); S.house = must(hs); S.visits = must(vs);
  if (S.meter >= S.meters.length) S.meter = 0;
  if (!rChan) {
    rChan = sb.channel('house-' + S.profile.house_id).on('postgres_changes', { event: 'INSERT', schema: 'public', table: 'gate_events', filter: 'house_id=eq.' + S.profile.house_id }, ({ new: ev }) => {
      if (S.visits.some(v => v.id === ev.id)) return;
      S.visits.unshift(ev);
      toast(ev.direction === 'in' ? `${ev.visitor_name} just arrived at ${ev.gate}` : `${ev.visitor_name} has left the estate`);
      if (['home', 'passes'].includes(S.scr)) loadResident().then(render);
    }).subscribe();
  }
}
async function enterApp() {
  await loadProfile();
  if (!S.profile?.estate_id || !S.profile?.house_id) { go('finish'); return; }
  localStorage.removeItem('gw_draft');
  const role = S.profile.role;
  if (role === 'guard') { await guardRefresh(); go('guard'); return; }
  if (role === 'manager') { await managerLoad(); go('manager'); return; }
  await loadResident(); go('home');
}

/* ---------- render ---------- */
const NEEDS_AUTH = ['home', 'passes', 'power', 'profile', 'guard', 'manager', 'finish'];
function render() {
  app.querySelectorAll('.sheet,.res').forEach(x => x.remove()); stopScan();
  if (NEEDS_AUTH.includes(S.scr) && !S.session) S.scr = 'welcome';
  app.innerHTML = (V[S.scr] || V.welcome)();
  fillQr();
}
function go(s) { S.scr = s; render(); const b = $('#body'); if (b) b.scrollTop = 0; }

/* ---------- auth ---------- */
async function sendOtp(phone) {
  must(await sb.auth.signInWithOtp({ phone, options: { shouldCreateUser: true } }));
  S.phone = phone; S.otp = ''; S.otpErr = ''; S.resendAt = Date.now() + 30000;
  go('otp');
  const t = setInterval(() => { if (S.scr !== 'otp') return clearInterval(t); const b = app.querySelector('[data-act=resend]'); if (!b) return; const w = Math.max(0, Math.ceil((S.resendAt - Date.now()) / 1000)); b.disabled = !!w; b.textContent = w ? 'Resend code in ' + w + 's' : 'Resend code'; if (!w) clearInterval(t); }, 1000);
}
let verifying = false;
async function verifyOtp() {
  if (verifying || S.otp.length < 6) return;
  verifying = true;
  const btn = $('#verify'); if (btn) { btn.disabled = true; btn.textContent = 'Checking…'; }
  try {
    const { data, error } = await sb.auth.verifyOtp({ phone: S.phone, token: S.otp, type: 'sms' });
    if (error) throw error;
    S.session = data.session;
    await loadProfile();
    if (!S.profile?.house_id && S.mode === 'signup' && S.draft.code) {
      await rpc('complete_profile', { p_name: S.draft.name, p_join_code: S.draft.code, p_house: S.draft.house });
    }
    await enterApp();
    if (S.profile?.house_id) toast('Welcome to Gatewise, ' + first());
  } catch (e) {
    S.otp = ''; S.otpErr = /expired|invalid/i.test(e.message) ? 'That code is wrong or has expired. Try again or resend.' : e.message;
    if (S.session) { S.otpErr = ''; toast(e.message); go('finish'); } else render();
  } finally { verifying = false; }
}
async function signOut() {
  await sb.auth.signOut().catch(() => {});
  [mChan, rChan].forEach(c => c && sb.removeChannel(c)); mChan = rChan = null;
  Object.assign(S, { session: null, profile: null, estate: null, house: null, tx: [], passes: [], meters: [], buys: [], visits: [], last: null, lastTok: null, mlog: [], houses: [], people: [], glog: [] });
  go('welcome');
}

/* ---------- money ---------- */
function topup() {
  let amt = 20000;
  const c = S.cfg, can = c.paystack || c.testTopup;
  const d = sheet(`<h3>Top up wallet</h3><p class="mute" style="margin:4px 0 12px">${c.paystack ? 'Pay securely by card, bank transfer or USSD.' : c.testTopup ? 'Test mode: no real money moves.' : 'Top-ups are not switched on yet.'}</p>
 <div class="seg" id="ta">${[5000, 10000, 20000, 50000].map(v => `<button type="button" data-v="${v}" aria-pressed="${v === amt}">₦${v / 1000}k</button>`).join('')}</div>
 <label for="tamt">Or enter amount (₦)</label><input id="tamt" inputmode="numeric" value="${amt}">
 <button class="btn gold" id="tgo" style="margin-top:14px" ${can ? '' : 'disabled'}>${c.paystack ? 'Pay ' + N(amt) : 'Add ' + N(amt) + ' test money'}</button><button class="btn ghost" id="tno" style="margin-top:8px">Cancel</button>`);
  const label = () => { d.querySelector('#tgo').textContent = (c.paystack ? 'Pay ' : 'Add ') + N(amt) + (c.paystack ? '' : ' test money'); };
  d.querySelectorAll('#ta button').forEach(b => b.onclick = () => { amt = +b.dataset.v; d.querySelector('#tamt').value = amt; d.querySelectorAll('#ta button').forEach(x => x.setAttribute('aria-pressed', x === b)); label(); });
  d.querySelector('#tamt').oninput = e => { amt = +e.target.value.replace(/\D/g, ''); d.querySelectorAll('#ta button').forEach(x => x.setAttribute('aria-pressed', +x.dataset.v === amt)); label(); };
  d.querySelector('#tno').onclick = () => d.remove();
  const go2 = d.querySelector('#tgo');
  go2.onclick = () => busy(go2, async () => {
    if (amt < 100) throw new Error('Minimum top-up is ₦100');
    const r = await api('topup-init', { amount: amt });
    if (r.mode === 'paystack') { location.href = r.url; return; }
    d.remove(); await loadResident(); render(); toast(N(r.credited) + ' added to your wallet');
  });
}
function payWallet(title, amount, run) {
  if (S.wallet.bal < amount) { const d = sheet(`<h3>Not enough in wallet</h3><p class="mute" style="margin:6px 0 14px">You need ${N(amount)} and have ${N(S.wallet.bal)}.</p><button class="btn gold" id="tu">Top up wallet</button>`); d.querySelector('#tu').onclick = () => { d.remove(); topup(); }; return; }
  const d = sheet(`<h3>${title}</h3><div class="sum"><span>From wallet</span><span>${N(S.wallet.bal)}</span><span>Amount</span><span>${N(amount)}</span><span class="tot">Left after</span><span class="tot">${N(S.wallet.bal - amount)}</span></div><button class="btn" id="pgo" style="margin-top:16px">Pay ${N(amount)}</button><button class="btn ghost" id="pno" style="margin-top:8px">Cancel</button>`);
  d.querySelector('#pno').onclick = () => d.remove();
  const b = d.querySelector('#pgo');
  b.onclick = () => busy(b, async () => { await run(); d.remove(); });
}
function addMeter() {
  const d = sheet(`<h3>Add a prepaid meter</h3><form id="mf"><label for="m-l">Name</label><input id="m-l" placeholder="e.g. Main house" required>
 <label for="m-n">Meter number</label><input id="m-n" inputmode="numeric" placeholder="11 to 13 digits" required>
 <label for="m-d">Electricity company</label><select id="m-d">${DISCOS.map(x => `<option>${x}</option>`).join('')}</select>
 <div id="m-msg" class="small mute" style="margin-top:8px">${S.cfg.vtpass ? 'We check the meter number before saving.' : ''}</div>
 <button class="btn" id="m-go" type="submit" style="margin-top:14px">Save meter</button></form>`);
  d.querySelector('#mf').onsubmit = e => { e.preventDefault(); const b = d.querySelector('#m-go'); busy(b, async () => {
    const label = d.querySelector('#m-l').value.trim(), num = d.querySelector('#m-n').value.replace(/\D/g, ''), disco = d.querySelector('#m-d').value;
    if (!label || num.length < 6) throw new Error('Add a name and a valid meter number');
    const v = await api('verify-meter', { meter_number: num, service: DISCO_SERVICE[disco] });
    const row = must(await sb.from('meters').insert({ user_id: S.profile.id, label, meter_number: num, disco }).select().single());
    S.meters.push(row); S.meter = S.meters.length - 1; d.remove(); render();
    toast(v.checked && v.name ? `Meter saved: ${v.name}` : 'Meter saved');
  }); };
}

/* ---------- events ---------- */
const keepName = fn => { const v = $('#vn')?.value || ''; fn(); if ($('#vn')) $('#vn').value = v; };
const hoursFor = w => w === '2h' ? 2 : w === '3d' ? 72 : w === '7d' ? 168 : Math.max(1, Math.ceil((new Date().setHours(23, 59, 0, 0) - Date.now()) / 3600e3));
app.addEventListener('click', e => {
  const t = e.target.closest('[data-go],[data-act],[data-copy],[data-type],[data-win],[data-meter],[data-amt],[data-otp],[data-k],[data-gtab],[data-mtab],[data-block],[data-pass],#verify,#buy'); if (!t) return;
  const d = t.dataset; if (t.tagName === 'A' && !t.href.startsWith('https')) e.preventDefault();
  if (t.id === 'verify') { verifyOtp(); return; }
  if (t.id === 'buy') { const a = +S.amt, m = S.meters[S.meter]; if (!m) return; payWallet('Buy ' + N(a) + ' power', a, async () => {
    const pp = await api('buy-power', { meter_id: m.id, amount: a });
    S.lastTok = pp; await loadResident(); render(); $('#body').scrollTop = 0; toast('Paid. Your token is ready.');
  }); return; }
  if (d.go) {
    if (d.go === 'welcome' && S.session) return;
    if (d.go === 'signup') S.mode = 'signup'; if (d.go === 'signin') S.mode = 'signin';
    if (d.go !== 'passes') S.last = null; if (d.go !== 'power') S.lastTok = null;
    if (d.go === 'guard') { S.gtab = 'verify'; go('guard'); guardRefresh().then(() => S.scr === 'guard' && render()); return; }
    if (d.go === 'manager') { go('manager'); managerLoad().then(() => S.scr === 'manager' && render()).catch(er => toast(er.message)); return; }
    if (['home', 'passes', 'power', 'profile'].includes(d.go) && S.session) { go(d.go); loadResident().then(() => { if (S.scr === d.go) keepName(render); }).catch(er => toast(er.message)); return; }
    go(d.go); return;
  }
  if (d.copy) { copy(d.copy, d.copy.length > 6 ? 'Token' : 'Code'); return; }
  if (d.type) { S.type = d.type; keepName(render); return; }
  if (d.win) { S.win = d.win; keepName(render); return; }
  if (d.meter) { S.meter = +d.meter; render(); return; }
  if (d.amt) { S.amt = +d.amt; render(); return; }
  if (d.pass) { S.last = S.passes.find(p => p.id === d.pass) || null; render(); $('#body').scrollTop = 0; return; }
  if (d.otp) { S.otpErr = ''; if (d.otp === '⌫') S.otp = S.otp.slice(0, -1); else if (S.otp.length < 6) S.otp += d.otp; render(); if (S.otp.length === 6) verifyOtp(); return; }
  if (d.k) { const k = d.k; if (k === 'C') S.entry = ''; else if (k === '⌫') S.entry = S.entry.slice(0, -1); else if (S.entry.length < 6) S.entry += k; render(); return; }
  if (d.gtab) { S.gtab = d.gtab; render(); if (d.gtab === 'log') guardRefresh().then(() => S.scr === 'guard' && render()); return; }
  if (d.mtab) { S.mtab = d.mtab; render(); managerLoad().then(() => S.scr === 'manager' && render()).catch(er => toast(er.message)); return; }
  if (d.block) { const h = S.houses.find(x => x.id === d.block); busy(null, async () => { const r = await rpc('manager_set_house', { p_house: h.id, p_owed: null, p_blocked: !h.blocked }); Object.assign(h, r); render(); toast(`House ${h.number} ${h.blocked ? 'blocked from' : 'can now make'} visitor codes`); }); return; }
  switch (d.act) {
    case 'topup': topup(); break;
    case 'history': sheet(`<h3>Wallet history</h3><p class="mute" style="margin:4px 0 6px">Topped up ${N(S.wallet.top)} this month</p><div style="max-height:52vh;overflow:auto">${S.tx.length ? S.tx.map(txh).join('') : '<div class="empty">Nothing yet.</div>'}</div>`); break;
    case 'visits': sheet(`<h3>Gate activity</h3><p class="mute" style="margin:4px 0 6px">Your visitors at the gate</p><div style="max-height:52vh;overflow:auto">${S.visits.length ? S.visits.map(v => `<div class="tx"><span class="dir ${v.direction === 'in' ? 'd-in' : 'd-out'}">${v.direction === 'in' ? 'In' : 'Out'}</span><div class="t"><b>${esc(v.visitor_name)}</b><span>${esc(v.gate)} · ${dt(v.created_at)}</span></div></div>`).join('') : '<div class="empty">No visitors yet.</div>'}</div>`); break;
    case 'newpass': S.last = null; if (S.scr !== 'passes') { go('passes'); } else render(); setTimeout(() => $('#vn')?.focus(), 50); break;
    case 'paylevy': { const owed = Number(S.house?.levy_owed || 0); if (!owed) break; payWallet('Pay service charge', owed, async () => { await rpc('pay_levy'); await loadResident(); render(); toast('Service charge paid. Visitor codes active again.'); }); break; }
    case 'addmeter': addMeter(); break;
    case 'resend': busy(t, () => sendOtp(S.phone)); break;
    case 'signout': signOut(); break;
    case 'net': busy(t, async () => { await guardRefresh(); render(); toast(S.online ? 'Online. Saved ' + offList().length + ' passes for offline checks.' : 'Still offline. Using saved passes.'); }); break;
    case 'check': verify(S.entry); break;
    case 'scan': scan(); break;
    case 'gexit':
      if (S.profile?.role === 'manager') { go('manager'); managerLoad().then(() => S.scr === 'manager' && render()).catch(er => toast(er.message)); }
      else signOut();
      break;
    case 'chargeall': { const amt = Number(S.estate?.levy_amount || 0); const dd = sheet(`<h3>Charge levy to all houses?</h3><p class="mute" style="margin:6px 0 14px">Adds ${N(amt)} to what each of the ${S.houses.length} houses owes. Houses are not blocked automatically.</p><button class="btn" id="cgo">Charge ${S.houses.length} houses</button><button class="btn ghost" id="cno" style="margin-top:8px">Cancel</button>`);
      dd.querySelector('#cno').onclick = () => dd.remove();
      const b = dd.querySelector('#cgo'); b.onclick = () => busy(b, async () => { for (const h of S.houses) { Object.assign(h, await rpc('manager_set_house', { p_house: h.id, p_owed: Number(h.levy_owed) + amt, p_blocked: null })); } dd.remove(); render(); toast('Levy added to every house'); }); break; }
  }
});
app.addEventListener('change', e => {
  const el = e.target;
  if (el.dataset.owed) { const h = S.houses.find(x => x.id === el.dataset.owed); const v = +el.value.replace(/\D/g, '') || 0; busy(null, async () => { Object.assign(h, await rpc('manager_set_house', { p_house: h.id, p_owed: v, p_blocked: null })); toast(`House ${h.number} now owes ${N(v)}`); }); }
  if (el.dataset.role) { const p = S.people.find(x => x.id === el.dataset.role); busy(null, async () => { Object.assign(p, await rpc('manager_set_role', { p_user: p.id, p_role: el.value })); toast(`${p.full_name || 'User'} is now a ${p.role}`); }); }
});
app.addEventListener('submit', e => {
  e.preventDefault(); const f = e.target.id, btn = e.target.querySelector('[type=submit]');
  if (f === 'suf') {
    const draft = { name: $('#su-n').value.trim(), phone: $('#su-p').value.trim(), house: $('#su-h').value.trim(), code: $('#su-c').value.trim().toUpperCase() };
    S.draft = draft; localStorage.setItem('gw_draft', JSON.stringify(draft));
    const p = toPhone(draft.phone); if (!p) { toast('Enter a valid Nigerian phone number'); return; }
    S.mode = 'signup'; busy(btn, () => sendOtp(p));
  } else if (f === 'sif') {
    const p = toPhone($('#si-p').value); if (!p) { toast('Enter a valid Nigerian phone number'); return; }
    S.mode = 'signin'; busy(btn, () => sendOtp(p));
  } else if (f === 'fpf') {
    const name = $('#fp-n').value.trim(), house = $('#fp-h').value.trim(), code = $('#fp-c').value.trim().toUpperCase();
    S.draft = { ...S.draft, name, house, code };
    busy(btn, async () => { await rpc('complete_profile', { p_name: name, p_join_code: code, p_house: house }); await enterApp(); toast('Welcome to Gatewise, ' + first()); });
  } else if (f === 'genf') {
    const n = $('#vn').value.trim(); if (!n) { toast('Add the visitor’s name'); $('#vn').focus(); return; }
    busy(btn, async () => { const p = await rpc('create_pass', { p_visitor: n, p_kind: S.type, p_hours: hoursFor(S.win) }); S.last = p; S.passes.unshift(p); render(); $('#body').scrollTop = 0; });
  }
});
app.addEventListener('input', e => {
  if (e.target.id !== 'amt') return;
  const a = +e.target.value.replace(/\D/g, ''); S.amt = a; $('#sum').innerHTML = sumH(a);
  const b = $('#buy'); b.disabled = a < 1000 || !S.meters[S.meter]; b.lastElementChild.textContent = 'Pay ' + N(a) + ' from wallet';
  app.querySelectorAll('[data-amt]').forEach(x => x.setAttribute('aria-pressed', +x.dataset.amt === a));
});
document.addEventListener('keydown', e => {
  if (e.target.matches?.('input,select,textarea')) return;
  if (S.scr === 'guard' && S.gtab === 'verify' && !app.querySelector('.res')) {
    if (/^\d$/.test(e.key) && S.entry.length < 6) { S.entry += e.key; render(); }
    else if (e.key === 'Backspace') { S.entry = S.entry.slice(0, -1); render(); }
    else if (e.key === 'Enter' && S.entry.length === 6) verify(S.entry);
  } else if (S.scr === 'otp') {
    if (/^\d$/.test(e.key) && S.otp.length < 6) { S.otp += e.key; S.otpErr = ''; render(); if (S.otp.length === 6) verifyOtp(); }
    else if (e.key === 'Backspace') { S.otp = S.otp.slice(0, -1); render(); }
  }
});
document.addEventListener('paste', e => {
  if (S.scr !== 'otp') return;
  const m = (e.clipboardData?.getData('text') || '').replace(/\D/g, '').slice(0, 6);
  if (m.length === 6) { S.otp = m; render(); verifyOtp(); }
});
window.addEventListener('online', () => { S.online = true; if (S.scr === 'guard') guardRefresh().then(render); });
window.addEventListener('offline', () => { S.online = false; if (S.scr === 'guard') render(); });

/* ---------- boot ---------- */
async function boot() {
  if (!sb) { S.scr = 'setup'; app.innerHTML = V.setup(); return; }
  render();
  const started = Date.now();
  fetch('/api/config').then(r => r.ok ? r.json() : null).then(c => { if (c) S.cfg = c; }).catch(() => {});
  const { data } = await sb.auth.getSession();
  S.session = data.session;
  sb.auth.onAuthStateChange((ev, session) => { S.session = session; if (ev === 'SIGNED_OUT' && NEEDS_AUTH.includes(S.scr)) go('welcome'); });
  const qs = new URLSearchParams(location.search), ref = qs.get('topup') || qs.get('reference');
  let msg = '';
  if (ref && S.session) {
    try { const r = await api('topup-verify', { reference: ref }); msg = r.status === 'success' ? N(r.amount) + ' added to your wallet' : 'Payment was not completed'; }
    catch (e) { msg = e.message; }
    history.replaceState(null, '', location.pathname);
  }
  if (S.session) {
    try { await enterApp(); } catch (e) { toast(e.message); go('welcome'); }
    if (msg) toast(msg);
    return;
  }
  S.booted = true;
  const wait = Math.max(0, 1800 - (Date.now() - started));
  render();
  setTimeout(() => { if (S.scr === 'splash') go('welcome'); }, wait);
}
boot();
