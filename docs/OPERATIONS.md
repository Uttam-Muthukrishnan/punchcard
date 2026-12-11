# Operations

How Punchcard stays online, what to watch, and what to do when something breaks.

## What keeps it running

| Component | Provider | Availability | Notes |
|---|---|---|---|
| Website | GitHub Pages | Global CDN, HTTPS | Static files only; nothing to restart. Deploys about 1 minute after a push to `main`. |
| Database, Auth, Realtime | Supabase (free plan) | One region, chosen at project creation | **Pauses after 7 days without activity.** The uptime workflow prevents this. |
| Email codes | Custom SMTP (e.g. Gmail) | Provider's limits | Gmail: about 500/day. Supabase: about 30 emails/hour with custom SMTP (adjustable). |
| Monitoring | GitHub Actions | Every 6 hours + on demand | Fails, and GitHub emails the owner, when the site, Auth or database doesn't answer. |

## The uptime and keep-alive workflow

[`.github/workflows/uptime.yml`](../.github/workflows/uptime.yml) runs every 6 hours (at :17 past 00, 06, 12 and 18 UTC) and on demand (**Actions → Uptime and keep-alive → Run workflow**). It needs no setup:

```mermaid
flowchart TD
    S([Every 6 hours]) --> P{Database answers?<br/>4 tries}
    P -- yes --> A{Sign-in answers?<br/>3 tries}
    P -- no --> T{SUPABASE_ACCESS_TOKEN<br/>secret set?}
    T -- yes --> R[Paused? Restore it<br/>wait up to 10 min] --> A
    T -- no --> F[Run fails:<br/>GitHub emails the owner]
    A -- yes --> W{Site loads?<br/>3 tries}
    A -- no --> F
    W -- yes --> OK([All good])
    W -- no --> F
    OK & F --> E[Re-enable own schedule]
```

1. **Wakes the database.** It calls `rpc/keep_alive` if section 6 of `supabase.sql` has been run; otherwise it makes a signed-out read that Postgres refuses with *permission denied*. Either way the query reaches the database, so the free project never reaches 7 idle days, and no data is read or changed.
2. **Restores a paused project automatically**, if the optional secret below is set.
3. **Checks sign-in and the site**, retrying before reporting anything as down, so a brief blip doesn't produce an email.
4. **Renews its own schedule.** GitHub switches off scheduled workflows after 60 days without commits; re-enabling the workflow on every run resets that clock.

A run fails only if something is still down after the retries (and the restore). GitHub then emails the repository owner.

### Optional: let it restore the database by itself

With the 6-hour ping the project shouldn't ever pause. To cover it anyway (say, after a Supabase-side pause):

1. Supabase: **Account → Access Tokens → Generate new token**, named *Punchcard uptime*.
2. GitHub repo: **Settings → Secrets and variables → Actions → New repository secret**, name `SUPABASE_ACCESS_TOKEN`, paste the token.

The token is stored encrypted by GitHub and only used by this workflow to read the project's status and call **restore**. Never paste it anywhere else.

## When something is down

| Symptom | Likely cause | Fix |
|---|---|---|
| Uptime run: *database is down* | Project paused, or a Supabase incident | With the token secret it restores itself. Otherwise: Supabase dashboard → project → **Restore**. Check status.supabase.com. |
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
