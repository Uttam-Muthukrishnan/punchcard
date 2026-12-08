# Punchcard

A shift tracker for part-time work: your hours, your pay, and which days you worked each month. Sign in on your iPhone and your laptop and both show the same shifts.

## What it does

- **The month dial.** Your month is a ring with one segment per day, read clockwise from the top. A day you worked fills with acid yellow from the inside out, so longer days fill more of the segment (10 hours or more fills it). Today is outlined in white and the needle points at it, and the ticks around the edge show how far through the month you are. Hover a day on a laptop to see its hours and pay in the centre. Tap an empty day to log a shift, or a worked day to see its shifts and add another (split shifts get a small dot). Change month with the arrows, by swiping the dial on a phone, or with the ← → keys on a laptop.
- **More than one job.** After signing up you list every part-time job you have (say, Warehouse and Restaurant), each with its own hourly pay and colour. When you log a shift or clock in, you tap which job it's for, and its pay fills in. On the dial, a day with shifts at two jobs fills in two colours. Under the totals you see hours and pay for each job, and the CSV has a Job column. A warning shows if two shifts overlap. Add, rename or remove jobs in **Settings → Your jobs**: removing a job keeps its past shifts.
- **Clock in / Clock out.** Clock in on your phone and the timer shows on your laptop too, both on the clock panel and in the centre of the dial. When you clock out you can add your break, or tap Discard if you clocked in by mistake.
- **Monthly totals.** Money earned, hours, shifts, days worked and days off so far, plus a list of every shift that month.
- **Overnight shifts** like 22:00 to 04:00, and a **separate rate for each shift** (weekend or holiday pay).
- **Safety checks.** A warning if a shift is over 14 hours or you forgot to clock out, and a block on shifts with no paid time.
- **Works with bad signal.** Changes save on your phone straight away and sync when you're back online, even if the app was opened offline. The square next to Settings shows the sync state: yellow means synced, red means offline with changes waiting.
- **Accounts for you and your friends.** Anyone with the link can create an account (you can switch on an invite list instead). New accounts are confirmed with a 6-digit code sent by email, and "Forgot password?" works with a code too, so it all happens inside the installed app. Everyone only ever sees their own shifts.
- **Security built in** (everyone can read a plain-English version in **Settings → Security → How your data is protected**):
  - **Privacy:** the database itself stops anyone reading or changing another person's shifts, and signed-out visitors get nothing.
  - **Two-step sign-in (optional):** turn it on in Settings and signing in on a new device needs a 6-digit code from an authenticator app (the iPhone Passwords app, Google Authenticator, Microsoft Authenticator, 1Password) as well as the password. The database enforces it too: a session that only has the password can't read or change any shifts.
  - **App lock (optional, per device):** asks for Face ID, Touch ID or the device passcode when the app is opened, or after it's been in the background for a minute. While it's in the background the app is blurred, so the app switcher doesn't show your shifts.
  - **Passwords:** at least 8 characters with letters and numbers, with a strength meter. New passwords are checked against known data leaks and refused if they've appeared in one. Only the first 5 characters of the password's SHA-1 hash are sent to the Pwned Passwords service, never the password itself.
  - **Guessing is blocked:** after 5 wrong passwords that device has to wait, even if the page is reloaded. 5 wrong email codes means asking for a new one, and wrong authenticator codes are slowed down too. Supabase also rate-limits on the server.
  - **Re-check before big changes:** changing your password, turning two-step sign-in on or off, or deleting your account needs your current password first, plus the authenticator code if two-step sign-in is on. After a password change you can sign out all your other devices in one tap.
  - **Settings → Security:** **Sign out everywhere** ends the sessions on all your devices (useful if you lose your phone), and a signed-out phone deletes its copy of your shifts. **Delete my account** removes the account and all its shifts.
  - **Page protection:**
    - The page runs only its own code and one exact, pinned file of the Supabase library, which is refused if it's ever been changed.
    - Inline scripts and styles are blocked, and it only talks to Supabase.
    - It can't be shown inside another website.
    - Everything you type is shown as plain text, never run as code.
    - Spreadsheet exports can't carry formulas.
- **Export** a month as CSV for Excel or Google Sheets, with a total row.

## Files

| File | What it is |
|---|---|
| `index.html`, `style.css`, `app.js` | The app |
| `config.js` | Your Supabase URL and key (you fill this in) |
| `manifest.webmanifest`, `sw.js`, `icons/` | Make it installable on iPhone/Android and open with no signal |
| `supabase.sql` | Creates your database tables and privacy rules. Safe to run again |
| `.dev/` | A local test page with a fake backend. Don't upload it |

---

## Setup (about 10 minutes, all free)

### 1. Create the database (Supabase)

1. Go to [supabase.com](https://supabase.com), sign up, and click **New project**. Pick any name and a region near you. Save the database password somewhere, though the app doesn't need it.
2. When the project is ready, open **SQL Editor → New query**. Paste in everything from `supabase.sql` and click **Run**. You should see "Success".
3. Open **Project Settings → API** (in newer dashboards: **Project Settings → Data API** and **API Keys**). Copy:
   - the **Project URL**, like `https://abcdxyz.supabase.co`
   - the **anon public** key (a long string starting with `eyJ`)
4. Paste both into `config.js`.

> The anon key is meant to be public. Your shifts are protected by the database rules in `supabase.sql`: each account can only read and change its own rows.

### 2. Put it on GitHub Pages

1. Create a new GitHub repository, for example `punchcard`. On a free GitHub account it has to be **public** for Pages to work. Only the app code is in the repo; your shifts are in Supabase.
2. Upload `index.html`, `style.css`, `app.js`, `config.js`, `manifest.webmanifest`, `sw.js`, `supabase.sql`, `README.md` and the `icons` folder. Don't upload `.dev` or `.claude`.
3. In the repo, go to **Settings → Pages**. Set **Deploy from a branch**, branch `main`, folder `/ (root)`, and save.
4. After a minute the app is live at `https://<your-username>.github.io/punchcard/`.

### 3. Point Supabase at your site

In Supabase, open **Authentication → URL Configuration**. Set **Site URL** to your GitHub Pages address, for example `https://<your-username>.github.io/punchcard/`.

### 4. Turn on email codes and the security settings

Supabase moves things around now and then, so the names below may differ slightly in your dashboard.

1. **Use your own email sender (required for friends).** Supabase's built-in email only sends to members of your Supabase team, and only a few per hour, so your friends would never get their codes. Open **Authentication → Emails → SMTP Settings**, turn on **Custom SMTP**, and fill in the details from a free email service such as Resend or Brevo (or Gmail with an app password).
2. **Put the code in the emails.** Open **Authentication → Emails → Templates**:
   - In **Confirm signup**, replace the message with:
     ```html
     <h2>Your Punchcard code</h2>
     <p>Enter this code in the app to confirm your account:</p>
     <h1>{{ .Token }}</h1>
     <p>It expires in 10 minutes. If you didn't ask for this, ignore this email.</p>
     ```
   - In **Reset password**, use the same message but start it with "Enter this code in the app to set a new password:".
3. **Email sign-in settings.** Open **Authentication → Sign In / Providers → Email** and set:
   - **Allow new users to sign up:** on.
   - **Confirm email:** on.
   - **Minimum password length:** 8, and **Password requirements:** letters and digits.
   - **Email OTP expiration:** 600 seconds (10 minutes).
   - **Email OTP length:** 6.
   - **Secure email change:** on.
4. **Rate limits.** Under **Authentication → Rate Limits**, the defaults are fine. Keep them on: they stop people guessing passwords or codes.
5. **Two-step sign-in.** Open **Authentication → Multi-Factor** (or **Sign In / Providers → Multi-Factor Authentication**) and make sure **TOTP (App Authenticator)** is enabled. It's on by default and free.
6. **Optional, on paid plans:** **Leaked password protection** (the app already checks this itself), and **Sessions → time-box user sessions** if you want everyone signed out after a set time.

**If a friend loses their authenticator app:** in **Authentication → Users**, open their user and delete their MFA factor. They can then sign in with just their password and turn two-step sign-in on again with their new phone.

### 5. Create your account and share the link

Open your site, tap **Create an account**, enter the 6-digit code from the email, and add your jobs. Send your friends the link and they do the same. Everyone only ever sees their own shifts.

**Want only invited people instead?** In **Table Editor -> allowed_emails**, add each email in lowercase (include your own), then in **SQL Editor** run:

```sql
create trigger punchcard_allowlist before insert on auth.users
  for each row execute function public.check_allowed_email();
```

To open sign-up again: `drop trigger if exists punchcard_allowlist on auth.users;`. To remove someone completely, delete their user in **Authentication -> Users**, and their shifts go with it.

### 6. Install it on your iPhone

1. Open your site in **Safari** (it has to be Safari on iPhone).
2. Tap the **Share** button, then **Add to Home Screen**, then **Add**.
3. Open Punchcard from your Home Screen and sign in once. It opens full-screen like an app and stays signed in.

On Android, open it in Chrome and tap **Install app** in the ⋮ menu. On a laptop, just bookmark it.

---
## Already set up from an earlier version?

1. In **SQL Editor**, run the whole of the new `supabase.sql` again. It keeps your shifts and adds the jobs table, the invite list, the database limits, account deletion and the two-step sign-in rule. The next time you open the app it asks for your jobs once, and your existing shifts go under the first one.
2. Add your own email and your friends' to **allowed_emails** (step 5 above).
3. Do step 4 above (email sender, code templates, settings, two-step sign-in). If you turned **Allow new users to sign up** off earlier, turn it back on.
4. Upload the new `index.html`, `style.css`, `app.js` and `sw.js`.


## Updating the app later

Change the files and upload them to GitHub again. If an installed app keeps showing the old version, close it fully and reopen it. If that doesn't work, bump the number in `CACHE = "punchcard-v11"` in `sw.js` (to `v12`, and so on) before uploading.

## Testing locally

Open `.dev/test.html` through any local web server, for example `npx serve .`, then go to `http://localhost:3000/.dev/test.html`. It runs the whole app against a fake in-browser database, so you can try changes without touching your real data. In the browser console you can flip these switches:

- `mock.offline = true` drops the connection
- `mock.expired = true` makes the login expire
- `mock.rejectNext = true` makes the server refuse the next change
- `mock.recovery = true`, then reload, opens a password-reset link
- `mock.allow = ["friend@example.com"]` turns on the invite list
- new accounts need a code: the latest one is in `mock.lastCode` and printed in the console
- `mock.noConfirm = true` skips the code step, like a project with "Confirm email" off
- the fake authenticator app always shows `135790` (change it with `mock.totp = "111222"`)
- `Password123`, `Summer2024` and `Qwerty123` count as leaked passwords; `mock.pwnedDown = true` makes the leak check unreachable
- `mock.bio = true`, then reload, pretends the device has Face ID (for app lock); `mock.bioFail = true` makes it refuse
