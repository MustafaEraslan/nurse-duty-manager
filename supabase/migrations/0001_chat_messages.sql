-- ============================================================================
-- Chat: bölüm kanalı (walkie-talkie style text channel for on-duty nurses)
-- Run this in Supabase SQL Editor.
-- ============================================================================

create table chat_messages (
  id uuid primary key default gen_random_uuid(),
  sender_id uuid not null references profiles(id) on delete cascade,
  ward_id uuid not null references wards(id) on delete cascade,
  body text not null check (char_length(trim(body)) > 0),
  created_at timestamptz not null default now()
);

create index idx_chat_messages_ward_id on chat_messages(ward_id, created_at);

alter table chat_messages enable row level security;

-- Everyone in the ward can read the channel; head nurse can read all wards.
create policy chat_messages_select on chat_messages
  for select using (
    ward_id = auth_ward_id() or auth_role() = 'head_nurse'
  );

-- Anyone can post to their own ward's channel.
create policy chat_messages_insert on chat_messages
  for insert with check (
    sender_id = auth.uid() and ward_id = auth_ward_id()
  );

alter publication supabase_realtime add table chat_messages;
