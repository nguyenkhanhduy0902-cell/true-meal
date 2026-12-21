-- True Meal v7: khách lưu món riêng, bữa ăn giữ danh sách món
-- Chạy 1 lần trong Supabase: SQL Editor, dán toàn bộ file này, bấm Run.
-- Chạy lại nhiều lần vẫn an toàn.

-- 1. Bữa ăn lưu lại từng món để mở ra sửa vẫn thấy macro từng món
alter table public.meals add column if not exists items jsonb;

-- 2. Món có chủ (khách lưu) hoặc không chủ (thư viện chung)
alter table public.foods add column if not exists owner_id uuid references public.profiles(id) on delete cascade;
alter table public.foods add column if not exists has_macro boolean not null default true;

-- 3. Khách thấy thư viện chung và món của chính mình; PT thấy hết
drop policy if exists foods_read on public.foods;
create policy foods_read on public.foods for select to authenticated
  using (owner_id is null or owner_id = auth.uid() or public.tm_is_pt());

-- 4. Khách chỉ được thêm món đứng tên mình (sửa, xóa, đưa vào thư viện vẫn chỉ PT)
drop policy if exists foods_own_insert on public.foods;
create policy foods_own_insert on public.foods for insert to authenticated
  with check (owner_id = auth.uid());
