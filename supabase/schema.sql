-- ComaBEM — schema inicial
-- Como aplicar: no painel do Supabase, abra "SQL Editor",
-- cole este arquivo inteiro e clique em "Run".

-- ===== Tabelas =====

create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  name text not null default '',
  sex text not null default 'M',
  age int not null default 25,
  height_cm numeric not null default 170,
  weight_kg numeric not null default 70,
  activity text not null default 'moderado',
  goal text not null default 'manter',
  kcal_target int not null default 2000,
  protein_target int not null default 130,
  carbs_target int not null default 220,
  fat_target int not null default 60,
  water_target_ml int not null default 2500,
  created_at timestamptz not null default now()
);

create table if not exists public.meal_entries (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  day date not null,
  meal_type text not null check (meal_type in ('cafe', 'almoco', 'lanche', 'jantar')),
  food_name text not null,
  source text not null default 'taco',
  quantity_g numeric not null,
  kcal numeric not null,
  protein_g numeric not null,
  carbs_g numeric not null,
  fat_g numeric not null,
  created_at timestamptz not null default now()
);

create index if not exists meal_entries_user_day_idx
  on public.meal_entries (user_id, day);

create table if not exists public.water_days (
  user_id uuid not null references auth.users (id) on delete cascade,
  day date not null,
  ml int not null default 0,
  primary key (user_id, day)
);

create table if not exists public.weight_entries (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  day date not null,
  weight_kg numeric not null,
  created_at timestamptz not null default now()
);

create index if not exists weight_entries_user_day_idx
  on public.weight_entries (user_id, day);

-- Refeições salvas (fase 2)
create table if not exists public.saved_meals (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  name text not null,
  items jsonb not null default '[]',
  created_at timestamptz not null default now()
);

-- Incremento atômico de água: evita corrida entre toques rápidos
-- e dispensa ler-modificar-gravar no cliente.
create or replace function public.add_water(p_day date, p_delta int)
returns int
language plpgsql
security invoker
set search_path = public
as $$
declare new_ml int;
begin
  insert into public.water_days (user_id, day, ml)
  values (auth.uid(), p_day, greatest(p_delta, 0))
  on conflict (user_id, day)
  do update set ml = greatest(water_days.ml + p_delta, 0)
  returning ml into new_ml;
  return new_ml;
end;
$$;

-- ===== Segurança (RLS): cada usuário só acessa os próprios dados =====

alter table public.profiles enable row level security;
alter table public.meal_entries enable row level security;
alter table public.water_days enable row level security;
alter table public.weight_entries enable row level security;
alter table public.saved_meals enable row level security;

drop policy if exists "own profile" on public.profiles;
create policy "own profile" on public.profiles
  for all using (auth.uid() = id) with check (auth.uid() = id);

drop policy if exists "own meal entries" on public.meal_entries;
create policy "own meal entries" on public.meal_entries
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists "own water" on public.water_days;
create policy "own water" on public.water_days
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists "own weight" on public.weight_entries;
create policy "own weight" on public.weight_entries
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists "own saved meals" on public.saved_meals;
create policy "own saved meals" on public.saved_meals
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);
