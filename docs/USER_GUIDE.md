# User guide

Everything you can do in Punchcard, in the order you'll need it.

**Open the app:** https://uttam-muthukrishnan.github.io/punchcard/

## Getting started

1. Tap **Create an account**. Enter your email and a password (8+ characters, letters and numbers). Passwords that have appeared in known data leaks are refused.
2. Check your email for **"Your Punchcard code is ready to clock in"**. Look in spam the first time and mark it *Not spam*. Type the 6-digit code into the app.
3. Add your **name**, your **currency**, and **every part-time job** you work, each with its hourly pay. Tap **+ Add another job** for more. Tap **Start tracking**.

## Install it like an app

| Device | How |
|---|---|
| iPhone / iPad | Open the link in **Safari** → **Share** → **Add to Home Screen** → **Add** |
| Android | Open in **Chrome** → **⋮** → **Install app** |
| Laptop | Chrome or Edge: the install icon in the address bar. Or just bookmark it. |

Sign in once and it stays signed in. It opens even without signal. Step-by-step help with pictures of each button, and fixes if something doesn't appear: [INSTALL.md](INSTALL.md).

## The screen

- **The dial.** One segment per day, read clockwise from the top. A worked day fills from the inside out (10+ hours fills it). A day with two jobs fills in both colours. Today is outlined and the needle points at it.
  - **Tap an empty day** to log a shift on it.
  - **Tap a worked day** to see its shifts or add another (a small dot marks split shifts).
  - **Change month** with ‹ ›, **Today**, swiping the dial, or the ← → keys.
- **Clock panel.** Shows whether you're on shift. With several jobs, tap the one you're starting, then **Clock in**.
- **Totals.** Earned this month, hours, shifts, days worked, days off, then hours and pay for each job.
- **Shift list.** Every shift that month. Tap one to edit or delete it.
- **Top bar.** The square light is the sync status: yellow means saved, red means offline with changes waiting. **Settings** and **Sign out** are next to it.

## Logging work

### Clock in and out
1. Choose the job, then tap **Clock in**. The timer appears on every device you're signed in on.
2. When you finish, tap **Clock out**. Check the times, add an unpaid break, and tap **Clock out** to save.
3. Clocked in by mistake? Tap **Clock out**, then **Discard**.

### Add a shift afterwards
Tap **Log a shift** (or a day on the dial). Pick the job; its pay fills in. Set the date, start, end and break. For a one-off different rate (holiday pay) just change the rate on that shift. Add a note if you like.

- **Overnight:** an end time earlier than the start (22:00 to 04:00) counts as ending the next day.
- **Warnings:** you're told if a shift overlaps another that day, is over 14 hours, or if you've been clocked in a very long time.

### Edit or delete
Tap the shift in the list, or the day on the dial and then the shift. Change anything and **Save shift**, or **Delete**.

## Jobs and settings

**Settings → Your jobs:** rename a job, change its pay, add jobs, or remove them with ×.

- Changing a job's pay affects **new** shifts only. Past shifts keep the rate they were logged with.
- Removing a job that has shifts **keeps those shifts**, tagged *(removed)*. A job with no shifts is deleted.

Also in Settings: your name and currency, **Export this month (CSV)**, password change, and the security options below.

## Security options

| Option | What it does |
|---|---|
| **Two-step sign-in** | Signing in on a new device also needs a 6-digit code from an authenticator app (iPhone Passwords, Google Authenticator, Microsoft Authenticator, 1Password). |
| **App lock** | On this device, asks for Face ID, Touch ID or the passcode when you open the app or return after a minute away. The app is blurred in the app switcher. |
| **Sign out other devices / everywhere** | Ends your sessions elsewhere, e.g. after losing a phone. That device's saved copy is deleted when it next connects. |
| **Delete my account** | Permanently removes your account and every shift. Export a CSV first if you want a copy. |

Changing the password, turning two-step on or off, and deleting the account all ask for your current password first (and the authenticator code if two-step is on).

## Offline and syncing

You can log shifts and clock in with no signal. Changes are saved on the device and upload automatically when you're back online; the light turns yellow again when everything is saved.

If the server ever refuses a change, a red bar appears: **Try again** sends it again, **Discard** drops it. Nothing is thrown away silently.

## Troubleshooting

| Problem | Fix |
|---|---|
| No code email | Check spam. Wait a minute and tap **Send a new code**. Use the newest email. |
| "That code is wrong or has expired" | Codes last 10 minutes. Request a new one. |
| Stuck on the setup page | Fill in name, currency and jobs and tap **Start tracking**. Wrong account? Tap **Not you? Sign out**. |
| "That account no longer exists" | The account was deleted. Create a new one. |
| Lost your authenticator app | Ask the person who runs this Punchcard to remove your two-step factor in Supabase (**Authentication → Users**). |
| Installed app shows an old version | Close it fully and reopen it. On a laptop press **Ctrl + Shift + R**. |
