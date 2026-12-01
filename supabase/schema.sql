-- Schema for the development-management app (Supabase / Postgres)
-- Safe to re-run: uses IF NOT EXISTS / DROP POLICY IF EXISTS.

create extension if not exists pgcrypto;

-- ---------------------------------------------------------------------------
-- tasks
-- ---------------------------------------------------------------------------
create table if not exists public.tasks (
  id          uuid primary key default gen_random_uuid(),
  name        text not null,
  description text not null default '',
  priority    text not null default 'medium'
              check (priority in ('low', 'medium', 'high')),
  status      text not null default 'todo'
              check (status in ('todo', 'in-progress', 'ready-to-test', 'done')),
  category    text
              check (category in ('bug', 'new-feature', 'improvement', 'va')),
  due_date    date,
  time_spent  integer check (time_spent >= 0),          -- minutes
  created_at  timestamptz not null default now()
);

create index if not exists tasks_created_at_idx on public.tasks (created_at desc);
create index if not exists tasks_status_idx     on public.tasks (status);

-- ---------------------------------------------------------------------------
-- task_attachments  (files live in the "task-attachments" storage bucket)
-- ---------------------------------------------------------------------------
create table if not exists public.task_attachments (
  id         uuid primary key default gen_random_uuid(),
  task_id    uuid not null references public.tasks (id) on delete cascade,
  file_name  text not null,
  file_url   text not null,
  file_size  bigint not null default 0,                  -- bytes
  created_at timestamptz not null default now()
);

create index if not exists task_attachments_task_id_idx on public.task_attachments (task_id);

-- ---------------------------------------------------------------------------
-- invoices
-- ---------------------------------------------------------------------------
create table if not exists public.invoices (
  id             uuid primary key default gen_random_uuid(),
  invoice_number text not null,
  client_name    text not null,
  client_email   text,
  items          jsonb not null default '[]'::jsonb,     -- [{description, quantity, rate, amount, taskId?}]
  notes          text,
  due_date       date,
  billed_from    date,
  billed_to      date,
  status         text not null default 'draft'
                 check (status in ('draft', 'sent', 'paid')),
  created_at     timestamptz not null default now()
);

create index if not exists invoices_created_at_idx on public.invoices (created_at desc);

-- ---------------------------------------------------------------------------
-- cycles  (snapshot of task time when a billing/work cycle is closed)
-- ---------------------------------------------------------------------------
create table if not exists public.cycles (
  id            uuid primary key default gen_random_uuid(),
  label         text not null,
  total_minutes integer not null default 0,
  snapshot      jsonb not null default '[]'::jsonb,      -- [{taskId, taskName, timeSpent, category?, status}]
  ended_at      timestamptz not null default now()
);

create index if not exists cycles_ended_at_idx on public.cycles (ended_at desc);

-- ---------------------------------------------------------------------------
-- Row Level Security
-- The app uses the anon key with no login, so anon needs full access.
-- Tighten these policies if you add Supabase Auth.
-- ---------------------------------------------------------------------------
alter table public.tasks            enable row level security;
alter table public.task_attachments enable row level security;
alter table public.invoices         enable row level security;
alter table public.cycles           enable row level security;

drop policy if exists "anon full access" on public.tasks;
create policy "anon full access" on public.tasks
  for all to anon, authenticated using (true) with check (true);

drop policy if exists "anon full access" on public.task_attachments;
create policy "anon full access" on public.task_attachments
  for all to anon, authenticated using (true) with check (true);

drop policy if exists "anon full access" on public.invoices;
create policy "anon full access" on public.invoices
  for all to anon, authenticated using (true) with check (true);

drop policy if exists "anon full access" on public.cycles;
create policy "anon full access" on public.cycles
  for all to anon, authenticated using (true) with check (true);

-- ---------------------------------------------------------------------------
-- Storage bucket for attachments (public, since the app uses getPublicUrl)
-- ---------------------------------------------------------------------------
insert into storage.buckets (id, name, public)
values ('task-attachments', 'task-attachments', true)
on conflict (id) do update set public = true;

drop policy if exists "task-attachments read"   on storage.objects;
drop policy if exists "task-attachments insert" on storage.objects;
drop policy if exists "task-attachments delete" on storage.objects;

create policy "task-attachments read" on storage.objects
  for select to anon, authenticated using (bucket_id = 'task-attachments');

create policy "task-attachments insert" on storage.objects
  for insert to anon, authenticated with check (bucket_id = 'task-attachments');

create policy "task-attachments delete" on storage.objects
  for delete to anon, authenticated using (bucket_id = 'task-attachments');
