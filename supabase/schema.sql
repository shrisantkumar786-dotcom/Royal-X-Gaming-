-- Royal X Gaming - coin system ka database (Supabase / Postgres)
-- Supabase dashboard -> SQL Editor me yeh poora file run kar dijiye.

-- 1. Users ka profile (Supabase auth se juda hua)
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  name text,
  phone text,
  upi_id text,
  created_at timestamptz default now()
);

-- 2. Har coin movement ka ledger - balance isi se nikalta hai
create table if not exists public.coin_transactions (
  id bigserial primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  kind text not null check (kind in ('earn','spend')),
  reason text not null,
  coins integer not null check (coins > 0),
  match_id text,
  created_at timestamptz default now()
);
create index if not exists idx_coin_tx_user on public.coin_transactions(user_id, created_at desc);

-- 3. Store ke items
create table if not exists public.store_items (
  id text primary key,
  name text not null,
  description text,
  price_coins integer not null check (price_coins > 0),
  category text,
  active boolean default true
);

-- 4. Kharidari
create table if not exists public.orders (
  id bigserial primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  item_id text not null references public.store_items(id),
  coins_spent integer not null,
  status text default 'pending' check (status in ('pending','delivered','cancelled')),
  address text,
  created_at timestamptz default now()
);

-- 5. Balance nikalne ka view
create or replace view public.coin_balance
with (security_invoker = true) as
select user_id,
       coalesce(sum(case when kind = 'earn' then coins else -coins end), 0) as balance
from public.coin_transactions
group by user_id;

-- 6. RLS - har user sirf apna data dekhe
alter table public.profiles enable row level security;
alter table public.coin_transactions enable row level security;
alter table public.orders enable row level security;
alter table public.store_items enable row level security;

drop policy if exists "own profile" on public.profiles;
create policy "own profile" on public.profiles
  for all using (auth.uid() = id) with check (auth.uid() = id);

drop policy if exists "own coins read" on public.coin_transactions;
create policy "own coins read" on public.coin_transactions
  for select using (auth.uid() = user_id);

drop policy if exists "own orders" on public.orders;
create policy "own orders" on public.orders
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists "store items public" on public.store_items;
create policy "store items public" on public.store_items
  for select using (active);

-- 7. Coin dene ka function - sirf server/edge function se chalayein
create or replace function public.grant_coins(p_user uuid, p_reason text, p_coins int, p_match text default null)
returns void
language plpgsql
security definer
as $$
declare
  earned_today int;
begin
  select coalesce(sum(coins),0) into earned_today
  from public.coin_transactions
  where user_id = p_user and kind = 'earn' and created_at::date = current_date;

  if earned_today + p_coins > 500 then
    raise exception 'Daily coin limit (500) cross ho gayi';
  end if;

  insert into public.coin_transactions(user_id, kind, reason, coins, match_id)
  values (p_user, 'earn', p_reason, p_coins, p_match);
end;
$$;

-- 7b. grant_coins sirf server se chale - public key se nahi
revoke execute on function public.grant_coins(uuid, text, int, text) from anon, authenticated;

-- 8. Kharidne ka function - balance check ke saath
create or replace function public.buy_item(p_item text)
returns void
language plpgsql
security definer
as $$
declare
  v_user uuid := auth.uid();
  v_price int;
  v_balance int;
begin
  select price_coins into v_price from public.store_items where id = p_item and active;
  if v_price is null then raise exception 'Item nahi mila'; end if;

  select coalesce(sum(case when kind='earn' then coins else -coins end),0)
  into v_balance from public.coin_transactions where user_id = v_user;

  if v_balance < v_price then raise exception 'Coin kam hain'; end if;

  insert into public.coin_transactions(user_id, kind, reason, coins)
  values (v_user, 'spend', 'Bought: ' || p_item, v_price);

  insert into public.orders(user_id, item_id, coins_spent) values (v_user, p_item, v_price);
end;
$$;

-- 9. Shuruaati store items
insert into public.store_items (id, name, description, price_coins, category) values
  ('pass20','Rs 20 match ka free entry','Ek paid match free',500,'entry'),
  ('pass50','Rs 50 match ka free entry','Ek paid match free',1200,'entry'),
  ('coupon50','Rs 50 off coupon','Min Rs 200 entry, 30 din valid',1000,'coupon'),
  ('frame','Royal avatar frame','Profile par chamakta frame',800,'profile'),
  ('theme','Gold theme','App ka rang badlo',300,'profile'),
  ('crown','Weekly Crown ticket','Season finale ka seat',2500,'tournament'),
  ('boost','Double coin booster','1 din ke liye 2x coin',800,'booster'),
  ('merch','RX T-shirt','Delivery 7-10 din',8000,'merch')
on conflict (id) do nothing;


-- 10. Permissions - app se read/write ke liye zaroori grants
grant usage on schema public to anon, authenticated;
grant select on public.coin_balance to anon, authenticated;
grant select on public.store_items to anon, authenticated;
grant select, insert on public.coin_transactions to authenticated;
grant select, insert, update on public.profiles to authenticated;
grant select, insert on public.orders to authenticated;
grant usage, select on all sequences in schema public to authenticated;


-- 11. Daily login bonus - server par ek din me ek baar
create or replace function public.claim_daily()
returns int
language plpgsql
security definer
as $$
declare
  v_user uuid := auth.uid();
  v_last date;
  v_today int;
begin
  if v_user is null then raise exception 'login nahi hai'; end if;

  select max(created_at)::date into v_last
  from public.coin_transactions
  where user_id = v_user and reason = 'Daily login';

  if v_last = current_date then
    raise exception 'Aaj ka bonus mil chuka hai';
  end if;

  select coalesce(sum(coins),0) into v_today
  from public.coin_transactions
  where user_id = v_user and kind = 'earn' and created_at::date = current_date;

  if v_today + 10 > 500 then
    raise exception 'Daily limit (500) cross ho gayi';
  end if;

  insert into public.coin_transactions(user_id, kind, reason, coins)
  values (v_user, 'earn', 'Daily login', 10);

  return 10;
end;
$$;

grant execute on function public.claim_daily() to authenticated;

-- 12. Leaderboard - top players
create or replace function public.top_players(p_limit int default 20)
returns table(name text, coins bigint)
language sql
security definer
as $$
  select coalesce(p.name, 'Player') as name,
         coalesce(sum(case when t.kind = 'earn' then t.coins else -t.coins end), 0)::bigint as coins
  from public.coin_transactions t
  left join public.profiles p on p.id = t.user_id
  group by p.name, t.user_id
  order by coins desc
  limit p_limit;
$$;

grant execute on function public.top_players(int) to anon, authenticated;


-- 13. Tournaments
create table if not exists public.tournaments (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  game text not null default 'Free Fire India',
  mode text default 'Squad',
  entry_coins int not null default 0,
  prize_coins int not null default 0,
  slots int not null default 48,
  joined int not null default 0,
  starts_at timestamptz not null,
  room_id text,
  room_pass text,
  status text not null default 'open',
  created_at timestamptz default now()
);

alter table public.tournaments enable row level security;
drop policy if exists "tournaments read" on public.tournaments;
create policy "tournaments read" on public.tournaments for select using (true);
grant select on public.tournaments to anon, authenticated;

create table if not exists public.registrations (
  id uuid primary key default gen_random_uuid(),
  tournament_id uuid references public.tournaments(id) on delete cascade,
  user_id uuid not null,
  created_at timestamptz default now(),
  unique (tournament_id, user_id)
);

alter table public.registrations enable row level security;
drop policy if exists "regs own" on public.registrations;
create policy "regs own" on public.registrations for select using (auth.uid() = user_id);
grant select on public.registrations to authenticated;

-- 14. Tournament join (coins kat kar entry)
create or replace function public.join_tournament(p_id uuid)
returns int
language plpgsql
security definer
as $$
declare
  v_user uuid := auth.uid();
  v_t public.tournaments;
  v_bal int;
begin
  if v_user is null then raise exception 'Pehle login kariye'; end if;

  select * into v_t from public.tournaments where id = p_id for update;
  if not found then raise exception 'Tournament nahi mila'; end if;
  if v_t.status <> 'open' then raise exception 'Registration band hai'; end if;
  if v_t.joined >= v_t.slots then raise exception 'Slots bhar gaye'; end if;

  if exists (select 1 from public.registrations where tournament_id = p_id and user_id = v_user) then
    raise exception 'Aap pehle se registered hain';
  end if;

  select coalesce(sum(case when kind = 'earn' then coins else -coins end), 0)
    into v_bal from public.coin_transactions where user_id = v_user;

  if v_bal < v_t.entry_coins then raise exception 'Coins kam hain'; end if;

  if v_t.entry_coins > 0 then
    insert into public.coin_transactions(user_id, kind, reason, coins)
    values (v_user, 'spend', 'Tournament entry: ' || v_t.title, v_t.entry_coins);
  end if;

  insert into public.registrations(tournament_id, user_id) values (p_id, v_user);
  update public.tournaments set joined = joined + 1 where id = p_id;

  return v_bal - v_t.entry_coins;
end;
$$;
grant execute on function public.join_tournament(uuid) to authenticated;

-- 15. Room ID sirf registered players ko
create or replace function public.my_room(p_id uuid)
returns table(room_id text, room_pass text)
language sql
security definer
as $$
  select t.room_id, t.room_pass
  from public.tournaments t
  join public.registrations r on r.tournament_id = t.id
  where t.id = p_id and r.user_id = auth.uid();
$$;
grant execute on function public.my_room(uuid) to authenticated;

-- 16. Do sample tournaments (aapke liye)
insert into public.tournaments (title, game, mode, entry_coins, prize_coins, slots, starts_at, status)
select 'Free Fire Squad - Erangel', 'Free Fire India', 'Squad', 100, 2000, 48, now() + interval '1 day', 'open'
where not exists (select 1 from public.tournaments);

insert into public.tournaments (title, game, mode, entry_coins, prize_coins, slots, starts_at, status)
select 'Free Fire Solo - Bermuda', 'Free Fire India', 'Solo', 50, 1000, 50, now() + interval '2 day', 'open'
where (select count(*) from public.tournaments) = 1;


-- 17. Admin key aur admin functions
create table if not exists public.app_settings (key text primary key, value text not null);
insert into public.app_settings(key, value) values ('admin_key', 'royalx-admin-2026')
  on conflict (key) do nothing;

create or replace function public.admin_prize(p_key text, p_email text, p_coins int, p_reason text)
returns int language plpgsql security definer as $$
declare v_uid uuid; v_bal int;
begin
  if (select value from public.app_settings where key = 'admin_key') <> p_key then
    raise exception 'Galat admin key';
  end if;
  select id into v_uid from auth.users where lower(email) = lower(p_email) limit 1;
  if v_uid is null then raise exception 'Is email ka user nahi mila'; end if;
  if p_coins <= 0 or p_coins > 100000 then raise exception 'Coins galat hain'; end if;
  insert into public.coin_transactions(user_id, kind, reason, coins)
  values (v_uid, 'earn', coalesce(nullif(p_reason, ''), 'Prize'), p_coins);
  select coalesce(sum(case when kind = 'earn' then coins else -coins end), 0)
    into v_bal from public.coin_transactions where user_id = v_uid;
  return v_bal;
end; $$;
grant execute on function public.admin_prize(text, text, int, text) to anon, authenticated;

create or replace function public.admin_set_room(p_key text, p_id uuid, p_room text, p_pass text)
returns void language plpgsql security definer as $$
begin
  if (select value from public.app_settings where key = 'admin_key') <> p_key then
    raise exception 'Galat admin key';
  end if;
  update public.tournaments set room_id = p_room, room_pass = p_pass where id = p_id;
end; $$;
grant execute on function public.admin_set_room(text, uuid, text, text) to anon, authenticated;

create or replace function public.admin_add_tournament(
  p_key text, p_title text, p_game text, p_mode text,
  p_entry int, p_prize int, p_slots int, p_hours int)
returns uuid language plpgsql security definer as $$
declare v_id uuid;
begin
  if (select value from public.app_settings where key = 'admin_key') <> p_key then
    raise exception 'Galat admin key';
  end if;
  insert into public.tournaments(title, game, mode, entry_coins, prize_coins, slots, starts_at, status)
  values (p_title, p_game, p_mode, p_entry, p_prize, p_slots, now() + (p_hours || ' hours')::interval, 'open')
  returning id into v_id;
  return v_id;
end; $$;
grant execute on function public.admin_add_tournament(text, text, text, text, int, int, int, int) to anon, authenticated;


-- 18. Registered players ki list (admin ke liye)
create or replace function public.admin_registrations(p_key text, p_id uuid)
returns table(email text, joined_at timestamptz)
language plpgsql security definer as $$
begin
  if (select value from public.app_settings where key = 'admin_key') <> p_key then
    raise exception 'Galat admin key';
  end if;
  return query
    select u.email::text, r.created_at
    from public.registrations r
    join auth.users u on u.id = r.user_id
    where r.tournament_id = p_id
    order by r.created_at;
end; $$;
grant execute on function public.admin_registrations(text, uuid) to anon, authenticated;


-- 19. Free Fire naam profile me + admin list me dikhana
alter table public.profiles add column if not exists ff_name text;

drop function if exists public.admin_registrations(text, uuid);

create or replace function public.admin_registrations(p_key text, p_id uuid)
returns table(email text, ff_name text, joined_at timestamptz)
language plpgsql security definer as $$
begin
  if (select value from public.app_settings where key = 'admin_key') <> p_key then
    raise exception 'Galat admin key';
  end if;
  return query
    select u.email::text,
           coalesce(p.ff_name, p.name, '')::text,
           r.created_at
    from public.registrations r
    join auth.users u on u.id = r.user_id
    left join public.profiles p on p.id = r.user_id
    where r.tournament_id = p_id
    order by r.created_at;
end; $$;
grant execute on function public.admin_registrations(text, uuid) to anon, authenticated;
