# Run your own copy

About 20 minutes, all on free plans. You need a GitHub account, a Supabase account, and an email account to send the sign-up codes from (Gmail works).

```mermaid
flowchart LR
    A[1. Supabase project] --> B[2. Run supabase.sql]
    B --> C[3. Keys into config.js]
    C --> D[4. GitHub Pages]
    D --> E[5. Site URL in Supabase]
    E --> F[6. Email sender + code templates]
    F --> G[7. Create your account]
```

## 1. Create the Supabase project

1. At [supabase.com](https://supabase.com), sign in and click **New project**. Pick a name, a strong database password (save it in a password manager; the app never uses it) and the region nearest your users.
2. Under **Data access**, keep **Enable Data API** on. The other two options can stay as they are: `supabase.sql` grants access and turns on row-level security itself.

## 2. Create the database

1. Open **SQL Editor → New query**, paste the whole of [`supabase.sql`](../supabase.sql) and click **Run**.
2. Supabase may warn about "destructive operations". That's the `drop … if exists` lines that let the script run again safely. Click **Run query**.
3. You should see *Success. No rows returned*. In **Table Editor** you'll now have `settings`, `jobs`, `shifts` and `allowed_emails`.

The script is safe to run again at any time. It updates rules and functions and keeps your data.

## 3. Connect the app

Open **Project Settings → API Keys** (older dashboards: **Project Settings → API**) and copy:

- the **Project URL**, like `https://abcdxyz.supabase.co`
- the **publishable** key (`sb_publishable_…`), or on older projects the **anon public** key (`eyJ…`)

Put both in [`config.js`](../config.js):

```js
window.PUNCHCARD_CONFIG = {
  supabaseUrl: "https://abcdxyz.supabase.co",
  supabaseAnonKey: "sb_publishable_...",
};
```

> **Never** put the `service_role` / `sb_secret_…` key or the database password in any file here. The publishable key is designed to be public; your data is protected by the rules in `supabase.sql`. The *Checks* workflow fails if a secret key ever appears in the site files.

## 4. Publish on GitHub Pages

1. Fork this repository, or create your own and push these files. On a free GitHub plan the repository must be **public** for Pages. Only code lives here; nobody's shifts do.
2. **Settings → Pages → Build and deployment**: *Deploy from a branch*, branch `main`, folder `/ (root)`. Save.
3. After about a minute the app is live at `https://<your-username>.github.io/<repo-name>/`.
4. **Actions** tab: enable workflows if GitHub asks. *Checks* runs on every push; *Uptime and keep-alive* runs every 6 hours (see [OPERATIONS.md](OPERATIONS.md)).

## 5. Point Supabase at the site

**Authentication → URL Configuration → Site URL**: set it to your Pages address, e.g. `https://<your-username>.github.io/punchcard/`.

## 6. Email: sender and code templates

Supabase's built-in email only reaches members of your Supabase team and sends very few per hour, so other people would never receive their codes. Connect your own sender.

### Custom SMTP (Gmail example)

1. In your Google account, turn on **2-Step Verification**, then create an **App password** at `myaccount.google.com/apppasswords` (name it *Punchcard*). Copy the 16 letters.
2. Supabase: **Authentication → Emails → SMTP Settings → Enable custom SMTP**:

   | Field | Value |
   |---|---|
   | Sender email | your Gmail address |
   | Sender name | `Punchcard` |
   | Host | `smtp.gmail.com` |
   | Port | `465` |
   | Username | your Gmail address |
   | Password | the app password, no spaces |

   Brevo or Resend work the same way with their own SMTP details. Supabase's "personal provider" warning about Gmail is fine for a small group.

### Code templates

**Authentication → Emails → Templates.** The app asks for a code, so the emails must contain `{{ .Token }}` (Supabase's default templates send a link instead). Minimal versions:

<details>
<summary><b>Confirm sign up</b>, subject: <i>Your Punchcard code</i></summary>

```html
<h2>Welcome to Punchcard</h2>
<p>Enter this code in the app to confirm your account:</p>
<h1 style="letter-spacing:6px">{{ .Token }}</h1>
<p>It expires in 10 minutes. If you didn't sign up, ignore this email.</p>
```
</details>

<details>
<summary><b>Reset password</b>, subject: <i>Your Punchcard password code</i></summary>

```html
<h2>Reset your Punchcard password</h2>
<p>Enter this code in the app to set a new password:</p>
<h1 style="letter-spacing:6px">{{ .Token }}</h1>
<p>It expires in 10 minutes. If you didn't ask for this, ignore this email.</p>
```
</details>

<details>
<summary><b>Magic link / Reauthentication</b> (optional)</summary>

Use the same pattern with `{{ .Token }}`. For **Invite user** and **Change email address**, keep a link: `<a href="{{ .ConfirmationURL }}">Confirm</a>`.
</details>

### Sign-in settings

**Authentication → Sign In / Providers → Email**:

- **Allow new users to sign up:** on
- **Confirm email:** on
- **Minimum password length:** 8; **Password requirements:** letters and digits
- **Email OTP expiration:** 600 seconds; **Email OTP length:** 6
- **Secure email change:** on

**Authentication → Multi-Factor:** make sure **TOTP (App Authenticator)** is enabled. It's on by default.

**Authentication → Rate Limits:** keep the defaults. With custom SMTP the email limit starts at 30 per hour.

## 7. Create your account

Open the site, tap **Create an account**, enter the code from the email, and add your jobs. Share the link with whoever should use it.

### Optional: invite-only sign-up

By default anyone with the link can sign up (they only ever see their own data). To allow only listed emails:

```sql
insert into public.allowed_emails (email) values ('you@example.com'), ('friend@example.com');
create trigger punchcard_allowlist before insert on auth.users
  for each row execute function public.check_allowed_email();
```

To open sign-up again: `drop trigger if exists punchcard_allowlist on auth.users;`

## Updating an existing install

1. Run the latest `supabase.sql` again in the SQL Editor (keeps data).
2. Push the new files. Bump `CACHE` in `sw.js` so installed apps drop the old offline copy.
