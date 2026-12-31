-- =====================================================================
-- AgriCarnet Market - database schema for Supabase (PostgreSQL)
-- Owner: Charles.  Run once in: Supabase dashboard > SQL Editor.
-- To start again from zero, run reset.sql first.
-- Money is always an integer in XAF. Payments are simulated.
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1. Tables
-- ---------------------------------------------------------------------

-- One profile per logged-in user (created automatically at sign-up).
create table public.profiles (
  id          uuid primary key references auth.users (id) on delete cascade,
  full_name   text not null default '',
  role        text not null default 'farmer' check (role in ('farmer', 'buyer')),
  phone       text,
  village     text,
  created_at  timestamptz not null default now()
);

create table public.crops (
  id            uuid primary key default gen_random_uuid(),
  farmer_id     uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  name          text not null check (length(trim(name)) > 0),
  field_name    text not null default '',
  status        text not null default 'growing'
                check (status in ('planned', 'growing', 'ready_to_harvest', 'harvested', 'sold')),
  planting_date date not null default current_date,
  created_at    timestamptz not null default now()
);

-- A farmer publishes part of a crop for sale.
-- crop_name and farmer_name are copied by a trigger, so buyers can read
-- them without access to the farmer's private crops table.
create table public.listings (
  id               uuid primary key default gen_random_uuid(),
  crop_id          uuid not null references public.crops (id) on delete cascade,
  farmer_id        uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  crop_name        text not null default '',
  farmer_name      text not null default '',
  village          text not null default '',
  quantity_kg      integer not null check (quantity_kg >= 0),
  price_xaf_per_kg integer not null check (price_xaf_per_kg > 0),
  is_open          boolean not null default true,
  created_at       timestamptz not null default now()
);

-- Orders are created and changed ONLY by the functions in section 4,
-- never directly by the app.
create table public.orders (
  id          uuid primary key default gen_random_uuid(),
  listing_id  uuid not null references public.listings (id) on delete cascade,
  buyer_id    uuid not null references public.profiles (id) on delete cascade,
  crop_name   text not null default '',
  buyer_name  text not null default '',
  quantity_kg integer not null check (quantity_kg > 0),
  total_xaf   integer not null check (total_xaf >= 0),
  status      text not null default 'pending'
              check (status in ('pending', 'accepted', 'refused', 'paid', 'delivered')),
  created_at  timestamptz not null default now()
);

create sequence public.payment_ref_seq;

create table public.payments (
  id         uuid primary key default gen_random_uuid(),
  order_id   uuid not null unique references public.orders (id) on delete cascade,
  method     text not null default 'simulation',
  reference  text not null,
  status     text not null check (status in ('success', 'failed')),
  paid_at    timestamptz not null default now()
);

create table public.transactions (
  id          uuid primary key default gen_random_uuid(),
  crop_id     uuid not null references public.crops (id) on delete cascade,
  type        text not null check (type in ('expense', 'sale')),
  amount_xaf  integer not null check (amount_xaf > 0),
  category    text not null default '',
  date        date not null default current_date,
  note        text not null default '',
  order_id    uuid references public.orders (id) on delete set null,
  created_at  timestamptz not null default now()
);

-- A paid order can create only one sale.
create unique index transactions_one_sale_per_order
  on public.transactions (order_id) where order_id is not null;

create index crops_farmer_idx        on public.crops (farmer_id);
create index transactions_crop_idx   on public.transactions (crop_id);
create index listings_farmer_idx     on public.listings (farmer_id);
create index listings_crop_idx       on public.listings (crop_id);
create index orders_buyer_idx        on public.orders (buyer_id);
create index orders_listing_idx      on public.orders (listing_id);

-- Profit per crop for the logged-in farmer (used by the summary screen).
-- security_invoker: the caller's own access rules apply.
create view public.crop_profit with (security_invoker = true) as
select
  c.id as crop_id,
  c.farmer_id,
  coalesce(sum(t.amount_xaf) filter (where t.type = 'sale'), 0)::integer    as sales_xaf,
  coalesce(sum(t.amount_xaf) filter (where t.type = 'expense'), 0)::integer as expenses_xaf,
  (coalesce(sum(t.amount_xaf) filter (where t.type = 'sale'), 0)
   - coalesce(sum(t.amount_xaf) filter (where t.type = 'expense'), 0))::integer as profit_xaf
from public.crops c
left join public.transactions t on t.crop_id = c.id
group by c.id, c.farmer_id;

-- ---------------------------------------------------------------------
-- 2. Triggers
-- ---------------------------------------------------------------------

-- Create a profile when somebody signs up. The app sends full_name, role,
-- phone and village in the sign-up "data" field.
create function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, full_name, role, phone, village)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'full_name', ''),
    case when new.raw_user_meta_data ->> 'role' = 'buyer' then 'buyer' else 'farmer' end,
    nullif(new.raw_user_meta_data ->> 'phone', ''),
    nullif(new.raw_user_meta_data ->> 'village', '')
  );
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- A listing can only be created for one of my own crops, and copies the
-- crop name and the farmer name.
create function public.set_listing_defaults()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_crop_name   text;
  v_farmer_name text;
begin
  select c.name into v_crop_name
  from public.crops c
  where c.id = new.crop_id and c.farmer_id = auth.uid();

  if not found then
    raise exception 'Crop not found';
  end if;

  select p.full_name into v_farmer_name
  from public.profiles p
  where p.id = auth.uid();

  new.farmer_id   := auth.uid();
  new.crop_name   := v_crop_name;
  new.farmer_name := coalesce(v_farmer_name, '');
  return new;
end;
$$;

create trigger listings_set_defaults
  before insert on public.listings
  for each row execute function public.set_listing_defaults();

-- ---------------------------------------------------------------------
-- 3. Row Level Security
-- ---------------------------------------------------------------------

alter table public.profiles     enable row level security;
alter table public.crops        enable row level security;
alter table public.listings     enable row level security;
alter table public.orders       enable row level security;
alter table public.payments     enable row level security;
alter table public.transactions enable row level security;

-- Profiles: every logged-in user can read names and villages (buyers need
-- them); you can only change your own profile.
-- Note: the phone number is readable by logged-in users. Use fake numbers.
create policy profiles_read on public.profiles
  for select to authenticated using (true);
create policy profiles_update_own on public.profiles
  for update to authenticated
  using (id = (select auth.uid())) with check (id = (select auth.uid()));

-- Crops: private to the farmer.
create policy crops_own on public.crops
  for all to authenticated
  using (farmer_id = (select auth.uid()))
  with check (farmer_id = (select auth.uid()));

-- Transactions: private to the farmer who owns the crop.
create policy transactions_own on public.transactions
  for all to authenticated
  using (exists (select 1 from public.crops c
                 where c.id = transactions.crop_id and c.farmer_id = (select auth.uid())))
  with check (exists (select 1 from public.crops c
                      where c.id = transactions.crop_id and c.farmer_id = (select auth.uid())));

-- Listings: everybody logged in sees open listings; the farmer manages his own.
create policy listings_read on public.listings
  for select to authenticated
  using (is_open or farmer_id = (select auth.uid()));
create policy listings_insert_own on public.listings
  for insert to authenticated
  with check (farmer_id = (select auth.uid()));
create policy listings_update_own on public.listings
  for update to authenticated
  using (farmer_id = (select auth.uid()))
  with check (farmer_id = (select auth.uid()));
create policy listings_delete_own on public.listings
  for delete to authenticated
  using (farmer_id = (select auth.uid()));

-- Orders and payments: read-only for the buyer and for the farmer of the
-- listing. There is no write policy: changes go through the functions below.
create policy orders_read on public.orders
  for select to authenticated
  using (buyer_id = (select auth.uid())
         or exists (select 1 from public.listings l
                    where l.id = orders.listing_id and l.farmer_id = (select auth.uid())));

create policy payments_read on public.payments
  for select to authenticated
  using (exists (select 1 from public.orders o
                 where o.id = payments.order_id
                   and (o.buyer_id = (select auth.uid())
                        or exists (select 1 from public.listings l
                                   where l.id = o.listing_id and l.farmer_id = (select auth.uid())))));

-- ---------------------------------------------------------------------
-- 4. Order functions (called from the app with .rpc)
-- ---------------------------------------------------------------------

-- Buyer places an order. The total is computed here, not by the phone.
create function public.place_order(p_listing_id uuid, p_quantity_kg integer)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_listing    public.listings%rowtype;
  v_buyer_name text;
  v_order_id   uuid;
begin
  if auth.uid() is null then
    raise exception 'Not logged in';
  end if;

  select * into v_listing from public.listings where id = p_listing_id;
  if not found then
    raise exception 'Listing not found';
  end if;
  if not v_listing.is_open then
    raise exception 'This listing is closed';
  end if;
  if v_listing.farmer_id = auth.uid() then
    raise exception 'You cannot order your own listing';
  end if;
  if p_quantity_kg is null or p_quantity_kg < 1 then
    raise exception 'The quantity must be at least 1 kg';
  end if;
  if p_quantity_kg > v_listing.quantity_kg then
    raise exception 'Only % kg are available', v_listing.quantity_kg;
  end if;

  select p.full_name into v_buyer_name from public.profiles p where p.id = auth.uid();

  insert into public.orders (listing_id, buyer_id, crop_name, buyer_name, quantity_kg, total_xaf)
  values (v_listing.id, auth.uid(), v_listing.crop_name, coalesce(v_buyer_name, ''),
          p_quantity_kg, p_quantity_kg * v_listing.price_xaf_per_kg)
  returning id into v_order_id;

  return v_order_id;
end;
$$;

-- The farmer of the listing accepts a pending order.
create function public.accept_order(p_order_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.orders o
  set status = 'accepted'
  from public.listings l
  where o.id = p_order_id
    and l.id = o.listing_id
    and l.farmer_id = auth.uid()
    and o.status = 'pending';

  if not found then
    raise exception 'Order not found or not pending';
  end if;
end;
$$;

-- The farmer of the listing refuses a pending order.
create function public.refuse_order(p_order_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.orders o
  set status = 'refused'
  from public.listings l
  where o.id = p_order_id
    and l.id = o.listing_id
    and l.farmer_id = auth.uid()
    and o.status = 'pending';

  if not found then
    raise exception 'Order not found or not pending';
  end if;
end;
$$;

-- SIMULATED payment by the buyer. Everything below happens in ONE
-- transaction: if one step fails, nothing is changed.
-- The phone number 000000000 always fails (to show the error in the demo).
create function public.pay_order(p_order_id uuid, p_phone text default '')
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_order     public.orders%rowtype;
  v_listing   public.listings%rowtype;
  v_remaining integer;
begin
  if auth.uid() is null then
    raise exception 'Not logged in';
  end if;

  select * into v_order
  from public.orders
  where id = p_order_id and buyer_id = auth.uid()
  for update;
  if not found then
    raise exception 'Order not found';
  end if;
  if v_order.status <> 'accepted' then
    raise exception 'Only an accepted order can be paid';
  end if;
  if p_phone = '000000000' then
    raise exception 'Payment failed (simulation)';
  end if;

  select * into v_listing
  from public.listings
  where id = v_order.listing_id
  for update;
  if v_order.quantity_kg > v_listing.quantity_kg then
    raise exception 'Not enough stock any more';
  end if;
  v_remaining := v_listing.quantity_kg - v_order.quantity_kg;

  update public.orders   set status = 'paid' where id = v_order.id;
  update public.listings set quantity_kg = v_remaining, is_open = (v_remaining > 0)
  where id = v_listing.id;

  insert into public.payments (order_id, reference, status)
  values (v_order.id, 'SIM-' || lpad(nextval('public.payment_ref_seq')::text, 6, '0'), 'success');

  insert into public.transactions (crop_id, type, amount_xaf, category, order_id)
  values (v_listing.crop_id, 'sale', v_order.total_xaf, 'Marketplace order', v_order.id);
end;
$$;

-- ---------------------------------------------------------------------
-- 5. Access rights (needed on new Supabase projects)
-- ---------------------------------------------------------------------

grant usage on schema public to anon, authenticated;

grant select, update                   on public.profiles     to authenticated;
grant select, insert, update, delete   on public.crops        to authenticated;
grant select, insert, update, delete   on public.transactions to authenticated;
grant select, insert, update, delete   on public.listings     to authenticated;
grant select                           on public.orders       to authenticated;
grant select                           on public.payments     to authenticated;
grant select                           on public.crop_profit  to authenticated;

-- Only logged-in users may call the order functions.
revoke execute on function public.place_order(uuid, integer) from public, anon;
revoke execute on function public.accept_order(uuid)         from public, anon;
revoke execute on function public.refuse_order(uuid)         from public, anon;
revoke execute on function public.pay_order(uuid, text)      from public, anon;
grant  execute on function public.place_order(uuid, integer) to authenticated;
grant  execute on function public.accept_order(uuid)         to authenticated;
grant  execute on function public.refuse_order(uuid)         to authenticated;
grant  execute on function public.pay_order(uuid, text)      to authenticated;

-- Trigger functions must not be callable from the app.
revoke execute on function public.handle_new_user()      from public, anon, authenticated;
revoke execute on function public.set_listing_defaults() from public, anon, authenticated;
