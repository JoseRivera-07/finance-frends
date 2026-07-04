-- ═══════════════════════════════════════════════════════════
-- 0006: RLS policies
-- ═══════════════════════════════════════════════════════════
-- Nota general: group_members NO tiene policies de insert/update/delete
-- para el rol authenticated a propósito. Toda mutación pasa por las
-- funciones RPC (join_group_by_code, handle_new_group, handle_owner_leaving)
-- que corren como security definer y por lo tanto bypassean RLS.
-- profiles tampoco tiene policy de insert (lo maneja handle_new_user).

-- ── profiles ──────────────────────────────────────────────
create policy "profiles_select_own_or_groupmates"
on public.profiles for select
to authenticated
using (
  id = auth.uid()
  or exists (
    select 1
    from public.group_members gm1
    join public.group_members gm2 on gm1.group_id = gm2.group_id
    where gm1.user_id = auth.uid() and gm2.user_id = profiles.id
  )
);

create policy "profiles_update_own"
on public.profiles for update
to authenticated
using (id = auth.uid())
with check (id = auth.uid());

-- ── groups ────────────────────────────────────────────────
create policy "groups_select_member"
on public.groups for select
to authenticated
using (
  exists (
    select 1 from public.group_members gm
    where gm.group_id = groups.id and gm.user_id = auth.uid()
  )
);

create policy "groups_insert_own"
on public.groups for insert
to authenticated
with check (created_by = auth.uid());

create policy "groups_update_owner"
on public.groups for update
to authenticated
using (
  exists (
    select 1 from public.group_members gm
    where gm.group_id = groups.id and gm.user_id = auth.uid() and gm.role = 'owner'
  )
);

-- ── group_members ─────────────────────────────────────────
create policy "group_members_select_groupmates"
on public.group_members for select
to authenticated
using (
  exists (
    select 1 from public.group_members gm
    where gm.group_id = group_members.group_id and gm.user_id = auth.uid()
  )
);

-- ── transactions ──────────────────────────────────────────
create policy "transactions_select_group_member"
on public.transactions for select
to authenticated
using (
  exists (
    select 1 from public.group_members gm
    where gm.group_id = transactions.group_id and gm.user_id = auth.uid()
  )
);

create policy "transactions_insert_own"
on public.transactions for insert
to authenticated
with check (
  user_id = auth.uid()
  and exists (
    select 1 from public.group_members gm
    where gm.group_id = transactions.group_id and gm.user_id = auth.uid()
  )
);

create policy "transactions_update_own"
on public.transactions for update
to authenticated
using (user_id = auth.uid())
with check (user_id = auth.uid());

create policy "transactions_delete_own"
on public.transactions for delete
to authenticated
using (user_id = auth.uid());

-- ── group_expenses ────────────────────────────────────────
create policy "group_expenses_select_group_member"
on public.group_expenses for select
to authenticated
using (
  exists (
    select 1 from public.group_members gm
    where gm.group_id = group_expenses.group_id and gm.user_id = auth.uid()
  )
);

create policy "group_expenses_insert_by_member"
on public.group_expenses for insert
to authenticated
with check (
  created_by = auth.uid()
  and exists (
    select 1 from public.group_members gm
    where gm.group_id = group_expenses.group_id and gm.user_id = auth.uid()
  )
);

create policy "group_expenses_update_own"
on public.group_expenses for update
to authenticated
using (created_by = auth.uid())
with check (created_by = auth.uid());

create policy "group_expenses_delete_own"
on public.group_expenses for delete
to authenticated
using (created_by = auth.uid());

-- ── group_expense_splits ──────────────────────────────────
create policy "splits_select_group_member"
on public.group_expense_splits for select
to authenticated
using (
  exists (
    select 1
    from public.group_expenses ge
    join public.group_members gm on gm.group_id = ge.group_id
    where ge.id = group_expense_splits.group_expense_id and gm.user_id = auth.uid()
  )
);

-- Solo se permite actualizar el propio split (para marcar is_paid).
-- amount_owed no debería cambiar desde el cliente; si querés blindarlo del
-- todo, se puede mover a un trigger BEFORE UPDATE que rechace cambios a esa
-- columna — avisame si lo querés así.
create policy "splits_update_own_paid_status"
on public.group_expense_splits for update
to authenticated
using (user_id = auth.uid())
with check (user_id = auth.uid());