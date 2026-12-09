# Build Guide

All commands below assume `env.json` exists in the project root (see `docs/SETUP_STEPS.md`, step 4). Without `--dart-define-from-file=env.json`, the app has no Supabase keys and won't start.

## Debug (run on a device/emulator)

```bash
flutter run --dart-define-from-file=env.json
```

In VS Code: use the **xpertsplit** launch config (Run and Debug panel). It already includes this flag — see `.vscode/launch.json`.

## Release: APK (for direct install / sideloading)

```bash
flutter build apk --release --dart-define-from-file=env.json
```

Output: `build/app/outputs/flutter-apk/app-release.apk`

Split per device ABI (smaller files, for sharing manually):

```bash
flutter build apk --release --split-per-abi --dart-define-from-file=env.json
```

## Release: App Bundle (for Google Play upload)

```bash
flutter build appbundle --release --dart-define-from-file=env.json
```

Output: `build/app/outputs/bundle/release/app-release.aab`

### Play Store release steps

1. Bump `version` in `pubspec.yaml`. The number after `+` (versionCode) must be higher than the last upload (currently `1.0.0+3`).
2. Make sure `android/key.properties` and `android/xpertsplit-upload-keystore.jks` exist locally (git-ignored, never commit). Without them the build silently falls back to the debug key, which Play must not receive.
3. Build the `.aab` with the command above.
4. Optional check that it is signed with the upload key: `keytool -printcert -jarfile build/app/outputs/bundle/release/app-release.aab`.
5. Play Console -> Production (or a testing track) -> create release -> upload the `.aab`.

## iOS

```bash
flutter build ios --release --dart-define-from-file=env.json
```

Then archive and upload via Xcode as usual.

## Checklist before a release build

- [ ] `env.json` has the correct (production) Supabase URL and anon key.
- [ ] Ran `docs/SETUP_STEPS.md` on that Supabase project (schema, auth settings, SMTP, email template).
- [ ] `flutter analyze` is clean.
- [ ] Tested sign up, sign in, sign out, and forgot password on a real device build, not just debug.

## Common mistake

Forgetting `--dart-define-from-file=env.json` on a build command. The build succeeds but the app logs (red) "Supabase keys missing" on launch and refuses to start. If that happens, rebuild with the flag included.
