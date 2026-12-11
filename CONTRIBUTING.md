# Contributing

Thanks for helping improve Punchcard. It's a small project, so the process is light.

## Reporting bugs and ideas

Open an [issue](../../issues/new/choose) using the bug or feature template. For anything security-related, follow [SECURITY.md](SECURITY.md) instead.

## Making a change

1. Fork the repo and create a branch: `git checkout -b fix/short-description`.
2. Serve the folder locally (`npx serve .` or `python -m http.server`) and open **`/.dev/test.html`**. It runs the real app against a fake backend, so you don't need a Supabase project.
3. Make your change. Keep to the project's style:
   - **No build step and no frameworks.** Plain HTML, CSS and JavaScript that runs as-is.
   - **No inline scripts or styles.** The Content-Security-Policy blocks them; set styles from JS with `element.style.setProperty`.
   - **Insert user text with `textContent`**, never `innerHTML`.
   - **Database rules go in `supabase.sql`** and must be safe to run again (`if not exists`, `create or replace`, `drop … if exists`).
   - **Plain, friendly wording** in the interface: say what happened and what to do next.
4. If you changed `index.html`, `style.css`, `app.js` or anything the service worker caches, bump `CACHE` in `sw.js`.
5. Run through the relevant parts of the [manual checklist](docs/TESTING.md#manual-test-checklist) at phone and desktop sizes.
6. Open a pull request describing what changed and how you tested it. The **Checks** workflow must pass.

## Commit messages

Short imperative summary line (`Add per-job colours to the CSV`), then a blank line and the why, if it isn't obvious.
