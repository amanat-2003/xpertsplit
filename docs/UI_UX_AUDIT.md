# UI/UX Audit (pre-redesign)

Scope: theme, typography, colour, layout, components, motion, accessibility, and the light/dark requirement. Based on the 8 screenshots (sign in, sign up, reset password, Home, People, add/edit sheet) and a read of all of `lib/` (1,737 lines, about 25 files). Nothing has been changed yet.

## 1. Summary

The app has no design system. The whole look is `ColorScheme.fromSeed(Colors.teal)` plus Material 3 defaults, with a few `fontWeight: w800` overrides on top. It reads as an unstyled Flutter template, and that explains most of the "I don't like it". The code is clean, and that makes the fix cheap: there are zero hardcoded colours or font sizes outside the theme, so one rewrite of `app_theme.dart` plus a handful of small widget edits changes the entire app.

Biggest problems, in order of impact:
1. Typography: no font is chosen, so the app renders in whatever the phone's system font is.
2. No dark theme at all.
3. Generic teal Material look, with no brand and no hierarchy.
4. Home is a placeholder, and the screens that matter (balances, expenses) don't exist yet, so there is nothing to design the core experience around.
5. Several guideline items from `.agents/AI_GUIDELINES.md` are not implemented.

## 2. Findings

### 2.1 Typography (your main complaint, confirmed)

- `app_theme.dart` sets no `fontFamily`, no `textTheme`, no font assets (`pubspec.yaml` has no `fonts:` section, no `assets/` folder, no `google_fonts`).
- Result: the font is device-dependent. In your screenshots it renders as the Xiaomi system font (MiSans-like). On a Pixel it would be Roboto, on iOS San Francisco. The app has no consistent identity, and you can't design against it.
- Weight is the only differentiator. Headings are `displaySmall` forced to `w800`. This gives heavy, blunt titles ("Welcome back", "Hi, Amanat Singh") with no mid-level hierarchy: subtitle and body are the same plain weight and the same dark grey.
- The headline size is the same on every screen (the `displaySmall` default, 36sp), regardless of screen importance. A title on the People screen is as big as the auth hero.
- Money has no number style. This is a finance app, and amounts will be the most-read text. Right now there is no tabular-figure (monospaced digit) setting, so columns of amounts won't align, and no size or weight scale for amounts (hero balance, row amount, small caption).
- Letter spacing is untouched, and large bold text with default tracking looks loose.
- Inconsistent sizing in places: `TextStyle(fontSize: 18)` in the empty prompt and a bare `TextStyle(fontWeight: w600)` in `PersonTile` bypass the text theme.

### 2.2 Colour

- Seed `Colors.teal` generates the standard Material 3 teal tonal palette. It is competent but looks identical to thousands of default Flutter apps.
- Screenshots show: near-white mint background, dark teal buttons, mint-green avatars and FAB. Everything is the same hue, so nothing stands out. Surfaces, containers, nav bar and sheet are all faintly tinted greys with very low separation (the nav bar and the page are nearly the same colour).
- No semantic colours. A splitting app needs them from day one: "you are owed" (positive), "you owe" (negative), "settled" (neutral). The only semantic colour that exists is the error red. Green/red alone also fail colour-blind users, so pair them with a sign (+/-) and wording.
- Primary teal at full strength on large pill buttons is heavy. The accent is used for everything (buttons, links, badges, avatars) instead of being saved for the one primary action per screen.
- Contrast was not checked anywhere. Needs a pass for both themes (WCAG AA: 4.5:1 body text, 3:1 large text and UI components). Likely weak spots: the "You" badge (grey text on pale teal), the hint/label grey on the mint background, the disabled input.

### 2.3 Light and dark theme

- `AppTheme` only has `light()`. `MaterialApp.router` is given `theme:` only, with no `darkTheme` and no `themeMode`, so the app ignores the system dark setting.
- Hardcoded-colour check: no `Colors.*` or `Color(...)` outside the theme, so dark mode is straightforward. The only places that need attention are the shimmer (`PeopleListShimmer`, uses `surfaceContainerHighest` and `surface`, should work but must be re-checked) and the snackbar (`scheme.error` background).
- Need: system / light / dark switch (the choice should persist), a dark palette designed on purpose (not an auto-inverted one), and status bar / navigation bar icon colours that follow the theme. There is no `SystemChrome` or `AnnotatedRegion` usage anywhere.
- Note for the Android app: `values-night` exists in `android/` (the Flutter template default). Check that the native splash screen matches the new background colour in both modes, or the app will flash white on launch in dark mode.

### 2.4 Layout and spacing

- Every number is hardcoded (`EdgeInsets.all(24)`, `SizedBox(height: 16/32/8)`), with no spacing scale. It works today but will drift as screens are added.
- Auth screens: content is vertically centred, which leaves the top third of the screen empty and puts the form behind the keyboard's reach on small devices. There is no logo, illustration or brand moment on sign in/up. It is just a title and fields.
- Reset password is the same form with a back arrow floating in the corner and nothing else; the screen feels unfinished.
- Sign-in/sign-up toggle is a small text link at the bottom. Easy to miss, and it carries all the weight of "new user".
- People screen: AppBar title is small and left-aligned and the list is flat `ListTile`s with no grouping, dividers, or card surfaces. The "You" row sits in the same list as everyone else, with no visual distinction beyond a chip. Only 2 rows and the screen is 90% empty; the empty state ("Add your first friend", shown only when the list has 1 or fewer people) is plain text with no icon or illustration.
- Home: placeholder. Centred greeting plus a Log out button. This screen will carry the most important information (who owes whom) and currently has no structure at all.
- Log out is a prominent button in the middle of Home. Account actions should live in a profile/settings place, not on the main screen.
- The FAB ("Add" with a person icon) sits over the bottom-right and competes with the nav bar. A finance app's primary action will become "Add expense", so the nav and FAB layout needs a decision (see section 4).

### 2.5 Components

- Inputs use `OutlineInputBorder()` with default grey, a boxy Material 2 look. Border radius (4) doesn't match the 26dp-radius pill buttons, so two shape languages sit side by side.
- Buttons: full-pill `FilledButton` at height 52 is fine, but the radius is the M3 default stadium and nothing else in the app matches it. The loading spinner replaces the label with no width animation.
- Password field uses the filled eye icon (visibility = "currently hidden", which is the common ambiguity). OK but heavy; use an outlined icon.
- Chip for "You": a full `Chip` widget in a list tile trailing slot is oversized and has outline/density quirks. A small custom badge fits better.
- Avatars: single colour for everyone (`primaryContainer`). With 10+ friends the list becomes a wall of identical mint circles. Deterministic per-person colours (from the name or id hash) are the standard fix and help people scan.
- Bottom sheet: has a drag handle (good, per guidelines) but a plain surface and no max height/rounded-corner customisation. The Delete action is a bare red text button directly under Save, a mis-tap risk. Make it visually distinct, or move it into the header as an icon/overflow.
- Dialog: default M3 `AlertDialog`, "Delete" is not styled as destructive.
- Snackbar: error is a full red slab (`scheme.error` background) across the bottom, floating but not inset or rounded to match the app, and it covers the nav bar. No icon, no success style (info uses the default dark grey).
- Navigation bar: default M3 pill indicator in a pale colour; the selected state is subtle (the indicator colour is almost the bar colour in your screenshots). Labels are always visible, fine.
- AppBar: default, not used consistently (People has it, Home and auth screens don't).

### 2.6 Motion and feedback

- Present: haptics on submit/FAB/save/delete/nav selection (good), shimmer on first People load (good).
- Missing from `AI_GUIDELINES.md`: Hero transitions, bouncy tap scale, parallax, Lottie/Rive, custom pull-to-refresh, sticky headers, hide-on-scroll FAB, swipe gestures (the swipe-to-delete was explicitly dropped by a decision in the People feature), draggable (resizable) bottom sheets. The `BackdropFilter`/glassmorphism count is 0, haptics 8, Hero 0.
- Page transitions are the default platform ones for all routes. Nothing is custom. The sign-in to Home change is an instant swap.
- No list animations: adding, renaming and deleting a person pops the row in with no insert/remove animation.
- Loading buttons swap label for a spinner with no transition.

### 2.7 Accessibility

- Touch targets: mostly fine (52dp buttons). The "Forgot password?" and the toggle `TextButton`s are the default 48dp-tall, fine, but tight against other elements.
- Text scaling: no checks, and large bold titles at 36sp times a user's 1.3x font scale will wrap or overflow the 420dp column on small phones. Need to test at 1.0, 1.3, 2.0.
- Colour contrast: see 2.2.
- Colour-only meaning: not yet an issue, will be for balances (see 2.2).
- No semantic labels on the visibility toggle, avatar, or the FAB beyond the visible label. Minor.
- Reduce-motion: not respected, relevant once animations are added.

### 2.8 Consistency and polish

- Two stale or odd items in the screenshots: the last screenshot (7:51) says "6-digit code" while the code says 8 (it's an old build, already fixed by the OTP-length fix, not a current bug).
- Titles: sentence case everywhere ("Welcome back", "Create account"), consistent. Good. Keep it.
- Copy is fine and short. No change needed except the empty state.
- Error text in forms is the default red under the field and the layout jumps when it appears (field height changes). Reserve the helper space or animate.

## 3. Conflicts and risks in `AI_GUIDELINES.md` worth flagging

The guideline asks for glassmorphism, oversized bold type, parallax, Lottie/Rive, Hero everywhere and bouncy micro-interactions. Applied everywhere these will hurt a money app:
- Glassmorphism (`BackdropFilter`) is expensive on mid-range Android and gives poor, hard-to-verify contrast, especially in dark mode. Use it in 1 or 2 places only (bottom nav bar, sheets), over a solid fallback.
- Oversized bold type is good for headings and balances, but not for body or list rows.
- Parallax and Rive/Lottie add dependencies and weight; they only pay off on a hero or empty-state moment (e.g. sign-in header, empty Home). Skip parallax; consider one Lottie for the empty state.
- Hero animations only make sense once there are list-to-detail transitions (person to person detail, transaction to detail). Add them with those screens.

Proposal: keep the guideline, interpret it as "premium feel in key moments, calm and legible everywhere else". Say if you want the full list applied literally.

## 4. Recommended direction (for your approval)

These are recommendations; items marked **Decision** need your call.

### 4.1 Typography
- Use one family, bundled as font assets (not fetched at runtime: works offline, no flash of fallback text, no network call). **Decision: family.** My pick is **Plus Jakarta Sans** (friendly, geometric, good bold weights, supports tabular figures) for everything. Alternatives: Inter (neutral, most legible for numbers), Manrope (slightly more technical), DM Sans.
- Define a full `TextTheme`: display (hero balance and auth), headline (screen titles), title (rows), body, label, plus a dedicated `amount` style with tabular figures. Titles w700, not w800 everywhere, and tighter tracking on large sizes.
- Fix all `TextStyle(fontSize:)` bypasses to use the theme.

### 4.2 Colour
- Replace the stock teal with a custom, hand-tuned `ColorScheme` (not just a different seed) for light and dark, with: one brand accent, neutral surfaces with real elevation steps, and semantic `owed` (positive), `owe` (negative) and `settled` colours as a `ThemeExtension`, with AA contrast checked in both modes.
- **Decision: accent hue.** Options: (a) deep green/teal, kept but refined (money, trust, matches current identity), (b) indigo/violet (modern fintech), (c) warm coral or amber on a dark neutral. My pick is (a) refined, with brighter, desaturated variants for dark mode. Say if you want a change of direction.
- Use accent sparingly: one primary action per screen.

### 4.3 Light and dark
- Add `AppTheme.dark()`, `themeMode` (system by default, with a Settings toggle: System / Light / Dark, persisted), and `SystemUiOverlayStyle` tied to the theme. This needs a place for the setting: a small Settings/Profile screen (also the right home for Log out). **Decision: where the Settings entry lives** (third bottom-nav tab, or an avatar button in the Home header). My pick is a header avatar button on Home, so the nav stays at Home / People / (later) Activity.
- Dark surfaces: dark grey (not pure black) with raised steps, desaturated accent, and primary text at about 87% white to avoid glare.

### 4.4 Component theming (all in `app_theme.dart`)
- One shape language: a single corner radius family (e.g. 12 for inputs and cards, 16 for sheets, full for pills only on primary buttons).
- Filled-style inputs (soft surface, no heavy outline, accent border on focus) instead of the default outlined box.
- Themed buttons, nav bar (stronger selected state), app bar, bottom sheet (rounded top, resizable), dialog (destructive action styled red), snackbar (inset, rounded, icon, success/error/info variants), chip/badge, list tile, divider, page transitions.

### 4.5 Screen-level changes
- Auth: top-weighted layout with a brand moment (logo mark, one illustration or gradient header), a clearer sign-in/sign-up segmented toggle at the top instead of a small bottom link, and a proper reset-password screen with a progress hint (email, then code).
- Home: build as real content once balances exist (hero card: "You are owed / You owe / Net", then a list of balances). For now, restyle the placeholder with the new header and move Log out to Settings. **Decision: whether to redesign Home now or together with the Home-balances feature** (see section 6).
- People: large title header that collapses on scroll, grouped list in a rounded card, deterministic avatar colours, a smaller "You" badge, a designed empty state (icon, one line, button), list insert/remove animations.
- Sheet: Delete moved away from Save and styled as a destructive secondary action.

### 4.6 Motion
- Bouncy tap-scale on primary buttons and list rows, short fade/slide page transitions, animated insert/remove in lists, animated button loading state. Honour the system "remove animations" setting. Add Hero and parallax only where the guideline fits (see section 3).

### 4.7 Accessibility baseline (applied in the redesign)
- AA contrast checked in both themes, text-scale tested at 1.3x and 2.0x, +/- signs and words next to balance colours, semantic labels on icon-only controls.

## 5. Proposed implementation plan (after you approve)

Each step is verified by running the app on your device and checking the screenshots in both light and dark, plus `flutter analyze`:
1. Fonts: add the font files and `pubspec.yaml` entries, `TextTheme` plus `amount` style. Verify: every screen renders in the chosen font on your Xiaomi.
2. `AppTheme` rewrite: light and dark `ColorScheme`, semantic colour extension, component themes, `app.dart` wiring (`darkTheme`, `themeMode`), status bar styling. Verify: toggling the system dark mode flips the whole app, with no unthemed widget.
3. Theme mode setting: persistence plus a minimal Settings screen (also receives Log out). Needs one small dependency for storage (`shared_preferences`).
4. Restyle existing screens: auth (3 screens), Home placeholder, People, sheet, dialog, snackbar, nav bar.
5. Motion and polish pass (tap scale, list animations, transitions), then an accessibility pass.

Rough size: steps 1 to 2 are small (mostly one file), 3 is small, 4 touches about 10 files, 5 about 5 files. No database or business-logic changes.

## 6. Open decisions

1. Font family (default pick: Plus Jakarta Sans).
2. Accent hue (default pick: refined deep green/teal).
3. Settings entry point (default pick: avatar button on Home header) and whether to add `shared_preferences` for the theme choice.
4. Redesign the Home placeholder now, or leave it minimal until the Home-balances feature is built (default pick: minimal restyle now, full design with balances).
5. How literally to apply the glassmorphism, parallax, Lottie and Hero items from `AI_GUIDELINES.md` (default pick: sparingly, per section 3).
