-- =========================================================
--  레시피북 냉장고 앱 (recipe) — Supabase 스키마
--  Supabase 대시보드 → SQL Editor 에 통째로 붙여넣고 [Run]
--  한 번만 실행하면 됩니다. 다시 실행해도 안전합니다.
--  (같은 프로젝트를 결혼 비용 check 앱과 함께 써도 됩니다. 테이블만 다릅니다.)
-- =========================================================

create table if not exists public.recipe_state (
  id         text primary key,                                   -- 'meta' · 'ing:<id>' · 'rec:<id>' · 'shop:<id>' · 'pur:<id>'
  payload    jsonb not null default '{}'::jsonb,                 -- 재료/레시피/장보기/구매 1건 · 삭제 표시(_del)
  updated_at timestamptz not null default now()
);

-- 저장할 때마다 수정 시각을 서버가 찍어 줍니다(두 폰 중 어느 것이 최신인지 판단용)
create or replace function public.recipe_touch() returns trigger
language plpgsql as $$ begin new.updated_at := now(); return new; end $$;

drop trigger if exists recipe_touch on public.recipe_state;
create trigger recipe_touch
  before insert or update on public.recipe_state
  for each row execute function public.recipe_touch();

-- ---------------------------------------------------------
-- 접근 권한 (RLS)
--  두 사람만 아는 anon key로 접근하는 사적인 데이터라
--  anon 역할에 읽기/쓰기를 열어 둡니다.
--  anon key는 공개 게시판·SNS에 붙이지 마세요.
-- ---------------------------------------------------------
alter table public.recipe_state enable row level security;

grant usage on schema public to anon, authenticated;
grant all on table public.recipe_state to anon, authenticated;

drop policy if exists "recipe all for anon" on public.recipe_state;
create policy "recipe all for anon"
  on public.recipe_state
  for all
  to anon, authenticated
  using (true)
  with check (true);

-- ---------------------------------------------------------
-- 실시간(Realtime) 구독 켜기
-- ---------------------------------------------------------
do $$
begin
  begin
    alter publication supabase_realtime add table public.recipe_state;
  exception when duplicate_object then
    null;  -- 이미 추가되어 있으면 그대로 둠
  end;
end $$;

-- 확인용 (선택)
-- select count(*) from public.recipe_state;
