# Work Done Till Now

Read this first in a new chat, along with `docs/PROJECT_CONTEXT.md` and `docs/supabase_setup.sql`. This file says what's already built and tested, so the next session doesn't redo it or contradict it.

## Project state

- Database: already set up in Supabase, schema unchanged from `docs/supabase_setup.sql`. No schema changes have been made or are pending.
- Stack decided: Flutter, Supabase (`supabase_flutter`), **Provider** (not Riverpod), `go_router`, feature-first structure. See `.agents/AI_GUIDELINES.md` for the full coding rules (permissions, isolates, structure, style).
- Git: a real repo. The auth feature and the fixes from manual testing are both committed (`feat: add email/password auth with forgot-password reset flow`, then `fix: correct reset-password race, error mapping, and OTP length after live Supabase testing`).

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

## Next step

Start the People feature (`lib/features/people/`). Everything else depends on it. Handle the duplicate-name error: names are unique per owner, case-insensitive, so a friend named like the user is rejected by the database.

## What's left (not started)

From `docs/PROJECT_CONTEXT.md` section 8, screens 3–8, none built yet:
- People list (add/list friends) — the natural next feature. Needs a `PeopleRepository`/`PeopleProvider` in `lib/features/people/`.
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
