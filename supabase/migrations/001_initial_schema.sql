create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text,
  phone text,
  role text not null default 'customer' check (role in ('customer','admin')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create table if not exists public.products (
  id uuid primary key default gen_random_uuid(),
  category text not null,
  name text not null unique,
  description text not null default '',
  image_path text,
  sort_order integer not null default 0,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create table if not exists public.product_variants (
  id uuid primary key default gen_random_uuid(),
  product_id uuid not null references public.products(id) on delete cascade,
  label text not null,
  grams integer,
  price_kurus integer check (price_kurus is null or price_kurus >= 0),
  is_available boolean not null default true,
  sort_order integer not null default 0,
  unique(product_id,label)
);
create table if not exists public.orders (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete restrict,
  customer_name text not null,
  customer_phone text not null,
  delivery_address text not null,
  note text not null default '',
  status text not null default 'received' check (status in ('received','preparing','ready','completed','cancelled')),
  total_kurus integer not null check (total_kurus > 0),
  payment_method text not null check (payment_method in ('cash_on_delivery','card_on_delivery','paytr')),
  payment_status text not null default 'pending' check (payment_status in ('pending','paid','payment_failed','refunded')),
  merchant_oid text unique,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create table if not exists public.order_items (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders(id) on delete cascade,
  product_id uuid references public.products(id) on delete set null,
  variant_id uuid references public.product_variants(id) on delete set null,
  name_snapshot text not null,
  variant_label text not null,
  quantity integer not null check (quantity between 1 and 20),
  unit_price_kurus integer not null check (unit_price_kurus > 0),
  created_at timestamptz not null default now()
);
create index if not exists orders_user_created_idx on public.orders(user_id,created_at desc);
create index if not exists order_items_order_idx on public.order_items(order_id);
create index if not exists variants_product_idx on public.product_variants(product_id,sort_order);

create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public
as $$ begin
  insert into public.profiles(id,full_name)
  values(new.id, coalesce(new.raw_user_meta_data->>'full_name',''))
  on conflict(id) do nothing;
  return new;
end $$;
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
for each row execute procedure public.handle_new_user();
revoke all on function public.handle_new_user() from public,anon,authenticated;

create or replace function public.is_admin()
returns boolean language sql stable security definer set search_path = public
as $$ select exists(select 1 from public.profiles where id = (select auth.uid()) and role='admin') $$;
revoke all on function public.is_admin() from public,anon,authenticated;
grant execute on function public.is_admin() to authenticated;

alter table public.profiles enable row level security;
alter table public.products enable row level security;
alter table public.product_variants enable row level security;
alter table public.orders enable row level security;
alter table public.order_items enable row level security;

drop policy if exists "profiles_read_self_or_admin" on public.profiles;
create policy "profiles_read_self_or_admin" on public.profiles for select to authenticated
using (id=(select auth.uid()) or (select public.is_admin()));
drop policy if exists "products_read_active" on public.products;
create policy "products_read_active" on public.products for select to anon,authenticated using (is_active);
drop policy if exists "variants_read_active" on public.product_variants;
create policy "variants_read_active" on public.product_variants for select to anon,authenticated using (exists(select 1 from public.products p where p.id=product_id and p.is_active));
drop policy if exists "orders_read_owner_or_admin" on public.orders;
create policy "orders_read_owner_or_admin" on public.orders for select to authenticated
using (user_id=(select auth.uid()) or (select public.is_admin()));
drop policy if exists "order_items_read_owner_or_admin" on public.order_items;
create policy "order_items_read_owner_or_admin" on public.order_items for select to authenticated
using (exists(select 1 from public.orders o where o.id=order_id and (o.user_id=(select auth.uid()) or (select public.is_admin()))));

-- No direct browser INSERT/UPDATE on orders/order_items. Edge Function uses its server-side secret.
revoke all on public.profiles,public.products,public.product_variants,public.orders,public.order_items from anon,authenticated;
grant select on public.products,public.product_variants to anon,authenticated;
grant select on public.profiles,public.orders,public.order_items to authenticated;

create or replace function public.admin_update_order_status(p_order_id uuid,p_status text)
returns void language plpgsql security definer set search_path = public
as $$ begin
  if not public.is_admin() then raise exception 'forbidden'; end if;
  if p_status not in ('received','preparing','ready','completed','cancelled') then raise exception 'invalid_status'; end if;
  update public.orders set status=p_status,updated_at=now() where id=p_order_id;
  if not found then raise exception 'order_not_found'; end if;
end $$;
revoke all on function public.admin_update_order_status(uuid,text) from public,anon,authenticated;
grant execute on function public.admin_update_order_status(uuid,text) to authenticated;

-- Enable admin's real-time order notifications. New orders are broadcast to admin sessions only by RLS.
do $$ begin
  alter publication supabase_realtime add table public.orders;
exception when duplicate_object then null; when undefined_object then null; end $$;

-- Starting catalog transcribed from the supplied QR menu. Unknown gram prices are intentionally NULL and unavailable.
insert into public.products(category,name,description,image_path,sort_order) values
('Tavuk Döner','Tek Dürüm Tavuk Döner','Tavuk döner, domates, sumaklı maydanozlu soğan, marul, pul biber, sos ve tuz.','assets/tek-durum-tavuk.jpg',1),
('Tavuk Döner','Çift Dürüm Tavuk Döner','Tavuk döner, domates, sumaklı maydanozlu soğan, marul, pul biber, sos ve tuz.','assets/cift-durum-tavuk.jpg',2),
('Tavuk Döner','Yarım Ekmek Tavuk Döner','Tavuk döner, domates, sumaklı maydanozlu soğan, marul, pul biber, sos ve tuz.','assets/yarim-ekmek-tavuk.jpg',3),
('Tavuk Döner','Bazlama Tavuk Döner 130 g','Tavuk döner, domates, sumaklı maydanozlu soğan, marul, pul biber, sos ve tuz.','assets/tek-durum-tavuk.jpg',4),
('Tavuk Döner','Bazuka 35 Tavuk Dürüm 200 g','Tavuk döner, soğan, marul, domates, sos ve acı.','assets/cift-durum-tavuk.jpg',5),
('Tavuk Döner','Antakya Usulü Tavuk Dürüm 150 g','Tavuk döner, patates, salatalık turşu, mayonez, sos, acı, tuz ve sarımsak.','assets/tek-durum-tavuk.jpg',6),
('Tavuk Döner','Süper Bazuka 35 Tavuk Dürüm 150 g','Tavuk döner, soğan, marul, domates, acı, kaşar, ketçap ve mayonez.','assets/cift-durum-tavuk.jpg',7),
('Tavuk Döner','3 Parça Ekmek Tavuk Döner 150 g','Tavuk döner, domates, sumaklı maydanozlu soğan, marul, pul biber, sos ve tuz.','assets/yarim-ekmek-tavuk.jpg',8),
('Tavuk Döner','Tam Ekmek Tavuk Döner 200 g','Tavuk döner, domates, sumaklı maydanozlu soğan, marul, pul biber, sos ve tuz.','assets/yarim-ekmek-tavuk.jpg',9),
('Tavuk Döner','Pilav Üstü Tavuk Döner','Pilav, tavuk döner, soğan, marul, domates, sos ve acı.','assets/pilavustu-et.jpg',10),
('Tavuk Döner','Sade Tavuk Döner','Tavuk döner, soğan, marul, domates, sos ve acı.','assets/tek-durum-tavuk.jpg',11),
('Tavuk Döner','Tavuk İskender','Tavuk döner, yoğurt, soğan, marul, domates ve sos.','assets/iskender-tavuk.jpg',12),
('Et Döner','Tek Dürüm Et Döner','Et döner, soğan, marul, domates ve sos.','assets/tek-durum-et.jpg',13),
('Et Döner','Çift Dürüm Et Döner','Et döner, soğan, marul, domates ve sos.','assets/tek-durum-et.jpg',14),
('Et Döner','Yarım Ekmek Et Döner','Et döner.','assets/tek-durum-et.jpg',15),
('Et Döner','Bazuka 35 Et Dürüm 150 g','Et döner, soğan, marul, domates ve sos.','assets/bazuka-et.jpg',16),
('Et Döner','Bazlama Et Döner 100 g','Et döner, soğan, marul, domates ve sos.','assets/tek-durum-et.jpg',17),
('Et Döner','3 Parça Ekmek Et Döner 120 g','Et döner, soğan, marul, domates ve sos.','assets/tek-durum-et.jpg',18),
('Et Döner','Tam Ekmek Et Döner 150 g','Et döner, soğan, marul, domates ve sos.','assets/tek-durum-et.jpg',19),
('Et Döner','İskender Et Döner','Et döner, soğan, marul, domates ve köz biber.','assets/tek-durum-et.jpg',20),
('Et Döner','Pilav Üstü Et Döner','Et döner, pilav, soğan, marul, domates ve köz biber.','assets/pilavustu-et.jpg',21),
('Et Döner','Sade Et Döner','Et döner, soğan, marul, domates ve sos.','assets/tek-durum-et.jpg',22),
('İçecekler','Coca Cola Kutu','330 ml','assets/coke-can.jpg',23),('İçecekler','Fanta Kutu','330 ml','assets/fanta-can.jpg',24),('İçecekler','Coca Cola Şişe','250 ml','assets/coke-bottle.jpg',25),('İçecekler','Niğde Gazozu','250 ml','assets/nigde-gazoz.jpg',26),('İçecekler','Şalgam Suyu','Şalgam suyu','assets/salgam.jpg',27),('İçecekler','Küçük Ayran','170 ml','assets/ayran-small.jpg',28),('İçecekler','Büyük Ayran','270 ml','assets/ayran-big.jpg',29),('İçecekler','Coca Cola 1 lt','1 lt Pet şişe','assets/coke-1l.jpg',30),('İçecekler','Coca Cola 1,5 Lt','1,5 Lt Pet şişe','assets/coke-15l.jpg',31),('İçecekler','Coca Cola 2,5 Lt','2,5 Lt Pet şişe','assets/coke-25l.jpg',32),('İçecekler','Sade Soda','250 ml Cam şişe','assets/soda.jpg',33),('İçecekler','Pet Su','0,5 Lt','assets/water.jpg',34)
on conflict(name) do update set category=excluded.category,description=excluded.description,image_path=excluded.image_path,sort_order=excluded.sort_order;

with seed(name,label,grams,price_kurus,available,ord) as (values
('Tek Dürüm Tavuk Döner','100 GR',100,15000,true,1),('Tek Dürüm Tavuk Döner','150 GR',150,null,false,2),('Tek Dürüm Tavuk Döner','200 GR',200,null,false,3),
('Çift Dürüm Tavuk Döner','130 GR',130,18000,true,1),('Çift Dürüm Tavuk Döner','160 GR',160,null,false,2),('Çift Dürüm Tavuk Döner','200 GR',200,null,false,3),
('Yarım Ekmek Tavuk Döner','100 GR',100,15000,true,1),('Yarım Ekmek Tavuk Döner','150 GR',150,null,false,2),('Yarım Ekmek Tavuk Döner','200 GR',200,null,false,3),
('Bazlama Tavuk Döner 130 g','130 GR',130,18000,true,1),('Bazuka 35 Tavuk Dürüm 200 g','200 GR',200,30000,true,1),('Antakya Usulü Tavuk Dürüm 150 g','150 GR',150,30000,true,1),('Süper Bazuka 35 Tavuk Dürüm 150 g','150 GR',150,30000,true,1),('3 Parça Ekmek Tavuk Döner 150 g','150 GR',150,20000,true,1),('Tam Ekmek Tavuk Döner 200 g','200 GR',200,30000,true,1),
('Pilav Üstü Tavuk Döner','150 GR',150,45000,true,1),('Pilav Üstü Tavuk Döner','225 GR',225,null,false,2),('Pilav Üstü Tavuk Döner','300 GR',300,null,false,3),
('Sade Tavuk Döner','150 GR',150,30000,true,1),('Sade Tavuk Döner','225 GR',225,null,false,2),('Sade Tavuk Döner','300 GR',300,null,false,3),('Tavuk İskender','150 GR',150,30000,true,1),('Tavuk İskender','225 GR',225,null,false,2),('Tavuk İskender','300 GR',300,null,false,3),
('Tek Dürüm Et Döner','100 GR',100,25000,true,1),('Tek Dürüm Et Döner','150 GR',150,37500,true,2),('Tek Dürüm Et Döner','200 GR',200,null,false,3),
('Çift Dürüm Et Döner','100 GR',100,25000,true,1),('Çift Dürüm Et Döner','150 GR',150,null,false,2),('Çift Dürüm Et Döner','200 GR',200,null,false,3),
('Yarım Ekmek Et Döner','100 GR',100,25000,true,1),('Yarım Ekmek Et Döner','150 GR',150,null,false,2),('Yarım Ekmek Et Döner','200 GR',200,null,false,3),
('Bazuka 35 Et Dürüm 150 g','150 GR',150,37500,true,1),('Bazlama Et Döner 100 g','100 GR',100,25000,true,1),('3 Parça Ekmek Et Döner 120 g','120 GR',120,30000,true,1),('Tam Ekmek Et Döner 150 g','150 GR',150,40000,true,1),
('İskender Et Döner','150 GR',150,50000,true,1),('İskender Et Döner','225 GR',225,null,false,2),('İskender Et Döner','300 GR',300,null,false,3),
('Pilav Üstü Et Döner','150 GR',150,60000,true,1),('Pilav Üstü Et Döner','225 GR',225,null,false,2),('Pilav Üstü Et Döner','300 GR',300,null,false,3),
('Sade Et Döner','150 GR',150,50000,true,1),('Sade Et Döner','225 GR',225,null,false,2),('Sade Et Döner','300 GR',300,null,false,3),
('Coca Cola Kutu','330 ml',null,7000,true,1),('Fanta Kutu','330 ml',null,7000,true,1),('Coca Cola Şişe','250 ml',null,6000,true,1),('Niğde Gazozu','250 ml',null,5000,true,1),('Şalgam Suyu','Tek ürün',null,5000,true,1),('Küçük Ayran','170 ml',null,3000,true,1),('Büyük Ayran','270 ml',null,5000,true,1),('Coca Cola 1 lt','1 lt',null,10000,true,1),('Coca Cola 1,5 Lt','1,5 lt',null,13000,true,1),('Coca Cola 2,5 Lt','2,5 lt',null,15000,true,1),('Sade Soda','250 ml',null,3000,true,1),('Pet Su','0,5 lt',null,2000,true,1)
)
insert into public.product_variants(product_id,label,grams,price_kurus,is_available,sort_order)
select p.id,s.label,s.grams,s.price_kurus,s.available,s.ord from seed s join public.products p on p.name=s.name
on conflict(product_id,label) do update set grams=excluded.grams,price_kurus=excluded.price_kurus,is_available=excluded.is_available,sort_order=excluded.sort_order;
