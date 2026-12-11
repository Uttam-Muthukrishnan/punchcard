# Security policy

## Reporting a problem

Please **don't open a public issue** for a security problem. Use GitHub's private reporting instead: **Security → Report a vulnerability** on this repository. Include what you found, how to reproduce it, and what an attacker could do with it.

Supported version: the code on `main`, which is what the live site runs.

## Security model

Punchcard is a static site that talks to Supabase directly, so **the database is the security boundary**, not the app.

| Threat | Protection |
|---|---|
| Reading or changing someone else's shifts | Row-level security on every table: `auth.uid() = user_id`. Signed-out (`anon`) requests have no table access at all. |
| Stolen password | Optional TOTP two-step sign-in. When enrolled, a restrictive RLS policy refuses any session below `aal2`, even on direct API calls. |
| Weak or leaked passwords | 8+ characters with letters and digits (enforced by Supabase Auth), plus a check against Pwned Passwords using k-anonymity. |
| Guessing passwords or codes | Supabase Auth rate limits, plus client-side lockouts that survive reloads. Email codes expire after 10 minutes. |
| A shift pointing at someone else's job | `check_shift_job` / `check_active_job` triggers. |
| Flooding the database | Per-account caps (5,000 shifts, 50 jobs) and `CHECK` constraints on every field. |
| Script injection (XSS) | Strict Content-Security-Policy (own scripts only, no inline script or style), all user text inserted as text, never HTML. |
| Tampered CDN script | supabase-js pinned to an exact version with a Subresource Integrity hash. |
| Clickjacking | The app refuses to run inside another site's frame and breaks out of it (GitHub Pages can't send a `frame-ancestors` header). |
| Spreadsheet formula injection | CSV cells beginning with `= + - @` are prefixed so they can't run as formulas. |
| Lost or shared device | Optional app lock (WebAuthn: Face ID, Touch ID, passcode), blur in the app switcher, **Sign out everywhere**, and local data wiped on sign-out. |
| Sensitive actions on an unlocked device | Password change, two-step changes and account deletion re-check the password (and the TOTP code if enrolled). |

## What's public, and why that's fine

- **`config.js`** holds the Supabase URL and the *publishable* (anon) key. Supabase designs this key to be public: it identifies the project and grants nothing beyond the RLS rules.
- **This repository** contains only code. No user data, secrets, or database passwords are stored here. The *Checks* workflow fails if a `service_role` / `sb_secret_` key ever appears in the site files.

## For people running their own copy

- Never put the `service_role` / secret key or the database password in any file or chat.
- Keep **Confirm email** on, and keep the Auth rate limits.
- Use custom SMTP with an app password, not your main email password.
- Run the latest `supabase.sql` after updating; it re-applies every policy.
