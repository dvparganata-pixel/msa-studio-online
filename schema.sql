-- MSA Studio Online schema (Supabase PostgreSQL)
create extension if not exists pgcrypto;

create table if not exists public.profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  email text,
  role text not null default 'viewer' check (role in ('admin','editor','viewer')),
  created_at timestamptz not null default now()
);

create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles(user_id,email,role)
  values(new.id,new.email,'viewer')
  on conflict(user_id) do update set email=excluded.email;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created_msa on auth.users;
create trigger on_auth_user_created_msa after insert on auth.users
for each row execute procedure public.handle_new_user();

create or replace function public.msa_role()
returns text language sql stable security definer set search_path = public as $$
  select coalesce((select role from public.profiles where user_id=auth.uid()),'viewer');
$$;

create table if not exists public.msa_studies (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  study_type text not null check (study_type in ('repeat','norepeat','grr')),
  characteristic text,
  payload jsonb not null,
  results jsonb,
  owner_id uuid not null references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists msa_studies_updated_at_idx on public.msa_studies(updated_at desc);
create index if not exists msa_studies_owner_idx on public.msa_studies(owner_id);

create table if not exists public.msa_audit_log (
  id bigint generated always as identity primary key,
  study_id uuid,
  operation text not null,
  changed_by uuid,
  changed_at timestamptz not null default now(),
  old_record jsonb,
  new_record jsonb
);

create or replace function public.log_msa_study_change()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if TG_OP='INSERT' then
    insert into public.msa_audit_log(study_id,operation,changed_by,new_record)
    values(new.id,'INSERT',auth.uid(),to_jsonb(new)); return new;
  elsif TG_OP='UPDATE' then
    insert into public.msa_audit_log(study_id,operation,changed_by,old_record,new_record)
    values(new.id,'UPDATE',auth.uid(),to_jsonb(old),to_jsonb(new)); return new;
  else
    insert into public.msa_audit_log(study_id,operation,changed_by,old_record)
    values(old.id,'DELETE',auth.uid(),to_jsonb(old)); return old;
  end if;
end;
$$;
drop trigger if exists msa_study_audit_trigger on public.msa_studies;
create trigger msa_study_audit_trigger after insert or update or delete on public.msa_studies
for each row execute procedure public.log_msa_study_change();

alter table public.profiles enable row level security;
alter table public.msa_studies enable row level security;
alter table public.msa_audit_log enable row level security;

drop policy if exists "profiles read self or admin" on public.profiles;
create policy "profiles read self or admin" on public.profiles for select to authenticated
using (user_id=auth.uid() or public.msa_role()='admin');
drop policy if exists "profiles admin update" on public.profiles;
create policy "profiles admin update" on public.profiles for update to authenticated
using (public.msa_role()='admin') with check (public.msa_role()='admin');

drop policy if exists "authenticated users can read studies" on public.msa_studies;
create policy "authenticated users can read studies" on public.msa_studies for select to authenticated using (true);
drop policy if exists "editors create studies" on public.msa_studies;
create policy "editors create studies" on public.msa_studies for insert to authenticated
with check (public.msa_role() in ('admin','editor') and owner_id=auth.uid());
drop policy if exists "editors update studies" on public.msa_studies;
create policy "editors update studies" on public.msa_studies for update to authenticated
using (public.msa_role() in ('admin','editor')) with check (public.msa_role() in ('admin','editor'));
drop policy if exists "owners or admins delete studies" on public.msa_studies;
create policy "owners or admins delete studies" on public.msa_studies for delete to authenticated
using (public.msa_role()='admin' or (owner_id=auth.uid() and public.msa_role()='editor'));

drop policy if exists "admins read audit log" on public.msa_audit_log;
create policy "admins read audit log" on public.msa_audit_log for select to authenticated using (public.msa_role()='admin');

-- Setelah akun pertama dibuat, jadikan akun Anda admin dengan mengganti email berikut:
-- update public.profiles set role='admin' where email='email-admin@perusahaan.com';
-- Beri hak input kepada anggota tim:
-- update public.profiles set role='editor' where email='qc-member@perusahaan.com';
-- Akun baru default viewer sampai admin menaikkan role-nya.
