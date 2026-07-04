-- ═══════════════════════════════════════════════════════════
-- 0002: groups
-- ═══════════════════════════════════════════════════════════

create table public.groups (
  id           uuid primary key default gen_random_uuid(),
  name         text not null,
  invite_code  text not null unique,
  created_by   uuid not null references public.profiles(id),
  created_at   timestamptz not null default now()
);

create index idx_groups_created_by on public.groups(created_by);

alter table public.groups enable row level security;

-- Generador de invite_code: 4 dígitos numéricos (0000-9999), con reintento
-- ante colisión. Nota: espacio de solo 10,000 valores — aceptable para el
-- alcance actual (grupos entre amigos/familia), revisar si el volumen escala.
create or replace function public.generate_invite_code()
returns text
language plpgsql
as $$
declare
  v_code text;
  v_exists boolean;
begin
  loop
    v_code := lpad(floor(random() * 10000)::text, 4, '0');
    select exists(select 1 from public.groups where invite_code = v_code) into v_exists;
    exit when not v_exists;
  end loop;
  return v_code;
end;
$$;

create or replace function public.set_group_invite_code()
returns trigger
language plpgsql
as $$
begin
  if new.invite_code is null or new.invite_code = '' then
    new.invite_code := public.generate_invite_code();
  end if;
  return new;
end;
$$;

create trigger trg_set_group_invite_code
  before insert on public.groups
  for each row execute function public.set_group_invite_code();