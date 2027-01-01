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