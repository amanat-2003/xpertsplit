# Project Context: Personal Expense Splitter (Splitwise-like)

Give this file to the AI agent at the start of a session (or save it in the repo root as `PROJECT_CONTEXT.md` / `AGENTS.md`). Also attach `supabase_setup.sql`, which is the source of truth for the database.

---

## 1. What we are building

**Status:** v1 is built and published on the Google Play Store (Android). This file describes the design; `docs/WORK_DONE_TILL_NOW.md` says what is actually built.

A personal expense-splitting app, like Splitwise, for Android and iOS.

- I (the owner) log expenses I shared with friends and track who owes whom.
- **Friends are just names, not accounts.** No phone number or invite flow. Each friend is a row in a `people` table with a generated UUID.
- The only real login is the app owner (Supabase Auth). Other people may use the app later with their own login and their own private data.

## 2. Tech stack (decided)

| Layer | Choice |
|---|---|
| Frontend | Flutter (one codebase for Android + iOS). I am experienced with Flutter. |
| Backend | Supabase (Postgres, Auth, Row Level Security, RPC functions) |
| Flutter client | `supabase_flutter` package |
| State management | Provider (decided) |
| Version 1 scope | Online-only. No offline mode yet (could add a local cache like `drift` later). |

Rejected: Firebase/Firestore (NoSQL is bad for sums and pairwise balances), PocketBase/Appwrite, and a custom backend (not needed now). Supabase Edge Functions only if custom server logic is needed later.

The Supabase project is already created. I have used Supabase and Postgres before.

## 3. Key design decisions

- **Currency:** INR only. No currency column.
- **Money storage:** integer paise in `bigint` (Rs 100 = 10000). Never float. Convert to rupees only for display.
- **No soft delete.** Deleting a transaction hard-deletes it, and its splits go with it (`ON DELETE CASCADE`). Editing is done by replacing the transaction's splits.
- **Timestamps:** `occurred_at` (when it happened, defaults to now, user can change it) and `created_at` (when it was entered). Time is not optional-separate; one timestamp field.
- **`link`:** optional text on a transaction (receipt, order page, map link, etc.). Plain text for now. Receipt upload to Supabase Storage may come later using the same column.
- **Balances are never stored.** They are always calculated from `splits` and `settlements` through views, so they cannot go out of sync.
- **Who pays whom is calculated, not stored.**
- **"Me" is also a person:** on first login, insert one `people` row with `is_self = true` (for example name "Me").

## 4. Database (4 tables, 3 views, 2 functions)

Full SQL is in `supabase_setup.sql`. Summary:

### Tables

`people`: id (uuid), owner_id, name, is_self, created_at. Unique name per owner (case-insensitive), one `is_self` per owner.

`transactions` (the "big" expense): id, owner_id, occurred_at, total_amount (>0), reason, link (nullable), created_at.

`splits` (the "mini transactions"): id, owner_id, transaction_id (FK, cascade delete), person_id (FK, restrict delete), paid_amount (>=0), owed_amount (>=0). Unique (transaction_id, person_id). One row per person per transaction. People not involved have no row.

`settlements` (repayments, not expenses): id, owner_id, occurred_at, from_person_id (the payer of the repayment), to_person_id (the receiver), amount (>0), note, created_at. `from <> to`.

### Integrity rules in the database

- For every transaction: `sum(paid_amount) = total_amount` and `sum(owed_amount) = total_amount`. Enforced by a deferred constraint trigger (checked at commit).
- Composite foreign keys `(id, owner_id)` make sure splits, settlements, and transactions only reference people and transactions of the same owner.
- A person who appears in any split or settlement cannot be deleted (`ON DELETE RESTRICT`).
- RLS on all four tables: `owner_id = auth.uid()`. All views use `security_invoker = true`, so they obey the same RLS.

### Functions (call with `supabase.rpc`)

- `add_transaction(p_reason, p_total_amount, p_splits jsonb, p_occurred_at, p_link)` returns the new transaction id. Inserts the transaction and all splits atomically and validates the sums.
- `update_transaction(p_id, p_reason, p_total_amount, p_splits, p_occurred_at, p_link)` replaces the details and all splits.

`p_splits` format:

```json
[
  {"person_id": "<uuid>", "paid_amount": 0,     "owed_amount": 2500},
  {"person_id": "<uuid>", "paid_amount": 10000, "owed_amount": 2500}
]
```

Delete a transaction with a plain `from('transactions').delete().eq('id', id)`.

### Views (read-only)

- `person_balances`: person_id, owner_id, name, balance. One number per person. Positive = should receive, negative = should pay. Includes settlements. Sum of all balances is always 0.
- `pair_balances`: owner_id, debtor_id, creditor_id, amount. One row per pair with a non-zero net balance ("debtor owes creditor"). Built from per-transaction debts plus settlements as reverse debts, netted per pair. If several people paid one transaction, each debtor's share is split among payers in proportion to what they paid, rounded to the paisa.
- `pair_balances_named`: same as `pair_balances` plus `debtor_name` and `creditor_name`.

## 5. How the accounting works (the core logic)

**Per split row:** `net = paid_amount - owed_amount`.

Example: C pays Rs 100 split equally among A, B, C, D.

| Person | paid | owed | net |
|---|---|---|---|
| A | 0 | 25 | -25 |
| B | 0 | 25 | -25 |
| C | 100 | 25 | +75 |
| D | 0 | 25 | -25 |

Positive net = the group owes this person. Negative net = this person owes. In a single-payer transaction, everyone with a negative net owes the payer.

**Overall balance** = sum of net across all of a person's splits, plus settlements paid out, minus settlements received.

**Settlement:** a new row, never an edit of old data. "E gave B Rs 200 in cash" makes E's balance +200 (debt shrinks) and B's balance -200 (credit shrinks). Partial payments work the same way.

**Pairwise screen (per person):** from `pair_balances_named`, filter rows where the person is debtor or creditor. Rows where they are the debtor are "you owe X", rows where they are the creditor are "X owes you".

### Worked example (five friends A to E)

| Txn | Paid by | Who was in it | Total | Each owes |
|---|---|---|---|---|
| T1 Dinner | A | A, B, C | 300 | 100 |
| T2 Cab | B | B, C, D, E | 400 | 100 |
| T3 Movie | D | A, D, E | 600 | 200 |
| T4 Groceries | C | C, D | 200 | 100 |

Overall balances: A 0, B +200, C -100, D +200, E -300.

Pairwise debts: B owes A 100, C owes A 100, C owes B 100, D owes B 100, E owes B 100, A owes D 200, E owes D 200, D owes C 100.

Simplified payments (greedy, fewest transfers): E pays B 200, E pays D 100, C pays D 100.

Use this example as a test case for the views and the Dart code.

### Simplify-debts algorithm (do in Dart, not SQL)

Take `person_balances`. Creditors = balance > 0. Debtors = balance < 0 (store as positive). Repeat: pair the largest debtor with the largest creditor, transfer `min(both)`, reduce both, remove any that reach 0.

```python
creditors = [(user, amt) for user, amt in nets if amt > 0]
debtors   = [(user, -amt) for user, amt in nets if amt < 0]
payments = []
while creditors and debtors:
    creditors.sort(key=lambda x: -x[1]); debtors.sort(key=lambda x: -x[1])
    c_user, c_amt = creditors[0]; d_user, d_amt = debtors[0]
    pay = min(c_amt, d_amt)
    payments.append((d_user, c_user, pay))
    c_amt -= pay; d_amt -= pay
    creditors[0] = (c_user, c_amt); debtors[0] = (d_user, d_amt)
    if c_amt == 0: creditors.pop(0)
    if d_amt == 0: debtors.pop(0)
```

(The agent should port this to Dart.) Simplified payments may suggest a person pays someone they never shared an expense with. Show both views: "simplified" and "direct (pairwise)", as Splitwise does.

## 6. Flutter usage reference

```dart
final supabase = Supabase.instance.client;

// Add a person
await supabase.from('people').insert({'name': 'Rahul'});

// Add a transaction (C paid Rs 100, equal split among 4)
await supabase.rpc('add_transaction', params: {
  'p_reason': 'Dinner',
  'p_total_amount': 10000,
  'p_occurred_at': DateTime.now().toIso8601String(),
  'p_splits': [
    {'person_id': aId, 'paid_amount': 0,     'owed_amount': 2500},
    {'person_id': bId, 'paid_amount': 0,     'owed_amount': 2500},
    {'person_id': cId, 'paid_amount': 10000, 'owed_amount': 2500},
    {'person_id': dId, 'paid_amount': 0,     'owed_amount': 2500},
  ],
});

// Settle up (E paid B Rs 200)
await supabase.from('settlements').insert({
  'from_person_id': eId, 'to_person_id': bId, 'amount': 20000,
});

// Overall balances
final balances = await supabase.from('person_balances').select();

// One person's screen
final screen = await supabase
    .from('pair_balances_named')
    .select()
    .or('debtor_id.eq.$personId,creditor_id.eq.$personId');
```

## 7. Things the app code must handle

- **Equal split with remainder:** Rs 100 among 3 = 3334 + 3333 + 3333 paise. Decide who gets the extra paisa (for example the first person or the payer). `sum(owed)` must always equal the total exactly.
- **Paid side:** the common case is one payer with `paid_amount = total`, others 0. Support several payers (paid amounts must sum to the total).
- **Other split types worth adding:** exact amounts, percentages, shares. All just produce `owed_amount` values per person.
- **Validate on the client too** (sums match) for a friendly error, but the database is the final guard.
- **Auth is required** for any insert (`auth.uid()` defaults and RLS). Login is email + password only (no anonymous, phone or social login). Email confirmation is ON: sign-up emails an 8-digit code that must be entered before the user is signed in. The user's name is asked at sign-up, saved in auth metadata (`name`) and copied into the `is_self` people row by `ensureSelfPerson()`. Forgot password uses an 8-digit email code (no deep link). See `docs/WORK_DONE_TILL_NOW.md` and `docs/SETUP_STEPS.md`.
- **Show amounts in rupees** (divide by 100), never store them that way.
- Views and tables return UUIDs. Keep a local list of people (id to name) in app state or use `pair_balances_named`.
- On the Supabase free tier, a project pauses after about a week of inactivity (can be resumed).

## 8. Suggested app screens (v1)

1. Login / sign-in
2. Home: overall balances per person (`person_balances`), plus "you are owed / you owe" total for "Me"
3. People list: add a friend by name
4. Add / edit expense: reason, total, date and time, optional link, who paid, who is in it, split type
5. Transactions list and detail (with its splits), edit, delete
6. Person detail: pairwise balances and history
7. Settle up: choose who paid whom and how much
8. (Optional) simplified payments suggestion screen

## 9. Open items and later ideas

- Receipt photo upload (Supabase Storage, path stored in `link`)
- Offline support (local cache with `drift`, sync later)
- Groups or categories, if wanted later
- Multi-currency only if ever needed (would add a currency column)
- Materialized views only if the views get slow (not expected)

## 10. Suggested first prompt for the agent

> Read PROJECT_CONTEXT.md and supabase_setup.sql. Set up a Flutter project with `supabase_flutter` and Provider, with a feature-first folder structure (see `.agents/AI_GUIDELINES.md`). First build: Supabase initialisation, the `Person` model and repository, and a people screen where I can add and list friends (email + password auth is already built, see `docs/WORK_DONE_TILL_NOW.md`). Do not change the database schema without asking me first.
