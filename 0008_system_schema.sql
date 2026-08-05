create table system.agent_config (agent_name text primary key, system_prompt_version text, model_default text, enabled boolean not null default false, concurrency_limit integer not null default 0 check (concurrency_limit >= 0));
create table system.cost_tracking (id uuid primary key default gen_random_uuid(), period daterange not null, agent_name text not null, total_cost_usd numeric(12,4) not null default 0, budget_cap_usd numeric(12,4) not null default 0);
create table system.health_checks (id uuid primary key default gen_random_uuid(), component text not null, status text not null, checked_at timestamptz not null default now(), notes text);
create table system.governance_actions (id uuid primary key default gen_random_uuid(), action_type text not null, target_agent text, reason text not null, event_id uuid references events.events(id), created_at timestamptz not null default now());
create type system.kill_scope as enum ('all','customer_communications','sales_outreach','marketing_publishing');
create table system.kill_switch (scope system.kill_scope primary key, active boolean not null default false, activated_by uuid references core.users(id), activated_at timestamptz);
create table system.redaction_requests (id uuid primary key default gen_random_uuid(), subject_type text not null, subject_id uuid not null, requested_at timestamptz not null default now(), requested_by uuid references core.users(id), completed_at timestamptz);
create table system.service_catalog (service_type text primary key, unit text not null, price_per_unit_low numeric(12,2), price_per_unit_high numeric(12,2), expected_margin_pct numeric(5,2));
insert into system.kill_switch(scope) values ('all'),('customer_communications'),('sales_outreach'),('marketing_publishing');
create function system.log_kill_switch_change() returns trigger language plpgsql security definer set search_path = system, pg_catalog as $$
begin
  insert into system.governance_actions(action_type, reason, created_at)
  values (case when new.active then 'kill_switch_activated' else 'kill_switch_deactivated' end, new.scope::text, now());
  return new;
end $$;
create trigger kill_switch_audit after update of active on system.kill_switch for each row when (old.active is distinct from new.active) execute function system.log_kill_switch_change();
create function system.enforce_governance_config_change() returns trigger language plpgsql as $$
begin
  if new.agent_name is distinct from old.agent_name or new.system_prompt_version is distinct from old.system_prompt_version or new.model_default is distinct from old.model_default then
    raise exception 'Governance may change only enabled and concurrency_limit';
  end if;
  return new;
end $$;
create trigger governance_config_guard before update on system.agent_config for each row execute function system.enforce_governance_config_change();
alter table system.agent_config enable row level security; alter table system.cost_tracking enable row level security; alter table system.health_checks enable row level security; alter table system.governance_actions enable row level security; alter table system.kill_switch enable row level security; alter table system.redaction_requests enable row level security; alter table system.service_catalog enable row level security;
