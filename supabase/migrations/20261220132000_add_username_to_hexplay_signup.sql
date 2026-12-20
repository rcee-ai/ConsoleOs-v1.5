-- Include the optional username selected during Hexplay ID registration.
create or replace function public.hexplay_create_profile_for_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  new_display_name text;
  new_username text;
  new_hexplay_id text;
begin
  new_display_name := coalesce(
    nullif(left(trim(new.raw_user_meta_data ->> 'display_name'), 32), ''),
    nullif(left(trim(new.raw_user_meta_data ->> 'name'), 32), ''),
    'Player'
  );
  new_username := nullif(lower(trim(new.raw_user_meta_data ->> 'username')), '');
  new_hexplay_id := 'HX-' || upper(substr(md5(new.id::text || clock_timestamp()::text || random()::text), 1, 8));

  insert into public.hexplay_profiles (id, hexplay_id, display_name, username)
  values (new.id, new_hexplay_id, new_display_name, new_username)
  on conflict (id) do nothing;

  return new;
end;
$$;

-- This function is only intended to run as the auth.users trigger.
revoke execute on function public.hexplay_create_profile_for_user() from public, anon, authenticated;
