# Work Done Till Now

Read this first in a new chat, along with `docs/PROJECT_CONTEXT.md` and `docs/supabase_setup.sql`. This file says what's already built and tested, so the next session doesn't redo it or contradict it.

## Project state

- Database: already set up in Supabase, schema unchanged from `docs/supabase_setup.sql`. No schema changes have been made or are pending.
- Stack decided: Flutter, Supabase (`supabase_flutter`), **Provider** (not Riverpod), `go_router`, feature-first structure. See `.agents/AI_GUIDELINES.md` for the full coding rules (permissions, isolates, structure, style).
- Git: a real repo. Auth, the fixes from manual testing, and People are all committed (`feat: add email/password auth with forgot-password reset flow`, `fix: correct reset-password race, error mapping, and OTP length after live Supabase testing`, then `feat: add People feature (list, add, rename, delete) with bottom-nav shell`).

## Feature 1: Authentication — built and manually verified end-to-end

The old auth implementation plan was deleted once the feature shipped; this file and the code are now the source of truth. Manual Supabase/dashboard setup: `docs/SETUP_STEPS.md`. Build/run commands: `docs/debugging and build guide/BUILD_GUIDE.md`. Wireless device debugging: `docs/debugging and build guide/connect_device_wirelessly.md`.

Decided scope (do not re-litigate without reason):
- Email + password only. No phone, no anonymous, no social login, no email confirmation in v1.
- Minimum password length: 8.
- Sign-up collects a name, stored in Supabase auth metadata, copied into the `people` table's `is_self` row by `ensureSelfPerson()` (idempotent, client-side, lives in `AuthRepository`).
- One auth screen, sign-in/sign-up toggle, fields never cleared on toggle.
- Forgot password: Supabase-generated **8-digit** email code (`verifyOTP(type: recovery)`), not a deep link. After a successful reset the user is signed in and goes straight to Home.
- Supabase SMTP provider: **Gmail** (app password), not Resend — Gmail worked once the port was set correctly. Custom SMTP is required for the reset code to work at all (the default Supabase mailer only sends a link, not a code).
- Keys: `env.json` (git-ignored) via `--dart-define-from-file`; `env.example.json` is committed.
- Coloured console logging (`appLogger`, blue/green/yellow/red/orange) is used everywhere in the auth repository/provider instead of automated tests — this project uses manual testing only, guided by these logs.
- Friendly error messages are shown via Snackbars (mapping in `auth_error_messages.dart`). Never log passwords or full reset codes.
- Home screen is a placeholder ("Hi, name", email, logout button) — not the real app, just built to test the auth flow.

### Files that exist

```
lib/
  main.dart                                   Supabase init only
  app.dart                                    MultiProvider + MaterialApp.router
  core/
    config/env.dart
    router/app_router.dart                    GoRouter + auth guard (_authRedirect)
    theme/app_theme.dart
    utils/app_logger.dart                     coloured logs
    utils/app_messenger.dart                  global Snackbars
  features/
    auth/
      models/app_user.dart
      repositories/auth_repository.dart       only class touching Supabase auth + ensureSelfPerson
      providers/auth_provider.dart
      utils/auth_validators.dart              password min 8, code length 8
      utils/auth_error_messages.dart
      views/auth_screen.dart
      views/reset_password_screen.dart
      views/widgets/ (auth_text_field, password_field, submit_button)
    home/
      views/home_screen.dart                  placeholder
env.example.json
.vscode/launch.json                           run config, already passes --dart-define-from-file=env.json
```

### Manual test results (real device, real Supabase project)

All of these were run and confirmed working from console logs:
- Sign up (name + email + password) -> session created -> `ensureSelfPerson` creates the "Me" row.
- Sign out, sign back in -> `ensureSelfPerson` correctly says "self person already exists" (no duplicate).
- Session persists across app restart.
- Forgot password: send code -> wrong code rejected with a clear error, no navigation away -> correct code -> password updated -> lands on Home (only after the password is actually saved, not before) -> sign out -> sign in with the new password works.

### Fixes made during manual testing (committed)

1. **Misleading error message.** `AuthRetryableFetchException` (used for both "device offline" and "Supabase's own server failed") was always shown as "No internet connection". Fixed in `auth_error_messages.dart` to check `statusCode`: null -> no internet, non-null (e.g. 504) -> "Server error (status ...)".
2. **Router race condition.** The reset-password screen is reached with `context.push()`, so go_router's top-level `redirect` always reports the *base* route (`/auth`) as the location, never `/reset-password`. The original guard checked `location == AppRoutes.resetPassword`, which never matched, so the app could jump to Home before the new password was actually saved. Fixed in `app_router.dart`: the guard now blocks *any* redirect while `auth.isResettingPassword` is true, regardless of reported location. (A harmless duplicate redirect log can still appear right after a successful reset — cosmetic only, not a bug, left as is.)
3. **Wrong OTP code length.** Assumed 6 digits; Supabase's actual recovery code is 8 digits. Fixed `AuthValidators.codeLength` and the reset screen's label/hint text.
4. **Docs correction: SMTP template editing requires custom SMTP already on** — the default Supabase mailer's template can't be edited at all. `docs/SETUP_STEPS.md` documents Gmail SMTP setup (app password, host/port/username/password) and to wait ~1 minute after saving before testing (Supabase reloads its auth service, causing transient `504 context deadline exceeded`).

## Feature 2: People — built, manually verified and committed

Decisions (from the planning/grilling session):
- Bottom navigation shell (`StatefulShellRoute`) with two tabs: Home (placeholder) and People. More tabs later.
- Add via FAB -> bottom sheet. Tap a row -> same sheet to rename, with a Delete button (confirm dialog). "Me" row has a "You" badge and is not tappable. No swipe-to-delete.
- Delete is attempted for everyone except "Me"; if the person has splits/settlements the DB rejects it (FK error `23503`) and a friendly Snackbar is shown. Later (with transactions): add a "has history" pre-check to hide/disable delete.
- Names: trimmed, inner spaces collapsed, 1-40 chars. Duplicates (case-insensitive) rejected inline and via DB `23505`. No two people may share a name, by design. Same-name rename just closes the sheet.
- List sorted A-Z (case-insensitive), "Me" included in the sort.
- Everything lives in `lib/features/people/` (not core), by decision. Other features import from it when needed.
- `PeopleProvider` is a `ChangeNotifierProxyProvider` on `AuthProvider`: loads once on sign-in, clears on sign-out, pull-to-refresh, shimmer on first load (added `shimmer` package), inline Retry on load failure, "Add your first friend" prompt when only "Me" exists.
- Right after sign-up the first load can run before `ensureSelfPerson` finishes, so the provider reloads once after 1.5s if no self row is found.

Files added: `features/people/{models/person.dart, repositories/people_repository.dart, providers/people_provider.dart, utils/person_name.dart, utils/people_error_messages.dart, views/people_screen.dart, views/widgets/{person_tile,person_sheet,people_list_shimmer}.dart}`, `features/home/views/home_shell.dart`. Edited: `app.dart` (MultiProvider), `app_router.dart` (shell route + `/people`), `pubspec.yaml`.

`flutter analyze` is clean. Manual test checklist (all passed on a real device, confirmed from logs; the duplicate-name check is client-side so it leaves no log line):
- Add, rename, delete a friend.
- Duplicate name, including different case.
- Sign out, sign in as another account: list is cleared and reloaded.
- Pull to refresh.
- First sign-up: "Me" row appears (possibly after the 1.5s reload).
- Delete blocked for a person with history: NOT tested yet, test once expenses exist.
- Seen working: second account (sign-up) starts with an empty list, the "no self row yet" reload picks up its "Me" row, and each account only sees its own people.

## Next step

Home with real balances, then Add/Edit expense.

## What's left (not started)

(People, screen 3, is built, manually tested and committed.)

From `docs/PROJECT_CONTEXT.md` section 8, none of these are built yet:
- Home: real balances (`person_balances` view), replacing the placeholder.
- Add/edit expense screen, with split types (equal/exact/percentage/shares) and the remainder-paisa rule.
- Transactions list/detail, edit, delete.
- Person detail: pairwise balances (`pair_balances_named`).
- Settle up screen (insert into `settlements`).
- Simplify-debts screen (port the greedy algorithm from `PROJECT_CONTEXT.md` section 5 to Dart) — optional/later.

Also open, not yet decided or built:
- Real app theming/polish (glassmorphism, animations, haptics per `.agents/AI_GUIDELINES.md`) — deliberately deferred during auth, only a plain `AppTheme` seed exists so far.
- Receipt upload, offline cache, groups/categories — explicitly "later ideas" in `PROJECT_CONTEXT.md`, not scoped yet.

- Android release builds need the `INTERNET` permission in `android/app/src/main/AndroidManifest.xml` (only debug has it by default). Check it before the first release build.
