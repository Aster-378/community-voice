-- Community Voice database setup.
-- Run once in the Supabase SQL Editor on a new project.

-- 1. Fixed lists
create type public.user_role as enum ('resident', 'admin');
create type public.complaint_status as enum ('Pending', 'Seen', 'In Progress', 'Resolved');

-- 2. Tables
create table public.profiles (
  id         uuid primary key references auth.users (id) on delete cascade,
  full_name  text not null check (length(trim(full_name)) between 2 and 100),
  email      text not null,
  area       text not null,
  role       public.user_role not null default 'resident',
  created_at timestamptz not null default now()
);

create table public.complaints (
  id          bigint generated always as identity primary key,
  reporter_id uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  category    text not null check (category in ('Roads', 'Drainage', 'Water',
                'Electricity and Streetlights', 'Waste and Sanitation', 'Other')),
  area        text not null check (length(trim(area)) > 0),
  landmark    text not null check (length(trim(landmark)) between 1 and 200),
  description text not null check (length(trim(description)) between 1 and 2000),
  image_path  text,
  status      public.complaint_status not null default 'Pending',
  created_at  timestamptz not null default now(),
  resolved_at timestamptz
);

create table public.admin_notes (
  id           bigint generated always as identity primary key,
  complaint_id bigint not null references public.complaints (id) on delete cascade,
  note_text    text not null check (length(trim(note_text)) between 1 and 1000),
  created_at   timestamptz not null default now()
);

create index on public.complaints (reporter_id);
create index on public.admin_notes (complaint_id);

-- 3. Is the signed-in user an administrator?
create function public.is_admin() returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.profiles where id = auth.uid() and role = 'admin');
$$;

-- 4. Make a profile for every new account. The role is always resident.
create function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  insert into public.profiles (id, full_name, email, area)
  values (new.id,
          coalesce(new.raw_user_meta_data ->> 'full_name', 'Not set'),
          new.email,
          coalesce(new.raw_user_meta_data ->> 'area', 'Not set'));
  return new;
end;
$$;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

-- 5. Status rules: one stage forward at a time, administrators only
create function public.check_complaint_update() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if new.status is distinct from old.status then
    if not public.is_admin() then
      raise exception 'Only an administrator can change the status';
    end if;
    if not ((old.status = 'Pending'     and new.status = 'Seen')
         or (old.status = 'Seen'        and new.status = 'In Progress')
         or (old.status = 'In Progress' and new.status = 'Resolved')) then
      raise exception 'Status must move forward one stage at a time';
    end if;
    if new.status = 'Resolved' then
      new.resolved_at := now();
    end if;
  end if;
  if public.is_admin() and
     (new.category, new.area, new.landmark, new.description, new.image_path)
     is distinct from
     (old.category, old.area, old.landmark, old.description, old.image_path) then
    raise exception 'Administrators cannot edit what a resident wrote';
  end if;
  return new;
end;
$$;
create trigger complaint_update before update on public.complaints
  for each row execute function public.check_complaint_update();

-- 6. Completed reports: only category, area and dates
create function public.completed_reports()
returns table (category text, area text, reported_on date, resolved_on date)
language sql stable security definer set search_path = '' as $$
  select c.category, c.area, c.created_at::date, c.resolved_at::date
  from public.complaints c where c.status = 'Resolved' order by c.resolved_at desc;
$$;

-- 7. What signed-in users may touch at all. Signed-out visitors get nothing.
revoke all on public.profiles, public.complaints, public.admin_notes from anon, authenticated;
grant select on public.profiles, public.complaints, public.admin_notes to authenticated;
grant update (full_name, area) on public.profiles to authenticated;
grant insert (category, area, landmark, description, image_path) on public.complaints to authenticated;
grant update (category, area, landmark, description, image_path, status) on public.complaints to authenticated;
grant delete on public.complaints to authenticated;
grant insert (complaint_id, note_text) on public.admin_notes to authenticated;
grant update (note_text) on public.admin_notes to authenticated;

revoke execute on all functions in schema public from public, anon;
grant execute on function public.is_admin(), public.completed_reports() to authenticated;

-- 8. Row Level Security: which rows each person may touch
alter table public.profiles    enable row level security;
alter table public.complaints  enable row level security;
alter table public.admin_notes enable row level security;

-- Profiles
create policy "Read own profile, admins read all" on public.profiles
  for select to authenticated using (id = auth.uid() or public.is_admin());
create policy "Edit own profile" on public.profiles
  for update to authenticated using (id = auth.uid()) with check (id = auth.uid());

-- Complaints
create policy "Read own reports, admins read all" on public.complaints
  for select to authenticated using (reporter_id = auth.uid() or public.is_admin());
create policy "Residents submit reports" on public.complaints
  for insert to authenticated with check (reporter_id = auth.uid() and not public.is_admin());
create policy "Residents edit own Pending reports" on public.complaints
  for update to authenticated
  using (reporter_id = auth.uid() and status = 'Pending')
  with check (reporter_id = auth.uid() and status = 'Pending');
create policy "Admins update status" on public.complaints
  for update to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "Residents delete own Pending reports" on public.complaints
  for delete to authenticated using (reporter_id = auth.uid() and status = 'Pending');

-- Admin notes
create policy "Read notes on own reports, admins read all" on public.admin_notes
  for select to authenticated using (public.is_admin() or exists (
    select 1 from public.complaints c where c.id = complaint_id and c.reporter_id = auth.uid()));
create policy "Admins add notes" on public.admin_notes
  for insert to authenticated with check (public.is_admin());
create policy "Admins edit notes" on public.admin_notes
  for update to authenticated using (public.is_admin()) with check (public.is_admin());

  -- 9. Photos: a private bucket, 2 MB, JPG or PNG.
-- Each photo is saved in a folder named after the resident's user ID.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('complaint-images', 'complaint-images', false, 2097152, array['image/jpeg', 'image/png']);

create policy "Residents upload own photos" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'complaint-images'
    and (storage.foldername(name))[1] = auth.uid()::text
    and not public.is_admin());
create policy "Read own photos, admins read all" on storage.objects
  for select to authenticated
  using (bucket_id = 'complaint-images'
    and ((storage.foldername(name))[1] = auth.uid()::text or public.is_admin()));
create policy "Residents delete own photos" on storage.objects
  for delete to authenticated
  using (bucket_id = 'complaint-images'
    and (storage.foldername(name))[1] = auth.uid()::text);

-- 10. Realtime: send changes to open pages straight away
alter publication supabase_realtime add table public.complaints, public.admin_notes;