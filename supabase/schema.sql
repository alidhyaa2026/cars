-- Iraq Car ZNZ: Supabase PostgreSQL schema.
-- Run once in the Supabase SQL Editor. The client uses only the publishable/anon key.
create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null check (char_length(full_name) between 2 and 100),
  phone text not null unique,
  governorate text not null,
  district text,
  account_type text not null default 'individual' check (account_type in ('individual','showroom','admin')),
  referral_code text unique default upper(substr(encode(gen_random_bytes(6),'hex'),1,8)),
  created_at timestamptz not null default now()
);

create table if not exists public.showrooms (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null unique references public.profiles(id) on delete cascade,
  name text not null,
  logo_url text,
  governorate text not null,
  address text not null,
  phone_whatsapp text not null,
  working_hours text,
  latitude double precision,
  longitude double precision,
  is_verified boolean not null default false,
  verified_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists public.cars (
  id uuid primary key default gen_random_uuid(),
  seller_id uuid not null references public.profiles(id) on delete restrict,
  showroom_id uuid references public.showrooms(id) on delete set null,
  seller_name text not null,
  seller_phone text not null,
  brand text not null,
  model text not null,
  year smallint not null check (year between 1950 and 2100),
  governorate text not null,
  district text,
  plate_type text,
  import_spec text,
  condition text not null,
  mileage integer check (mileage is null or mileage >= 0),
  mileage_unit text not null default 'كم' check (mileage_unit in ('كم','ميل')),
  fuel_type text,
  transmission text,
  price numeric(14,2),
  currency text not null default 'USD' check (currency in ('USD','IQD')),
  negotiable boolean not null default true,
  accepts_trade boolean not null default false,
  trade_details text,
  vin text,
  description text,
  status text not null default 'pending_payment' check (status in ('draft','pending_payment','trial_active','active','expired','sold','hidden','rejected')),
  trial_ends_at timestamptz,
  expires_at timestamptz,
  is_featured boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.car_media (
  id uuid primary key default gen_random_uuid(),
  car_id uuid not null references public.cars(id) on delete cascade,
  url text not null,
  media_type text not null default 'normal' check (media_type in ('normal','accident','sonar','video')),
  position smallint not null default 0,
  plate_masked boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists public.payments (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete restrict,
  car_id uuid references public.cars(id) on delete set null,
  showroom_id uuid references public.showrooms(id) on delete set null,
  payment_type text not null check (payment_type in ('listing','repost','showroom_subscription')),
  method text not null check (method in ('zaincash','rafidain')),
  amount_iqd integer not null check (amount_iqd > 0),
  receipt_image_url text not null,
  transaction_ref text,
  status text not null default 'pending' check (status in ('pending','approved','rejected')),
  reviewed_by uuid references public.profiles(id),
  reviewed_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists public.subscriptions (
  id uuid primary key default gen_random_uuid(),
  showroom_id uuid not null unique references public.showrooms(id) on delete cascade,
  plan text not null default 'monthly',
  starts_at timestamptz not null default now(),
  ends_at timestamptz not null,
  status text not null default 'active' check (status in ('active','expired','cancelled')),
  created_at timestamptz not null default now()
);
create table if not exists public.favorites (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  car_id uuid not null references public.cars(id) on delete cascade,
  created_at timestamptz not null default now(),
  unique(user_id, car_id)
);

create table if not exists public.car_events (
  id uuid primary key default gen_random_uuid(),
  car_id uuid not null references public.cars(id) on delete cascade,
  event_type text not null check (event_type in ('view','phone','whatsapp','favorite')),
  viewer_id uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now()
);

create table if not exists public.reports (
  id uuid primary key default gen_random_uuid(),
  car_id uuid not null references public.cars(id) on delete cascade,
  reporter_id uuid references public.profiles(id) on delete set null,
  reason text not null,
  details text,
  status text not null default 'open' check (status in ('open','reviewing','closed')),
  created_at timestamptz not null default now()
);

create table if not exists public.car_requests (
  id uuid primary key default gen_random_uuid(),
  requester_id uuid not null references public.profiles(id) on delete cascade,
  brand text,
  model text,
  year_from smallint,
  year_to smallint,
  budget_min numeric(14,2),
  budget_max numeric(14,2),
  currency text not null default 'USD' check (currency in ('USD','IQD')),
  governorate text,
  details text,
  status text not null default 'open' check (status in ('open','fulfilled','closed')),
  created_at timestamptz not null default now()
);

create table if not exists public.price_alerts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  car_id uuid references public.cars(id) on delete cascade,
  brand text,
  model text,
  target_price numeric(14,2),
  currency text,
  status text not null default 'active' check (status in ('active','triggered','closed')),
  created_at timestamptz not null default now()
);

create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  kind text not null check (kind in ('price_drop','car_match','car_request','payment','expiry')),
  title text not null,
  body text not null,
  data jsonb not null default '{}'::jsonb,
  read_at timestamptz,
  created_at timestamptz not null default now()
);
create index if not exists notifications_user_time_idx on public.notifications(user_id,created_at desc);
create table if not exists public.referrals (
  id uuid primary key default gen_random_uuid(),
  inviter_id uuid not null references public.profiles(id) on delete cascade,
  invitee_id uuid not null unique references public.profiles(id) on delete cascade,
  reward_status text not null default 'pending' check (reward_status in ('pending','earned','used')),
  created_at timestamptz not null default now(),
  check (inviter_id <> invitee_id)
);

create index if not exists cars_public_feed_idx on public.cars(status, is_featured desc, created_at desc);
create index if not exists cars_search_idx on public.cars(brand, model, governorate, year);
create index if not exists media_car_position_idx on public.car_media(car_id, position);
create index if not exists payments_review_idx on public.payments(status, created_at desc);
create index if not exists reports_review_idx on public.reports(status, created_at desc);

create or replace function public.is_car_admin()
returns boolean language sql stable security definer set search_path = public, pg_temp
as $$ select exists (select 1 from public.profiles p where p.id = auth.uid() and p.account_type = 'admin') $$;

create or replace function public.guard_profile_privilege()
returns trigger language plpgsql security definer set search_path = public, pg_temp
as $$
begin
  if not public.is_car_admin() and new.account_type = 'admin' then raise exception 'Administrator role is managed by the platform'; end if;
  return new;
end $$;
drop trigger if exists profiles_role_guard on public.profiles;
create trigger profiles_role_guard before insert or update on public.profiles for each row execute function public.guard_profile_privilege();

create or replace function public.guard_showroom_verification()
returns trigger language plpgsql security definer set search_path = public, pg_temp
as $$
begin
  if not public.is_car_admin() then new.is_verified := false; new.verified_at := null; end if;
  return new;
end $$;
drop trigger if exists showrooms_verification_guard on public.showrooms;
create trigger showrooms_verification_guard before insert or update on public.showrooms for each row execute function public.guard_showroom_verification();

create or replace function public.guard_car_public_fields()
returns trigger language plpgsql security definer set search_path = public, pg_temp
as $$
declare p public.profiles%rowtype; showroom_owner uuid;
begin
  if current_setting('app.expiring_car_listings',true) = 'on' then return new; end if;
  if public.is_car_admin() then return new; end if;
  select * into p from public.profiles where id = auth.uid();
  if p.id is null then raise exception 'Complete your profile before listing a car'; end if;
  new.seller_name := p.full_name;
  new.seller_phone := p.phone;
  if new.showroom_id is not null then
    select owner_id into showroom_owner from public.showrooms where id = new.showroom_id;
    if showroom_owner is distinct from auth.uid() then raise exception 'Showroom does not belong to seller'; end if;
  end if;
  if tg_op = 'UPDATE' then new.created_at := old.created_at; end if;
  return new;
end $$;
drop trigger if exists cars_public_fields_guard on public.cars;
create trigger cars_public_fields_guard before insert or update on public.cars for each row execute function public.guard_car_public_fields();
create or replace function public.enforce_car_trial_and_owner()
returns trigger language plpgsql security definer set search_path = public, pg_temp
as $$
begin
  if current_setting('app.expiring_car_listings',true) = 'on' then return new; end if;
  if public.is_car_admin() then return new; end if;
  if tg_op = 'INSERT' then
    if new.seller_id <> auth.uid() then raise exception 'Seller does not match the signed-in user'; end if;
    if exists (select 1 from public.cars c where c.seller_id = new.seller_id) then
      if new.status = 'trial_active' then raise exception 'The free trial can only be used for the first listing'; end if;
      new.status := 'pending_payment';
      new.trial_ends_at := null;
      new.expires_at := null;
    else
      new.status := 'trial_active';
      new.trial_ends_at := now() + interval '7 days';
      new.expires_at := new.trial_ends_at;
    end if;
    new.is_featured := false;
    return new;
  end if;
  if new.seller_id <> old.seller_id then raise exception 'Listing owner cannot be changed'; end if;
  new.is_featured := old.is_featured;
  new.trial_ends_at := old.trial_ends_at;
  new.expires_at := old.expires_at;
  new.status := case when new.status in ('sold','hidden') then new.status else old.status end;
  new.updated_at := now();
  return new;
end $$;

drop trigger if exists cars_trial_guard on public.cars;
create trigger cars_trial_guard before insert or update on public.cars for each row execute function public.enforce_car_trial_and_owner();

create or replace function public.expire_car_listings()
returns integer language plpgsql security definer set search_path = public, pg_temp
as $$
declare changed integer;
begin
  perform set_config('app.expiring_car_listings','on',true);
  update public.cars set status='expired', updated_at=now()
  where status in ('trial_active','active') and expires_at is not null and expires_at <= now();
  get diagnostics changed = row_count;
  return changed;
end $$;

-- A payment approval is privileged. Call this only from the admin dashboard after reviewing the receipt.
create or replace function public.review_payment(payment_id uuid, approve boolean)
returns void language plpgsql security definer set search_path = public, pg_temp
as $$
declare p public.payments%rowtype; duration_days integer;
begin
  if not public.is_car_admin() then raise exception 'Administrator access required'; end if;
  select * into p from public.payments where id=payment_id for update;
  if not found or p.status <> 'pending' then raise exception 'Pending payment not found'; end if;
  update public.payments set status=case when approve then 'approved' else 'rejected' end, reviewed_by=auth.uid(), reviewed_at=now() where id=payment_id;
  if approve and p.car_id is not null then
    duration_days := case when p.payment_type='repost' then 30 else 30 end;
    update public.cars set status='active', expires_at=greatest(coalesce(expires_at,now()),now()) + make_interval(days=>duration_days), updated_at=now() where id=p.car_id;
  end if;
  if approve and p.payment_type='showroom_subscription' and p.showroom_id is not null then
    insert into public.subscriptions(showroom_id,plan,starts_at,ends_at,status)
    values(p.showroom_id,'monthly',now(),now()+interval '30 days','active')
    on conflict(showroom_id) do update set starts_at=now(), ends_at=greatest(coalesce(public.subscriptions.ends_at,now()),now())+interval '30 days', status='active';
  end if;
end $$;

create or replace function public.notify_price_alerts()
returns trigger language plpgsql security definer set search_path=public,pg_temp
as $$
begin
  if tg_op='INSERT' then
    insert into public.notifications(user_id,kind,title,body,data)
    select a.user_id,'car_match','سيارة جديدة تطابق بحثك',new.brand||' '||new.model||' ظهرت في '||new.governorate,jsonb_build_object('car_id',new.id)
    from public.price_alerts a
    where a.status='active' and a.car_id is null and (a.brand is null or a.brand=new.brand) and (a.model is null or a.model=new.model)
      and (a.governorate is null or a.governorate=new.governorate) and (a.currency is null or a.currency=new.currency)
      and (a.target_price is null or new.price is null or new.price<=a.target_price);
  elsif new.price is not null and old.price is not null and new.price<old.price then
    insert into public.notifications(user_id,kind,title,body,data)
    select a.user_id,'price_drop','انخفض سعر سيارة محفوظة',new.brand||' '||new.model||' أصبح سعرها '||new.price||' '||new.currency,jsonb_build_object('car_id',new.id,'price',new.price,'currency',new.currency)
    from public.price_alerts a where a.status='active' and a.car_id=new.id and new.price<=coalesce(a.target_price,old.price);
    update public.price_alerts set status='triggered' where car_id=new.id and status='active' and new.price<=coalesce(target_price,old.price);
  end if;
  return new;
end $$;
drop trigger if exists cars_price_alerts on public.cars;
create trigger cars_price_alerts after insert or update of price on public.cars for each row execute function public.notify_price_alerts();

create or replace function public.notify_showrooms_of_request()
returns trigger language plpgsql security definer set search_path=public,pg_temp
as $$
begin
  insert into public.notifications(user_id,kind,title,body,data)
  select s.owner_id,'car_request','طلب سيارة جديد',coalesce(new.brand,'سيارة')||case when new.model is null then '' else ' '||new.model end||' — ميزانية '||coalesce(new.budget_max::text,'غير محددة'),jsonb_build_object('request_id',new.id)
  from public.showrooms s where s.is_verified and (new.governorate is null or s.governorate=new.governorate);
  return new;
end $$;
drop trigger if exists car_requests_notify_showrooms on public.car_requests;
create trigger car_requests_notify_showrooms after insert on public.car_requests for each row execute function public.notify_showrooms_of_request();
alter table public.profiles enable row level security;
alter table public.showrooms enable row level security;
alter table public.cars enable row level security;
alter table public.car_media enable row level security;
alter table public.payments enable row level security;
alter table public.subscriptions enable row level security;
alter table public.favorites enable row level security;
alter table public.car_events enable row level security;
alter table public.reports enable row level security;
alter table public.car_requests enable row level security;
alter table public.price_alerts enable row level security;
alter table public.notifications enable row level security;
alter table public.referrals enable row level security;

-- Contact details are deliberately held on active car rows; profiles themselves remain private.
drop policy if exists profiles_read_self on public.profiles;
create policy profiles_read_self on public.profiles for select to authenticated using (id=auth.uid() or public.is_car_admin());
drop policy if exists profiles_insert_self on public.profiles;
create policy profiles_insert_self on public.profiles for insert to authenticated with check (id=auth.uid() and account_type in ('individual','showroom'));
drop policy if exists profiles_update_self on public.profiles;
create policy profiles_update_self on public.profiles for update to authenticated using (id=auth.uid() or public.is_car_admin()) with check (id=auth.uid() or public.is_car_admin());
revoke update on public.profiles from authenticated;
grant update(full_name, governorate, district, account_type) on public.profiles to authenticated;

drop policy if exists showroom_public_read on public.showrooms;
create policy showroom_public_read on public.showrooms for select using (is_verified or owner_id=auth.uid() or public.is_car_admin());
drop policy if exists showroom_owner_write on public.showrooms;
create policy showroom_owner_write on public.showrooms for all to authenticated using (owner_id=auth.uid() or public.is_car_admin()) with check (owner_id=auth.uid() or public.is_car_admin());

create policy cars_public_read on public.cars for select using ((status in ('active','trial_active') and (expires_at is null or expires_at > now())) or seller_id=auth.uid() or public.is_car_admin());
create policy cars_owner_insert on public.cars for insert to authenticated with check (seller_id=auth.uid());
create policy cars_owner_update on public.cars for update to authenticated using (seller_id=auth.uid() or public.is_car_admin()) with check (seller_id=auth.uid() or public.is_car_admin());
create policy cars_admin_delete on public.cars for delete to authenticated using (public.is_car_admin());

create policy media_public_read on public.car_media for select using (exists(select 1 from public.cars c where c.id=car_id and ((c.status in ('active','trial_active') and (c.expires_at is null or c.expires_at>now())) or c.seller_id=auth.uid() or public.is_car_admin())));
create policy media_owner_insert on public.car_media for insert to authenticated with check (exists(select 1 from public.cars c where c.id=car_id and c.seller_id=auth.uid()));
create policy media_owner_delete on public.car_media for delete to authenticated using (exists(select 1 from public.cars c where c.id=car_id and c.seller_id=auth.uid()) or public.is_car_admin());

create policy subscriptions_owner_read on public.subscriptions for select to authenticated using (exists(select 1 from public.showrooms s where s.id=showroom_id and (s.owner_id=auth.uid() or public.is_car_admin())));
create policy payments_owner_read on public.payments for select to authenticated using (user_id=auth.uid() or public.is_car_admin());
create policy payments_owner_insert on public.payments for insert to authenticated with check (user_id=auth.uid() and status='pending');
create policy payments_admin_update on public.payments for update to authenticated using (public.is_car_admin()) with check (public.is_car_admin());

create policy favorites_owner_all on public.favorites for all to authenticated using (user_id=auth.uid()) with check (user_id=auth.uid());
create policy events_insert_public on public.car_events for insert with check (true);
create policy events_owner_read on public.car_events for select to authenticated using (exists(select 1 from public.cars c where c.id=car_id and (c.seller_id=auth.uid() or public.is_car_admin())));
create policy reports_insert_authenticated on public.reports for insert to authenticated with check (reporter_id=auth.uid() or reporter_id is null);
create policy reports_admin_read on public.reports for select to authenticated using (public.is_car_admin());
create policy reports_admin_update on public.reports for update to authenticated using (public.is_car_admin()) with check (public.is_car_admin());
create policy requests_owner_all on public.car_requests for all to authenticated using (requester_id=auth.uid() or public.is_car_admin()) with check (requester_id=auth.uid() or public.is_car_admin());
create policy alerts_owner_all on public.price_alerts for all to authenticated using (user_id=auth.uid()) with check (user_id=auth.uid());
create policy notifications_owner_read on public.notifications for select to authenticated using (user_id=auth.uid());
create policy notifications_owner_update on public.notifications for update to authenticated using (user_id=auth.uid()) with check (user_id=auth.uid());
revoke update on public.notifications from authenticated;
grant update(read_at) on public.notifications to authenticated;
create policy referrals_read_related on public.referrals for select to authenticated using (inviter_id=auth.uid() or invitee_id=auth.uid() or public.is_car_admin());
create policy referrals_insert_inviter on public.referrals for insert to authenticated with check (inviter_id=auth.uid());

-- Storage buckets: listing photos public; payment receipts stay private.
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values ('car-media','car-media',true,12582912,array['image/jpeg','image/png','image/webp','video/mp4','video/quicktime'])
on conflict (id) do update set public=true, file_size_limit=excluded.file_size_limit, allowed_mime_types=excluded.allowed_mime_types;
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values ('payment-receipts','payment-receipts',false,8388608,array['image/jpeg','image/png','image/webp'])
on conflict (id) do update set public=false, file_size_limit=excluded.file_size_limit, allowed_mime_types=excluded.allowed_mime_types;
create policy car_media_upload_own_folder on storage.objects for insert to authenticated with check (bucket_id='car-media' and (storage.foldername(name))[1]=auth.uid()::text);
create policy car_media_update_own_folder on storage.objects for update to authenticated using (bucket_id='car-media' and (storage.foldername(name))[1]=auth.uid()::text) with check (bucket_id='car-media' and (storage.foldername(name))[1]=auth.uid()::text);
create policy car_media_delete_own_folder on storage.objects for delete to authenticated using (bucket_id='car-media' and (storage.foldername(name))[1]=auth.uid()::text);
create policy payment_receipt_upload_own_folder on storage.objects for insert to authenticated with check (bucket_id='payment-receipts' and (storage.foldername(name))[1]=auth.uid()::text);
create policy payment_receipt_read_own_folder on storage.objects for select to authenticated using (bucket_id='payment-receipts' and ((storage.foldername(name))[1]=auth.uid()::text or public.is_car_admin()));

-- Configure a daily pg_cron job for public.expire_car_listings() in Supabase if automated expiry is enabled.


