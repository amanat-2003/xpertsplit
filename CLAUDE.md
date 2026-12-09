.agents/AI_GUIDELINES.md

# Project state

XpertSplit v1.0.0 (versionCode 3, `com.anamiapps.xpertsplit`) is **published on the Google Play Store** (Android). iOS is not released. v1 is feature-complete; any change from here is a post-release update.

Read first in a new session: `docs/WORK_DONE_TILL_NOW.md` (what exists and the settled decisions), `docs/PROJECT_CONTEXT.md` (product and accounting logic), `docs/supabase_setup.sql` (database source of truth). Resume/portfolio facts: `docs/RESUME_KNOWLEDGE_SOURCE.md`.

- Stack: Flutter, Provider, go_router, Supabase. Money is integer paise, INR only. Do not change the DB schema without asking.
- Live app, live database: schema or auth changes affect real users. Keep changes backward compatible.
- Release: bump `version` in `pubspec.yaml` (the number after `+` must increase for every Play upload), then see `docs/debugging and build guide/BUILD_GUIDE.md`. Release signing uses the git-ignored `android/key.properties` and `android/xpertsplit-upload-keystore.jks`. Never commit or overwrite them.
- Secrets: `env.json` is git-ignored. Never put the Supabase service-role key in the app.
- Testing: manual on a real device guided by console logs, plus unit tests only for money maths (`flutter test`, 48 passing). Run `flutter analyze` before finishing.
