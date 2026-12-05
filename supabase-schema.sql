-- JASHYL BISHKEK: database and secure access setup
create extension if not exists pgcrypto;

create table if not exists public.staff_members (
  user_id uuid primary key references auth.users(id) on delete cascade,
  role text not null default 'staff' check (role in ('owner','staff')),
  created_at timestamptz not null default now()
);

create table if not exists public.products (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  description text not null default '',
  price_som numeric(12,2) not null check (price_som >= 0),
  origin text not null default 'other' check (origin in ('holland','china','other')),
  plant_type text not null default 'other' check (plant_type in ('flowering','foliage','coniferous','succulents','pots','soil','other')),
  status text not null default 'regular' check (status in ('regular','new','sale')),
  images text[] not null default '{}',
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create or replace function public.is_jashyl_staff()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.staff_members
    where user_id = auth.uid()
  );
$$;

alter table public.staff_members enable row level security;
alter table public.products enable row level security;

drop policy if exists "staff can read own staff row" on public.staff_members;
create policy "staff can read own staff row" on public.staff_members
for select to authenticated using (user_id = auth.uid());

drop policy if exists "public can view active products" on public.products;
create policy "public can view active products" on public.products
for select to anon, authenticated using (is_active = true);

drop policy if exists "staff can view all products" on public.products;
create policy "staff can view all products" on public.products
for select to authenticated using (public.is_jashyl_staff());

drop policy if exists "staff can insert products" on public.products;
create policy "staff can insert products" on public.products
for insert to authenticated with check (public.is_jashyl_staff());

drop policy if exists "staff can update products" on public.products;
create policy "staff can update products" on public.products
for update to authenticated using (public.is_jashyl_staff()) with check (public.is_jashyl_staff());

drop policy if exists "staff can delete products" on public.products;
create policy "staff can delete products" on public.products
for delete to authenticated using (public.is_jashyl_staff());

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('product-photos','product-photos',true,8388608,array['image/jpeg','image/png','image/webp','image/avif'])
on conflict (id) do update set public=true, file_size_limit=8388608,
allowed_mime_types=array['image/jpeg','image/png','image/webp','image/avif'];

drop policy if exists "public can view product photos" on storage.objects;
create policy "public can view product photos" on storage.objects
for select to public using (bucket_id = 'product-photos');

drop policy if exists "staff can upload product photos" on storage.objects;
create policy "staff can upload product photos" on storage.objects
for insert to authenticated with check (bucket_id = 'product-photos' and public.is_jashyl_staff());

drop policy if exists "staff can update product photos" on storage.objects;
create policy "staff can update product photos" on storage.objects
for update to authenticated using (bucket_id = 'product-photos' and public.is_jashyl_staff())
with check (bucket_id = 'product-photos' and public.is_jashyl_staff());

drop policy if exists "staff can delete product photos" on storage.objects;
create policy "staff can delete product photos" on storage.objects
for delete to authenticated using (bucket_id = 'product-photos' and public.is_jashyl_staff());

-- После создания пользователей через Supabase Dashboard → Authentication → Users
-- добавьте владельца и сотрудников по их email:
-- insert into public.staff_members (user_id, role)
-- select id, 'owner' from auth.users where email = 'YOUR-OWNER-EMAIL';
-- insert into public.staff_members (user_id, role)
-- select id, 'staff' from auth.users where email = 'EMPLOYEE-EMAIL';
