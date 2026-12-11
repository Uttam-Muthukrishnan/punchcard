# Changelog

Notable changes to Punchcard. Dates are UTC.

## 1.0.0 (2026-12-11)

First public release, live at https://uttam-muthukrishnan.github.io/punchcard/.

### Features
- Month dial of worked days, filling by hours and split by job colour
- Multiple part-time jobs, each with its own hourly pay and colour; archive instead of delete
- Clock in / out synced across devices in real time; discard a mistaken clock-in
- Shift logging with overnight shifts, breaks, per-shift rate, notes, overlap and long-shift warnings
- Monthly totals and per-job breakdown; CSV export with a Job column and total row
- Offline-first outbox: changes save on the device and sync later; refused changes are kept with Try again / Discard
- Installable PWA for iPhone, Android and desktop
- Accounts with 6-digit email codes, password reset by code, open sign-up with an optional invite list
- Security: row-level security, optional TOTP two-step sign-in enforced in the database, optional Face ID / Touch ID app lock, leaked-password check, sign out everywhere, delete account
- Sign out button in the top bar

### Reliability fixes before release
- Ownership trigger split into one function per table (a shared trigger failed on the table without the column)
- Partial settings saves update the existing row instead of creating one with default values
- A missing settings row is rebuilt from the device's copy; setup screen prefills existing jobs
- A device signed in to a deleted account is sent to sign-in instead of the setup screen

### Operations
- GitHub Actions: static checks on every push; uptime check and Supabase keep-alive every 6 hours
- Documentation: architecture with diagrams, setup, user guide, operations and testing
