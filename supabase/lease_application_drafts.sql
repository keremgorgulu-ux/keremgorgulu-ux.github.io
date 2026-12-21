-- Saved (unfinished) lease applications for lease-application.html.
-- Run once in the Supabase SQL editor (same project as schema.sql).
-- Each applicant can read, save and delete ONLY their own draft.
-- Drafts never include the SSN last 4; they are deleted when the applicant submits.

create table if not exists public.lease_application_drafts (
  user_id    uuid primary key default auth.uid() references auth.users(id) on delete cascade,
  data       jsonb not null default '{}'::jsonb check (pg_column_size(data) < 200000),
  step       smallint not null default 0 check (step between 0 and 20),
  updated_at timestamptz not null default now()
);

alter table public.lease_application_drafts enable row level security;

create policy "applicant reads own draft" on public.lease_application_drafts
  for select to authenticated using (user_id = (select auth.uid()));
create policy "applicant creates own draft" on public.lease_application_drafts
  for insert to authenticated with check (user_id = (select auth.uid()));
create policy "applicant updates own draft" on public.lease_application_drafts
  for update to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy "applicant deletes own draft" on public.lease_application_drafts
  for delete to authenticated using (user_id = (select auth.uid()));

revoke all on public.lease_application_drafts from anon, authenticated;
grant select, insert, update, delete on public.lease_application_drafts to authenticated;

-- Keep-awake ping: Supabase pauses Free-plan projects after a week with little
-- database activity. The lease application page and a GitHub Action call this
-- harmless function so applicant logins stay available. Reads no data.
create or replace function public.keep_alive() returns timestamptz
  language sql stable security invoker set search_path = '' as $$ select now() $$;
revoke all on function public.keep_alive() from public;
grant execute on function public.keep_alive() to anon, authenticated;
