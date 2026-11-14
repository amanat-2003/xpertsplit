# Implementation Plan: Authentication (v1)

Scope: email + password sign-up / sign-in, sign-out, forgot password (email code), placeholder Home.
Out of scope: phone login, anonymous sign-in, email confirmation, social login, any expense screens.

## Decisions (from the planning session)

| Topic | Decision |
|---|---|
| Login method | Email + password only |
| Anonymous sign-in | Dropped completely |
| Email confirmation | Off for v1 |
| Password rule | Minimum 8 characters (Supabase setting + app check) |
| Forgot password | 6-digit code sent by email, no deep link |
| After reset | User is signed in and goes straight to Home |
| Auth screen | One screen, sign-in / sign-up toggle, fields never cleared on toggle |
| Name | Asked at sign-up, saved in auth metadata (`name`), copied to the `is_self` people row, fallback "Me" |
| "Me" row | Created client-side by `ensureSelfPerson()` in the auth feature's `AuthRepository` |
| Home | Placeholder: "Hi, name", email, logout button |
| Keys | `env.json` (git-ignored) via `--dart-define-from-file`; `env.example.json` committed |
| Errors | Friendly Snackbar messages |
| Tests | None. Manual testing only, guided by coloured logs |
| Styling | Simple Material screens, theme set up in `lib/core/theme/` |
| Stack | `supabase_flutter`, `provider`, `go_router`; feature-first structure |
| Database | No schema change |

## Target file structure

```
lib/
  main.dart                          entry point + Supabase.initialize only
  app.dart                           MultiProvider + MaterialApp.router
  core/
    config/env.dart                  SUPABASE_URL / SUPABASE_ANON_KEY from dart-define
    router/app_router.dart           GoRouter + redirect (auth guard)
    theme/app_theme.dart             ThemeData from one seed colour
    utils/app_messenger.dart         global ScaffoldMessenger key + showError/showInfo
    utils/app_logger.dart            coloured debug logs (debug mode only)
  features/
    auth/
      models/app_user.dart           id, email, name (UI never sees Supabase's User)
      repositories/auth_repository.dart
      providers/auth_provider.dart
      utils/auth_validators.dart     name / email / password checks
      utils/auth_error_messages.dart Supabase error -> friendly text
      views/auth_screen.dart
      views/reset_password_screen.dart
      views/widgets/                 name/email/password fields, submit button
    home/
      views/home_screen.dart         placeholder
env.example.json
```

`ensureSelfPerson()` stays inside `auth_repository.dart` (no `PeopleRepository` yet). Move it to `lib/core/` only if another feature starts using it.

## Behaviour details

### AuthRepository (only place that talks to Supabase)
- `signUp(name, email, password)`: `auth.signUp(email, password, data: {'name': name})`.
  If the response has no session, email confirmation is still on in the dashboard. Throw a clear error pointing to `docs/SETUP_STEPS.md`.
- `signIn(email, password)`: `signInWithPassword`.
- `signOut()`.
- `sendResetCode(email)`: `resetPasswordForEmail(email)`.
- `verifyResetCode(email, code)`: `verifyOTP(type: recovery, email, token)`. This creates a session.
- `updatePassword(newPassword)`: `auth.updateUser(password: ...)`.
- `ensureSelfPerson()`:
  1. Select from `people` where `is_self = true` (`maybeSingle`).
  2. If none, insert `{name, is_self: true}`. Name = `userMetadata['name']` trimmed, else "Me".
  3. Ignore Postgres error `23505` (unique violation): another device already created it.
- `authStateChanges` stream and `currentUser` mapped to `AppUser`.

### AuthProvider (ChangeNotifier)
- Holds: current `AppUser?`, `isLoading`, and `isResettingPassword`.
- Listens to `authStateChanges`. On sign-in it calls `ensureSelfPerson()`. If that fails, show an error and retry on the next launch.
- Each action sets loading, catches errors, and shows a Snackbar with the friendly message.
- **Reset-flow gotcha:** `verifyOTP` signs the user in before the new password is saved. Without protection the router would jump to Home too early. While `isResettingPassword` is true the redirect does not leave `/reset-password`. When `updatePassword` succeeds the flag is cleared and the router sends the user to Home.
- If the code was verified but `updatePassword` failed, retry only `updatePassword` (the code is already used). The app checks password length before verifying, so this should be rare.

### Router (`go_router`)
- Routes: `/auth`, `/reset-password`, `/home`.
- `refreshListenable` = `AuthProvider`. The router is created once, not inside `build`.
- Redirect rule:
  - signed out and not on `/auth` or `/reset-password` -> `/auth`
  - signed in, not resetting, and on `/auth` or `/reset-password` -> `/home`
  - resetting -> stay on `/reset-password`

### Auth screen
- One `State` with three controllers (name, email, password) and a `isSignUp` flag. The toggle changes only the flag, so nothing is cleared. Controllers are disposed.
- Name field shown in sign-up mode only. "Forgot password?" shown in sign-in mode only.
- Validation: name non-empty after trim (sign-up), email format, password >= 8.
- Submit button shows a loading state (rebuilt with `Consumer`/`Selector` only). `HapticFeedback.lightImpact()` on submit.

### Reset password screen
- Step 1: email (prefilled from the auth screen) -> "Send code".
- Step 2: 6-digit code + new password -> "Reset password".
- "Resend code" with a 60-second wait. The timer is cancelled in `dispose`.

### Error messages (Snackbar)
| Situation | Message |
|---|---|
| Wrong email or password (`invalid_credentials`) | Wrong email or password |
| Email already used (`user_already_exists`) | This email is already registered. Try signing in |
| Weak password (`weak_password`) | Password must be at least 8 characters |
| Email rate limit (`over_email_send_rate_limit`) | Too many emails sent. Try again in a few minutes |
| Bad or expired code (`otp_expired`, invalid OTP) | Invalid or expired code |
| No internet (socket / client exception) | No internet connection |
| Anything else | Something went wrong. Please try again |

## Logging

`appLogger` (`lib/core/utils/app_logger.dart`) prints coloured logs in debug mode only. Never log passwords or full reset codes.

| Colour | Use |
|---|---|
| Blue | Flow / info: action started, request sent, auth event received |
| Green | Success: sign-in OK, self row created, password updated |
| Yellow | Warning / handled case: self row already exists, duplicate ignored |
| Red | Error: failed request, exception |
| Orange | Navigation: router redirects |

Send the console output back after a manual run to confirm each flow.

## Steps

Each step ends with a check. Do not start the next step until the check passes.

1. **Update docs** -> verify: `grep -i anonymous docs/PROJECT_CONTEXT.md` returns nothing.
   - `PROJECT_CONTEXT.md`: replace the anonymous sign-in line in section 7 with email + password, name at sign-up, and the forgot-password code flow. Update the suggested first prompt to match. Mention the feature-first structure.

2. **Project setup** -> verify: `flutter pub get` succeeds.
   - Add `supabase_flutter`, `provider`, `go_router` to `pubspec.yaml` (`flutter_lints` is already there).
   - Create `env.example.json` with blank values and add `env.json` to `.gitignore`.
   - Add `INTERNET` permission to `android/app/src/main/AndroidManifest.xml`.

3. **Core layer** -> verify: `flutter analyze` is clean.
   - `env.dart`, `app_theme.dart`, `app_messenger.dart`, `app_logger.dart`, `app_router.dart`.
   - `main.dart` (Supabase init only) and `app.dart`.

4. **Auth logic** -> verify: `flutter analyze` is clean.
   - `app_user.dart`, `auth_repository.dart`, `auth_provider.dart`, `auth_validators.dart`, `auth_error_messages.dart`.
   - No automated tests (decision: all testing is manual). Coloured logs (see "Logging") are added as the code is written so each step can be checked from the console output.

5. **Screens** -> verify: `flutter analyze` clean and the app launches.
   - `auth_screen.dart` and its widgets, `reset_password_screen.dart`, `home_screen.dart`.

6. **End-to-end check (you run it)** -> verify: every item in "6. Check that login works" in `docs/SETUP_STEPS.md` passes, and the logs show the expected green lines.
   - Needs the manual Supabase setup from `docs/SETUP_STEPS.md` done first, and your `env.json`.
   - Extra checks: switching sign-in/sign-up keeps all fields; signing in on a second device does not create a second "Me" row.

7. **Commit** -> I prepare the commit message using the `git-commit-helper` skill and give you copy-pasteable text (no co-author line, per `AI_GUIDELINES.md`).

## Risks and assumptions

- Supabase's built-in mailer is rate-limited, so reset testing may need custom SMTP.
- Dashboard menu names may differ slightly from `docs/SETUP_STEPS.md`.
- Names are unique per owner (case-insensitive). A friend named the same as the user will be rejected later. Handle that error in the people feature.
- Assumes the SQL in `docs/supabase_setup.sql` has already been run and no schema change is needed.
