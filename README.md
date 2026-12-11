<div align="center">

<img src="icons/icon-192.png" width="88" height="88" alt="Punchcard app icon">

# Punchcard

**A part-time shift tracker for students who work more than one job.**
Log shifts, clock in and out, and see your hours and pay for every job, on your phone and laptop at once.

[**Open the app →**](https://uttam-muthukrishnan.github.io/punchcard/) &nbsp;·&nbsp; [**Install on your phone (iPhone & Android)**](docs/INSTALL.md)

[![Uptime and keep-alive](https://github.com/Uttam-Muthukrishnan/punchcard/actions/workflows/uptime.yml/badge.svg)](https://github.com/Uttam-Muthukrishnan/punchcard/actions/workflows/uptime.yml)
[![Checks](https://github.com/Uttam-Muthukrishnan/punchcard/actions/workflows/checks.yml/badge.svg)](https://github.com/Uttam-Muthukrishnan/punchcard/actions/workflows/checks.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-d8f032.svg)](LICENSE)
![Installable PWA](https://img.shields.io/badge/PWA-installable-4fd1e8.svg)
![No build step](https://img.shields.io/badge/build-none-lightgrey.svg)

</div>

<p align="center">
  <img src="docs/images/desktop.jpg" width="640" alt="Punchcard on a laptop: the month dial with Warehouse days in yellow and Restaurant days in blue, the clock-in panel, and €847.17 earned this month split by job.">
  &nbsp;
  <img src="docs/images/phone.jpg" width="190" alt="Punchcard on a phone: the same month dial, the Clock in button with a Warehouse or Restaurant choice, and the monthly total.">
</p>

<sub>Screenshots use made-up demo data.</sub>

---

## Why Punchcard

Plenty of students work two part-time jobs, sometimes on the same day: a warehouse shift in the morning, a restaurant shift in the evening. Each pays a different rate, and payslips arrive weeks later. Punchcard keeps a running record you can trust:

- **Every job, its own pay.** List your jobs once (Warehouse €15.33/h, Restaurant €13.90/h). Each shift belongs to one job and uses that job's rate.
- **Clock in from anywhere.** Start the timer on your phone at work; it shows on your laptop at home too.
- **See the month at a glance.** A dial with one segment per day. Worked days fill up, longer days fill more, and a day with two jobs fills in both colours.
- **Know what you've earned.** Totals for the month and per job, ready to check against your payslip or export to a spreadsheet.

## Features

| | |
|---|---|
| **Shifts** | Log, edit and delete shifts. Overnight shifts (22:00 to 04:00), unpaid breaks, a different rate on a single shift (holiday pay), and a note. Warnings for overlapping shifts, very long shifts, and forgetting to clock out. |
| **Clock in / out** | One tap, choosing the job. The running timer syncs across devices. Clock out to save the shift, or discard a mistaken clock-in. |
| **Multiple jobs** | Unlimited part-time jobs, each with a name, hourly pay and colour. Removing a job keeps its past shifts, tagged *(removed)*. |
| **Month view** | The dial, monthly totals (pay, hours, shifts, days worked, days off), a per-job breakdown and the shift list. Swipe or use ← → to change month. |
| **Export** | Download any month as CSV for Excel or Google Sheets, including a Job column and a total row. |
| **Works offline** | Changes save on the device straight away and upload when the connection returns. Nothing is lost if the server refuses a change: it stays on the device with *Try again* / *Discard*. |
| **Install as an app** | Add to the Home Screen on iPhone or Android, or install from Chrome or Edge on a laptop. It opens full-screen and stays signed in. |
| **Accounts** | Sign up with email and a 6-digit code; reset a forgotten password with a code. Each person sees only their own data. |
| **Security** | Optional two-step sign-in (authenticator app), optional Face ID / Touch ID app lock, leaked-password check, sign out everywhere, delete account. See [SECURITY.md](SECURITY.md). |

## How it works

Punchcard is a static web app (HTML, CSS and plain JavaScript, with no build step) hosted on **GitHub Pages**. It talks directly to a **Supabase** project for sign-in, the database and live updates. Row-level security in the database means each account can only ever read or change its own rows.

```mermaid
flowchart LR
    subgraph Device["Your phone or laptop"]
        UI["Punchcard app<br/>index.html · style.css · app.js"]
        LS[("Local copy + outbox<br/>localStorage")]
        SW["Service worker<br/>sw.js (offline shell)"]
        UI <--> LS
        SW -. serves app files .-> UI
    end
    subgraph GH["GitHub"]
        Pages["GitHub Pages<br/>global CDN"]
        Act["GitHub Actions<br/>checks · uptime · keep-alive"]
    end
    subgraph SB["Supabase"]
        Auth["Auth<br/>email codes · TOTP"]
        DB[("Postgres<br/>settings · jobs · shifts<br/>+ row-level security")]
        RT["Realtime"]
    end
    Pages -- "HTTPS" --> UI
    UI -- "sign in / sign up" --> Auth
    UI -- "REST: read & write own rows" --> DB
    DB -- "changes" --> RT -- "WebSocket" --> UI
    UI -. "first 5 chars of SHA-1 only" .-> HIBP["Pwned Passwords API"]
    Act -- "every 6 hours" --> DB
    Act -- "health check" --> Pages
```

More detail, including the data model, sync design and sign-in flow, is in **[docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)**.

## Always online

| Piece | How it stays up |
|---|---|
| **Website** | GitHub Pages serves it from a worldwide CDN over HTTPS, so it's reachable from anywhere. |
| **Database** | Free Supabase projects pause after 7 days of no activity. The [uptime workflow](.github/workflows/uptime.yml) pings the database every 6 hours so it never pauses, and can restore it automatically if it ever does. |
| **Self-renewing** | The workflow re-enables its own schedule on every run, so GitHub never switches it off for inactivity. |
| **Monitoring** | The same workflow checks the site, sign-in and database. If anything is down, the run fails and GitHub emails the owner. |
| **Offline use** | If the network drops, the installed app still opens, shows your shifts and saves new ones, then syncs later. |

Operating notes, limits and what to do if something goes down: **[docs/OPERATIONS.md](docs/OPERATIONS.md)**.

## Use it as an app on your phone

No App Store or Play Store needed. Each person installs it on their own phone from the link and creates their own account.

| | iPhone / iPad | Android |
|---|---|---|
| **Browser** | Safari (required) | Chrome |
| **1** | Open https://uttam-muthukrishnan.github.io/punchcard/ | Open https://uttam-muthukrishnan.github.io/punchcard/ |
| **2** | Tap **Share** (square with ↑) | Tap **⋮** (top right) |
| **3** | **Add to Home Screen** | **Install app** (or **Add to Home screen**) |
| **4** | **Add** | **Install** |
| **5** | Open Punchcard from the Home Screen icon | Open Punchcard from the Home Screen or app drawer |

It opens full screen with its own icon, works without signal, stays signed in, and syncs with your laptop. Step-by-step help, desktop install and troubleshooting: **[docs/INSTALL.md](docs/INSTALL.md)**.

## Getting started

1. Open the app and tap **Create an account**.
2. Enter the 6-digit code from the email (check spam the first time).
3. Add your name, currency and every job you work, each with its hourly pay.
4. Log past shifts by tapping a day on the dial, or tap **Clock in** when you start work.

The full walkthrough is in **[docs/USER_GUIDE.md](docs/USER_GUIDE.md)**.

## Run your own copy

Everything runs on free plans. In short:

1. Create a Supabase project and run [`supabase.sql`](supabase.sql) in its SQL Editor.
2. Put the project URL and publishable key in [`config.js`](config.js).
3. Fork this repo and turn on GitHub Pages (branch `main`, folder `/`).
4. Set up email (custom SMTP and the code templates) in Supabase.

Step-by-step instructions: **[docs/SETUP.md](docs/SETUP.md)**.

## Project structure

```
punchcard/
├── index.html             App markup and security policy (CSP)
├── style.css              All styling and motion
├── app.js                 App logic: auth, sync, outbox, dial, shifts, jobs, settings
├── config.js              Supabase project URL and publishable key (public by design)
├── sw.js                  Service worker: offline app shell
├── manifest.webmanifest   Install-as-app metadata
├── icons/                 App icons
├── supabase.sql           Database schema, row-level security, triggers, keep-alive
├── .dev/test.html         The whole app against a fake in-browser backend, for testing
├── .github/workflows/     Checks on every push; uptime + keep-alive every 6 hours
└── docs/                  Phone install, user guide, architecture, setup, operations, testing
```

## Testing

Open `.dev/test.html` from any local web server to run the full app against an in-browser mock of Supabase. It includes switches for going offline, refused saves, expired sessions, two-step sign-in and more. See **[docs/TESTING.md](docs/TESTING.md)** for the switches and the manual test checklist.

## Built with

- [Supabase](https://supabase.com): Postgres, Auth, Realtime ([supabase-js](https://github.com/supabase/supabase-js) 2.45.4, MIT)
- [GitHub Pages](https://pages.github.com) and [GitHub Actions](https://github.com/features/actions)
- Fonts: [Unbounded](https://fonts.google.com/specimen/Unbounded) and [JetBrains Mono](https://www.jetbrains.com/lp/mono/) (SIL Open Font License 1.1)
- [Pwned Passwords](https://haveibeenpwned.com/Passwords) by Troy Hunt (CC BY 4.0)

Full attributions are in [CREDITS.md](CREDITS.md). To cite this project, see [CITATION.cff](CITATION.cff).

## Contributing

Issues and pull requests are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md). To report a security problem, please follow [SECURITY.md](SECURITY.md) rather than opening a public issue.

## License

[MIT](LICENSE) © 2026 Uttam Muthukrishnan
