-- ═══════════════════════════════════════════════════════════
-- 0007: funciones RPC
-- ═══════════════════════════════════════════════════════════

-- join_group_by_code: única vía permitida para unirse a un grupo.
-- Usa "select ... for update" sobre la fila del grupo para serializar
-- joins concurrentes y evitar que dos personas pasen el chequeo de cupo
-- (4 miembros) al mismo tiempo.
create or replace function public.join_group_by_code(p_invite_code text)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_group_id uuid;
  v_member_count int;
begin
  select id into v_group_id
  from public.groups
  where invite_code = p_invite_code
  for update;

  if v_group_id is null then
    raise exception 'INVALID_CODE';
  end if;

  if exists (
    select 1 from public.group_members
    where group_id = v_group_id and user_id = auth.uid()
  ) then
    -- idempotente: si ya es miembro, simplemente devolvemos el group_id
    return v_group_id;
  end if;

  select count(*) into v_member_count
  from public.group_members
  where group_id = v_group_id;

  if v_member_count >= 4 then
    raise exception 'GROUP_FULL';
  end if;

  insert into public.group_members (group_id, user_id, role)
  values (v_group_id, auth.uid(), 'member');

  return v_group_id;
end;
$$;

grant execute on function public.join_group_by_code(text) to authenticated;

-- get_group_balance: balance por persona dentro de un grupo.
-- total_income / total_expense vienen de transactions.
-- total_owed_in_splits es la suma de splits pendientes (is_paid = false).
create or replace function public.get_group_balance(p_group_id uuid)
returns table (
  user_id uuid,
  total_income numeric,
  total_expense numeric,
  total_owed_in_splits numeric
)
language plpgsql
security definer
set search_path = public
stable
as $$
begin
  if not exists (
    select 1 from public.group_members
    where group_id = p_group_id and user_id = auth.uid()
  ) then
    raise exception 'NOT_A_MEMBER';
  end if;

  return query
  select
    gm.user_id,
    coalesce(sum(t.amount) filter (where t.type = 'income'), 0)::numeric  as total_income,
    coalesce(sum(t.amount) filter (where t.type = 'expense'), 0)::numeric as total_expense,
    coalesce((
      select sum(s.amount_owed)
      from public.group_expense_splits s
      join public.group_expenses ge on ge.id = s.group_expense_id
      where ge.group_id = p_group_id and s.user_id = gm.user_id and s.is_paid = false
    ), 0)::numeric as total_owed_in_splits
  from public.group_members gm
  left join public.transactions t
    on t.group_id = p_group_id and t.user_id = gm.user_id
  where gm.group_id = p_group_id
  group by gm.user_id;
end;
$$;

grant execute on function public.get_group_balance(uuid) to authenticated;