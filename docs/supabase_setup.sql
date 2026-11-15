-- =====================================================================
-- Expense splitter (Splitwise-like) : Supabase / Postgres setup
-- Run this whole file once in: Supabase Dashboard -> SQL Editor
-- All money is stored as BIGINT in paise (Rs 100 = 10000)
-- =====================================================================


-- ---------------------------------------------------------------------
-- 1. TABLES
-- ---------------------------------------------------------------------

-- Friends / people. These are just names, NOT login accounts.
-- owner_id = the logged-in app user (auth.users) who created them.
create table public.people (
  id          uuid primary key default gen_random_uuid(),
  owner_id    uuid not null default auth.uid() references auth.users(id) on delete cascade,
  name        text not null check (length(trim(name)) > 0),
  is_self     boolean not null default false,   -- true for the row that represents "me"
  created_at  timestamptz not null default now(),
  unique (id, owner_id)                         -- needed for the owner-safe foreign keys below
);

-- No two people with the same name (case-insensitive) for one owner
create unique index people_owner_name_uq on public.people (owner_id, lower(name));
-- Only one "self" person per owner
create unique index people_one_self_per_owner on public.people (owner_id) where is_self;


-- The "big" transaction (one expense)
create table public.transactions (
  id            uuid primary key default gen_random_uuid(),
  owner_id      uuid not null default auth.uid() references auth.users(id) on delete cascade,
  occurred_at   timestamptz not null default now(),   -- when it happened (defaults to now)
  total_amount  bigint not null check (total_amount > 0),
  reason        text not null,
  link          text,
  created_at    timestamptz not null default now(),   -- when it was entered in the app
  unique (id, owner_id)
);

create index transactions_owner_time_idx on public.transactions (owner_id, occurred_at desc);


-- The "mini transactions": one row per person per transaction
create table public.splits (
  id              uuid primary key default gen_random_uuid(),
  owner_id        uuid not null default auth.uid() references auth.users(id) on delete cascade,
  transaction_id  uuid not null,
  person_id       uuid not null,
  paid_amount     bigint not null default 0 check (paid_amount >= 0),
  owed_amount     bigint not null default 0 check (owed_amount >= 0),
  unique (transaction_id, person_id),

  -- composite FKs guarantee everything belongs to the same owner
  foreign key (transaction_id, owner_id)
    references public.transactions (id, owner_id) on delete cascade,
  foreign key (person_id, owner_id)
    references public.people (id, owner_id) on delete restrict
);

create index splits_transaction_idx on public.splits (transaction_id);
create index splits_person_idx      on public.splits (person_id);


-- Repayments ("E gave B Rs 200 in cash")
create table public.settlements (
  id              uuid primary key default gen_random_uuid(),
  owner_id        uuid not null default auth.uid() references auth.users(id) on delete cascade,
  occurred_at     timestamptz not null default now(),
  from_person_id  uuid not null,   -- the person who PAID the money back
  to_person_id    uuid not null,   -- the person who RECEIVED it
  amount          bigint not null check (amount > 0),
  note            text,
  created_at      timestamptz not null default now(),
  check (from_person_id <> to_person_id),

  foreign key (from_person_id, owner_id)
    references public.people (id, owner_id) on delete restrict,
  foreign key (to_person_id, owner_id)
    references public.people (id, owner_id) on delete restrict
);

create index settlements_from_idx on public.settlements (from_person_id);
create index settlements_to_idx   on public.settlements (to_person_id);


-- ---------------------------------------------------------------------
-- 2. SAFETY CHECK: sum(owed) = total and sum(paid) = total
--    Runs at COMMIT time, so a transaction and its splits can be
--    inserted in any order inside one database transaction.
-- ---------------------------------------------------------------------

create or replace function public.check_transaction_totals()
returns trigger
language plpgsql
as $$
declare
  v_tx_id  uuid;
  v_total  bigint;
  v_paid   bigint;
  v_owed   bigint;
begin
  if tg_table_name = 'transactions' then
    v_tx_id := coalesce(new.id, old.id);
  else
    v_tx_id := coalesce(new.transaction_id, old.transaction_id);
  end if;

  select total_amount into v_total from public.transactions where id = v_tx_id;
  if not found then
    return null;   -- the transaction was deleted (cascade), nothing to check
  end if;

  select coalesce(sum(paid_amount), 0), coalesce(sum(owed_amount), 0)
    into v_paid, v_owed
    from public.splits where transaction_id = v_tx_id;

  if v_paid <> v_total or v_owed <> v_total then
    raise exception
      'Totals mismatch for transaction %: total=%, sum(paid)=%, sum(owed)=%',
      v_tx_id, v_total, v_paid, v_owed;
  end if;

  return null;
end;
$$;

create constraint trigger transactions_totals_check
  after insert or update on public.transactions
  deferrable initially deferred
  for each row execute function public.check_transaction_totals();

create constraint trigger splits_totals_check
  after insert or update or delete on public.splits
  deferrable initially deferred
  for each row execute function public.check_transaction_totals();


-- ---------------------------------------------------------------------
-- 3. ROW LEVEL SECURITY: each logged-in user sees only their own data
-- ---------------------------------------------------------------------

alter table public.people       enable row level security;
alter table public.transactions enable row level security;
alter table public.splits       enable row level security;
alter table public.settlements  enable row level security;

create policy "own people"       on public.people
  for all to authenticated
  using (owner_id = (select auth.uid()))
  with check (owner_id = (select auth.uid()));

create policy "own transactions" on public.transactions
  for all to authenticated
  using (owner_id = (select auth.uid()))
  with check (owner_id = (select auth.uid()));

create policy "own splits"       on public.splits
  for all to authenticated
  using (owner_id = (select auth.uid()))
  with check (owner_id = (select auth.uid()));

create policy "own settlements"  on public.settlements
  for all to authenticated
  using (owner_id = (select auth.uid()))
  with check (owner_id = (select auth.uid()));


-- ---------------------------------------------------------------------
-- 4. FUNCTIONS (call from Flutter with supabase.rpc)
-- ---------------------------------------------------------------------

-- 4a. Add a transaction together with all its splits, in one step.
--
-- p_splits example:
-- [
--   {"person_id": "<uuid>", "paid_amount": 0,     "owed_amount": 2500},
--   {"person_id": "<uuid>", "paid_amount": 10000, "owed_amount": 2500}
-- ]
create or replace function public.add_transaction(
  p_reason       text,
  p_total_amount bigint,
  p_splits       jsonb,
  p_occurred_at  timestamptz default now(),
  p_link         text default null
)
returns uuid
language plpgsql
security invoker      -- RLS applies, so the caller can only touch their own rows
as $$
declare
  v_owner uuid := auth.uid();
  v_id    uuid;
  v_paid  bigint;
  v_owed  bigint;
begin
  if v_owner is null then
    raise exception 'Not logged in';
  end if;

  if p_splits is null or jsonb_array_length(p_splits) = 0 then
    raise exception 'At least one split is required';
  end if;

  select coalesce(sum(paid_amount), 0), coalesce(sum(owed_amount), 0)
    into v_paid, v_owed
    from jsonb_to_recordset(p_splits)
         as s(person_id uuid, paid_amount bigint, owed_amount bigint);

  if v_paid <> p_total_amount then
    raise exception 'Sum of paid amounts (%) must equal total (%)', v_paid, p_total_amount;
  end if;
  if v_owed <> p_total_amount then
    raise exception 'Sum of owed amounts (%) must equal total (%)', v_owed, p_total_amount;
  end if;

  insert into public.transactions (owner_id, occurred_at, total_amount, reason, link)
  values (v_owner, p_occurred_at, p_total_amount, p_reason, p_link)
  returning id into v_id;

  insert into public.splits (owner_id, transaction_id, person_id, paid_amount, owed_amount)
  select v_owner, v_id, s.person_id,
         coalesce(s.paid_amount, 0), coalesce(s.owed_amount, 0)
    from jsonb_to_recordset(p_splits)
         as s(person_id uuid, paid_amount bigint, owed_amount bigint);

  return v_id;
end;
$$;


-- 4b. Edit a transaction: replaces its details and all its splits.
create or replace function public.update_transaction(
  p_id           uuid,
  p_reason       text,
  p_total_amount bigint,
  p_splits       jsonb,
  p_occurred_at  timestamptz,
  p_link         text default null
)
returns void
language plpgsql
security invoker
as $$
declare
  v_owner uuid := auth.uid();
  v_paid  bigint;
  v_owed  bigint;
begin
  if not exists (select 1 from public.transactions where id = p_id) then
    raise exception 'Transaction not found';
  end if;

  select coalesce(sum(paid_amount), 0), coalesce(sum(owed_amount), 0)
    into v_paid, v_owed
    from jsonb_to_recordset(p_splits)
         as s(person_id uuid, paid_amount bigint, owed_amount bigint);

  if v_paid <> p_total_amount or v_owed <> p_total_amount then
    raise exception 'Sum of paid (%) and owed (%) must both equal total (%)',
      v_paid, v_owed, p_total_amount;
  end if;

  update public.transactions
     set reason = p_reason, total_amount = p_total_amount,
         occurred_at = p_occurred_at, link = p_link
   where id = p_id;

  delete from public.splits where transaction_id = p_id;

  insert into public.splits (owner_id, transaction_id, person_id, paid_amount, owed_amount)
  select v_owner, p_id, s.person_id,
         coalesce(s.paid_amount, 0), coalesce(s.owed_amount, 0)
    from jsonb_to_recordset(p_splits)
         as s(person_id uuid, paid_amount bigint, owed_amount bigint);
end;
$$;

-- Deleting a transaction needs no function:
--   supabase.from('transactions').delete().eq('id', id)
-- Its splits are removed automatically (ON DELETE CASCADE).


-- ---------------------------------------------------------------------
-- 5. BALANCE VIEWS
--    security_invoker = true makes the views respect RLS.
-- ---------------------------------------------------------------------

-- 5a. Overall balance, one number per person.
--     positive = should receive, negative = should pay.
create or replace view public.person_balances
with (security_invoker = true) as
with movements as (
  select person_id, paid_amount - owed_amount as amt from public.splits
  union all
  select from_person_id, amount  from public.settlements   -- payer's debt shrinks
  union all
  select to_person_id,  -amount  from public.settlements   -- receiver's credit shrinks
)
select p.id        as person_id,
       p.owner_id,
       p.name,
       coalesce(sum(m.amt), 0)::bigint as balance
  from public.people p
  left join movements m on m.person_id = p.id
 group by p.id, p.owner_id, p.name;


-- 5b. Pairwise balance (the Splitwise "who owes whom" screen).
--     One row per pair with a non-zero balance: debtor owes creditor `amount`.
--     If several people paid one transaction, each debtor's share is divided
--     among the payers in proportion to what they paid (rounded to the paisa).
create or replace view public.pair_balances
with (security_invoker = true) as
with tx_net as (
  select owner_id, transaction_id, person_id,
         paid_amount - owed_amount as net
    from public.splits
),
creditors as (select * from tx_net where net > 0),
debtors   as (select * from tx_net where net < 0),
credit_totals as (
  select transaction_id, sum(net) as total_credit
    from creditors group by transaction_id
),
expense_debts as (
  select d.owner_id,
         d.person_id as debtor_id,
         c.person_id as creditor_id,
         round((-d.net)::numeric * c.net / t.total_credit)::bigint as amount
    from debtors d
    join creditors c     on c.transaction_id = d.transaction_id
    join credit_totals t on t.transaction_id = d.transaction_id
),
-- A settlement "from pays to" is the reverse debt: to owes from.
settlement_debts as (
  select owner_id,
         to_person_id   as debtor_id,
         from_person_id as creditor_id,
         amount
    from public.settlements
),
all_debts as (
  select * from expense_debts
  union all
  select * from settlement_debts
),
netted as (
  select owner_id,
         least(debtor_id, creditor_id)    as p1,
         greatest(debtor_id, creditor_id) as p2,
         sum(case when debtor_id = least(debtor_id, creditor_id)
                  then amount else -amount end) as net   -- >0 : p1 owes p2
    from all_debts
   group by owner_id, least(debtor_id, creditor_id), greatest(debtor_id, creditor_id)
)
select owner_id,
       case when net > 0 then p1 else p2 end as debtor_id,
       case when net > 0 then p2 else p1 end as creditor_id,
       abs(net)::bigint as amount
  from netted
 where net <> 0;


-- 5c. Same as pair_balances, with names (handy for the UI).
create or replace view public.pair_balances_named
with (security_invoker = true) as
select b.owner_id,
       b.debtor_id,   d.name as debtor_name,
       b.creditor_id, c.name as creditor_name,
       b.amount
  from public.pair_balances b
  join public.people d on d.id = b.debtor_id
  join public.people c on c.id = b.creditor_id;


-- 5d. Per-transaction pairwise amounts, joined to the transaction's own
--     details (reason, total, date, link) and who paid. Same proportional
--     allocation as pair_balances, but NOT netted across transactions --
--     one row per transaction per pair. Used by Person detail's history
--     list, where a relationship that nets to 0 overall can still have real
--     rows in both directions on individual transactions.
create or replace view public.pair_transactions
with (security_invoker = true) as
with tx_net as (
  select owner_id, transaction_id, person_id,
         paid_amount - owed_amount as net
    from public.splits
),
creditors as (select * from tx_net where net > 0),
debtors   as (select * from tx_net where net < 0),
credit_totals as (
  select transaction_id, sum(net) as total_credit
    from creditors group by transaction_id
),
pair_amounts as (
  select d.owner_id,
         d.transaction_id,
         d.person_id as debtor_id,
         c.person_id as creditor_id,
         round((-d.net)::numeric * c.net / t.total_credit)::bigint as amount
    from debtors d
    join creditors c     on c.transaction_id = d.transaction_id
    join credit_totals t on t.transaction_id = d.transaction_id
)
select pa.owner_id,
       pa.transaction_id,
       pa.debtor_id,
       pa.creditor_id,
       pa.amount,
       t.reason,
       t.total_amount,
       t.occurred_at,
       t.link,
       -- Everyone who paid something in this transaction, for the "who
       -- paid" subtitle. Small (almost always 1-2 people), so one jsonb
       -- sub-select per row is fine.
       (
         select jsonb_agg(jsonb_build_object(
                  'person_id', s.person_id, 'paid_amount', s.paid_amount))
           from public.splits s
          where s.transaction_id = t.id and s.paid_amount > 0
       ) as payers
  from pair_amounts pa
  join public.transactions t on t.id = pa.transaction_id
 where pa.amount <> 0;
