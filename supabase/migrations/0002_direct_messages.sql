-- ============================================================================
-- Restrict chat to direct messages between:
--   - a nurse and the head nurse of their ward (always allowed, for escalation)
--   - a nurse and any other nurse they share a shift with (same day, same ward)
--   - the head nurse and any nurse in their ward (management contact)
-- Run this in Supabase SQL Editor after 0001_chat_messages.sql.
-- ============================================================================

-- Existing rows were an open ward broadcast with no receiver; this is test
-- data from early development, safe to clear before adding the constraint.
truncate table chat_messages;

alter table chat_messages add column receiver_id uuid references profiles(id) on delete cascade;
alter table chat_messages alter column receiver_id set not null;

create index idx_chat_messages_receiver_id on chat_messages(receiver_id, created_at);

create or replace function can_chat_with(other_id uuid)
returns boolean
language sql stable security definer set search_path = public
as $$
  select
    other_id <> auth.uid()
    and (
      -- I'm head nurse and the other person is in my ward.
      (
        auth_role() = 'head_nurse'
        and exists (
          select 1 from profiles p where p.id = other_id and p.ward_id = auth_ward_id()
        )
      )
      -- The other person is the head nurse of my ward.
      or exists (
        select 1 from profiles p
        where p.id = other_id and p.role = 'head_nurse' and p.ward_id = auth_ward_id()
      )
      -- We share an overlapping shift in the same ward.
      or exists (
        select 1
        from shifts s1
        join shifts s2
          on s1.ward_id = s2.ward_id
          and s1.start_time < s2.end_time
          and s2.start_time < s1.end_time
        where s1.nurse_id = auth.uid() and s2.nurse_id = other_id
      )
    );
$$;

drop policy if exists chat_messages_select on chat_messages;
drop policy if exists chat_messages_insert on chat_messages;

create policy chat_messages_select on chat_messages
  for select using (sender_id = auth.uid() or receiver_id = auth.uid());

create policy chat_messages_insert on chat_messages
  for insert with check (
    sender_id = auth.uid() and can_chat_with(receiver_id)
  );
