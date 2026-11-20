# Launch Setup (manual steps)

Code is done. These are the things only you can do. Do them in order.
Values to have ready: Supabase project ref (the `xxxx` in `https://xxxx.supabase.co`), anon key, DB password.

## 1. Delete account (Edge Function)

1. Supabase Dashboard -> **Edge Functions** -> **Deploy a new function** -> **Via Editor**. Name: `delete-account`.
2. Paste all of `docs/supabase/functions/delete-account/index.ts`. Deploy.
3. In the function's settings, if there is a "Verify JWT" toggle, leave it ON (default) or OFF; the code checks the user itself either way.
4. **Test with a throwaway account** (never your real one):
   - Sign up a test user, add a friend and an expense.
   - Settings -> Delete account -> wrong password -> "Wrong password" snackbar.
   - Correct password -> back to sign-in screen.
   - Dashboard -> Authentication -> Users: user gone. Table Editor -> `people`, `transactions`, `splits`, `settlements`: no rows for that user.
5. If step 4 shows leftover rows or an error in Edge Function logs, tell me the message.

## 2. Privacy + deletion pages (GitHub Pages)

1. Create a **public** repo `xpertsplit-site` under your GitHub account (`amanat-2003`).
2. Copy the 3 files from `docs/site/` (`index.html`, `privacy.html`, `delete-account.html`) to the repo root. Push to `main`.
3. Repo -> **Settings** -> **Pages** -> Source: **Deploy from a branch** -> `main` / `/ (root)` -> Save.
4. After ~1 minute open `https://amanat-2003.github.io/xpertsplit-site/privacy.html`. It must load.
5. The app already links to that exact URL (`lib/core/constants/app_links.dart`). If your username or repo name differs, change it there.
6. Use these in the store forms:
   - Privacy policy URL: `.../privacy.html`
   - Account deletion URL (Play Console "Data safety"): `.../delete-account.html`

## 3. App-only Gmail as SMTP (no domain, no Resend)

1. On `xpertsplit.support@gmail.com`: turn on 2-Step Verification, then create an App Password (see `SETUP_STEPS.md` steps A and B).
2. Supabase -> Project Settings -> Authentication -> SMTP: sender email `xpertsplit.support@gmail.com`, sender name `xpertsplit`, host `smtp.gmail.com`, port `587`, user = that Gmail, password = the app password. Save, wait ~1 minute.
3. Send a test sign-up and a forgot-password; check both emails arrive (also check Spam).
4. Confirm Authentication -> Rate Limits: emails **20/hour**.

## 4. Keep-alive ping (cron-job.org)

1. Sign up at cron-job.org -> **Create cronjob**.
2. URL: `https://<PROJECT_REF>.supabase.co/rest/v1/people?select=id&limit=1`
3. Schedule: every 2 days.
4. Under **Advanced -> Headers** add: `apikey` = your **anon** key (never the service_role key).
5. Save, click **Test run**: expect status 200 and `[]`.

## 5. Weekly encrypted backup (private repo)

1. Create a **private** repo `xpertsplit-backups`.
2. Add `docs/backups/backup.yml` from this repo as `.github/workflows/backup.yml` there.
3. Supabase -> **Connect** -> **Session pooler** connection string (IPv4, works from GitHub). Replace `[YOUR-PASSWORD]` with the DB password.
4. Repo -> Settings -> Secrets and variables -> Actions -> New secret:
   - `SUPABASE_DB_URL` = the connection string
   - `BACKUP_PASSPHRASE` = a long random passphrase. **Store it in your password manager. Without it the backups are unreadable.**
5. Actions tab -> **weekly-backup** -> **Run workflow**. Expect green and a `backups/xpertsplit-<date>.sql.gpg` file.
6. If it fails with a version error, Supabase's Postgres major version differs from 17; change `17` in the install lines to match.
7. Restore test (once): `gpg -d xpertsplit-<date>.sql.gpg > dump.sql`, then check the file looks like SQL.

## 6. Final checks before store submission

- [ ] Delete-account test passed on a real device (step 1).
- [ ] Both page URLs open in a browser (step 2).
- [ ] Verification and reset emails arrive from the app Gmail (step 3).
- [ ] cron-job.org test run is 200 (step 4); backup run is green (step 5).
- [ ] Release build checklist in `docs/debugging and build guide/BUILD_GUIDE.md`.
- [ ] Android 12+ dark-mode splash check (postponed, still open).

## Known limits

- Gmail SMTP: ~500 emails/day and some emails may land in spam. Move to a domain + Resend only if this becomes a problem.
- iOS release: App Store review needs the deletion flow reachable in-app (done: Settings -> Delete account).
