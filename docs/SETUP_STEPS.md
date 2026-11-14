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
2. **Confirm email**: turn it **OFF** (v1 decision). Sign-up then logs the user in immediately.
3. **Minimum password length**: set to **8**.
4. **Anonymous sign-ins**: keep **OFF**. We do not use them.
5. Do not enable the Phone provider. Phone login is out of scope.

### Forgot password (email code)

The app resets passwords with a 6-digit code sent by email (no deep link).

1. Go to **Authentication** -> **Email Templates** -> **Reset Password**.
2. Replace the body with a template that shows the code, for example:

```html
<h2>Reset your password</h2>
<p>Your code is: <strong>{{ .Token }}</strong></p>
```

3. Click **Save**. The template must contain `{{ .Token }}`. If it only has the link (`{{ .ConfirmationURL }}`), the user will not get a code.
4. Optional but recommended: set up **custom SMTP** (**Project Settings** -> **Authentication** -> **SMTP Settings**). The built-in mailer only allows a few emails per hour, so you may hit the limit while testing.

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

1. Sign up in the app with a name, email and password (8+ characters).
2. Supabase -> **Authentication** -> **Users**: the new user should be listed.
3. Supabase -> **Table Editor** -> **people**: one row with your name and `is_self = true`.
4. Sign out, then sign in again. You should land on the Home screen with your name and email.
5. Close and reopen the app. You should stay signed in.
6. Sign out. On the sign-in screen tap **Forgot password?**, enter your email and tap **Send code**.
7. Check your inbox for the 6-digit code. Enter it with a new password (8+ characters). You should land on Home, signed in.
8. Sign out and sign in with the new password.

## Notes

- Free tier: the project pauses after about a week of inactivity. Resume it from the dashboard.
- Android release builds need the `INTERNET` permission in `android/app/src/main/AndroidManifest.xml`. The default Flutter template only adds it for debug builds. This will be added in code.
- Email confirmation is not in v1. To add it later you need a deep link (or an OTP flow) and custom SMTP.
