-- ═══════════════════════════════════════════════════════════
-- 0004: transactions (gastos/ingresos individuales)
-- ═══════════════════════════════════════════════════════════

create table public.transactions (
  id           uuid primary key default gen_random_uuid(),
  group_id     uuid not null references public.groups(id) on delete cascade,
  user_id      uuid not null references public.profiles(id) on delete cascade,
  type         text not null check (type in ('expense','income')),
  name         text not null,
  description  text,
  amount       numeric(12,2) not null check (amount > 0),
  created_at   timestamptz not null default now()
);

create index idx_transactions_group_id   on public.transactions(group_id);
create index idx_transactions_user_id    on public.transactions(user_id);
create index idx_transactions_group_user on public.transactions(group_id, user_id);

alter table public.transactions enable row level security;