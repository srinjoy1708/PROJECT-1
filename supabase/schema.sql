-- Northstar Smart ATM educational demo schema.
-- Apply in Supabase SQL Editor. The browser must not receive service-role credentials.
create extension if not exists pgcrypto;

create table if not exists public.customers (
  id uuid primary key default gen_random_uuid(),
  full_name text not null,
  parent_name text,
  address text,
  phone text not null,
  email text not null,
  dob date,
  gender text,
  occupation text,
  account_type text not null check (account_type in ('Savings','Current')),
  nominee_name text,
  nominee_relationship text,
  nominee_phone text,
  account_number text not null unique,
  card_number text not null unique,
  pin text not null,
  balance numeric(14,2) not null default 0 check (balance >= 0),
  status text not null default 'active' check (status in ('active','blocked','closed')),
  photo text,
  docs jsonb not null default '[]'::jsonb,
  created_at timestamptz not null default now(),
  expires_at timestamptz not null default (now() + interval '90 days')
);

create table if not exists public.transactions (
  id uuid primary key default gen_random_uuid(),
  customer_id uuid not null references public.customers(id) on delete cascade,
  type text not null,
  amount numeric(14,2) not null check (amount > 0),
  balance_after numeric(14,2) not null check (balance_after >= 0),
  idempotency_key text unique,
  created_at timestamptz not null default now()
);

create index if not exists transactions_customer_date on public.transactions(customer_id, created_at desc);
alter table public.customers enable row level security;
alter table public.transactions enable row level security;
-- No anon table policies: all cloud mutations must go through Edge Functions.
revoke all on public.customers, public.transactions from anon, authenticated;

-- Run periodically (e.g. daily Supabase cron) to remove expired synthetic records.
create or replace function public.expire_demo_records() returns bigint
language plpgsql security definer set search_path=public as $$
declare removed bigint;
begin
  delete from public.customers where expires_at < now();
  get diagnostics removed = row_count;
  return removed;
end; $$;

-- Atomic transaction helper for the trusted transact Edge Function.
create or replace function public.apply_demo_transaction(p_customer_id uuid,p_type text,p_amount numeric,p_key text)
returns table(new_balance numeric, transaction_id uuid)
language plpgsql security definer set search_path=public as $$
declare current_balance numeric; next_balance numeric; txid uuid;
begin
  if p_type not in ('Deposit','Withdrawal') or p_amount <= 0 or p_amount > 1000000 then
    raise exception 'Invalid transaction';
  end if;
  select balance into current_balance from customers where id=p_customer_id and status='active' for update;
  if current_balance is null then raise exception 'Account is unavailable'; end if;
  if p_type='Withdrawal' and current_balance < p_amount then raise exception 'Insufficient balance'; end if;
  next_balance := current_balance + case when p_type='Deposit' then p_amount else -p_amount end;
  update customers set balance=next_balance where id=p_customer_id;
  insert into transactions(customer_id,type,amount,balance_after,idempotency_key)
    values(p_customer_id,p_type,p_amount,next_balance,p_key)
    on conflict(idempotency_key) do update set idempotency_key=excluded.idempotency_key
    returning id into txid;
  return query select next_balance,txid;
end; $$;
revoke all on function public.apply_demo_transaction(uuid,text,numeric,text) from public, anon, authenticated;
revoke all on function public.expire_demo_records() from public, anon, authenticated;
