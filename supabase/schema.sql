-- ALS Clan Portal: Supabase schema
-- Run once in Supabase SQL Editor after creating the project.
create extension if not exists pgcrypto;

create table if not exists public.member_profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  player_name text not null,
  player_id text not null unique,
  state_number text not null default '4475',
  furnace_level text,
  total_power bigint check (total_power is null or total_power >= 0),
  infantry_power bigint check (infantry_power is null or infantry_power >= 0),
  lancers_power bigint check (lancers_power is null or lancers_power >= 0),
  marksmen_power bigint check (marksmen_power is null or marksmen_power >= 0),
  chief_gear_level text,
  chief_charms_level text,
  hero_generation text,
  verification_status text not null default 'pending'
    check (verification_status in ('pending','approved','rejected')),
  verification_note text,
  verified_by uuid references auth.users(id),
  verified_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.member_stat_history (
  id bigint generated always as identity primary key,
  member_id uuid not null references public.member_profiles(id) on delete cascade,
  recorded_at timestamptz not null default now(),
  furnace_level text,
  total_power bigint check (total_power is null or total_power >= 0),
  infantry_power bigint,
  lancers_power bigint,
  marksmen_power bigint,
  source text not null default 'member_submission'
    check (source in ('member_submission','officer_verified','imported'))
);

create table if not exists public.user_roles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  role text not null check (role in ('member','r4','r5')),
  created_at timestamptz not null default now()
);

create or replace function public.is_officer()
returns boolean language sql stable security definer
set search_path = public
as $$
  select exists (
    select 1 from public.user_roles
    where user_id = auth.uid() and role in ('r4','r5')
  );
$$;

create or replace function public.touch_updated_at()
returns trigger language plpgsql as $$
begin new.updated_at = now(); return new; end;
$$;

drop trigger if exists member_profiles_touch_updated_at on public.member_profiles;
create trigger member_profiles_touch_updated_at
before update on public.member_profiles
for each row execute function public.touch_updated_at();

alter table public.member_profiles enable row level security;
alter table public.member_stat_history enable row level security;
alter table public.user_roles enable row level security;

-- Authenticated members may read approved alliance roster entries.
drop policy if exists "approved roster readable by authenticated" on public.member_profiles;
create policy "approved roster readable by authenticated"
on public.member_profiles for select to authenticated
using (verification_status = 'approved' or id = auth.uid() or public.is_officer());

-- Members may create and edit only their own pending profile.
drop policy if exists "member creates own profile" on public.member_profiles;
create policy "member creates own profile"
on public.member_profiles for insert to authenticated
with check (id = auth.uid() and verification_status = 'pending');

drop policy if exists "member edits own profile" on public.member_profiles;
create policy "member edits own profile"
on public.member_profiles for update to authenticated
using (id = auth.uid() and verification_status <> 'approved')
with check (id = auth.uid() and verification_status <> 'approved');

-- Officers can review and maintain profiles.
drop policy if exists "officers manage profiles" on public.member_profiles;
create policy "officers manage profiles"
on public.member_profiles for all to authenticated
using (public.is_officer()) with check (public.is_officer());

drop policy if exists "member reads own history" on public.member_stat_history;
create policy "member reads own history"
on public.member_stat_history for select to authenticated
using (member_id = auth.uid() or public.is_officer());

drop policy if exists "member submits own history" on public.member_stat_history;
create policy "member submits own history"
on public.member_stat_history for insert to authenticated
with check (member_id = auth.uid());

drop policy if exists "officers manage history" on public.member_stat_history;
create policy "officers manage history"
on public.member_stat_history for all to authenticated
using (public.is_officer()) with check (public.is_officer());

drop policy if exists "users read own role" on public.user_roles;
create policy "users read own role"
on public.user_roles for select to authenticated
using (user_id = auth.uid() or public.is_officer());

-- No client-side role assignment policy: initial R4/R5 roles must be assigned
-- by the project owner in the Supabase SQL editor, never by public signup.

-- Private evidence bucket. Upload paths should be <auth.uid()>/<filename>.
insert into storage.buckets (id, name, public)
values ('member-verification', 'member-verification', false)
on conflict (id) do nothing;

drop policy if exists "member uploads own verification" on storage.objects;
create policy "member uploads own verification"
on storage.objects for insert to authenticated
with check (bucket_id = 'member-verification' and (storage.foldername(name))[1] = auth.uid()::text);

drop policy if exists "member reads own verification" on storage.objects;
create policy "member reads own verification"
on storage.objects for select to authenticated
using (bucket_id = 'member-verification' and ((storage.foldername(name))[1] = auth.uid()::text or public.is_officer()));

drop policy if exists "officers delete verification" on storage.objects;
create policy "officers delete verification"
on storage.objects for delete to authenticated
using (bucket_id = 'member-verification' and public.is_officer());

-- After the first R4/R5 accounts sign up, replace the UUIDs below and run:
-- insert into public.user_roles (user_id, role)
-- values ('AUTH-USER-UUID-HERE', 'r5'), ('ANOTHER-UUID-HERE', 'r4');
