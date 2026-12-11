# Architecture

How Punchcard is put together: the moving parts, the data model, how a change travels from your phone to the database and back to your laptop, and where security is enforced.

- [1. System overview](#1-system-overview)
- [2. Data model](#2-data-model)
- [3. Saving and syncing](#3-saving-and-syncing)
- [4. Starting the app](#4-starting-the-app)
- [5. Sign-in and accounts](#5-sign-in-and-accounts)
- [6. Clocking in and out](#6-clocking-in-and-out)
- [7. Security layers](#7-security-layers)
- [8. Delivery and operations](#8-delivery-and-operations)
- [9. Design decisions](#9-design-decisions)

---

## 1. System overview

Punchcard has no server code of its own. The browser downloads static files from GitHub Pages and talks to Supabase directly. All protection of data happens in the database, so it doesn't depend on the app behaving.

```mermaid
flowchart TB
    subgraph Client["Browser / installed app"]
        direction TB
        V["View layer<br/>dial · totals · lists · dialogs"]
        S["State<br/>settings · jobs · shifts"]
        O["Outbox<br/>pending changes"]
        F["Refused changes<br/>kept for Try again / Discard"]
        C[("localStorage<br/>per-user cache")]
        V <--> S
        S --> O
        O -. refused .-> F
        S <--> C
        O <--> C
    end
    subgraph Supabase
        A["Auth (GoTrue)<br/>password · email OTP · TOTP MFA"]
        R["PostgREST<br/>auto REST API"]
        P[("Postgres<br/>RLS · triggers · limits")]
        T["Realtime<br/>postgres_changes"]
        R --> P
        P --> T
    end
    O -- "upsert / update / delete" --> R
    S -- "select (own rows)" --> R
    T -- "row changed" --> S
    Client -- "sign in · refresh token" --> A
```

| Layer | Technology | Responsibility |
|---|---|---|
| Hosting | GitHub Pages | Serves the static files over HTTPS from a global CDN |
| App | HTML, CSS, vanilla JS (one IIFE in `app.js`) | UI, local state, outbox, offline cache |
| Offline shell | Service worker (`sw.js`) | Network-first for app files, cached copy when offline; never caches API calls |
| Auth | Supabase Auth | Accounts, email codes, sessions, TOTP two-step sign-in |
| Data | Supabase Postgres + PostgREST | Tables, row-level security, validation triggers |
| Live updates | Supabase Realtime | Pushes row changes to the user's other devices |
| Ops | GitHub Actions | Static checks on push; uptime and keep-alive every 6 hours |

## 2. Data model

Three tables, all owned by a Supabase Auth user. Deleting the user deletes everything they own.

```mermaid
erDiagram
    AUTH_USERS ||--o| SETTINGS : "has one"
    AUTH_USERS ||--o{ JOBS : "has many"
    AUTH_USERS ||--o{ SHIFTS : "has many"
    JOBS ||--o{ SHIFTS : "worked at"
    JOBS |o--o| SETTINGS : "clocked in at"

    AUTH_USERS {
        uuid id PK
        text email
    }
    SETTINGS {
        uuid user_id PK,FK
        text name "0-60 chars"
        numeric rate "0-100000"
        text currency "ISO 4217, e.g. EUR"
        timestamptz active_start "set while clocked in"
        uuid active_job_id FK "job being clocked"
        timestamptz updated_at
    }
    JOBS {
        uuid id PK
        uuid user_id FK
        text name "1-40 chars"
        numeric rate "hourly pay"
        smallint color "0-11 palette index"
        boolean archived "hidden, kept for history"
        int sort
        timestamptz updated_at
    }
    SHIFTS {
        uuid id PK
        uuid user_id FK
        uuid job_id FK "nullable"
        date date
        time start_time
        time end_time "earlier than start = overnight"
        int break_min "0-1440"
        numeric rate "copied from the job, editable"
        text note "0-200 chars"
        timestamptz updated_at
    }
```

**Rules enforced in the database** (`supabase.sql`):

| Rule | Mechanism |
|---|---|
| You can only see and change your own rows | RLS policy `(select auth.uid()) = user_id` on all three tables |
| With two-step sign-in on, a password-only session sees nothing | Restrictive RLS policy using `passed_required_mfa()` (`aal2` or no verified factor) |
| A shift or clock-in can only point at your own job | `check_shift_job` / `check_active_job` triggers |
| Sane values | `CHECK` constraints on lengths, rates, breaks, dates, currency code |
| No flooding | Triggers cap each account at 5,000 shifts and 50 jobs |
| Signed-out visitors get nothing | `revoke all … from anon` |

Pay is never stored: it's computed as `hours × rate`, so a corrected rate or time always gives the right total.

## 3. Saving and syncing

Every change goes through one path. It shows on screen at once, is written to an **outbox** in `localStorage`, then is sent to Supabase in order.

```mermaid
sequenceDiagram
    autonumber
    actor U as You (phone)
    participant App as Punchcard app
    participant LS as localStorage
    participant API as Supabase REST
    participant DB as Postgres (RLS)
    participant RT as Realtime
    participant L as Your laptop

    U->>App: Save shift
    App->>App: applyLocal() and re-render instantly
    App->>LS: outbox.push(op) and save cache
    App->>API: upsert row (flush, in order)
    API->>DB: INSERT … ON CONFLICT DO UPDATE
    alt saved
        DB-->>API: 201
        API-->>App: ok, so remove from outbox
        DB-->>RT: row changed
        RT-->>L: postgres_changes event
        L->>API: refresh() own rows
    else no signal / token renewing
        API--xApp: network or auth error
        App->>LS: keep in outbox, retry on "online" / focus
    else refused (bad data, rule broken)
        DB-->>API: error
        API-->>App: error
        App->>LS: move to "refused" list
        App->>U: red bar: Try again / Discard
    end
```

Details that keep data safe:

- **Order is preserved.** Jobs are queued before the shifts and settings that point at them.
- **Newest change wins locally.** A second edit to the same row replaces the first one still waiting in the outbox.
- **Partial settings changes** (clock-in time only) use `UPDATE` on the existing row. If the row doesn't exist, it's created from this device's name and currency, never from database blanks.
- **Self-repair.** If the server has no settings row but the device knows them, the app sends them again once.
- **After a refresh,** pending and refused changes are re-applied over the server copy, so nothing on screen disappears before it's resolved.

## 4. Starting the app

```mermaid
flowchart TD
    A([Open or reload]) --> B{Supabase configured?}
    B -- no --> X1[Setup notice]
    B -- yes --> C{Saved session?}
    C -- no --> D{Offline with a<br/>cached last user?}
    D -- yes --> E[Open from local copy<br/>sync later]
    D -- no --> SI[Sign-in screen]
    C -- yes --> M{Two-step sign-in<br/>needs a code?}
    M -- yes --> MF[Authenticator code screen] --> G
    M -- no --> G{Account still exists?<br/>auth.getUser}
    G -- no, deleted --> SI2[Sign-in:<br/>'That account no longer exists']
    G -- yes --> H[Show cached data instantly<br/>then refresh from server]
    H --> I{Settings row?}
    I -- yes --> J{Any jobs?}
    J -- yes --> APP([Dashboard])
    J -- no --> JF[One-time 'add your jobs']
    I -- "no, but jobs/shifts exist" --> PF1["'Almost done': confirm name<br/>and currency, jobs prefilled"]
    I -- "no, new account" --> PF2[First-time setup]
    PF1 --> APP
    PF2 --> APP
    JF --> APP
```

## 5. Sign-in and accounts

```mermaid
stateDiagram-v2
    [*] --> SignedOut
    SignedOut --> SignUp: Create an account
    SignUp --> VerifyEmail: email + password<br/>(leak-checked)
    VerifyEmail --> Setup: 6-digit code
    SignedOut --> Password: Sign in
    Password --> TOTP: account has two-step on
    Password --> App: no two-step
    TOTP --> App: authenticator code
    SignedOut --> Reset: Forgot password
    Reset --> VerifyReset: code + new password
    VerifyReset --> App
    Setup --> App: name, currency, jobs
    App --> Locked: away > 1 min (app lock on)
    Locked --> App: Face ID / Touch ID / passcode
    App --> SignedOut: Sign out / signed out elsewhere / account deleted
```

## 6. Clocking in and out

```mermaid
sequenceDiagram
    actor U as You
    participant P as Phone
    participant DB as Supabase
    participant L as Laptop
    U->>P: Clock in (Restaurant)
    P->>DB: settings.active_start = now, active_job_id = Restaurant
    DB-->>L: realtime: settings changed
    L->>L: timer "On shift at Restaurant since 17:02"
    Note over P,L: both show the same running timer
    U->>L: Clock out
    L->>L: prefilled shift (date, 17:02 to now, Restaurant)
    U->>L: add break, Save
    L->>DB: insert shift, clear active_start
    DB-->>P: realtime: shift added, clock cleared
```

## 7. Security layers

```mermaid
flowchart LR
    subgraph Browser
        CSP["Content-Security-Policy<br/>own scripts + one pinned file"]
        SRI["Subresource Integrity<br/>sha256 on supabase-js"]
        ESC["All user text escaped<br/>CSV formula guard"]
        LOCK["Optional app lock<br/>WebAuthn platform authenticator"]
        PW["Password rules + strength meter<br/>HIBP k-anonymity check"]
        RL["Local guess throttling<br/>persists across reloads"]
    end
    subgraph Supabase
        AUTH["Auth rate limits<br/>email OTP · TOTP MFA"]
        RLS["Row-level security<br/>own rows only"]
        AAL["Restrictive MFA policy<br/>aal2 required when enrolled"]
        TRG["Triggers + CHECKs<br/>ownership · limits · validation"]
    end
    Browser --> AUTH --> RLS --> AAL --> TRG
```

The publishable key in `config.js` is meant to be public: it only identifies the project. What a request can do depends on the signed-in user's token and the database rules above. See [SECURITY.md](../SECURITY.md) for the full model and how to report a problem.

## 8. Delivery and operations

```mermaid
flowchart LR
    Dev["Edit files"] --> Push["git push → main"]
    Push --> CK["Actions: Checks<br/>syntax · manifest · CSP · no secrets"]
    Push --> PG["GitHub Pages build<br/>~1 minute"]
    PG --> Live(["Live site"])
    Live --> SWU["Installed apps fetch the new files<br/>on next open (network-first)"]
    Cron["Actions: Uptime<br/>every 6 hours"] --> KA["DB ping<br/>keeps the free DB awake"]
    KA -- "down" --> RS["Auto-restore via<br/>Management API"]
    Cron --> HC["site + auth health"]
    HC -- fail --> Mail["GitHub emails the owner"]
```

Bump `CACHE` in `sw.js` (`punchcard-vNN`) whenever app files change, so installed apps drop the old offline copy.

## 9. Design decisions

| Decision | Why |
|---|---|
| No framework, no build step | Easy to read, edit and host anywhere; nothing to install; fast first load on phones. |
| Supabase instead of a custom backend | Auth, a real Postgres database, row-level security and realtime on a free plan, with no server to run. |
| Security in the database, not the app | The API is public by nature. Rules in Postgres hold even if someone calls the API directly. |
| Local-first outbox | Shifts are often logged in basements and kitchens with no signal. Saving must never wait for the network. |
| Email codes rather than links | Links open Safari, not the installed iPhone app. A code keeps the whole flow inside the app. |
| Pay computed, not stored | Fixing a time or rate can never leave a stale total behind. |
| Archive jobs instead of deleting | Past shifts keep their job name and colour, so history stays accurate. |
| Rate copied onto each shift | A pay rise changes future shifts only. Past pay stays what it was. |
