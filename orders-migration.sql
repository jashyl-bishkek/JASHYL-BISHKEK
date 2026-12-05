-- JASHYL BISHKEK: безопасное добавление заказов. Выполнить один раз в Supabase SQL Editor.
create extension if not exists pgcrypto;
create table if not exists public.orders (
  id uuid primary key default gen_random_uuid(),
  customer_name text not null,
  customer_phone text not null,
  fulfillment_method text not null check (fulfillment_method in ('pickup','delivery')),
  city text not null default '', street text not null default '', house text not null default '', apartment text not null default '', address text not null default '',
  comment text not null default '',
  items jsonb not null default '[]'::jsonb,
  item_count integer not null default 0,
  total_som numeric(12,2),
  status text not null default 'new' check (status in ('new','confirmed','packing','ready','shipped','completed','cancelled')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create or replace function public.is_jashyl_staff()
returns boolean language sql stable security definer set search_path = public
as $$ select exists (select 1 from public.staff_members where user_id = auth.uid()); $$;

alter table public.orders enable row level security;
grant usage on schema public to anon, authenticated;
grant insert on table public.orders to anon, authenticated;
grant select, update on table public.orders to authenticated;
drop policy if exists "Public can submit orders" on public.orders;
create policy "Public can submit orders" on public.orders for insert to anon, authenticated
with check (length(trim(customer_name)) between 1 and 100 and length(trim(customer_phone)) between 5 and 30 and jsonb_typeof(items)='array' and jsonb_array_length(items) between 1 and 100 and ((fulfillment_method='pickup') or (fulfillment_method='delivery' and length(trim(city))>0 and length(trim(street))>0 and length(trim(house))>0)));
drop policy if exists "Staff can read orders" on public.orders;
create policy "Staff can read orders" on public.orders for select to authenticated using (public.is_jashyl_staff());
drop policy if exists "Staff can update orders" on public.orders;
create policy "Staff can update orders" on public.orders for update to authenticated using (public.is_jashyl_staff()) with check (public.is_jashyl_staff());
