# Testing

## The mock backend

[`.dev/test.html`](../.dev/test.html) loads the real `index.html` markup and `app.js`, but replaces Supabase with a fake that lives in the browser's `localStorage`. Every screen and flow works, and nothing touches a real project.

Serve the folder with any static server and open the test page:

```bash
npx serve .            # or: python -m http.server 3000
# then open http://localhost:3000/.dev/test.html
```

### Switches

Type these in the browser console. They survive reloads until changed.

| Switch | Effect |
|---|---|
| `mock.offline = true` | Every request fails like a dropped connection |
| `mock.expired = true` | The saved login has expired |
| `mock.rejectNext = true` | The next write is refused (row-level security error) |
| `mock.rejectTable = "settings"` | Every write to that table is refused |
| `mock.recovery = true` + reload | Behaves like opening a password-reset link |
| `mock.allow = ["a@b.c"]` | Turns on the invite list |
| `mock.noConfirm = true` | Sign-up skips the email code, like "Confirm email" off |
| `mock.lastCode` | The latest emailed code (also printed to the console) |
| `mock.totp = "111222"` | Changes the fake authenticator code (default `135790`) |
| `mock.pwnedDown = true` | The leaked-password service is unreachable |
| `mock.bio = true` + reload | Pretends the device has Face ID / Touch ID; `mock.bioFail = true` makes it refuse |

Leaked passwords in the mock: `Password123`, `Summer2024`, `Qwerty123`.
Reset everything: `localStorage.clear(); location.reload()`.

## Automated checks

[`.github/workflows/checks.yml`](../.github/workflows/checks.yml) runs on every push and pull request:

- `node --check` on `app.js`, `sw.js`, `config.js`
- `manifest.webmanifest` parses as JSON
- every file the app and service worker load exists, and `sw.js` has a cache version
- the Content-Security-Policy and the Subresource Integrity hash are still in `index.html`
- no `service_role` / `sb_secret_` key appears in the site files

## Manual test checklist

Run through this on the mock after any change to `app.js`, and once on the live site after deploying.

**Accounts**
- [ ] Sign up → wrong code shows an error → right code → setup screen
- [ ] Setup with two jobs → dashboard; reload keeps you signed in
- [ ] Sign out (top bar) → sign in again; wrong password shows an error
- [ ] Forgot password → code → new password → signed in
- [ ] "Not you? Sign out" on the setup screen works
- [ ] Deleted account → reload shows "That account no longer exists"

**Shifts and jobs**
- [ ] Log a shift for each job; the rate fills from the job
- [ ] Overlapping shift shows a warning; zero-length shift is refused
- [ ] Edit a shift's rate; delete a shift
- [ ] Day with two jobs shows two colours on the dial; totals per job are right
- [ ] Clock in → reload → still on shift → clock out saves the shift; Discard works
- [ ] Rename / add / remove jobs in Settings; a removed job with shifts shows "(removed)"
- [ ] Month navigation: arrows, Today, swipe, ← →
- [ ] CSV export has the Job column and a total row

**Resilience**
- [ ] `mock.offline = true` → log a shift → "Offline, 1 to sync" → back online → Synced
- [ ] `mock.rejectTable = "settings"` → change settings → red bar → clear switch → Try again succeeds
- [ ] Missing settings row with jobs present → "Almost done" screen with jobs prefilled, no duplicates

**Security**
- [ ] Turn on two-step → sign out → sign in asks for the code → wrong code refused
- [ ] Leaked password refused at sign-up and password change
- [ ] App lock (with `mock.bio = true`) locks after a minute in the background

**Layout**
- [ ] 375 px phone, 768 px tablet, desktop: no sideways scrolling, dialogs scroll
- [ ] iPhone Safari (iOS 15.4+) installed to Home Screen opens full-screen
