-- True Meal: đợt Mục tiêu, Thực đơn, Thư viện món ăn, Cài đặt
-- Chạy 1 lần trong Supabase: SQL Editor, dán toàn bộ file này, bấm Run.
-- Chạy lại nhiều lần vẫn an toàn.

-- 1. Hai cột mới cho hồ sơ khách: mục tiêu thể hình và note của PT
alter table public.profiles add column if not exists goal_text text;
alter table public.profiles add column if not exists why_note text;

-- 2. Hàm kiểm tra "người đang đăng nhập có phải PT không"
create or replace function public.tm_is_pt() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.profiles where id = auth.uid() and role = 'pt');
$$;

-- 3. Thư viện món ăn (số trên 100g): ai đăng nhập cũng xem được, chỉ PT sửa
create table if not exists public.foods (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  p numeric not null default 0,
  c numeric not null default 0,
  f numeric not null default 0,
  created_at timestamptz not null default now()
);
alter table public.foods enable row level security;
drop policy if exists foods_read on public.foods;
create policy foods_read on public.foods for select to authenticated using (true);
drop policy if exists foods_write on public.foods;
create policy foods_write on public.foods for all to authenticated
  using (public.tm_is_pt()) with check (public.tm_is_pt());

-- 4. Thực đơn gợi ý cho từng khách (dow: 0 = T2 ... 6 = CN, để trống = mọi ngày)
create table if not exists public.menu_items (
  id uuid primary key default gen_random_uuid(),
  client_id uuid not null references public.profiles(id) on delete cascade,
  dow smallint check (dow between 0 and 6),
  sort int not null default 0,
  name text not null,
  foods text,
  p numeric,
  c numeric,
  f numeric,
  created_at timestamptz not null default now()
);
create index if not exists menu_items_client_idx on public.menu_items(client_id);
alter table public.menu_items enable row level security;
drop policy if exists menu_read on public.menu_items;
create policy menu_read on public.menu_items for select to authenticated
  using (client_id = auth.uid() or public.tm_is_pt());
drop policy if exists menu_write on public.menu_items;
create policy menu_write on public.menu_items for all to authenticated
  using (public.tm_is_pt()) with check (public.tm_is_pt());

-- 5. Cho khách tự đổi tên hiển thị của mình (chỉ đổi được tên, không đụng mục tiêu hay quyền)
create or replace function public.tm_set_my_name(new_name text) returns void
language sql security definer set search_path = public as $$
  update public.profiles set full_name = nullif(btrim(new_name), '') where id = auth.uid();
$$;
revoke all on function public.tm_set_my_name(text) from public;
grant execute on function public.tm_set_my_name(text) to authenticated;
