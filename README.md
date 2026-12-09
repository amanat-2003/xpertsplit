# XpertSplit

**A personal expense splitter, Splitwise-style, built with Flutter and Supabase.**

Log what you spend with friends, split it four different ways, and always know who owes whom — without making your friends create an account.

**[Get it on Google Play](https://play.google.com/store/apps/details?id=com.anamiapps.xpertsplit)**

[![Flutter](https://img.shields.io/badge/Flutter-3.41-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.11-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![Supabase](https://img.shields.io/badge/Supabase-Postgres-3ECF8E?logo=supabase&logoColor=white)](https://supabase.com)
[![Tests](https://img.shields.io/badge/tests-48%20passing-brightgreen)](test/)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![Get it on Google Play](https://img.shields.io/badge/Google%20Play-published-414141?logo=googleplay&logoColor=white)](https://play.google.com/store/apps/details?id=com.anamiapps.xpertsplit)

---

## Why

Splitting shared expenses is easy to track badly and hard to track well. Most apps make this worse by requiring everyone involved to sign up. XpertSplit flips that: **friends are just names**, not accounts. Only the app owner logs in; everyone else is a row in a table. All the balance math — who paid what, who owes whom, and how to settle it with the fewest payments — happens in the database, computed from facts, never stored as a number that can drift out of sync.

## Features

- **Expenses** — add, edit, delete, with a reason, amount, date, and an optional link (receipt, order page, map)
- **Four split modes** — equally, by exact amount, by percentage, or by shares, with one or several payers
- **Balances** — real-time totals for "you are owed" and "you owe", per-friend and system-wide
- **Person detail** — the full pairwise history and balance with one friend, plus a one-tap reminder via the OS share sheet
- **Settle up** — record a real-world repayment (cash, UPI, etc.) against a balance
- **Activity feed** — every expense and settlement, merged and grouped by month
- **Accounts** — email + password sign-up with an 8-digit email verification code, forgot-password by code, and in-app account deletion
- **Polish** — light/dark themes with a hand-tuned navy/kesari/gold palette, haptics, shimmer loading states, and full screen-reader labels

## Tech stack

| Layer | Choice |
|---|---|
| App | [Flutter](https://flutter.dev) — single codebase, Android shipped, iOS buildable |
| State | [Provider](https://pub.dev/packages/provider) |
| Routing | [go_router](https://pub.dev/packages/go_router) with a bottom-nav shell and an auth guard |
| Backend | [Supabase](https://supabase.com) — Postgres, Auth, Row Level Security, RPC functions, one Edge Function |
| Money | Integer paise (`bigint`), never floats; balances computed by SQL views, never stored |

The database does the heavy lifting on correctness: a deferred constraint trigger rejects any transaction whose paid/owed totals don't match, composite foreign keys keep every row scoped to its owner, and Row Level Security means one user's data is never reachable by another — even through a bug in the app.

## Project structure

```
lib/
  core/        # theming, router, shared widgets/providers/utils — used by 2+ features
  features/    # feature-first: auth, people, expenses, activity, balances,
               # home, person_detail, settle_up, expense_detail, settings
docs/
  PROJECT_CONTEXT.md          product spec and accounting logic
  supabase_setup.sql          database schema (source of truth)
  WORK_DONE_TILL_NOW.md       build log, decisions, release history
  SETUP_STEPS.md              Supabase dashboard + SMTP setup
  debugging and build guide/  local run, build and release steps
  RESUME_KNOWLEDGE_SOURCE.md  project summary for resumes/interviews
```

Repository layer only talks to Supabase; providers hold state; widgets stay pure (`build()` returns UI only — no API calls or mutations). Anything used by more than one feature lives in `lib/core/`, never duplicated inside a feature folder.

## Getting started

```bash
flutter pub get
cp env.example.json env.json   # fill in your Supabase URL + anon key
flutter run --dart-define-from-file=env.json
```

Full setup (creating the Supabase schema, auth/email config) is in [`docs/SETUP_STEPS.md`](docs/SETUP_STEPS.md). Build and release steps are in [`docs/debugging and build guide/BUILD_GUIDE.md`](docs/debugging%20and%20build%20guide/BUILD_GUIDE.md).

## Testing

```bash
flutter analyze   # clean
flutter test      # 48 tests, covering split math, balance summaries, settle-up validation
```

This project is tested manually on a real device for UI flows (guided by structured, coloured console logs), with unit tests reserved for logic where a wrong number would otherwise be silent — splitting, balances, and money math.

## Docs

| Doc | What's in it |
|---|---|
| [`CLAUDE.md`](CLAUDE.md) | Current project state and rules for working on it |
| [`docs/PROJECT_CONTEXT.md`](docs/PROJECT_CONTEXT.md) | What the app does and how the accounting works |
| [`docs/supabase_setup.sql`](docs/supabase_setup.sql) | Full database schema — the source of truth |
| [`docs/WORK_DONE_TILL_NOW.md`](docs/WORK_DONE_TILL_NOW.md) | Feature-by-feature build log and settled decisions |
| [`docs/SETUP_STEPS.md`](docs/SETUP_STEPS.md) | Manual Supabase/dashboard setup |
| [`docs/debugging and build guide/`](docs/debugging%20and%20build%20guide/) | Running, building and releasing the app |
| [`docs/RESUME_KNOWLEDGE_SOURCE.md`](docs/RESUME_KNOWLEDGE_SOURCE.md) | Detailed project summary for resumes and interviews |

## Author

**Amanat Singh** — [GitHub](https://github.com/amanat-2003) · [LinkedIn](https://www.linkedin.com/in/amanat-singh-nain/) · [Portfolio](https://amanatsingh.vercel.app/)

## License

MIT — see [`LICENSE`](LICENSE).
