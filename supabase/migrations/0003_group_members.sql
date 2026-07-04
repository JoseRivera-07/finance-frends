-- ═══════════════════════════════════════════════════════════
-- 0003: group_members
-- ═══════════════════════════════════════════════════════════

create table public.group_members (
  id         uuid primary key default gen_random_uuid(),
  group_id   uuid not null references public.groups(id) on delete cascade,
  user_id    uuid not null references public.profiles(id) on delete cascade,
  role       text not null default 'member' check (role in ('owner','member')),
  joined_at  timestamptz not null default now(),
  unique (group_id, user_id)
);

create index idx_group_members_group_id on public.group_members(group_id);
create index idx_group_members_user_id  on public.group_members(user_id);

alter table public.group_members enable row level security;

-- Trigger: al crear un grupo, el creador se inserta automáticamente como owner
create or replace function public.handle_new_group()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.group_members (group_id, user_id, role)
  values (new.id, new.created_by, 'owner');
  return new;
end;
$$;

create trigger trg_handle_new_group
  after insert on public.groups
  for each row execute function public.handle_new_group();

-- Trigger: si el owner sale del grupo, se transfiere el rol al miembro más
-- antiguo (joined_at asc). Si no quedan miembros, se elimina el grupo entero.
-- Guard con pg_trigger_depth() para no re-disparar la lógica cuando el DELETE
-- del grupo cascadea de vuelta hacia group_members.
create or replace function public.handle_owner_leaving()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_new_owner_id uuid;
  v_remaining_count int;
begin
  if pg_trigger_depth() > 1 then
    return old;
  end if;

  if old.role = 'owner' then
    select count(*) into v_remaining_count
    from public.group_members
    where group_id = old.group_id;

    if v_remaining_count = 0 then
      delete from public.groups where id = old.group_id;
    else
      select user_id into v_new_owner_id
      from public.group_members
      where group_id = old.group_id
      order by joined_at asc
      limit 1;

      update public.group_members
      set role = 'owner'
      where group_id = old.group_id and user_id = v_new_owner_id;
    end if;
  end if;

  return old;
end;
$$;

create trigger trg_owner_leaving
  after delete on public.group_members
  for each row execute function public.handle_owner_leaving();