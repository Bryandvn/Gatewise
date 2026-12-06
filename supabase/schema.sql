-- Gatewise database schema for Supabase (Postgres).
-- Run this whole file once in Supabase: SQL Editor > New query > paste > Run.
-- Money is stored in naira as numeric(12,2).

create extension if not exists pgcrypto;

-- ---------- tables ----------
create table if not exists public.estates (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  join_code text not null unique,
  levy_amount numeric(12,2) not null default 75000,
  created_at timestamptz not null default now()
);

create table if not exists public.houses (
  id uuid primary key default gen_random_uuid(),
  estate_id uuid not null references public.estates(id) on delete cascade,
  number text not null,
  levy_owed numeric(12,2) not null default 0,
  blocked boolean not null default false,
  created_at timestamptz not null default now(),
  unique (estate_id, number)
);

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null default '',
  first_name text not null default '',
  last_name text not null default '',
  email text,
  address text not null default '',
  country text not null default 'Nigeria',
  avatar_url text,
  phone text,
  estate_id uuid references public.estates(id),
  house_id uuid references public.houses(id),
  role text not null default 'resident' check (role in ('resident','guard','manager')),
  created_at timestamptz not null default now()
);

create table if not exists public.passes (
  id uuid primary key default gen_random_uuid(),
  estate_id uuid not null references public.estates(id) on delete cascade,
  house_id uuid not null references public.houses(id) on delete cascade,
  host_id uuid not null references public.profiles(id) on delete cascade,
  code text not null check (code ~ '^[0-9]{6}$'),
  visitor_name text not null,
  kind text not null default 'once' check (kind in ('once','window')),
  valid_until timestamptz not null,
  used_at timestamptz,
  revoked boolean not null default false,
  created_at timestamptz not null default now(),
  unique (estate_id, code)
);

create table if not exists public.gate_events (
  id uuid primary key default gen_random_uuid(),
  estate_id uuid not null references public.estates(id) on delete cascade,
  pass_id uuid references public.passes(id) on delete set null,
  house_id uuid references public.houses(id) on delete set null,
  visitor_name text not null,
  direction text not null default 'in' check (direction in ('in','out')),
  gate text not null default 'Main gate',
  guard_id uuid references public.profiles(id),
  offline boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists public.wallet_tx (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  amount numeric(12,2) not null,              -- positive = money in, negative = money out
  kind text not null check (kind in ('topup','power','levy')),
  status text not null default 'success' check (status in ('pending','success','failed')),
  reference text unique,
  description text not null default '',
  created_at timestamptz not null default now()
);

create table if not exists public.meters (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  label text not null,
  meter_number text not null,
  disco text not null default 'Eko DisCo',
  created_at timestamptz not null default now()
);

create table if not exists public.power_purchases (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  estate_id uuid references public.estates(id),
  meter_id uuid references public.meters(id) on delete set null,
  amount numeric(12,2) not null,
  units numeric(10,1) not null,
  token text not null,
  simulated boolean not null default true,
  created_at timestamptz not null default now()
);

create index if not exists gate_events_estate_time on public.gate_events (estate_id, created_at desc);
create index if not exists passes_house on public.passes (house_id, created_at desc);
create index if not exists wallet_user on public.wallet_tx (user_id, created_at desc);

-- ---------- helpers ----------
create or replace function public.my_profile() returns public.profiles
language sql stable security definer set search_path = public as $$
  select * from public.profiles where id = auth.uid()
$$;

create or replace function public.my_role() returns text
language sql stable security definer set search_path = public as $$
  select role from public.profiles where id = auth.uid()
$$;

create or replace function public.my_estate() returns uuid
language sql stable security definer set search_path = public as $$
  select estate_id from public.profiles where id = auth.uid()
$$;

-- new auth user -> empty profile
create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, phone) values (new.id, new.phone) on conflict (id) do nothing;
  return new;
end $$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
for each row execute function public.handle_new_user();

-- ---------- row level security ----------
alter table public.estates enable row level security;
alter table public.houses enable row level security;
alter table public.profiles enable row level security;
alter table public.passes enable row level security;
alter table public.gate_events enable row level security;
alter table public.wallet_tx enable row level security;
alter table public.meters enable row level security;
alter table public.power_purchases enable row level security;

drop policy if exists estates_read on public.estates;
create policy estates_read on public.estates for select using (id = public.my_estate());

drop policy if exists houses_read on public.houses;
create policy houses_read on public.houses for select using (
  id = (select house_id from public.profiles where id = auth.uid())
  or (estate_id = public.my_estate() and public.my_role() in ('guard','manager')));

drop policy if exists profiles_read on public.profiles;
create policy profiles_read on public.profiles for select using (
  id = auth.uid() or (estate_id = public.my_estate() and public.my_role() = 'manager'));

drop policy if exists passes_read on public.passes;
create policy passes_read on public.passes for select using (
  house_id = (select house_id from public.profiles where id = auth.uid())
  or (estate_id = public.my_estate() and public.my_role() in ('guard','manager')));

drop policy if exists events_read on public.gate_events;
create policy events_read on public.gate_events for select using (
  (estate_id = public.my_estate() and public.my_role() in ('guard','manager'))
  or house_id = (select house_id from public.profiles where id = auth.uid()));

drop policy if exists wallet_read on public.wallet_tx;
create policy wallet_read on public.wallet_tx for select using (user_id = auth.uid());

drop policy if exists meters_rw on public.meters;
create policy meters_rw on public.meters for all using (user_id = auth.uid()) with check (user_id = auth.uid());

drop policy if exists power_read on public.power_purchases;
create policy power_read on public.power_purchases for select using (user_id = auth.uid());

-- All writes other than meters go through the functions below.

-- ---------- functions the app calls ----------

-- finish sign up: name, estate join code, house number and the person's details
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

-- wallet balance and this month's top-ups
create or replace function public.wallet_summary()
returns table (balance numeric, topped_up_month numeric) language sql stable security definer set search_path = public as $$
  select coalesce(sum(amount) filter (where status = 'success'), 0),
         coalesce(sum(amount) filter (where status = 'success' and kind = 'topup' and created_at >= date_trunc('month', now())), 0)
  from public.wallet_tx where user_id = auth.uid()
$$;

-- resident creates a visitor pass
create or replace function public.create_pass(p_visitor text, p_kind text, p_hours int)
returns public.passes language plpgsql security definer set search_path = public as $$
declare me public.profiles; h public.houses; c text; p public.passes; tries int := 0;
begin
  select * into me from public.profiles where id = auth.uid();
  if me.house_id is null then raise exception 'Finish sign up first'; end if;
  select * into h from public.houses where id = me.house_id;
  if h.blocked then raise exception 'Visitor codes are paused: service charge outstanding'; end if;
  if coalesce(trim(p_visitor), '') = '' then raise exception 'Add the visitor name'; end if;
  loop
    c := lpad((floor(random() * 1000000))::int::text, 6, '0');
    exit when not exists (select 1 from public.passes where estate_id = me.estate_id and code = c);
    tries := tries + 1; if tries > 20 then raise exception 'Try again'; end if;
  end loop;
  insert into public.passes (estate_id, house_id, host_id, code, visitor_name, kind, valid_until)
  values (me.estate_id, me.house_id, me.id, c, trim(p_visitor),
          case when p_kind = 'window' then 'window' else 'once' end,
          now() + make_interval(hours => greatest(1, least(coalesce(p_hours, 24), 24 * 30))))
  returning * into p;
  return p;
end $$;

-- guard checks a code
create or replace function public.verify_pass(p_code text)
returns table (pass_id uuid, status text, visitor_name text, house_number text, host_name text, kind text, valid_until timestamptz, used_at timestamptz)
language plpgsql security definer set search_path = public as $$
declare me public.profiles; p public.passes;
begin
  select * into me from public.profiles where id = auth.uid();
  if me.role not in ('guard','manager') then raise exception 'Guards only'; end if;
  select * into p from public.passes where estate_id = me.estate_id and code = trim(p_code);
  if p.id is null then
    return query select null::uuid, 'invalid'::text, null::text, null::text, null::text, null::text, null::timestamptz, null::timestamptz; return;
  end if;
  return query select p.id,
    case when p.revoked then 'revoked' when p.kind = 'once' and p.used_at is not null then 'used'
         when now() > p.valid_until then 'expired' else 'valid' end,
    p.visitor_name, h.number, pr.full_name, p.kind, p.valid_until, p.used_at
  from public.houses h, public.profiles pr where h.id = p.house_id and pr.id = p.host_id;
end $$;

-- guard lets a visitor in (or records an exit)
create or replace function public.record_entry(p_pass uuid, p_direction text default 'in', p_gate text default 'Main gate', p_offline boolean default false, p_at timestamptz default null)
returns public.gate_events language plpgsql security definer set search_path = public as $$
declare me public.profiles; p public.passes; ev public.gate_events;
begin
  select * into me from public.profiles where id = auth.uid();
  if me.role not in ('guard','manager') then raise exception 'Guards only'; end if;
  select * into p from public.passes where id = p_pass and estate_id = me.estate_id;
  if p.id is null then raise exception 'Pass not found'; end if;
  if p_direction = 'in' and p.kind = 'once' and p.used_at is null then
    update public.passes set used_at = coalesce(p_at, now()) where id = p.id;
  end if;
  insert into public.gate_events (estate_id, pass_id, house_id, visitor_name, direction, gate, guard_id, offline, created_at)
  values (me.estate_id, p.id, p.house_id, p.visitor_name, case when p_direction = 'out' then 'out' else 'in' end,
          coalesce(p_gate, 'Main gate'), me.id, p_offline, coalesce(p_at, now()))
  returning * into ev;
  return ev;
end $$;

-- guard downloads today's active passes for offline checks
create or replace function public.guard_offline_list()
returns table (pass_id uuid, code text, visitor_name text, house_number text, host_name text, kind text, valid_until timestamptz, used_at timestamptz)
language sql stable security definer set search_path = public as $$
  select p.id, p.code, p.visitor_name, h.number, pr.full_name, p.kind, p.valid_until, p.used_at
  from public.passes p join public.houses h on h.id = p.house_id join public.profiles pr on pr.id = p.host_id
  where p.estate_id = public.my_estate() and public.my_role() in ('guard','manager')
    and not p.revoked and p.valid_until > now() - interval '1 day'
$$;

-- resident pays service charge from wallet
create or replace function public.pay_levy()
returns numeric language plpgsql security definer set search_path = public as $$
declare me public.profiles; h public.houses; bal numeric;
begin
  select * into me from public.profiles where id = auth.uid();
  select * into h from public.houses where id = me.house_id for update;
  if h.levy_owed <= 0 then raise exception 'Nothing to pay'; end if;
  select coalesce(sum(amount), 0) into bal from public.wallet_tx where user_id = me.id and status = 'success';
  if bal < h.levy_owed then raise exception 'Not enough in wallet. Top up first.'; end if;
  insert into public.wallet_tx (user_id, amount, kind, description) values (me.id, -h.levy_owed, 'levy', 'Service charge · House ' || h.number);
  update public.houses set levy_owed = 0, blocked = false where id = h.id;
  return h.levy_owed;
end $$;

-- resident buys power from wallet (token is simulated until a vending provider is connected)
create or replace function public.buy_power(p_meter uuid, p_amount numeric)
returns public.power_purchases language plpgsql security definer set search_path = public as $$
declare me public.profiles; m public.meters; bal numeric; u numeric; t text := ''; pp public.power_purchases;
begin
  select * into me from public.profiles where id = auth.uid();
  select * into m from public.meters where id = p_meter and user_id = me.id;
  if m.id is null then raise exception 'Choose one of your meters'; end if;
  if p_amount < 1000 then raise exception 'Minimum is ₦1,000'; end if;
  perform pg_advisory_xact_lock(hashtext(me.id::text));
  select coalesce(sum(amount), 0) into bal from public.wallet_tx where user_id = me.id and status = 'success';
  if bal < p_amount then raise exception 'Not enough in wallet. Top up first.'; end if;
  u := round(((p_amount - 100) / 1.075 / 209.5)::numeric, 1);   -- sample Band A tariff
  for i in 1..20 loop t := t || floor(random() * 10)::int::text; end loop;
  t := regexp_replace(t, '(\d{4})(?=\d)', '\1 ', 'g');
  insert into public.wallet_tx (user_id, amount, kind, description) values (me.id, -p_amount, 'power', 'Power token · ' || m.label || ' · ' || u || ' kWh');
  insert into public.power_purchases (user_id, estate_id, meter_id, amount, units, token)
  values (me.id, me.estate_id, m.id, p_amount, u, t) returning * into pp;
  return pp;
end $$;

-- manager: block / unblock a house and set what it owes
create or replace function public.manager_set_house(p_house uuid, p_owed numeric, p_blocked boolean)
returns public.houses language plpgsql security definer set search_path = public as $$
declare h public.houses;
begin
  if public.my_role() <> 'manager' then raise exception 'Managers only'; end if;
  update public.houses set levy_owed = greatest(0, coalesce(p_owed, levy_owed)), blocked = coalesce(p_blocked, blocked)
  where id = p_house and estate_id = public.my_estate() returning * into h;
  return h;
end $$;

-- manager: change someone's role in the estate
create or replace function public.manager_set_role(p_user uuid, p_role text)
returns public.profiles language plpgsql security definer set search_path = public as $$
declare p public.profiles;
begin
  if public.my_role() <> 'manager' then raise exception 'Managers only'; end if;
  if p_role not in ('resident','guard','manager') then raise exception 'Unknown role'; end if;
  update public.profiles set role = p_role where id = p_user and estate_id = public.my_estate() returning * into p;
  return p;
end $$;

-- manager: power sales for the last 7 days
create or replace function public.manager_power_stats()
returns table (day date, total numeric, purchases bigint) language sql stable security definer set search_path = public as $$
  select d::date, coalesce(sum(pp.amount), 0), count(pp.id)
  from generate_series((current_date - 6)::timestamp, current_date::timestamp, interval '1 day') d
  left join public.power_purchases pp on pp.created_at::date = d::date and pp.estate_id = public.my_estate()
  where public.my_role() = 'manager'
  group by d order by d
$$;


-- ---------- server-only functions (used by /api with the service role key) ----------
create or replace function public.server_power_reserve(p_user uuid, p_meter uuid, p_amount numeric)
returns uuid language plpgsql security definer set search_path = public as $$
declare m public.meters; bal numeric; tx uuid;
begin
  select * into m from public.meters where id = p_meter and user_id = p_user;
  if m.id is null then raise exception 'Choose one of your meters'; end if;
  if p_amount < 1000 then raise exception 'Minimum is ₦1,000'; end if;
  perform pg_advisory_xact_lock(hashtext(p_user::text));
  select coalesce(sum(amount), 0) into bal from public.wallet_tx where user_id = p_user and status = 'success';
  if bal < p_amount then raise exception 'Not enough in wallet. Top up first.'; end if;
  insert into public.wallet_tx (user_id, amount, kind, description)
  values (p_user, -p_amount, 'power', 'Power token · ' || m.label || ' · processing') returning id into tx;
  return tx;
end $$;

create or replace function public.server_power_finish(p_tx uuid, p_ok boolean, p_token text, p_units numeric, p_ref text)
returns public.power_purchases language plpgsql security definer set search_path = public as $$
declare t public.wallet_tx; pr public.profiles; pp public.power_purchases; m public.meters;
begin
  select * into t from public.wallet_tx where id = p_tx;
  if not p_ok then
    update public.wallet_tx set status = 'failed', description = replace(description, 'processing', 'failed, refunded') where id = p_tx;
    return null;
  end if;
  select * into pr from public.profiles where id = t.user_id;
  select * into m from public.meters where user_id = t.user_id and t.description like 'Power token · ' || label || '%' limit 1;
  update public.wallet_tx set reference = p_ref, description = 'Power token · ' || coalesce(m.label, 'meter') || ' · ' || coalesce(p_units::text, '?') || ' kWh' where id = p_tx;
  insert into public.power_purchases (user_id, estate_id, meter_id, amount, units, token, simulated)
  values (t.user_id, pr.estate_id, m.id, -t.amount, coalesce(p_units, 0), p_token, false) returning * into pp;
  return pp;
end $$;

create or replace function public.server_credit_topup(p_reference text, p_amount numeric)
returns boolean language plpgsql security definer set search_path = public as $$
begin
  update public.wallet_tx set status = 'success'
  where reference = p_reference and status = 'pending' and kind = 'topup' and amount = p_amount;
  return found;
end $$;

revoke execute on function public.server_power_reserve(uuid, uuid, numeric) from public;
revoke execute on function public.server_power_finish(uuid, boolean, text, numeric, text) from public;
revoke execute on function public.server_credit_topup(text, numeric) from public;
do $$ begin
  grant execute on function public.server_power_reserve(uuid, uuid, numeric) to service_role;
  grant execute on function public.server_power_finish(uuid, boolean, text, numeric, text) to service_role;
  grant execute on function public.server_credit_topup(text, numeric) to service_role;
exception when undefined_object then null; end $$;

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

-- live updates for the gate log
do $$ begin
  alter publication supabase_realtime add table public.gate_events;
exception when others then null; end $$;

-- ---------- first estate ----------
-- Change the name and join code to your real estate, then share the code with residents.
insert into public.estates (name, join_code) values ('Palm Grove Estate, Lekki', 'PALM2026')
on conflict (join_code) do nothing;
