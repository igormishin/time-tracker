-- Привычки. Применить в Supabase SQL Editor на существующем проекте.
-- Клиент создаёт строки сам и передаёт id. Стартовые привычки без логов:
-- количества нулевые, пока пользователь сам ничего не отметит.

create table if not exists public.habits (
  id          uuid primary key,
  user_id     uuid not null references auth.users(id) on delete cascade,
  name        text not null,
  category    text not null,
  polarity    text not null check (polarity in ('up', 'down')),
  color       text not null,
  unit_one    text not null,
  unit_few    text not null,
  unit_many   text not null,
  amounts     int[] not null,
  pair_with   uuid,
  position    int not null default 0,
  created_at  timestamptz not null default now()
);
create index if not exists habits_user_idx on public.habits(user_id, position);

create table if not exists public.habit_logs (
  id          uuid primary key,
  user_id     uuid not null references auth.users(id) on delete cascade,
  habit_id    uuid not null references public.habits(id) on delete cascade,
  day         date not null,
  amount      int not null check (amount >= 0),
  unique (habit_id, day)
);
create index if not exists habit_logs_user_day_idx on public.habit_logs(user_id, day);

revoke all on public.habits, public.habit_logs from anon, authenticated;
grant select, insert, update, delete on public.habits to authenticated;
grant select, insert, update, delete on public.habit_logs to authenticated;

alter table public.habits enable row level security;
alter table public.habit_logs enable row level security;

drop policy if exists "habits_select_own" on public.habits;
drop policy if exists "habits_insert_own" on public.habits;
drop policy if exists "habits_update_own" on public.habits;
drop policy if exists "habits_delete_own" on public.habits;
create policy "habits_select_own" on public.habits
  for select using (auth.uid() = user_id);
create policy "habits_insert_own" on public.habits
  for insert with check (auth.uid() = user_id);
create policy "habits_update_own" on public.habits
  for update using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "habits_delete_own" on public.habits
  for delete using (auth.uid() = user_id);

drop policy if exists "habit_logs_select_own" on public.habit_logs;
drop policy if exists "habit_logs_insert_own" on public.habit_logs;
drop policy if exists "habit_logs_update_own" on public.habit_logs;
drop policy if exists "habit_logs_delete_own" on public.habit_logs;
create policy "habit_logs_select_own" on public.habit_logs
  for select using (auth.uid() = user_id);
create policy "habit_logs_insert_own" on public.habit_logs
  for insert with check (auth.uid() = user_id);
create policy "habit_logs_update_own" on public.habit_logs
  for update using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "habit_logs_delete_own" on public.habit_logs
  for delete using (auth.uid() = user_id);

do $$
begin
  alter publication supabase_realtime add table public.habits;
exception when duplicate_object then null;
end $$;
do $$
begin
  alter publication supabase_realtime add table public.habit_logs;
exception when duplicate_object then null;
end $$;
