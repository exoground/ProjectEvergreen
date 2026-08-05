create extension if not exists pgcrypto;
create schema if not exists core;
create schema if not exists events;
create schema if not exists crm;
create schema if not exists ops;
create schema if not exists marketing;
create schema if not exists cx;
create schema if not exists bi;
create schema if not exists system;
revoke all on schema core, events, crm, ops, marketing, cx, bi, system from public;

create type core.app_role as enum ('owner','backup_approver','ceo_agent','marketing_agent','sales_agent','ops_agent','cx_agent','bi_agent','governance');
create table core.organizations (
  id uuid primary key default gen_random_uuid(), name text not null, timezone text not null default 'America/New_York', created_at timestamptz not null default now()
);
create table core.users (
  id uuid primary key references auth.users(id) on delete cascade, org_id uuid not null references core.organizations(id),
  email text not null, role core.app_role not null default 'owner', auth_provider text, created_at timestamptz not null default now()
);
create table core.roles_permissions (
  role core.app_role not null, resource_schema text not null, access_level text not null check (access_level in ('read','write','insert')),
  primary key (role, resource_schema, access_level)
);
create function core.current_app_role() returns core.app_role language sql stable security definer set search_path = core as $$
  select role from core.users where id = auth.uid()
$$;
create function core.is_owner() returns boolean language sql stable security definer set search_path = core as $$
  select coalesce(core.current_app_role() = 'owner', false)
$$;
create function core.is_dashboard_user() returns boolean language sql stable security definer set search_path = core as $$
  select coalesce(core.current_app_role() in ('owner','backup_approver'), false)
$$;
create function core.has_mfa() returns boolean language sql stable as $$
  select coalesce((auth.jwt() ->> 'aal') = 'aal2', false)
$$;

alter table core.organizations enable row level security;
alter table core.users enable row level security;
alter table core.roles_permissions enable row level security;
create policy users_read_self on core.users for select to authenticated using (id = auth.uid());
create policy owner_reads_core on core.organizations for select to authenticated using (core.is_owner() and core.has_mfa());
create policy owner_reads_permissions on core.roles_permissions for select to authenticated using (core.is_owner() and core.has_mfa());
