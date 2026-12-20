-- Hexplay ID: Supabase Auth-backed player identity.
-- Each authenticated account receives an immutable HX-XXXXXXXX identifier.
-- Local/offline console profiles remain usable without an account.

create table if not exists public.hexplay_profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  hexplay_id text not null unique,
  username text,
  display_name text not null default 'Player',
  avatar_url text,
  is_public boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint hexplay_id_format check (hexplay_id ~ '^HX-[A-F0-9]{8}$'),
  constraint hexplay_username_format check (username is null or username ~ '^[a-z0-9_]{3,20}$'),
  constraint hexplay_display_name_length check (char_length(display_name) between 1 and 32)
);

create unique index if not exists hexplay_profiles_username_lower_uidx
  on public.hexplay_profiles (lower(username)) where username is not null;
create index if not exists hexplay_profiles_created_at_idx
  on public.hexplay_profiles (created_at desc);

alter table public.hexplay_profiles enable row level security;

create policy "Public profiles are viewable"
  on public.hexplay_profiles for select
  using (is_public = true or auth.uid() = id);
create policy "Users can update their own profile"
  on public.hexplay_profiles for update
  using (auth.uid() = id)
  with check (auth.uid() = id);

create or replace function public.hexplay_set_updated_at()
returns trigger language plpgsql set search_path = ''
as $$
begin
  if new.id is distinct from old.id
     or new.hexplay_id is distinct from old.hexplay_id
     or new.created_at is distinct from old.created_at then
    raise exception 'Hexplay account identifiers and creation time are immutable';
  end if;
  new.updated_at := now();
  return new;
end;
$$;

create trigger hexplay_profiles_updated_at
  before update on public.hexplay_profiles
  for each row execute function public.hexplay_set_updated_at();

create or replace function public.hexplay_create_profile_for_user()
returns trigger language plpgsql security definer set search_path = ''
as $$
declare
  new_display_name text;
  new_hexplay_id text;
begin
  new_display_name := coalesce(
    nullif(left(trim(new.raw_user_meta_data ->> 'display_name'), 32), ''),
    nullif(left(trim(new.raw_user_meta_data ->> 'name'), 32), ''),
    'Player'
  );
  new_hexplay_id := 'HX-' || upper(substr(md5(new.id::text || clock_timestamp()::text || random()::text), 1, 8));
  insert into public.hexplay_profiles (id, hexplay_id, display_name)
  values (new.id, new_hexplay_id, new_display_name)
  on conflict (id) do nothing;
  return new;
end;
$$;

create trigger on_auth_user_created_hexplay_profile
  after insert on auth.users
  for each row execute function public.hexplay_create_profile_for_user();

grant select on public.hexplay_profiles to authenticated;
grant update (username, display_name, avatar_url, is_public)
  on public.hexplay_profiles to authenticated;
