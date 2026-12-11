# Operations

How Punchcard stays online, what to watch, and what to do when something breaks.

## What keeps it running

| Component | Provider | Availability | Notes |
|---|---|---|---|
| Website | GitHub Pages | Global CDN, HTTPS | Static files only; nothing to restart. Deploys about 1 minute after a push to `main`. |
| Database, Auth, Realtime | Supabase (free plan) | One region, chosen at project creation | **Pauses after 7 days without activity.** The uptime workflow prevents this. |
| Email codes | Custom SMTP (e.g. Gmail) | Provider's limits | Gmail: about 500/day. Supabase: about 30 emails/hour with custom SMTP (adjustable). |
| Monitoring | GitHub Actions | Every 3 days + on demand | Fails, and GitHub emails the owner, when the site, Auth or database doesn't answer. |

## The uptime and keep-alive workflow

[`.github/workflows/uptime.yml`](../.github/workflows/uptime.yml) runs at 06:17 UTC every third day and on demand (**Actions → Uptime and keep-alive → Run workflow**). It:

1. reads the Supabase URL and publishable key from `config.js` (no secrets needed);
2. calls `rpc/keep_alive`, a database function that returns `ok <time>` and touches no data. This counts as activity, so the free project doesn't pause;
3. checks `auth/v1/health`;
4. loads the live site and confirms it's Punchcard.

A failed run sends an email to the repository owner (GitHub's default notification setting).

**One-time requirement:** `keep_alive()` is created by section 6 of `supabase.sql`. If the first run fails with *"keep_alive() is missing"*, run `supabase.sql` again in the SQL Editor.

**GitHub's 60-day rule:** GitHub disables scheduled workflows in a public repository after 60 days without any commits. It emails a warning first; click **Enable workflow** on the Actions tab, or push any small change.

## When something is down

| Symptom | Likely cause | Fix |
|---|---|---|
| Uptime run: *database didn't answer* | Project paused, or a Supabase incident | Supabase dashboard → project → **Restore**. Check status.supabase.com. |
| Dashboard shows *Failed to retrieve users / connection timeout*, API returns 5xx | Project restarting, or an incident | Wait 5–10 min. If it persists: **Project Settings → General → Restart project**. |
| Uptime run: *site returned HTTP 404* | Pages disabled or repo renamed | **Settings → Pages**: branch `main`, folder `/`. |
| People don't receive codes | SMTP password changed, or provider limit | Re-enter the SMTP settings; check **Authentication → Logs**. |
| "Too many tries" for everyone | Supabase rate limit | **Authentication → Rate Limits**: raise the email limit. |
| Installed apps stuck on an old version | Service worker cache | Bump `CACHE` in `sw.js` and push. |

## Routine tasks

**Deploy a change:** commit and push to `main`. *Checks* validates the files; Pages publishes in about a minute. Bump `CACHE` in `sw.js` whenever app files change.

**Update the database:** run the whole `supabase.sql` again. It's idempotent and keeps data.

**Back up the data:** Supabase free projects have no automatic backups you can download. Each person can export their month as CSV from Settings. For a full copy, run in the SQL Editor and export the result:

```sql
select u.email, j.name as job, s.*
from public.shifts s
join auth.users u on u.id = s.user_id
left join public.jobs j on j.id = s.job_id
order by u.email, s.date, s.start_time;
```

**Remove one person:** **Authentication → Users → … → Delete user**. Their settings, jobs and shifts are removed with them.

**Reset a lost authenticator:** **Authentication → Users →** the user **→** delete their MFA factor. They can sign in with the password and set it up again.

**Wipe everything (start over):**

```sql
-- Deletes EVERY account and all their data. Cannot be undone.
delete from auth.users;
```

Sign out in the app first: a device still signed in to a deleted account is sent back to the sign-in page on its next start.

## Limits to know

| Limit | Value | Where |
|---|---|---|
| Shifts per account | 5,000 | `limit_shifts` trigger |
| Jobs per account | 50 (20 at a time in the editor) | `limit_jobs` trigger |
| Free Supabase database | 500 MB | Supabase plan. Thousands of shifts use a few MB. |
| Free Supabase monthly active users | 50,000 | Supabase plan |
| GitHub Pages bandwidth | Soft 100 GB/month | GitHub |
