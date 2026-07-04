-- ═══════════════════════════════════════════════════════════
-- 0005: group_expenses + group_expense_splits
-- ═══════════════════════════════════════════════════════════

create table public.group_expenses (
  id            uuid primary key default gen_random_uuid(),
  group_id      uuid not null references public.groups(id) on delete cascade,
  created_by    uuid not null references public.profiles(id),
  name          text not null,
  description   text,
  total_amount  numeric(12,2) not null check (total_amount > 0),
  created_at    timestamptz not null default now()
);

create index idx_group_expenses_group_id on public.group_expenses(group_id);

alter table public.group_expenses enable row level security;

create table public.group_expense_splits (
  id                 uuid primary key default gen_random_uuid(),
  group_expense_id   uuid not null references public.group_expenses(id) on delete cascade,
  user_id            uuid not null references public.profiles(id) on delete cascade,
  amount_owed        numeric(12,2) not null,
  is_paid            boolean not null default false,
  created_at         timestamptz not null default now(),
  unique (group_expense_id, user_id)
);

create index idx_splits_group_expense_id      on public.group_expense_splits(group_expense_id);
create index idx_splits_user_id               on public.group_expense_splits(user_id);
create index idx_splits_user_group_expense    on public.group_expense_splits(group_expense_id, user_id);

alter table public.group_expense_splits enable row level security;

-- Trigger: al crear un group_expense, se genera automáticamente un split
-- por cada miembro activo del grupo. Se opera en centavos (enteros) para
-- evitar arrastre de error flotante, y el resto de la división entera se
-- reparte de a un centavo entre los primeros N miembros (ordenados por
-- joined_at asc), como se definió.
create or replace function public.handle_new_group_expense()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_member_count   int;
  v_total_cents    bigint;
  v_base_cents     bigint;
  v_remainder      int;
  v_idx            int := 0;
  v_amount_cents   bigint;
  v_member         record;
begin
  select count(*) into v_member_count
  from public.group_members
  where group_id = new.group_id;

  if v_member_count = 0 then
    raise exception 'No hay miembros en el grupo para dividir el gasto';
  end if;

  v_total_cents := round(new.total_amount * 100)::bigint;
  v_base_cents  := v_total_cents / v_member_count;
  v_remainder   := (v_total_cents % v_member_count)::int;

  for v_member in
    select user_id
    from public.group_members
    where group_id = new.group_id
    order by joined_at asc
  loop
    v_idx := v_idx + 1;
    v_amount_cents := v_base_cents;
    if v_idx <= v_remainder then
      v_amount_cents := v_amount_cents + 1;
    end if;

    insert into public.group_expense_splits (group_expense_id, user_id, amount_owed)
    values (new.id, v_member.user_id, v_amount_cents / 100.0);
  end loop;

  return new;
end;
$$;

create trigger trg_handle_new_group_expense
  after insert on public.group_expenses
  for each row execute function public.handle_new_group_expense();