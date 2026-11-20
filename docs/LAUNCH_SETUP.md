# Launch Setup (manual steps) — DONE

All 6 steps below were completed and verified. Kept as a record of what was
done and how to redo any of it (e.g. after rotating a key or the backup
passphrase). Nothing here is still pending.

## 1. Delete account (Edge Function) ✅

1. Supabase Dashboard -> **Edge Functions** -> **Deploy a new function** -> **Via Editor**. Name: `delete-account`.
2. Paste all of `docs/supabase/functions/delete-account/index.ts`. Deploy.
3. In the function's settings, if there is a "Verify JWT" toggle, leave it ON (default) or OFF; the code checks the user itself either way.
4. **Test with a throwaway account** (never your real one):
   - Sign up a test user, add a friend and an expense.
   - Settings -> Delete account -> wrong password -> inline error above the keyboard.
   - Correct password -> back to sign-in screen.
   - Dashboard -> Authentication -> Users: user gone. Table Editor -> `people`, `transactions`, `splits`, `settlements`: no rows for that user.
   - Sign up again with the same email: should work as a fresh account.
5. Note: the first version of the function relied on the `auth.users` cascade alone and failed with a 500 (`people` is referenced by `splits`/`settlements` with `ON DELETE RESTRICT`, checked immediately, before the cascade can clear it). Fixed by deleting `settlements` → `transactions` → `people` explicitly, in that order, before deleting the auth user. If you ever re-paste this function from an older copy, make sure it has that ordered delete, not a bare `auth.admin.deleteUser` call.

## 2. Privacy + deletion pages (GitHub Pages) ✅

1. Create a **public** repo `xpertsplit-site` under your GitHub account (`amanat-2003`).
2. Copy the 3 files from `docs/site/` (`index.html`, `privacy.html`, `delete-account.html`) to the repo root. Push to `main`.
3. Repo -> **Settings** -> **Pages** -> Source: **Deploy from a branch** -> `main` / `/ (root)` -> Save.
4. After ~1 minute open `https://amanat-2003.github.io/xpertsplit-site/privacy.html`. It must load.
5. The app already links to that exact URL (`lib/core/constants/app_links.dart`). If your username or repo name differs, change it there.
6. Use these in the store forms:
   - Privacy policy URL: `.../privacy.html`
   - Account deletion URL (Play Console "Data safety"): `.../delete-account.html`

## 3. App-only Gmail as SMTP (no domain, no Resend) ✅

1. On `xpertsplit.support@gmail.com`: turn on 2-Step Verification, then create an App Password (see `SETUP_STEPS.md` steps A and B).
2. Supabase -> Project Settings -> Authentication -> SMTP: sender email `xpertsplit.support@gmail.com`, sender name `xpertsplit`, host `smtp.gmail.com`, port `587`, user = that Gmail, password = the app password. Save, wait ~1 minute.
3. Send a test sign-up and a forgot-password; check both emails arrive (also check Spam).
4. Confirm Authentication -> Rate Limits: emails **20/hour**.

## 4. Keep-alive ping (cron-job.org) ✅

1. Sign up at cron-job.org -> **Create cronjob**.
2. URL: `https://<PROJECT_REF>.supabase.co/rest/v1/people?select=id&limit=1`
3. Schedule: every 2 days.
4. Under **Advanced -> Headers** add: `apikey` = your **anon** key (never the service_role key).
5. Save, click **Test run**: expect status 200 and `[]`.

## 5. Weekly encrypted backup (private repo) ✅

1. Create a **private** repo `xpertsplit-backups`.
2. Add `docs/backups/backup.yml` from this repo as `.github/workflows/backup.yml` there.
3. Supabase -> **Connect** -> **Session pooler** connection string (IPv4, works from GitHub). Replace `[YOUR-PASSWORD]` with the DB password.
4. Repo -> Settings -> Secrets and variables -> Actions -> New secret:
   - `SUPABASE_DB_URL` = the connection string
   - `BACKUP_PASSPHRASE` = a long random passphrase. **Stored in a password manager** (and, by the developer's own choice, also in a `BACKUP_PASSPHRASE.txt` file in that private repo). Without it the backups are unreadable.
5. Actions tab -> **weekly-backup** -> **Run workflow**. Expect green and a `backups/xpertsplit-<date>.sql.gpg` file.
6. If it fails with a version error, Supabase's Postgres major version differs from 17; change `17` in the install lines to match.
7. Restore test (once): `gpg -d xpertsplit-<date>.sql.gpg > dump.sql`, then check the file looks like SQL. See that repo's own `README.md` for the full check/decrypt/restore steps.

## 6. Final checks before store submission

- [x] Delete-account test passed on a real device (step 1).
- [x] Both page URLs open in a browser (step 2).
- [x] Verification and reset emails arrive from the app Gmail (step 3).
- [x] cron-job.org test run is 200 (step 4); backup run is green (step 5).
- [ ] Release build checklist in `docs/debugging and build guide/BUILD_GUIDE.md` (do at actual release-build time).
- [ ] Android 12+ dark-mode splash check — **postponed, not planned right now**, may be done later.

## Known limits

- Gmail SMTP: ~500 emails/day and some emails may land in spam. Move to a domain + Resend only if this becomes a problem.
- iOS release: App Store review needs the deletion flow reachable in-app (done: Settings -> Delete account).
