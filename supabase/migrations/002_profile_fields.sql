-- Gatewise migration 002: profile details, avatars, edit profile and delete account.
-- Paste this whole file into Supabase: SQL Editor > New query > Run. Safe to run more than once.

-- ---------- new profile columns ----------
alter table public.profiles add column if not exists first_name text not null default '';
alter table public.profiles add column if not exists last_name  text not null default '';
alter table public.profiles add column if not exists email      text;
alter table public.profiles add column if not exists address    text not null default '';
alter table public.profiles add column if not exists country    text not null default 'Nigeria';
alter table public.profiles add column if not exists avatar_url text;

-- fill first/last name for people who signed up before this change
update public.profiles
   set first_name = split_part(trim(full_name), ' ', 1),
       last_name  = trim(substr(trim(full_name), length(split_part(trim(full_name), ' ', 1)) + 1))
 where first_name = '' and trim(full_name) <> '';

-- ---------- finish sign up, now with the extra details ----------
drop function if exists public.complete_profile(text, text, text);
create or replace function public.complete_profile(
  p_name text, p_join_code text, p_house text,
  p_first_name text default null, p_last_name text default null, p_email text default null,
  p_address text default null, p_country text default null)
returns public.profiles language plpgsql security definer set search_path = public as $$
declare e public.estates; h public.houses; p public.profiles;
begin
  if auth.uid() is null then raise exception 'Not signed in'; end if;
  select * into e from public.estates where upper(join_code) = upper(trim(p_join_code));
  if e.id is null then raise exception 'Estate code not recognised. Ask your estate office.'; end if;
  select * into p from public.profiles where id = auth.uid();
  if p.house_id is not null and p.role = 'resident' and exists (
       select 1 from public.houses x where x.id = p.house_id and (x.estate_id <> e.id or x.number <> trim(p_house))) then
    raise exception 'You are already registered to a house. Ask the estate office to move you.';
  end if;
  insert into public.houses (estate_id, number) values (e.id, trim(p_house))
    on conflict (estate_id, number) do update set number = excluded.number
    returning * into h;
  update public.profiles set
      full_name  = trim(p_name),
      first_name = coalesce(nullif(trim(p_first_name), ''), first_name, ''),
      last_name  = coalesce(nullif(trim(p_last_name), ''), last_name, ''),
      email      = coalesce(nullif(lower(trim(p_email)), ''), email),
      address    = coalesce(nullif(trim(p_address), ''), address, ''),
      country    = coalesce(nullif(trim(p_country), ''), country, 'Nigeria'),
      estate_id  = e.id,
      house_id   = h.id
    where id = auth.uid() returning * into p;
  return p;
end $$;

-- ---------- edit profile ----------
create or replace function public.update_my_profile(
  p_first_name text, p_last_name text, p_email text, p_address text, p_country text)
returns public.profiles language plpgsql security definer set search_path = public as $$
declare p public.profiles;
begin
  if auth.uid() is null then raise exception 'Not signed in'; end if;
  if coalesce(trim(p_first_name), '') = '' or coalesce(trim(p_last_name), '') = '' then
    raise exception 'Add your first and last name';
  end if;
  if coalesce(trim(p_email), '') <> '' and trim(p_email) !~* '^[^@\s]+@[^@\s]+\.[^@\s]+$' then
    raise exception 'Enter a valid email address';
  end if;
  update public.profiles set
      first_name = trim(p_first_name),
      last_name  = trim(p_last_name),
      full_name  = trim(p_first_name) || ' ' || trim(p_last_name),
      email      = nullif(lower(trim(p_email)), ''),
      address    = coalesce(trim(p_address), ''),
      country    = coalesce(nullif(trim(p_country), ''), 'Nigeria')
    where id = auth.uid() returning * into p;
  return p;
end $$;

create or replace function public.set_my_avatar(p_url text)
returns public.profiles language plpgsql security definer set search_path = public as $$
declare p public.profiles;
begin
  if auth.uid() is null then raise exception 'Not signed in'; end if;
  update public.profiles set avatar_url = nullif(trim(p_url), '') where id = auth.uid() returning * into p;
  return p;
end $$;

-- ---------- delete account ----------
-- Removes the sign-in and everything that belongs to the person (wallet history, meters, passes).
create or replace function public.delete_my_account()
returns void language plpgsql security definer set search_path = public, auth as $$
declare uid uuid := auth.uid();
begin
  if uid is null then raise exception 'Not signed in'; end if;
  update public.gate_events set guard_id = null where guard_id = uid;  -- keep the gate log for the estate
  delete from auth.users where id = uid;                               -- profiles and the rest cascade
end $$;

revoke execute on function public.delete_my_account() from anon;

-- ---------- profile photos ----------
insert into storage.buckets (id, name, public) values ('avatars', 'avatars', true)
on conflict (id) do nothing;

-- each person can only write inside a folder named with their user id: avatars/<uid>/...
drop policy if exists avatars_read on storage.objects;
create policy avatars_read on storage.objects for select using (bucket_id = 'avatars');

drop policy if exists avatars_insert on storage.objects;
create policy avatars_insert on storage.objects for insert to authenticated
  with check (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text);

drop policy if exists avatars_update on storage.objects;
create policy avatars_update on storage.objects for update to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text);

drop policy if exists avatars_delete on storage.objects;
create policy avatars_delete on storage.objects for delete to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text);
