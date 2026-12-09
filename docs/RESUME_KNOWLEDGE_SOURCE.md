# XpertSplit: Resume Knowledge Source

A detailed reference for writing resume bullets, LinkedIn text and interview answers about XpertSplit. Every fact here comes from the repo and its docs. Numbers marked "measured" were counted from the code on 2026-12-09. Nothing here is a made-up metric.

---

## 1. One-line and short descriptions

**One line:** XpertSplit is a Splitwise-style expense-splitting app for Android, built solo with Flutter and Supabase, and published on the Google Play Store.

**Two lines:** I designed, built, secured and shipped XpertSplit end to end: a Flutter app on a Supabase (Postgres) backend where users log shared expenses, split them four ways, settle up, and see who owes whom. It has email-code sign-up, account deletion, automated database backups, and is live on Google Play.

**Elevator pitch (spoken):** "I wanted Splitwise without the account friction for friends, so friends are just names, and only the owner logs in. I put the accounting rules in Postgres (constraints, triggers, views) so balances can never drift, and kept the Flutter side thin, feature-first, and tested on the money maths. I took it all the way through Play Store release: signing, privacy policy, account deletion, backups."

## 2. Facts at a glance

| Item | Value |
|---|---|
| Role | Sole developer: product, UI/UX, frontend, backend/DB, release |
| Status | Published on Google Play (Android). iOS code scaffold exists but is not released |
| Package / app ID | `com.anamiapps.xpertsplit` |
| Version | `1.0.0+3` in `pubspec.yaml` (versionName 1.0.0, versionCode 3) |
| Platform | Android (Flutter, so the codebase can also target iOS) |
| Currency | INR only (integer paise storage) |
| Dart/Flutter | Dart SDK ^3.11.4, Flutter 3.41.6 |
| Backend | Supabase: Postgres, Auth, Row Level Security, RPC functions, one Edge Function |
| Code size (measured) | about 11,500 lines of Dart in `lib/`, 121 files, 10 feature folders |
| Tests (measured) | 48 unit tests across 5 files, all passing; `flutter analyze` clean |
| Git history | about 27 commits (the first dated 2026-11-14, release signing on 2026-11-20) |

## 3. Problem and product

**Problem.** Splitting costs with friends is tedious to track, and apps like Splitwise make everyone create an account. This app is for one person who logs shared spending and wants to know exactly who owes whom.

**Key product decision.** Friends are only names (rows in a `people` table with a UUID). There is no invite flow, phone number or friend login. Only the owner authenticates, and each user's data is private to them.

**What a user can do (v1):**

1. Sign up with name, email and password. Verify the email with an 8-digit code. Sign in, sign out, reset a forgotten password by code.
2. Add, rename and delete friends.
3. Add, edit and delete an expense with: reason, amount, date, optional link, who paid (one person or several), who shared it, and one of four split methods (equally, unequally by amount, by percentage, by shares).
4. See Home: totals for "you are owed" and "you owe", friends grouped by who owes whom, and a collapsible "Settled up" list.
5. Open a Person detail page: the pairwise balance with one friend plus the full shared history. Send a reminder through the OS share sheet.
6. Settle up: record a (partial or full) repayment made outside the app (cash, UPI).
7. Activity tab: all expenses and settlements merged, newest first, grouped under month headers.
8. Expense detail: read-only breakdown of who paid, who owes and the net per person.
9. Settings: theme (system, light, dark), privacy policy link, developer card, log out, and delete account.

## 4. Tech stack and why

| Layer | Choice | Why (from the project decisions) |
|---|---|---|
| UI | Flutter + Material 3 (hand-tuned themes) | One codebase for Android and iOS |
| State | Provider (`ChangeNotifier`, `ProxyProvider`) | Decided up front; simple, fits the size of the app |
| Routing | go_router with `StatefulShellRoute` | Auth guard plus a bottom-nav shell that keeps tab state |
| Backend | Supabase (`supabase_flutter`) | SQL is the right tool for sums and pairwise balances; Firestore/NoSQL was rejected for that reason |
| Other packages | `shimmer`, `shared_preferences`, `share_plus`, `url_launcher`, `package_info_plus`, `lucide_icons` | Loading skeletons, theme persistence, the Remind share sheet, opening links, app version |
| Font | Plus Jakarta Sans (SIL OFL, bundled TTFs) | Same look on every device, works offline, supports tabular figures |
| Edge Function | TypeScript (Deno) on Supabase | Account deletion needs the service role, which must never ship in the app |
| CI/automation | GitHub Actions + cron-job.org | Weekly encrypted DB backups; keep-alive ping for the free tier |
| Hosting (static) | GitHub Pages | Privacy policy and account-deletion pages |

## 5. Architecture

**Structure.** Feature-first: `lib/features/<feature>/{models, repositories, providers, utils, views}`. Anything used by more than one feature lives in `lib/core/` (`widgets`, `providers`, `utils`, `theme`, `router`, `constants`, `config`). `main.dart` only initialises Supabase; `app.dart` builds `MultiProvider` and `MaterialApp.router`.

**Features (10):** `auth`, `people`, `expenses`, `activity`, `balances`, `home`, `person_detail`, `settle_up`, `expense_detail`, `settings`.

**Layering rule.** The UI never touches the database. Only repositories talk to Supabase; providers hold state; widgets are `StatelessWidget` classes with pure `build()` methods and granular `Consumer` rebuilds.

**Provider wiring.** `PeopleProvider`, `ExpensesProvider`, `BalancesProvider` and `SettleUpProvider` are proxy providers on `AuthProvider`: they load on sign-in and clear on sign-out. `BalancesProvider` also listens to revision counters on expenses and settlements, so Home refreshes after every save or delete without manual reloads.

**Routing.** Routes: `/auth`, `/reset-password`, `/verify-email`, `/expense`, `/expense/detail`, `/settings`, `/person`, `/settle`, plus the shell tabs `/home`, `/activity`, `/people`. A single redirect guard enforces sign-in and blocks redirects while a password reset is in progress.

**Config and secrets.** Supabase URL and anon key come from `env.json` via `--dart-define-from-file`; the file is git-ignored and only `env.example.json` is committed. The service-role key is never in the app.

## 6. Database design (Supabase / Postgres)

**Schema:** 4 tables, 4 views, 3 functions (plus 1 Edge Function). The SQL source of truth is `docs/supabase_setup.sql`.

- **Tables:** `people`, `transactions`, `splits`, `settlements`.
- **Views:** `person_balances`, `pair_balances`, `pair_balances_named`, `pair_transactions` (added later for the Person detail screen).
- **Functions:** `check_transaction_totals()` (constraint trigger), `add_transaction()`, `update_transaction()` (RPCs that write a transaction and its splits atomically).

**Design decisions worth talking about:**

- **Money as integer paise** in `bigint`. Never floats. Converted to rupees only for display.
- **Balances are never stored.** They are computed in views from `splits` and `settlements`, so they cannot go out of sync.
- **Integrity enforced in the database,** not only the app:
  - a deferred constraint trigger checks `sum(paid) = total` and `sum(owed) = total` at commit;
  - composite foreign keys `(id, owner_id)` make cross-owner references impossible;
  - `ON DELETE RESTRICT` on people stops deleting someone who has history;
  - `ON DELETE CASCADE` removes a transaction's splits with it.
- **Row Level Security** on all tables (`owner_id = auth.uid()`), and views use `security_invoker = true` so they obey the same RLS.
- **Pairwise debt allocation:** when several people paid one expense, each debtor's share is split among the payers in proportion to what they paid, rounded to the paisa. Settlements enter as reverse debts, netted per pair.
- **Hard delete** of transactions (no soft delete); an edit replaces the splits.
- **`pair_transactions` view** gives the real pairwise slice of each transaction, so Person detail shows the amount between two people, not the whole expense. (This was the one schema change after the initial setup.)

## 7. Engineering highlights (resume-worthy, with the evidence)

1. **Split engine.** Four split modes (equal, exact amount, percent, shares) producing integer paise that always sum exactly to the total. Leftover paise are distributed with the **largest remainder method** (ties go to the earlier person). 24 unit tests cover it.
2. **Multiple payers.** Supports one or several payers; paid amounts must total the expense amount, validated on the client and again by the database trigger.
3. **Defence in depth on money correctness.** The client validates for friendly messages; Postgres constraints and a deferred trigger are the final guard.
4. **Email verification at sign-up with no deep links.** Sign-up sends an 8-digit code (`verifyOTP`), with a 60-second resend cooldown. Signing in with an unverified account automatically resends a code and opens the verify screen. A sign-up with an already-registered email is detected (Supabase returns a fake user with empty `identities`) and reported clearly.
5. **Forgot password by code.** Also an 8-digit code, with no deep link. The user lands on Home only after the new password is actually saved. A router race condition that skipped ahead of the save was found in manual testing and fixed.
6. **Account deletion (Play Store requirement).** A Supabase Edge Function identifies the caller from their JWT, re-verifies the password server-side, deletes their rows in a safe order (`settlements`, `transactions`, `people`; splits cascade), then deletes the auth user. The first version relied on the `auth.users` cascade and failed with a 500 because `people` has `ON DELETE RESTRICT`; the explicit order fixed it.
7. **Release engineering.** Real upload-key signing (`key.properties` + keystore, both git-ignored), with a debug-key fallback only for fresh checkouts. The signed `.aab` was verified with `keytool -printcert`.
8. **Operations.** Weekly GitHub Actions job takes a `pg_dump`, encrypts it with gpg and commits it to a separate private repo, keeping the newest 8; restore (decrypt) was tested. A cron-job.org ping every 2 days keeps the free-tier Supabase project from pausing.
9. **Security and privacy.** RLS on every table, rate limits on auth (token verification 30 per 5 min per IP, sign-up/sign-in 30 per 5 min per IP, email sending 20 per hour), OTP expiry set to 10 minutes, no service-role key in the client, privacy policy and deletion pages hosted publicly, no password or full code ever logged.
10. **Design system.** Navy, kesari (orange) and muted-gold palette with hand-tuned light and dark `ColorScheme`s (not seed-generated); semantic green and red for "owed" and "owe" **always paired with signs and words** (not colour alone); frosted-glass nav bar; tap-scale micro-interactions; respects the system reduce-motion setting.
11. **Accessibility.** Rows carry full screen-reader labels ("Rahul owes you 300 rupees"); layouts were checked at 2x text scale and overflows fixed; back gesture respects the discard dialog on Android 13+ (`enableOnBackInvokedCallback`).
12. **Performance and polish.** Shimmer loaders on first load, pull-to-refresh, inline Retry on errors, keep-old-data-on-failed-refresh, `const` constructors and disposed controllers, theme loaded before the first frame (no theme flash), Android 12+ splash colours set for light and dark.
13. **Pragmatic testing.** Manual testing on a real device guided by prefixed, coloured console logs for UI flows, plus unit tests only where a silent wrong number is possible: split maths, balance summary, settle-up validation, expense detail rows, settled friends (48 tests).
14. **Documentation discipline.** A project-context doc, setup steps, build guide, a running work log and AI-agent rules (`CLAUDE.md` and `.agents/AI_GUIDELINES.md`); decisions were written down after planning sessions so later work didn't contradict them.

## 8. Notable problems solved (for interview stories)

| Problem | Cause | Fix |
|---|---|---|
| Summary card showed the wrong direction ("You owe") while history said "owes you" | Compared a `people` table UUID against the Supabase **auth** user id (two different ID spaces) | Resolve and pass the self `people` id; same pattern as Home |
| App jumped to Home before the reset password was saved | go_router `redirect` reports the base route for pushed screens, so the guard never matched `/reset-password` | Guard blocks every redirect while `isResettingPassword` is true |
| Reset code rejected as the wrong length | Assumed 6 digits; Supabase sends 8 | Corrected validator and UI text |
| Every network failure said "No internet" | One exception type covers offline and server errors | Check `statusCode`: null means offline, otherwise show the server status |
| Reset emails never had a code | Supabase default mailer can't edit templates | Custom SMTP (app-only Gmail + app password), then edit templates to show `{{ .Token }}` |
| Account deletion returned 500 | `ON DELETE RESTRICT` from `people` blocked the auth-user cascade | Delete rows explicitly in dependency order first |
| Dark-mode splash flashed white on Android 12+ | System splash ignores `LaunchTheme` | `values-v31` and `values-night-v31` styles with themed splash background (not yet re-verified on an API 31+ device) |
| Overflows at large text sizes | Fixed-size rows | Plain `Row`s that grow with text; ellipsized names; tested at 2x |
| Popup menu selection ignored | `PopupMenuButton` ignores `null` values | Use an enum value |
| Release build would have used the shared debug key | Flutter template default | Real keystore wiring and verification before first upload |

## 9. Release and operations summary

- **Build:** `flutter build appbundle --release --dart-define-from-file=env.json` produces the `.aab` uploaded to Play.
- **Signing:** `android/key.properties` and `android/xpertsplit-upload-keystore.jks` (alias `upload`) are local only and git-ignored. Back them up: losing them blocks future updates.
- **Store assets:** 512 px app icon and feature graphic in `play-store-assets/`.
- **Policy pages:** privacy policy and delete-account page on GitHub Pages (separate `xpertsplit-site` repo; copy in `docs/site/`).
- **Email:** an app-only Gmail account as SMTP (no custom domain, an explicit decision). Gmail allows about 500 emails per day.
- **Backups:** weekly encrypted `pg_dump`, 8 kept, in the private `xpertsplit-backups` repo.
- **Known limits / not done:** Android only so far; no Google/Apple sign-in; no change-password or change-email; no CAPTCHA; no offline mode; INR only; Android 12+ dark splash fix not re-verified on device; simplify-debts screen not built.

## 10. Ready-to-use resume bullets

Pick 3 to 5. Each is backed by sections above.

**Strong, general (recommended set):**

- Designed, built and published **XpertSplit**, a Splitwise-style expense-splitting app, to the **Google Play Store** as a solo developer using **Flutter, Provider, go_router and Supabase (PostgreSQL)**.
- Modelled the accounting in Postgres: integer-paise money, a deferred constraint trigger enforcing that paid and owed totals match, composite foreign keys, and **Row Level Security** on every table, with balances computed by views so they can never drift.
- Built a split engine (equal, exact, percentage, shares; multiple payers) using the **largest remainder method** so splits always sum exactly to the paisa, covered by **48 unit tests**.
- Implemented **code-based email verification, password reset and in-app account deletion** (Supabase Edge Function with server-side password re-check and ordered deletes) to meet Play Store policy.
- Took the app through **release engineering**: upload-key signing, privacy/deletion pages on GitHub Pages, auth rate limits, weekly **encrypted database backups via GitHub Actions**, and a keep-alive job.
- Designed a custom light/dark design system with semantic colours, 2x text-scale and screen-reader support, and shimmer/pull-to-refresh states across about **11,500 lines of Dart** in a feature-first architecture.

**Shorter variants:**

- Shipped a Flutter + Supabase expense-splitting app to Google Play (solo, end to end).
- Enforced financial integrity in PostgreSQL (constraint triggers, RLS, views) so client bugs cannot corrupt balances.
- Built secure account lifecycle flows: email OTP sign-up, OTP password reset, Edge Function account deletion.
- Automated weekly gpg-encrypted Postgres backups with GitHub Actions; tested restore.

**One-line "Projects" entry:**

> **XpertSplit** (Flutter, Supabase, PostgreSQL, Provider, go_router) | Live on Google Play. Expense splitting with four split modes, pairwise balances, settle-up, email-code auth and account deletion.

## 11. Keywords for ATS and skills section

Flutter, Dart, Provider, go_router, Supabase, PostgreSQL, SQL (views, triggers, constraints, RPC functions), Row Level Security, Supabase Auth, Edge Functions (TypeScript/Deno), REST/RPC, GitHub Actions, GitHub Pages, CI/CD, Google Play Console, Android App Bundle (.aab), app signing, Material 3, responsive UI, dark mode, accessibility (a11y), unit testing, state management, feature-first architecture, financial/ledger modelling, data integrity, security and privacy, OTP/email verification, backups and disaster recovery.

## 12. Likely interview questions and short answers

- **Why Supabase, not Firebase?** Expense data is relational and needs sums and pairwise balances; SQL views and constraints do that well. NoSQL would push that logic into the client.
- **Why integer paise?** Floats cannot represent money exactly; integers make sums exact and let the database check equality.
- **How do you stop wrong balances?** Balances aren't stored. They come from views over splits and settlements, and a deferred trigger rejects any transaction whose paid or owed totals differ from the total.
- **How do you split Rs 100 among 3?** 3334 + 3333 + 3333 paise, using the largest remainder method; the extra paisa goes by remainder, with ties going to the earlier person.
- **How is user data isolated?** RLS with `owner_id = auth.uid()` on all tables; views use `security_invoker`; composite foreign keys block cross-owner links.
- **How does account deletion work safely?** An Edge Function reads the user from the JWT, re-checks the password, deletes rows in dependency order, then deletes the auth user. The service-role key stays on the server.
- **What would you do next?** Simplify-debts screen, iOS release, receipt uploads, offline cache, a custom email domain with a proper sender, and automated widget/integration tests.
- **What's your testing approach?** Manual device testing with structured logs for flows, and unit tests where a wrong number would be silent (split maths, balances, settle-up validation).

## 13. Where the facts live in the repo

| Topic | File |
|---|---|
| Rules for AI agents and code style | `CLAUDE.md`, `.agents/AI_GUIDELINES.md` |
| Product, accounting logic, DB summary | `docs/PROJECT_CONTEXT.md` |
| Database SQL (source of truth) | `docs/supabase_setup.sql` |
| Feature-by-feature build log and decisions | `docs/WORK_DONE_TILL_NOW.md` |
| Supabase dashboard and SMTP setup | `docs/SETUP_STEPS.md` |
| Build, release, signing | `docs/debugging and build guide/BUILD_GUIDE.md` |
| Account deletion function | `docs/supabase/functions/delete-account/index.ts` |
| Backup workflow reference | `docs/backups/` |
| Privacy and deletion pages | `docs/site/` |
