# Work Done Till Now

Read this first in a new chat, along with `docs/PROJECT_CONTEXT.md` and `docs/supabase_setup.sql`. This file says what's already built and tested, so the next session doesn't redo it or contradict it.

## Project state

- Database: already set up in Supabase, schema unchanged from `docs/supabase_setup.sql`. No schema changes have been made or are pending.
- Stack decided: Flutter, Supabase (`supabase_flutter`), **Provider** (not Riverpod), `go_router`, feature-first structure. See `.agents/AI_GUIDELINES.md` for the full coding rules (permissions, isolates, structure, style).
- Git: a real repo. Auth, the fixes from manual testing, People, and the UI/UX redesign are all committed (`feat: add email/password auth with forgot-password reset flow`, `fix: correct reset-password race, error mapping, and OTP length after live Supabase testing`, `feat: add People feature (list, add, rename, delete) with bottom-nav shell`, then `feat: redesign UI/UX with navy theme, Plus Jakarta Sans typography, and light/dark modes`).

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

## Feature 3: UI/UX Redesign — built and committed

A comprehensive design system overhaul addressing the generic Material 3 template look. Driven by an audit (`docs/UI_UX_AUDIT.md`) that identified 8 major issues: no font, no dark theme, generic teal, hardcoded spacing, mismatched components, no semantic colours, no motion, and accessibility gaps. All decisions were made before implementation.

Decisions:
- **Font:** Plus Jakarta Sans (SIL OFL, bundled as 5 static TTF weights: Regular, Medium, SemiBold, Bold, ExtraBold). One family for everything, premium feel, supports tabular figures (will matter for balance amounts).
- **Palette:** Navy (base), kesari (orange, Sikhism-inspired accent for the one main action per screen), muted gold (small highlights). Hand-tuned ColorScheme objects (not Material 3 seed-based), because navy+kesari+gold don't form a natural harmonic palette from a single seed. Light and dark themes both designed deliberately, not auto-inverted.
- **Semantic colours:** Green for "you are owed" (positive), red-coral for "you owe" (negative). Always paired with +/− signs and words, never colour alone (accessibility for colour-blind users).
- **Motion:** Sparingly, per `.agents/AI_GUIDELINES.md`. Tap-scale bounce on buttons/rows, smooth transitions (slide name field, animate list size), frosted glassmorphism only on the nav bar (with solid fallback), short page/list animations. Skipped Hero, parallax, Lottie (not needed yet), and respected `reduceMotion` system setting everywhere.
- **Settings:** New Settings screen reached via avatar button on Home header (replaces the bare Log out button in the middle). Theme choice (System/Light/Dark) stored in SharedPreferences and persists across launches.
- **Scope:** Minimal restyle of the existing screens (auth, Home placeholder, People tab). Full Home redesign deferred until the real balance data exists.

Implementation:
- Created `lib/core/theme/app_colors.dart`: AppPalette constants, light and dark ColorScheme objects, AppColors ThemeExtension for semantic balance colours.
- Created `lib/core/theme/app_text_theme.dart`: Full TextTheme with proper hierarchy (display/headline/title/body/label) including tracking and line-height tweaks for premium feel.
- Rewrote `lib/core/theme/app_theme.dart`: _build() method applies the new palettes and text theme to all 15+ Material components (buttons, inputs, nav bar, sheet, dialog, snackbar, etc.). Added overlayStyleFor() for status and nav bar icon colours that follow brightness.
- Created `lib/core/providers/theme_mode_provider.dart`: ChangeNotifier that loads saved theme mode from SharedPreferences before the first frame (no flash of wrong theme), persists user selection on change.
- Created 4 new reusable widgets: TapScale (bouncy press), LoadingButton (animated spinner/label), PersonAvatar (deterministic per-person colour), BrandWordmark (text logo "XpertSplit." with kesari dot).
- Created `lib/features/settings/views/settings_screen.dart`: Account info card, appearance segmented button, Log out button.
- Redesigned auth screens: AuthHeader (navy gradient with wordmark and animated title), AuthModeToggle (segmented toggle replaces bottom text link), sign-up Name field animates in/out.
- Redesigned Home: greeting + settings avatar button (navigates to /settings), placeholder balance card, Log out removed (moved to Settings).
- Redesigned HomeShell: nav bar now frosted glass with BackdropFilter and solid fallback, extendBody: true so body scrolls under it.
- Redesigned People: compact floating AppBar at top (not the large collapsing one), Card-wrapped list, deterministic avatar colours (hashed from person.id), proper empty state with icon, Delete button moved to sheet header as trash icon (away from Save). FAB lifted above nav bar using MediaQuery padding.
- Updated AppMessenger: snackbars now have icons and semantic colours (errorContainer for errors, inverseSurface for info).
- Removed debug banner.

Files modified: `pubspec.yaml` (fonts + shared_preferences), `lib/main.dart`, `lib/app.dart`, `lib/core/router/app_router.dart`, `lib/core/utils/app_messenger.dart`, `lib/features/auth/views/auth_screen.dart`, `lib/features/auth/views/reset_password_screen.dart`, `lib/features/auth/views/widgets/password_field.dart`, `lib/features/auth/views/widgets/submit_button.dart`, `lib/features/home/views/home_screen.dart`, `lib/features/home/views/home_shell.dart`, `lib/features/people/views/people_screen.dart`, `lib/features/people/views/widgets/person_tile.dart`, `lib/features/people/views/widgets/people_list_shimmer.dart`, `lib/features/people/views/widgets/person_sheet.dart`.

Files added: `fonts/` (5 TTF files + OFL.txt), `lib/core/theme/app_colors.dart`, `lib/core/theme/app_text_theme.dart`, `lib/core/providers/theme_mode_provider.dart`, `lib/core/widgets/tap_scale.dart`, `lib/core/widgets/loading_button.dart`, `lib/core/widgets/person_avatar.dart`, `lib/core/widgets/brand_wordmark.dart`, `lib/features/settings/views/settings_screen.dart`, `lib/features/auth/views/widgets/auth_header.dart`, `lib/features/auth/views/widgets/auth_mode_toggle.dart`, `docs/UI_UX_AUDIT.md`.

`flutter analyze` is clean. Design verified by visual inspection on a real device in light and dark modes (navy, kesari, and gold colours, Plus Jakarta Sans font, theme toggle working, FAB clickable, auth flows render cleanly, People list and sheet styled correctly). No automated tests (manual testing only, per project approach).

## Next step

Home with real balances (now that the design system is in place), then Add/Edit expense.

## What's left (not started)

From `docs/PROJECT_CONTEXT.md` section 8, none of these are built yet:
- Home: real balances (`person_balances` view), replacing the placeholder.
- Add/edit expense screen, with split types (equal/exact/percentage/shares) and the remainder-paisa rule.
- Transactions list/detail, edit, delete.
- Person detail: pairwise balances (`pair_balances_named`).
- Settle up screen (insert into `settlements`).
- Simplify-debts screen (port the greedy algorithm from `PROJECT_CONTEXT.md` section 5 to Dart) — optional/later.

Also open, not yet decided or built:
- Receipt upload, offline cache, groups/categories — explicitly "later ideas" in `PROJECT_CONTEXT.md`, not scoped yet.

Notes:
- Android release builds need the `INTERNET` permission in `android/app/src/main/AndroidManifest.xml` (only debug has it by default). Check it before the first release build.
- The Android native splash screen (if present) may flash white on first launch in dark mode, because the Flutter splash is not yet linked to the system theme. This is cosmetic and low priority.
