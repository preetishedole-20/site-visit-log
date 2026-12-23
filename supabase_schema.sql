-- ---------- 1. PROFILES ----------
create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null,
  role text not null default 'engineer'
    check (role in ('engineer', 'supervisor')),
  created_at timestamptz not null default now()
);

-- ---------- 2. SITES ----------
create table public.sites (
  id bigint generated always as identity primary key,
  name text not null,
  location text,
  status text not null default 'active'
    check (status in ('active', 'completed')),
  created_by uuid references public.profiles(id) default auth.uid(),
  created_at timestamptz not null default now()
);

-- ---------- 3. SITE_VISITS ----------
create table public.site_visits (
  id bigint generated always as identity primary key,
  site_id bigint not null references public.sites(id) on delete cascade,
  engineer_id uuid not null references public.profiles(id) default auth.uid(),
  visit_date date not null,
  weather text check (weather in ('Sunny', 'Cloudy', 'Rainy', 'Windy')),
  summary text,
  approval_status text not null default 'pending'
    check (approval_status in ('pending', 'approved', 'changes_requested')),
  reviewed_by uuid references public.profiles(id),
  review_comment text,
  created_at timestamptz not null default now()
);

-- ---------- 4. VISIT_ISSUES ----------
create table public.visit_issues (
  id bigint generated always as identity primary key,
  visit_id bigint not null references public.site_visits(id) on delete cascade,
  reported_by uuid not null references public.profiles(id) default auth.uid(),
  title text not null,
  severity text not null
    check (severity in ('low', 'medium', 'high', 'critical')),
  status text not null default 'open'
    check (status in ('open', 'in_progress', 'resolved')),
  photo_url text,
  created_at timestamptz not null default now()
);

-- ---------- Helper: checks is current user is a supervisor ?-------------
create or replace function public.is_supervisor()
returns boolean
language sql
security definer
set search_path = public
stable
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and role = 'supervisor'
  );
$$;

-- ---------- RLS ON ----------
alter table public.profiles     enable row level security;
alter table public.sites        enable row level security;
alter table public.site_visits  enable row level security;
alter table public.visit_issues enable row level security;




-- ---------- PROFILES policies ----------
create policy "profiles_select" on public.profiles
  for select to authenticated using (true);

create policy "profiles_insert_own" on public.profiles
  for insert to authenticated with check (auth.uid() = id);

create policy "profiles_update_own" on public.profiles
  for update to authenticated
  using (auth.uid() = id) with check (auth.uid() = id);




  -- ---------- SITES policies ----------
create policy "sites_select" on public.sites
  for select to authenticated using (true);

create policy "sites_insert_supervisor" on public.sites
  for insert to authenticated with check (public.is_supervisor());

create policy "sites_update_supervisor" on public.sites
  for update to authenticated
  using (public.is_supervisor()) with check (public.is_supervisor());

create policy "sites_delete_supervisor" on public.sites
  for delete to authenticated using (public.is_supervisor());




-- ---------- SITE_VISITS policies ----------
create policy "visits_select" on public.site_visits
  for select to authenticated using (true);

-- Engineer sirf apni visit, aur sirf 'pending' status ke saath insert kar sakta hai
create policy "visits_insert_own" on public.site_visits
  for insert to authenticated
  with check (engineer_id = auth.uid() and approval_status = 'pending');




-- Engineer apni visit tab tak edit kare jab tak approved nahi
create policy "visits_update_engineer" on public.site_visits
  for update to authenticated
  using (engineer_id = auth.uid() and approval_status <> 'approved')
  with check (engineer_id = auth.uid() and approval_status <> 'approved');



-- Supervisor kisi bhi visit ko update (approve / changes) kar sakta hai
create policy "visits_update_supervisor" on public.site_visits
  for update to authenticated
  using (public.is_supervisor()) with check (public.is_supervisor());

create policy "visits_delete_supervisor" on public.site_visits
  for delete to authenticated using (public.is_supervisor());



-- ---------- VISIT_ISSUES policies ----------
create policy "issues_select" on public.visit_issues
  for select to authenticated using (true);

create policy "issues_insert_own" on public.visit_issues
  for insert to authenticated with check (reported_by = auth.uid());

create policy "issues_update_reporter_or_supervisor" on public.visit_issues
  for update to authenticated
  using (reported_by = auth.uid() or public.is_supervisor())
  with check (reported_by = auth.uid() or public.is_supervisor());


-- Part 2: Review columns lock (trigger)-----
-- Engineer approval_status, reviewed_by, review_comment nahi badal sakta.
-- Sirf supervisor in columns ko badal sakta hai.
create or replace function public.protect_review_columns()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if not public.is_supervisor() then
    if new.approval_status is distinct from old.approval_status
       or new.reviewed_by is distinct from old.reviewed_by
       or new.review_comment is distinct from old.review_comment then
      raise exception 'Only a supervisor can change review fields';
    end if;
  end if;
  return new;
end;
$$;

create trigger trg_protect_review_columns
  before update on public.site_visits
  for each row execute function public.protect_review_columns();

-- Part 3: Storage bucket + policies------
insert into storage.buckets (id, name, public)
values ('visit_photos', 'visit_photos', false)
on conflict (id) do nothing;

create policy "visit_photos_select"
  on storage.objects for select to authenticated
  using (bucket_id = 'visit_photos');

create policy "visit_photos_insert"
  on storage.objects for insert to authenticated
  with check (bucket_id = 'visit_photos');

-- Part 4: Realtime-----
alter publication supabase_realtime add table public.site_visits;
alter publication supabase_realtime add table public.visit_issues;