# Setup Steps (manual)

Things you must do yourself in Supabase and on your machine. The app code cannot do these.

## 1. Supabase: create the database

1. Open your Supabase project -> **SQL Editor** -> **New query**.
2. Paste the whole content of `docs/supabase_setup.sql` and click **Run**.
3. Check **Table Editor**: you should see `people`, `transactions`, `splits`, `settlements`.

Run this file only once. Running it again will fail because the tables already exist.

## 2. Supabase: configure email + password login

Go to **Authentication** -> **Sign In / Providers** (menu names can move slightly between dashboard versions).

1. **Email** provider: make sure it is **enabled**.
2. **Confirm email**: turn it **ON**. Sign-up then emails an 8-digit code, and the user is signed in only after entering it. The email template must be edited to show the code (see "Email verification at sign-up" below).
3. **Minimum password length**: set to **8**.
4. **Anonymous sign-ins**: keep **OFF**. We do not use them.
5. Do not enable the Phone provider. Phone login is out of scope.

### Forgot password (email code)

The app resets passwords with an 8-digit code sent by email (no deep link). Supabase generates this code itself (as `{{ .Token }}`); its length isn't something we configure.

**Custom SMTP is required for this.** Supabase only lets you edit the email template (to show the code) once custom SMTP is set up. Without it, the default template only sends a link, not a code.

#### Step A: Create a Gmail App Password

1. On your Google account, turn on **2-Step Verification** (Google Account -> Security), if not already on.
2. Go to [myaccount.google.com/apppasswords](https://myaccount.google.com/apppasswords).
3. Create an app password (name it e.g. "XpertSplit Supabase"). Google shows a 16-character password.
4. Copy it. This is not your normal Gmail password, and Google shows it only once.

#### Step B: Add SMTP in Supabase

1. Go to **Project Settings** -> **Authentication** -> **SMTP Settings** (or **Auth** -> **Settings** -> **SMTP Provider**, depending on dashboard version).
2. Turn on **Enable Custom SMTP**.
3. Fill in:
   - **Sender email**: your Gmail address
   - **Sender name**: `XpertSplit`
   - **Host**: `smtp.gmail.com`
   - **Port**: `587` (double check this — a wrong port is a common mistake and causes requests to hang)
   - **Username**: your Gmail address
   - **Password**: the 16-character app password from Step A
4. Click **Save**, and send a test email if the dashboard offers it.

Gmail SMTP allows about 500 emails/day, which is enough for personal use.

**After saving, wait about a minute before testing.** Supabase reloads its auth service when SMTP settings change, and any request made during that reload fails with a `504 context deadline exceeded` (visible in Dashboard -> Logs -> Auth Logs). This looks like a broken config but isn't — it clears up on its own once the reload finishes.

#### Step C: Edit the Reset Password template

1. Go to **Authentication** -> **Email Templates** -> **Reset Password**.
2. Replace the body with a template that shows the code, for example:

```html
<h2>Reset your password</h2>
<p>Your code is: <strong>{{ .Token }}</strong></p>
```

3. Click **Save**. The template must contain `{{ .Token }}`. If it only has the link (`{{ .ConfirmationURL }}`), the user will not get a code.

### Email verification at sign-up

Uses the same custom SMTP as Forgot password (Steps A and B above). For launch, create a **new Gmail account used only by the app** (not your personal one) and use it for the app password, so a Google flag on it cannot hurt your personal account. Buy a domain and move to a proper sender (e.g. Resend) before the public launch.

1. **Authentication** -> **Email Templates** -> **Confirm signup**.
2. Replace the body so it shows the code, for example:

```html
<h2>Confirm your email</h2>
<p>Your code is: <strong>{{ .Token }}</strong></p>
```

3. Click **Save**. The template must contain `{{ .Token }}`.
4. **Authentication** -> **Rate Limits**: lower the emails-per-hour limit (e.g. to 10) so a bot cannot burn through Gmail's ~500/day cap.

The app side needs no config: unverified accounts that try to sign in get a fresh code automatically (see `docs/WORK_DONE_TILL_NOW.md`).

## 3. Supabase: copy the project keys

1. Go to **Project Settings** -> **API** (or **API Keys**).
2. Copy the **Project URL**.
3. Copy the **anon / publishable** key. Never use the `service_role` / secret key in the app.

## 4. Local: create `env.json`

1. In the project root, copy `env.example.json` to `env.json`.
2. Fill in your values:

```json
{
  "SUPABASE_URL": "https://YOUR-PROJECT.supabase.co",
  "SUPABASE_ANON_KEY": "YOUR-ANON-KEY"
}
```

3. `env.json` is git-ignored. Never commit it. Only `env.example.json` (blank values) is committed.

## 5. Run the app

```bash
flutter pub get
flutter run --dart-define-from-file=env.json
```

For VS Code or Android Studio, add `--dart-define-from-file=env.json` to the run arguments.

## 6. Check that login works

1. Sign up in the app with a name, email and password (8+ characters). The app opens the **Verify your email** screen. Enter the 8-digit code from your inbox. You land on Home.
2. Supabase -> **Authentication** -> **Users**: the new user should be listed, with a confirmed email.
3. Supabase -> **Table Editor** -> **people**: one row with your name and `is_self = true`.
4. Sign out, then sign in again. You should land on the Home screen with your name and email.
5. Close and reopen the app. You should stay signed in.
6. Sign out. On the sign-in screen tap **Forgot password?**, enter your email and tap **Send code**.
7. Check your inbox for the 8-digit code. Enter it with a new password (8+ characters). You should land on Home, signed in.
8. Sign out and sign in with the new password.

## Notes

- Free tier: the project pauses after about a week of inactivity. Resume it from the dashboard.
- Android release builds need the `INTERNET` permission in `android/app/src/main/AndroidManifest.xml`. The default Flutter template only adds it for debug builds. This will be added in code.
- Email confirmation is ON (code-based, no deep link) and needs custom SMTP.
