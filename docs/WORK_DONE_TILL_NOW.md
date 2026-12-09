# Work Done Till Now

Read this first in a new chat, along with `docs/PROJECT_CONTEXT.md` and `docs/supabase_setup.sql`. This file says what's already built and tested, so the next session doesn't redo it or contradict it.

## Project state

- Database: already set up in Supabase, schema unchanged from `docs/supabase_setup.sql`. No schema changes have been made or are pending.
- Stack decided: Flutter, Supabase (`supabase_flutter`), **Provider** (not Riverpod), `go_router`, feature-first structure. See `.agents/AI_GUIDELINES.md` for the full coding rules (permissions, isolates, structure, style).
- Git: a real repo. The app is published on Google Play (see "Release" below). Auth, the fixes from manual testing, People, and the UI/UX redesign are all committed (`feat: add email/password auth with forgot-password reset flow`, `fix: correct reset-password race, error mapping, and OTP length after live Supabase testing`, `feat: add People feature (list, add, rename, delete) with bottom-nav shell`, then `feat: redesign UI/UX with navy theme, Plus Jakarta Sans typography, and light/dark modes`).

## Feature 1: Authentication — built and manually verified end-to-end

The old auth implementation plan was deleted once the feature shipped; this file and the code are now the source of truth. Manual Supabase/dashboard setup: `docs/SETUP_STEPS.md`. Build/run commands: `docs/debugging and build guide/BUILD_GUIDE.md`. Wireless device debugging: `docs/debugging and build guide/connect_device_wirelessly.md`.

Decided scope (do not re-litigate without reason):
- Email + password only. No phone, no anonymous, no social login (not required by Apple/Google when no third-party login is offered). Email confirmation was off at first but is now ON, see "Email verification" below.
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
- Delete blocked for a person with history: tested as part of the Feature 4 checklist, passed.
- Seen working: second account (sign-up) starts with an empty list, the "no self row yet" reload picks up its "Me" row, and each account only sees its own people.

## Feature 3: UI/UX Redesign — built and committed

A comprehensive design system overhaul addressing the generic Material 3 template look. Driven by a pre-redesign audit that identified 8 major issues: no font, no dark theme, generic teal, hardcoded spacing, mismatched components, no semantic colours, no motion, and accessibility gaps. All decisions were made before implementation. (The audit doc itself was removed after the redesign shipped and its findings were addressed.)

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

Files added: `fonts/` (5 TTF files + OFL.txt), `lib/core/theme/app_colors.dart`, `lib/core/theme/app_text_theme.dart`, `lib/core/providers/theme_mode_provider.dart`, `lib/core/widgets/tap_scale.dart`, `lib/core/widgets/loading_button.dart`, `lib/core/widgets/person_avatar.dart`, `lib/core/widgets/brand_wordmark.dart`, `lib/features/settings/views/settings_screen.dart`, `lib/features/auth/views/widgets/auth_header.dart`, `lib/features/auth/views/widgets/auth_mode_toggle.dart`.

`flutter analyze` is clean. Design verified by visual inspection on a real device in light and dark modes (navy, kesari, and gold colours, Plus Jakarta Sans font, theme toggle working, FAB clickable, auth flows render cleanly, People list and sheet styled correctly). No automated tests (manual testing only, per project approach).

## Feature 4: Add/Edit expense + Activity tab — built, manually tested, UI audit fixes applied

Decided in a planning session (all of this is settled, do not re-litigate without reason):
- One scrollable form (Splitwise-style): "With you and:" chip row (Me fixed, friends removable), reason (required), amount (required, max 2 decimals, cap Rs 99,99,999.99), "Paid by [x] and split [y]" buttons, bottom bar with date + link above the keyboard. No groups.
- Search: every typed word must be a substring of the name (case-insensitive), prefix matches first. No exact match -> "Add \"x\" as a new friend" row creates the person immediately (stays in People even if the expense is abandoned).
- Me is always in the chip row but may be left out of the split entirely (even not involved at all). At least one friend is required to save.
- Payer: single (default) or "Multiple people" (amount per person that must total the amount).
- Split screen (separate page, working copy; ✓ applies, back discards after a confirm if edited): tabs Equally / Unequally / By percentages / By shares. Each tab keeps its own values. Leftover paise use the largest remainder method (ties -> earlier chip). Unequally amounts are never auto-changed when the total changes (save is blocked until they add up); the other tabs recompute. New people start with 1 share (Splitwise-like), 0 paise, 0 %, checked in Equally.
- Removing a chip cascades with a snackbar (payer resets to Me).
- Date: date-only picker (no future, 5 years back), time of day kept. Link: loose plain text (max 500), no tap-to-open yet.
- Save: ✓ always tappable, first problem shown inline/snackbar, spinner while saving, discard confirm on back only when changed. Edit reuses the same screen; Delete (trash icon, confirm dialog) lives in the edit screen only.
- Activity tab (new, 2nd bottom-nav tab): expenses newest first; row = reason, "X paid · date", total, and your position ("you lent / you owe / not involved"). "Add expense" FAB is in `HomeShell` (Home + Activity tabs).
- Tests: the one exception to "manual testing only" — unit tests for the split maths and money parsing only (`test/split_calculator_test.dart`, 24 cases, passing).

Files added: `lib/core/utils/money.dart`, `lib/features/expenses/{models/{expense,split_config}.dart, repositories/expenses_repository.dart, providers/{expenses_provider,expense_form_provider,split_draft}.dart, utils/{split_calculator,people_search,date_labels,expense_error_messages}.dart, views/{expense_form_screen,split_screen,payers_screen}.dart, views/widgets/*}`, `lib/features/activity/views/{activity_screen.dart, widgets/expense_tile.dart}`, `test/split_calculator_test.dart`. Edited: `app.dart` (ExpensesProvider), `app_router.dart` (`/expense`, `/activity`), `home_shell.dart` (FAB + Activity tab). `PeopleListShimmer` moved to `core/widgets/list_shimmer.dart` as `ListShimmer` (now used by two features). No schema change; uses `add_transaction`, `update_transaction` and a plain delete.

UI audit round (after the first device run; all implemented, a few decisions above were refined):
- Preview card: one summary line from your side ("You get back ₹X" green / "You owe ₹X" red / "not part of this expense"), and the rows colour "paid" green and "owes" red (the neutral-text version was tried and rejected as less readable). The semantic red is now a truer red app-wide (`AppColors.owe`: light D92D20, dark FF4D4D; owed green slightly brighter).
- "With you and:" is one row: fixed label, chips scroll sideways, text field at the end, "Done" button appears while focused. The form body is a `Column(crossAxisAlignment: stretch)` (it used to centre and shrink the row).
- Friend list now also shows (all unadded friends, A-Z) when the field is focused and empty; the add form focuses it automatically, edit does not. "Done" leaves it. This supersedes the earlier "list only while typing" decision.
- Labelled Save / Save changes button in the bottom bar next to the ✓; Delete moved to the app-bar overflow menu (⋮).
- Amount is a large centred field; reason/amount icons are inside the fields (no separate icon boxes). Keyboard actions: reason Next, amount Done, per-person fields Next…Done.
- Split screen uses the normal TabBar again (segmented control was tried; "Unequally" wrapped and the look was worse) with short labels Equally / Unequally / Percent / Shares so all four fit; it only scrolls at text scale > 1.3. The split/payers screens' columns stretch so the bottom summary bar spans the full width.
- Amount field is hand-built (`_AmountField`): `InputDecoration.prefixText` is hidden while the field is empty/unfocused and sticks to the left edge, so the ₹ is a separate Text next to the number.
- The "With you and:" label now scrolls together with the chips (a fixed label left too little room and clipped the chip).
- Activity groups expenses under pinned month headers; rows are plain Rows (not ListTile) so they grow with text size.
- `android:enableOnBackInvokedCallback="true"` added to the manifest so the back gesture respects the discard dialog on Android 13+/14+.
- Text-size hardening: checked with a throwaway widget test at 1x and 2x text (with the real font loaded): fixed overflows in the preview rows, Activity rows and the split screen header. Long names ellipsize in chips; the "Paid by / split" buttons have screen-reader labels. (Not kept as a test; remember widget tests need the real font loaded or they measure text wrongly.)

Logging for manual testing (console prefixes): `ExpenseForm:` every button/field action, validation outcome and save; `PeopleSearch:` each query with matches; `SplitCalculator:` every calculation (weights, floors, remainders, who got extra paise, sums); `SplitDraft:` split-screen edits; `PayersScreen:`; `ExpensesRepository:` the exact RPC payload and result; `ExpensesProvider:` list load/delete; `HomeShell:` FAB and tab taps.

Manual test checklist (all passed on a real device): add friend inline; equal split with remainder (e.g. Rs 100 among 3); each split tab; multiple payers; Me left out of the split; remove a chip that is the payer; unequal total mismatch blocks save; date/link; back-with-changes dialog; edit an expense (check the extra paisa stays); delete; People delete blocked for a person with history (finally testable).

## Feature 5: Home with real balances — built, manually tested

Uses `pair_balances_named` filtered to pairs involving you (friends who owe you, or you owe them). Summary card shows "You're even" or highlights the net, with separate "You are owed" and "You owe" totals underneath, so a net of 0 never hides debts in both directions. Two sections list friends sorted by amount, largest first. Rows carry full semantic labels so a screen reader reads "Rahul owes you 300 rupees" without relying on colour.

Decisions (settled):
- Summary card and friend list use `pair_balances_named`, not `person_balances`, so the numbers are always pairwise truth.
- Only friends with a non-zero balance with you appear. Pairs between two friends (Rahul owes Priya) are filtered out.
- Sections: "Owed to you" (green) and "You owe" (red), each with a section total. An empty section is hidden.
- Rows are not tappable yet (Person detail doesn't exist).
- No recent-activity preview; Activity is one tab away.
- Light/dark themes use the existing semantic `owed` and `owe` colours.

Data layer:
- `BalancesProvider`: a `ChangeNotifierProxyProvider2` on `AuthProvider` and `ExpensesProvider`, using a revision counter on expenses to know when to reload. Loads on sign-in, clears on sign-out, reloads after an expense is saved or deleted. Shimmer on first load, inline Retry on error, keeps old data with a Snackbar if a refresh fails.
- `BalancesRepository`: looks up your self id once per user and caches it (retries once for new accounts). Queries `pair_balances_named` for pairs involving you.
- `BalanceSummary.fromRows`: pure Dart function that filters and sorts pairs, keeping only those where you are the creditor or debtor, and computes totals and net. Has a unit test (4 cases) as the second exception to "manual testing only".

Files added: `lib/features/balances/{models/{balance_pair,balance_summary}.dart, repositories/balances_repository.dart, providers/balances_provider.dart, utils/balances_error_messages.dart, views/widgets/{balance_summary_card,balance_section,friend_balance_row,balances_empty_state,balances_load_error,balances_shimmer}.dart}`, `lib/features/home/views/widgets/home_header.dart`, `test/balance_summary_test.dart`.

Edited: `app.dart` (add BalancesProvider), `lib/features/expenses/providers/expenses_provider.dart` (add revision counter), `lib/features/expenses/providers/expense_form_provider.dart` (call load with dataChanged flag), `lib/features/home/views/home_screen.dart` (complete redesign: now shows real balances, states, and scroll with pull-to-refresh).

States handled:
- Loading (shimmer on first load).
- Error (inline Retry button).
- "No expenses yet" (with Add expense button) on a brand-new account.
- "All settled up" when everything nets to zero.
- Refresh failed (keeps old data and shows a Snackbar).
- Loaded: summary card and the two friend sections.

`flutter analyze` is clean. `flutter test` passes all 28 tests, including the 4 new balance summary cases. Device tested: light and dark themes, text scale up to 2x, live reloads after save/delete, pull-to-refresh, empty states, and all semantic labels.

## Feature 6: Person detail — built, manually tested, and committed

One friend's pairwise balance with you plus the full shared history (expenses and, once it exists, settlements), reached by tapping a friend row on Home or People.

Decisions (settled in a grilling session, full detail in git history):
- **Not derived from BalancesProvider/ExpensesProvider.** A separate repository and a separate SQL view, so this screen is unaffected by whatever those two change into later (this was an explicit choice over reusing already-loaded data).
- **New SQL view `pair_transactions`** (first schema change since initial setup) — same proportional allocation `pair_balances` uses, but per-transaction, not netted across time, joined to the transaction's own details and a `payers` summary. Lets each history row show the real pairwise slice of that transaction between you and this one friend, not your whole-transaction position (which can involve other people and would be misleading here — the same principle behind Home using `pair_balances_named` over `person_balances`).
- **Summary:** one number, from `pair_balances_named` filtered to the pair — "`[Name]` owes you", "You owe `[Name]`", or "All settled up with `[Name]`".
- **History:** transactions (via `pair_transactions`) and settlements (direct `settlements` query, no new view needed — a settlement is already inherently pairwise) merged and sorted newest first. Settlements are designed in now even though empty until Settle up ships. Settled-but-has-history still shows the full list below the summary, not hidden.
- **Provider scope:** `PersonDetailProvider` is created fresh per screen (not app-wide), loads once, pull-to-refresh, no revision-counter listening — it's a short-lived screen, discarded on navigating back.
- **Actions:** Settle up (always visible when something is owed either way; navigates nowhere yet — shows a "Coming soon" Snackbar until that screen exists) and Remind (opens the OS share sheet with pre-filled text via `share_plus`; there's no phone/email stored for a person — they're just a name, not an account — so the user picks WhatsApp/SMS/email themselves). Both hidden when net is 0 (nothing to settle or remind about).
- **Rows are read-only** (Transaction detail still doesn't exist — same as Activity).
- **Entry points changed:** Home rows and People rows both now navigate here on tap. People's tap-to-rename/delete moved to a trailing `⋮` menu (`PersonMenuButton`, reused on Person detail's app bar too) — extracted the confirm-delete logic out of `PersonSheet` into a shared `confirmAndDeletePerson()` so all three entry points (People's old sheet, the new menu, Person detail) share one delete path.
- **Route:** `/person`, full screen (no bottom nav), same convention as `/expense` and `/settings`. The friend's id and name are passed via `extra` (`PersonRef`), not re-queried — every entry point already has them from the row that was tapped.
- No new unit test: the hard money math now lives in the SQL view, not a pure Dart function: the Dart-side work is just merging and sorting two already-correct lists, which doesn't carry the same silent-wrong-number risk the previous two test exceptions (split math, balance summary) were guarding against.

Files added: `lib/features/person_detail/{models/{person_ref,history_entry}.dart, repositories/person_detail_repository.dart, providers/person_detail_provider.dart, utils/{person_detail_error_messages,remind_message}.dart, views/{person_detail_screen.dart, widgets/{person_summary_card,person_detail_actions,history_tile,person_detail_empty_state,person_detail_load_error}.dart}}`, `lib/features/people/views/widgets/person_menu_button.dart`.

Edited: `docs/supabase_setup.sql` (new `pair_transactions` view), `pubspec.yaml` (added `share_plus`), `lib/core/router/app_router.dart` (`/person` route), `lib/features/home/views/home_screen.dart` (rows navigate to Person detail), `lib/features/balances/views/widgets/{friend_balance_row,balance_section}.dart` (added `onTap`), `lib/features/people/views/people_screen.dart` (tap navigates instead of opening the sheet), `lib/features/people/views/widgets/{person_tile,person_sheet}.dart` (menu button, extracted delete helper).

### Manual test results (real device, real Supabase project)

All tested and passed:
- `pair_transactions` view created and schema cache reloaded.
- Navigate from Home balance row → Person detail screen loads correctly with pairwise balance and full history.
- Navigate from People row → same screen loads correctly.
- Summary card shows correct direction ("owes you" in green when friend owes; "you owe" in red when you owe).
- History rows show correct pairwise amounts and direction for each transaction.
- Remind button opens OS share sheet with correct pre-filled direction-aware text.
- Settle up button shows "Coming soon" Snackbar (placeholder).
- `⋮` menu on both People rows and Person detail app bar: Rename and Delete work.
- Refresh pulls latest balance and history.
- Empty state shows correctly for friends with no shared history.
- Pull-to-refresh works (does not auto-refresh while open — by design).
- All logs present: navigation, repository fetches, provider load/error, Remind/Settle up/menu actions.
- Light and dark themes both render correctly.

### Fix applied during testing

**Sign-flip bug in summary card:** Initially, summary card showed "You owe Dhruv Goyal −₹499.40" (red) while history rows correctly showed "owes you ₹499.40" (green). Root cause: `PersonDetailProvider._netFrom(pair)` compared `pair.creditorId == userId` where `userId` was the raw Supabase **auth** user id, but `creditorId` was the **people-table** id (different UUID namespace). Fix: pass the resolved `result.selfId` to `_netFrom` and compare against it instead of `userId`, matching the correct pattern already used in `BalancesProvider.load()`. Verified with `flutter analyze` (clean) and `flutter test` (all 28 pass).

`flutter analyze` is clean. `flutter test` passes all 28 existing tests. Device testing confirms all features working correctly in light and dark modes.

## Feature 7: Settle up — built, manually tested, and committed

The Settle up screen (full-screen route `/settle`) lets users record payments made outside the app (cash, UPI, etc.) to resolve debts. Opened from Person detail's Settle up button when a balance exists. Amount is pre-filled with the full net owed and capped at it (direction is fixed by the net's sign, so overpaying would invert it). Date defaults to today (no future dates allowed). Note is optional. Saves to `settlements` table.

**Key decisions (from grilling session):**
- **Entry point:** Person detail only. No Home entry point in v1 (no friend picker screen).
- **Direction:** Fixed by the net's sign. No payer swap UI. If they owe you, they pay you. If you owe them, you pay them.
- **Amount:** Hard cap at the net. Cap blocks user typos (overpaying would flip the direction illogically). Users delete and re-enter to fix mistakes.
- **Delete only:** No edit. Deleting and re-entering is simpler than handling edit-mode and cap logic.
- **Refresh:** Person detail reloads on screen pop. Home reloads via a new `SettleUpProvider.revision` counter (like the expenses pattern). No expense code touched.
- **Shared widget:** `_AmountField` moved to `lib/core/widgets/amount_field.dart` (made public) because Settle up reuses it.

**Activity integration (discovered during build):**
Settlements now appear in the Activity tab, merged with expenses and sorted by date. Read via a new `SettleUpProvider` (loads on sign-in, like `ExpensesProvider`). Settlement rows are read-only except for a Delete menu (uses the same confirm dialog as Person detail).

**Files added:** `lib/features/settle_up/{models/{settle_request,settlement}.dart, utils/{settle_math,settle_error_messages}.dart, repositories/settle_up_repository.dart, providers/settle_up_provider.dart, views/{settle_up_screen.dart, widgets/{settle_header,settle_info_banner,settle_bottom_bar}.dart}}`, `lib/core/widgets/{amount_field.dart, confirm_delete_settlement.dart}`, `lib/features/activity/{utils/activity_entries.dart, views/widgets/settlement_tile.dart}`, `test/settle_math_test.dart`.

**Edited:** `lib/core/router/app_router.dart` (added `/settle` route), `lib/app.dart` (added SettleUpProvider, wired BalancesProvider to listen to settlements revision), `lib/features/balances/providers/balances_provider.dart` (added onSettlementsRevision hook), `lib/features/expenses/views/widgets/expense_form_body.dart` (removed _AmountField, import from core), `lib/features/person_detail/providers/person_detail_provider.dart` (exposed selfId), `lib/features/person_detail/views/person_detail_screen.dart` (Settle up button opens /settle, reloads on return, shares confirmDeleteSettlement), `lib/features/person_detail/views/widgets/{history_tile.dart (Delete menu on settlements), person_detail_actions.dart (updated doc)}`, `lib/features/activity/views/activity_screen.dart` (merged expenses + settlements, renders ExpenseTile or SettlementTile).

**Bugs fixed during implementation:** PopupMenuButton value was null (Flutter ignores null selections; fixed with enum value). Sign display (`+₹` and `−₹`) was redundant (label already says direction); removed signs from Person detail summary card, Home balance card, and Home friend rows.

**Tests:** 7 new unit tests in `settle_math_test.dart` for amount validation (cap, decimals, zero) and direction mapping. All 35 tests pass. Manual testing on real device confirmed: full and partial settlements work, delete removes row, Home and Person detail refresh, settlements appear in Activity, light/dark themes, keyboard behaviour.

### Manual test results (real device, real Supabase project)

All tested and passed:
- Settle up screen opens from Person detail with friend's name, direction, and full net amount.
- Amount validation: cap enforced, decimals limited to 2, error text shows only after user types.
- Date picker blocks future dates, allows past.
- Full settlement clears the balance; Settle up and Remind buttons disappear. History shows settlement row.
- Partial settlement leaves remainder. Settle up and Remind still visible.
- Settlement rows in Person detail have Delete menu with confirm dialog. Delete restores balance.
- Settlement rows in Activity tab, merged with expenses, sorted by date. Delete works there too.
- Home reloads after save and delete (no manual refresh needed).
- Light and dark themes render correctly.

## Feature 8: Expense detail — built, manually tested, and committed

Read-only breakdown of one expense, opened by tapping an expense row in Activity (with a Hero into the header card) or in Person detail (plain push, plus a line reconciling that friend's slice with the total). Route `/expense/detail` (full screen), `extra` = `ExpenseDetailArgs`.

Decisions (settled in a grilling session):
- **No new repository/SQL.** The passed `Expense` is only the first frame; every rebuild re-reads it by id from `ExpensesProvider`, so an edit shows up by itself and a delete elsewhere closes the screen ("This expense no longer exists").
- **Layout:** header card (reason, total, date, plain-text link) -> your position -> Paid by -> Split (paid / owes / net per person) -> "Added on" footer.
- **Rows:** you are "You" (verbs agree: "You owe", "Rahul owes"); order = you, then payers by amount, then A-Z; unknown name = "Unknown"; zero net = "settled".
- **Edit / delete** live in the detail app bar (pencil, ⋮ Delete with confirm). The form's own Delete stays. Settlement rows have no detail screen.
- Hero skipped from Person detail and when reduce-motion is on; if it ever looks bad, drop the `heroTag` in `activity_screen.dart` for a plain push.
- Wording note: from Person detail the line reads "Rahul owes you ₹X from this expense (total ₹Y)" (clearer than the originally planned "Your share with Rahul").

Files added: `lib/features/expense_detail/{models/expense_detail_args.dart, utils/expense_detail_rows.dart, views/{expense_detail_screen.dart, widgets/{expense_header_card,expense_position_card,expense_paid_by_card,expense_split_row,expense_missing_state}.dart}}`, `lib/core/widgets/{confirm_delete_expense.dart, hero_flight.dart}`, `test/expense_detail_rows_test.dart` (8 cases: ordering, net kinds, verbs, screen-reader label). Edited: `app_router.dart`, `activity_screen.dart`, `expense_tile.dart` (heroTag), `history_tile.dart` + `person_detail_screen.dart` (expense rows tappable), `expense_form_screen.dart` (uses the shared delete dialog; behaviour unchanged).

Logs: `ExpenseDetail:` open (source, hero), edit tap, delete tap/cancel/result, "no longer exists" close; plus `PersonDetail:` expense row taps.

`flutter analyze` is clean. `flutter test` passes all 43 tests (8 new). Device tested: all entry points work, Hero plays from Activity and skips from Person detail, position card shows correct direction and pairwise line, paid-by and split rows display correctly, edit updates in place, delete works from both detail screen and form, light and dark themes render correctly, text scale up to 2x with no overflow, reduce-motion disables Hero.

### Manual test results (real device, real Supabase project)

All tested and passed:
- Open from Activity: Hero animates from the expense row into the header card, back reverses it smoothly.
- Open from Person detail: plain push, no Hero; the pairwise line shows correctly (direction-aware, with colour matching the position card).
- Header: reason, total, date, and plain-text link all display.
- Position card: "You get back ₹X" (green) for single-payer, "You owe ₹X" (red) for expenses a friend paid, "not involved" (muted) for expenses you're not part of.
- Paid by: single payer shown as one row, multiple payers in order (largest first).
- Split rows: ordered correctly (you first, payers by amount, rest A–Z), each row shows paid, owes, and net with +/− and word ("get back", "owes", "settled"), colours are green and red with full semantic labels.
- Edit: pencil opens the form, save returns to detail and updates all numbers in place.
- Delete from detail: ⋮ → Delete shows confirm, delete succeeds and pops with "Expense deleted" Snackbar, Home and Activity refresh. Cancel keeps the screen open.
- Delete from form while detail is underneath: form's Delete works, screen closes the detail on pop automatically (no frozen state).
- Dark theme renders correctly, all colours remain readable.
- Text scale 2x: no overflow in header, paid-by card or split rows.
- Reduce-motion on: Hero is skipped (no animation on Activity tap), plain push works.

## Settled-up friends on Home and Developer card in Settings

- Home: collapsible "Settled up (N)" section below "You owe", hidden by default, open/closed state saved in `shared_preferences` (`home_settled_expanded`). Settled = shared at least one expense or settlement with you and net balance is 0 (never-transacted friends excluded). Sorted by name, rows tap through to Person detail. Shown below the "All settled up" empty state too; absent when there are none.
- Data: `BalancesRepository.fetchInteractions()` (splits paged by 1000, settlements, people) + pure `settledFriends()` in `balances/models/settled_friends.dart` (unit tested). If this query fails, balances still show (yellow log).
- Settings: Developer card (`settings/views/widgets/developer_card.dart`) with name, tagline, Chandigarh, GitHub/LinkedIn/Instagram/Portfolio/Feedback-email chips, app version. New deps: `url_launcher`, `package_info_plus`; Android `<queries>` for https and mailto.

## Email verification at sign-up (store-release prep) — built and shipped

**Decisions (grilling session for public Play Store / App Store release):**
- Sign-up emails an 8-digit code (`verifyOTP(type: signup)`), same pattern as Forgot password, no deep link. User is signed in only after entering it.
- Signing in with an unverified account does not error: app resends a code automatically and opens the verify screen.
- Resend has a 60-second cooldown (timer starts when screen opens, since a code was just sent).
- Sign-up with already-registered email: with confirmation on, Supabase returns a fake user with empty `identities`; repository detects and shows "This email is already registered".
- SMTP: new app-only Gmail account for now; buy domain and move to Resend before public launch. Supabase email rate limit set to 20/hour to stay under Gmail's ~500/day cap.
- Email OTP expiration set to 600 seconds (10 minutes) to make old codes expire sooner.
- No Google/Apple sign-in, no change-password / change-email, no CAPTCHA in v1.
- Rate limits verified: token verification 30 per 5 min per IP (blocks code guessing), sign-up/sign-in 30 per 5 min per IP (blocks brute-force).

**Code changes:**
- New `features/auth/views/verify_email_screen.dart`: code entry screen, 60s resend timer, back button support.
- Route `/verify-email` added to router (counts as auth route in guard, so unauthenticated users can access it).
- `AuthRepository`: added `verifySignUpCode(email, code)` and `resendSignUpCode(email)`.
- `AuthProvider`: `signUp()` and `signIn()` now return `AuthStep` enum (`done`, `needsVerification`, `failed`). Added `verifySignUp()` and `resendSignUpCode()` methods.
- `AuthScreen`: detects `AuthStep.needsVerification` and pushes `/verify-email` with email as extra.
- Console logs: `AuthRepository:`, `AuthProvider:`, `AuthScreen:`, `VerifyEmailScreen:` prefixes. Codes never logged.
- `flutter analyze` clean, all 48 tests pass.

**Setup required in Supabase (manual, done by user):**
1. Turn **on** "Confirm email" under Authentication → Sign In / Providers.
2. Edit "Confirm signup" template under Authentication → Email Templates: `<p>Your code is: <strong>{{ .Token }}</strong></p>`.
3. Set "Email OTP expiration" to 600 seconds (10 min) under Authentication → Sign In / Providers → Email.
4. Set "Rate limit for sending emails" to 20/hour under Authentication → Rate Limits.
5. Switch SMTP to new app-only Gmail account with its own app password (optional for testing, required before launch).

**Manual test checklist (run before release):**
1. Sign up → verify screen opens → enter 8-digit code from email → land on Home with "Me" row created.
2. Wrong code → "Invalid or expired code" Snackbar, stay on screen.
3. Resend button disabled during 60s countdown, then enabled.
4. Close app during sign-up before entering code → reopen → sign in with same email/password → verify screen opens with auto-resent code → new code works.
5. Sign up again with already-registered email → see "This email is already registered. Try signing in" → no verify screen.
6. Fewer than 8 digits in code → inline validation error.
7. Forgot password flow still works end-to-end.

## Launch prep — done

- **Delete account:** Edge Function `docs/supabase/functions/delete-account/` (deployed via dashboard paste, not CLI). Identifies the caller from their JWT, re-checks the password server-side, then deletes the user's rows in order (`settlements` → `transactions` → `people`, splits cascade with their transaction) before deleting the auth user. The first version relied on the `auth.users` cascade alone and failed (500: `people` is referenced with `ON DELETE RESTRICT`, checked immediately); fixed by the explicit per-table order above. Settings has a "Danger zone" sheet with password confirmation; wrong-password and other errors show inline (`errorText`), not as a Snackbar, so they stay visible above the keyboard.
- **Privacy + deletion pages:** live on GitHub Pages from the separate `xpertsplit-site` repo (source copy in `docs/site/`, gitignored here). Settings has a "Privacy policy" row and sign-up has a privacy-policy link; both open `lib/core/constants/app_links.dart`'s URL.
- **Email:** app-only Gmail (`xpertsplit.support@gmail.com`) as SMTP, via an App Password. No domain purchased, no Resend — explicit decision.
- **Keep-alive:** cron-job.org ping every 2 days (tested, 200).
- **Backups:** weekly gpg-encrypted `pg_dump`, kept 8 weeks, in the separate private `xpertsplit-backups` repo (reference workflow in `docs/backups/backup.yml`, gitignored). Workflow run and decrypt both tested.
- Full manual steps for all of the above are in `docs/SETUP_STEPS.md` and `docs/debugging and build guide/BUILD_GUIDE.md`; the original launch-prep checklist (all items now done) has been removed.

v1 is feature-complete and store-ready.

## Release: published to Google Play (v1.0.0)

- **Live on the Play Store** (Android), package `com.anamiapps.xpertsplit`. `pubspec.yaml` is at `1.0.0+3`; every new Play upload needs a higher `+` number.
- **Signing:** release builds are signed with the upload key via `android/key.properties` + `android/xpertsplit-upload-keystore.jks` (alias `upload`), both git-ignored (commit `build(android): wire real release signing, drop debug-key fallback`). `build.gradle.kts` falls back to the debug key only when `key.properties` is missing (fresh checkout). Back up the keystore and its passphrase: losing them blocks future updates.
- **Build:** `flutter build appbundle --release --dart-define-from-file=env.json`; upload `build/app/outputs/bundle/release/app-release.aab`.
- **Store assets:** `play-store-assets/` (512 px app icon, feature graphic).
- **Next steps if continuing:** iOS release, simplify-debts screen, custom email domain, plus the items under "Still optional".
- A resume-oriented summary of the whole project is in `docs/RESUME_KNOWLEDGE_SOURCE.md`.

## Postponed (not planned now, maybe later)

- Android 12+ dark-mode splash flash: code's in (`values-v31`/`values-night-v31` styles), not visually re-verified on a real API 31+ device.

## Still optional

- Simplify-debts screen (greedy algorithm from `PROJECT_CONTEXT.md` section 5).
- Cross-feature import audit: move `PersonMenuButton` from `features/people` to `lib/core/widgets/`.
- Later ideas, out of v1 scope: receipt upload, offline cache, groups/categories, multi-currency.

Notes:
- Android `INTERNET` permission: checked, already present in `android/app/src/main/AndroidManifest.xml` (the release/`main` manifest, not just debug). Nothing to do before release.
- Android splash flash in dark mode: fixed. Root cause was Android 12+ (API 31+) showing its own system splash via `android:windowSplashScreenBackground` before `LaunchTheme` ever applies; that attribute wasn't set, so it defaulted to white regardless of theme. Added `values-v31/styles.xml` (`#F6F7FB`, light surface) and `values-night-v31/styles.xml` (`#0B1426`, dark surface) overrides. Not yet visually re-verified on an API 31+ device (needs that to see the flash is gone).
- Delete-blocked-for-history pre-check (hide/disable Delete before the DB rejects it): left as-is by decision. Current behaviour (DB rejects with FK `23503`, friendly Snackbar) already works and was manually tested; revisit only if it becomes an actual pain point.
