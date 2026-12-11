# Credits and third-party notices

Punchcard is © 2026 Uttam Muthukrishnan and released under the [MIT License](LICENSE). It builds on the following work.

## Loaded by the app

| Component | Used for | Author | License |
|---|---|---|---|
| [supabase-js](https://github.com/supabase/supabase-js) 2.45.4 | Talking to Supabase Auth, the database and Realtime. Loaded from jsDelivr with a Subresource Integrity hash. | Supabase, Inc. | MIT |
| [Unbounded](https://fonts.google.com/specimen/Unbounded) | Display type (headings, numbers) | NaN Studio | SIL Open Font License 1.1 |
| [JetBrains Mono](https://www.jetbrains.com/lp/mono/) | Body and interface type | JetBrains | SIL Open Font License 1.1 |
| [Google Fonts](https://fonts.google.com) | Serving the two fonts | Google | Service terms |
| [jsDelivr](https://www.jsdelivr.com) | Serving supabase-js | jsDelivr | Free open-source CDN |

## Services

| Service | Used for |
|---|---|
| [Supabase](https://supabase.com) | Postgres database, row-level security, Auth (email codes, TOTP), Realtime |
| [GitHub Pages](https://pages.github.com) | Hosting the site |
| [GitHub Actions](https://github.com/features/actions) | Checks, uptime monitoring and database keep-alive |
| [Pwned Passwords](https://haveibeenpwned.com/Passwords) by Troy Hunt | Refusing passwords seen in data breaches. Only the first 5 characters of a SHA-1 hash are sent (k-anonymity). Data licensed [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). |

## Standards and references

- [Web App Manifest](https://www.w3.org/TR/appmanifest/) and [Service Workers](https://www.w3.org/TR/service-workers/) (W3C): installable, offline app
- [Web Authentication (WebAuthn)](https://www.w3.org/TR/webauthn-2/) (W3C): the optional Face ID / Touch ID app lock
- [RFC 6238 (TOTP)](https://www.rfc-editor.org/rfc/rfc6238): authenticator-app codes for two-step sign-in
- [Content Security Policy Level 3](https://www.w3.org/TR/CSP3/) and [Subresource Integrity](https://www.w3.org/TR/SRI/) (W3C)
- [OWASP: CSV Injection](https://owasp.org/www-community/attacks/CSV_Injection): the export formula guard
- [NIST SP 800-63B](https://pages.nist.gov/800-63-3/sp800-63b.html): password guidance (length over complexity, breached-password screening)
- [Supabase Row Level Security](https://supabase.com/docs/guides/database/postgres/row-level-security) and [MFA](https://supabase.com/docs/guides/auth/auth-mfa) guides
- [Mermaid](https://mermaid.js.org): diagrams in the documentation, rendered by GitHub

## Built with help from

Designed and written with [Claude Code](https://claude.com/claude-code) by Anthropic.
