-- ============================================================================
-- Nurse Duty Manager - Initial Schema
-- Run this in Supabase SQL Editor (Dashboard > SQL Editor > New query)
-- ============================================================================

-- ----------------------------------------------------------------------------
-- Extensions
-- ----------------------------------------------------------------------------
create extension if not exists "pgcrypto";

-- ----------------------------------------------------------------------------
-- Enums
-- ----------------------------------------------------------------------------
create type user_role as enum ('head_nurse', 'nurse');
create type shift_status as enum ('scheduled', 'active', 'completed', 'cancelled');
create type patient_status as enum ('arrived', 'left');
create type notification_type as enum (
  'shift_created',
  'shift_updated',
  'shift_cancelled',
  'patient_arrived',
  'patient_left',
  'quick_alert'
);
create type alert_type as enum (
  'PATIENT_ARRIVED',
  'GOING_TO_SLEEP',
  'CAN_SLEEP',
  'BREAK_TIME',
  'NEED_HELP',
  'ALL_CLEAR'
);

-- ----------------------------------------------------------------------------
-- wards
-- ----------------------------------------------------------------------------
create table wards (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  hospital_name text not null,
  created_at timestamptz not null default now()
);

-- ----------------------------------------------------------------------------
-- profiles (1-1 with auth.users)
-- ----------------------------------------------------------------------------
create table profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null,
  role user_role not null default 'nurse',
  ward_id uuid references wards(id) on delete set null,
  fcm_token text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index idx_profiles_ward_id on profiles(ward_id);
create index idx_profiles_role on profiles(role);

-- ----------------------------------------------------------------------------
-- shifts
-- ----------------------------------------------------------------------------
create table shifts (
  id uuid primary key default gen_random_uuid(),
  nurse_id uuid not null references profiles(id) on delete cascade,
  ward_id uuid not null references wards(id) on delete cascade,
  start_time timestamptz not null,
  end_time timestamptz not null,
  status shift_status not null default 'scheduled',
  created_by uuid references profiles(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint shift_time_check check (end_time > start_time)
);

create index idx_shifts_nurse_id on shifts(nurse_id);
create index idx_shifts_ward_id on shifts(ward_id);
create index idx_shifts_start_time on shifts(start_time);

-- ----------------------------------------------------------------------------
-- patients
-- ----------------------------------------------------------------------------
create table patients (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  ward_id uuid not null references wards(id) on delete cascade,
  status patient_status not null default 'arrived',
  created_by uuid references profiles(id) on delete set null,
  created_at timestamptz not null default now()
);

create index idx_patients_ward_id on patients(ward_id);

-- ----------------------------------------------------------------------------
-- notifications
-- ----------------------------------------------------------------------------
create table notifications (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  body text not null,
  sender_id uuid references profiles(id) on delete set null,
  receiver_id uuid not null references profiles(id) on delete cascade,
  type notification_type not null,
  is_read boolean not null default false,
  created_at timestamptz not null default now()
);

create index idx_notifications_receiver_id on notifications(receiver_id);
create index idx_notifications_created_at on notifications(created_at desc);

-- ----------------------------------------------------------------------------
-- quick_alerts (source of truth for a broadcast; fan-out happens via
-- notifications rows created for each recipient, see trigger below)
-- ----------------------------------------------------------------------------
create table quick_alerts (
  id uuid primary key default gen_random_uuid(),
  sender_id uuid not null references profiles(id) on delete cascade,
  ward_id uuid not null references wards(id) on delete cascade,
  alert_type alert_type not null,
  receiver_id uuid references profiles(id) on delete cascade, -- null = whole ward
  created_at timestamptz not null default now()
);

create index idx_quick_alerts_ward_id on quick_alerts(ward_id);
create index idx_quick_alerts_created_at on quick_alerts(created_at desc);

-- ----------------------------------------------------------------------------
-- updated_at trigger helper
-- ----------------------------------------------------------------------------
create or replace function set_updated_at()
returns trigger as $$
begin
  new.updated_at = now();
  return new;
end;
$$ language plpgsql;

create trigger trg_profiles_updated_at
  before update on profiles
  for each row execute function set_updated_at();

create trigger trg_shifts_updated_at
  before update on shifts
  for each row execute function set_updated_at();

-- ----------------------------------------------------------------------------
-- Row Level Security
-- ----------------------------------------------------------------------------
alter table wards enable row level security;
alter table profiles enable row level security;
alter table shifts enable row level security;
alter table patients enable row level security;
alter table notifications enable row level security;
alter table quick_alerts enable row level security;

-- Helper: current user's role/ward without recursive RLS lookups
create or replace function auth_role()
returns user_role
language sql stable security definer set search_path = public
as $$
  select role from profiles where id = auth.uid();
$$;

create or replace function auth_ward_id()
returns uuid
language sql stable security definer set search_path = public
as $$
  select ward_id from profiles where id = auth.uid();
$$;

-- wards: any authenticated user can read their own ward; head nurses can read all
create policy wards_select on wards
  for select using (
    id = auth_ward_id() or auth_role() = 'head_nurse'
  );

create policy wards_write on wards
  for all using (auth_role() = 'head_nurse')
  with check (auth_role() = 'head_nurse');

-- profiles: users see their own profile + colleagues in same ward; head nurse sees all
create policy profiles_select on profiles
  for select using (
    id = auth.uid()
    or ward_id = auth_ward_id()
    or auth_role() = 'head_nurse'
  );

create policy profiles_update_self on profiles
  for update using (id = auth.uid())
  with check (id = auth.uid());

create policy profiles_head_nurse_manage on profiles
  for all using (auth_role() = 'head_nurse')
  with check (auth_role() = 'head_nurse');

-- shifts: nurse sees own shifts; head nurse sees/manages all in their scope
create policy shifts_select on shifts
  for select using (
    nurse_id = auth.uid()
    or auth_role() = 'head_nurse'
  );

create policy shifts_head_nurse_write on shifts
  for all using (auth_role() = 'head_nurse')
  with check (auth_role() = 'head_nurse');

-- patients: visible to everyone in the same ward; only head nurse writes
create policy patients_select on patients
  for select using (
    ward_id = auth_ward_id() or auth_role() = 'head_nurse'
  );

create policy patients_head_nurse_write on patients
  for all using (auth_role() = 'head_nurse')
  with check (auth_role() = 'head_nurse');

-- notifications: only the receiver can read/update (mark as read) their own
create policy notifications_select on notifications
  for select using (receiver_id = auth.uid());

create policy notifications_update_own on notifications
  for update using (receiver_id = auth.uid())
  with check (receiver_id = auth.uid());

create policy notifications_insert on notifications
  for insert with check (true); -- inserted by triggers/service role & senders

-- quick_alerts: readable by ward members; insertable by ward members for their own ward
create policy quick_alerts_select on quick_alerts
  for select using (
    ward_id = auth_ward_id() or auth_role() = 'head_nurse'
  );

create policy quick_alerts_insert on quick_alerts
  for insert with check (
    sender_id = auth.uid() and ward_id = auth_ward_id()
  );

-- ----------------------------------------------------------------------------
-- Fan-out: turn a quick_alert into notifications rows for each recipient
-- ----------------------------------------------------------------------------
create or replace function fanout_quick_alert()
returns trigger
language plpgsql
security definer set search_path = public
as $$
declare
  alert_title text;
  alert_body text;
begin
  alert_body := case new.alert_type
    when 'PATIENT_ARRIVED' then '🚨 Hasta geldi!'
    when 'GOING_TO_SLEEP'  then '😴 Uykuya gidiyorum'
    when 'CAN_SLEEP'       then '✅ Uykuya gidebilirsin'
    when 'BREAK_TIME'      then '☕ Molaya çıkabilirsin'
    when 'NEED_HELP'       then '🆘 Yardıma ihtiyacım var'
    when 'ALL_CLEAR'       then '✅ Her şey yolunda'
  end;
  alert_title := 'Hızlı Bildirim';

  if new.receiver_id is not null then
    insert into notifications (title, body, sender_id, receiver_id, type)
    values (alert_title, alert_body, new.sender_id, new.receiver_id, 'quick_alert');
  else
    insert into notifications (title, body, sender_id, receiver_id, type)
    select alert_title, alert_body, new.sender_id, p.id, 'quick_alert'
    from profiles p
    where p.ward_id = new.ward_id and p.id <> new.sender_id;
  end if;

  return new;
end;
$$;

create trigger trg_fanout_quick_alert
  after insert on quick_alerts
  for each row execute function fanout_quick_alert();

-- ----------------------------------------------------------------------------
-- Notify nurse on shift creation
-- ----------------------------------------------------------------------------
create or replace function notify_shift_created()
returns trigger
language plpgsql
security definer set search_path = public
as $$
begin
  insert into notifications (title, body, sender_id, receiver_id, type)
  values (
    'Yeni Nöbet',
    'Yeni bir nöbetiniz oluşturuldu: ' || to_char(new.start_time, 'DD.MM.YYYY HH24:MI'),
    new.created_by,
    new.nurse_id,
    'shift_created'
  );
  return new;
end;
$$;

create trigger trg_notify_shift_created
  after insert on shifts
  for each row execute function notify_shift_created();

-- ----------------------------------------------------------------------------
-- Notify ward on patient status change
-- ----------------------------------------------------------------------------
create or replace function notify_patient_status()
returns trigger
language plpgsql
security definer set search_path = public
as $$
begin
  insert into notifications (title, body, sender_id, receiver_id, type)
  select
    case when new.status = 'arrived' then 'Hasta Geldi' else 'Hasta Ayrıldı' end,
    new.name || ' - ' || case when new.status = 'arrived' then 'geldi' else 'ayrıldı' end,
    new.created_by,
    p.id,
    case when new.status = 'arrived' then 'patient_arrived' else 'patient_left' end
  from profiles p
  where p.ward_id = new.ward_id;
  return new;
end;
$$;

create trigger trg_notify_patient_status
  after insert on patients
  for each row execute function notify_patient_status();

-- ----------------------------------------------------------------------------
-- Chat: direct messages between a nurse and the head nurse, or between two
-- nurses who share a shift (same day, same ward). No open ward broadcast.
-- ----------------------------------------------------------------------------
create table chat_messages (
  id uuid primary key default gen_random_uuid(),
  sender_id uuid not null references profiles(id) on delete cascade,
  receiver_id uuid not null references profiles(id) on delete cascade,
  ward_id uuid not null references wards(id) on delete cascade,
  body text not null check (char_length(trim(body)) > 0),
  created_at timestamptz not null default now()
);

create index idx_chat_messages_ward_id on chat_messages(ward_id, created_at);
create index idx_chat_messages_receiver_id on chat_messages(receiver_id, created_at);

alter table chat_messages enable row level security;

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

create policy chat_messages_select on chat_messages
  for select using (sender_id = auth.uid() or receiver_id = auth.uid());

create policy chat_messages_insert on chat_messages
  for insert with check (
    sender_id = auth.uid() and can_chat_with(receiver_id)
  );

-- ----------------------------------------------------------------------------
-- Realtime: enable for tables the app subscribes to
-- ----------------------------------------------------------------------------
alter publication supabase_realtime add table notifications;
alter publication supabase_realtime add table shifts;
alter publication supabase_realtime add table quick_alerts;
alter publication supabase_realtime add table patients;
alter publication supabase_realtime add table chat_messages;
