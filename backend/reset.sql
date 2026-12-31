-- DANGER: deletes ALL AgriCarnet Market data and tables in the public schema.
-- Use only in development, to start again before running schema.sql.

drop trigger if exists on_auth_user_created on auth.users;

drop view     if exists public.crop_profit;
drop table    if exists public.transactions cascade;
drop table    if exists public.payments     cascade;
drop table    if exists public.orders       cascade;
drop table    if exists public.listings     cascade;
drop table    if exists public.crops        cascade;
drop table    if exists public.profiles     cascade;
drop sequence if exists public.payment_ref_seq;

drop function if exists public.handle_new_user();
drop function if exists public.set_listing_defaults();
drop function if exists public.place_order(uuid, integer);
drop function if exists public.accept_order(uuid);
drop function if exists public.refuse_order(uuid);
drop function if exists public.pay_order(uuid, text);
