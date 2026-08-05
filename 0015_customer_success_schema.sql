create extension if not exists btree_gist;

create type system.business_policy_key as enum ('referral_reward_approval_threshold', 'referral_reward_qualifying_event');
create type system.business_policy_scope as enum ('global');
create type system.business_policy_value_type as enum ('currency_amount', 'event_type');
create function system.is_valid_business_policy_value(key system.business_policy_key, kind system.business_policy_value_type, value jsonb) returns boolean language sql immutable as $$
  select case key
    when 'referral_reward_approval_threshold' then kind = 'currency_amount' and jsonb_typeof(value) = 'object' and jsonb_typeof(value->'amount') = 'number' and jsonb_typeof(value->'currency') = 'string'
    when 'referral_reward_qualifying_event' then kind = 'event_type' and jsonb_typeof(value) = 'object' and jsonb_typeof(value->'event_type') = 'string' and length(value->>'event_type') > 0
  end
$$;
create table system.business_policies (
  id uuid primary key default gen_random_uuid(), policy_key system.business_policy_key not null,
  policy_scope system.business_policy_scope not null default 'global', value_type system.business_policy_value_type not null,
  value_json jsonb not null, version integer not null check (version > 0),
  effective_from timestamptz not null default now(), effective_until timestamptz,
  is_active boolean not null default true, created_by uuid references core.users(id), created_at timestamptz not null default now(),
  approved_by uuid references core.users(id), approved_at timestamptz,
  constraint business_policy_effective_range check (effective_until is null or effective_until > effective_from),
  constraint business_policy_typed_value check (system.is_valid_business_policy_value(policy_key, value_type, value_json)),
  unique (policy_key, policy_scope, version),
  exclude using gist (policy_key with =, policy_scope with =, tstzrange(effective_from, effective_until, '[)') with &&) where (is_active)
);
alter table system.business_policies enable row level security;
create function system.authorize_business_policy_change() returns trigger language plpgsql security definer set search_path = system, core, pg_catalog as $$
begin
  if new.approved_by is null or new.approved_at is null then raise exception 'business policies require recorded owner/admin approval'; end if;
  if auth.uid() is not null and not core.is_owner() then raise exception 'only an owner/admin may change business policies'; end if;
  return new;
end $$;
create trigger business_policy_authorization before insert or update on system.business_policies for each row execute function system.authorize_business_policy_change();
create function system.audit_business_policy_change() returns trigger language plpgsql security definer set search_path = system, events, pg_catalog as $$
begin
  insert into events.events(event_type, source, payload, status, correlation_id)
  values ('business_policy_changed', 'system', jsonb_build_object('policy_id', new.id, 'policy_key', new.policy_key, 'version', new.version), 'pending', new.id);
  return new;
end $$;
create trigger business_policy_audit after insert or update on system.business_policies for each row execute function system.audit_business_policy_change();
grant select on system.business_policies to sales_agent_role, ops_agent_role, marketing_agent_role, cx_agent_role, ceo_role, governance_role, bi_agent_role, authenticated;
create policy agents_read_business_policies on system.business_policies for select to sales_agent_role, ops_agent_role, marketing_agent_role, cx_agent_role, ceo_role, governance_role, bi_agent_role using (is_active and effective_from <= now() and (effective_until is null or effective_until > now()));
create policy dashboard_reads_business_policies on system.business_policies for select to authenticated using (core.is_dashboard_user() and core.has_mfa());

create type cx.suppression_scope as enum ('global', 'channel');
create table cx.contact_suppressions (
  id uuid primary key default gen_random_uuid(), contact_id uuid not null references crm.contacts(id),
  scope cx.suppression_scope not null, channel text, reason text not null, source text not null,
  suppressed_at timestamptz not null default now(), created_at timestamptz not null default now(),
  constraint suppression_scope_channel check ((scope = 'global' and channel is null) or (scope = 'channel' and channel is not null))
);
create unique index contact_one_global_suppression on cx.contact_suppressions(contact_id) where scope = 'global';
create unique index contact_one_channel_suppression on cx.contact_suppressions(contact_id, channel) where scope = 'channel';
alter table cx.contact_suppressions enable row level security;
grant select on cx.contact_suppressions to sales_agent_role, ops_agent_role, marketing_agent_role, cx_agent_role;
grant insert on cx.contact_suppressions to cx_agent_role;
create policy outbound_agents_read_suppression on cx.contact_suppressions for select to sales_agent_role, ops_agent_role, marketing_agent_role, cx_agent_role using (true);
create policy cx_records_suppression on cx.contact_suppressions for insert to cx_agent_role with check (true);

create table system.maintenance_cadences (
  service_type text primary key, interval_after_completion interval not null check (interval_after_completion > interval '0'),
  active boolean not null default true, created_at timestamptz not null default now(), created_by uuid references core.users(id)
);
create table ops.service_history (
  id uuid primary key default gen_random_uuid(), job_id uuid not null unique references ops.jobs(id), contact_id uuid not null references crm.contacts(id),
  service_type text not null, completed_at timestamptz not null, next_due_at timestamptz, created_at timestamptz not null default now()
);
create index service_history_due_idx on ops.service_history(next_due_at) where next_due_at is not null;
alter table system.maintenance_cadences enable row level security; alter table ops.service_history enable row level security;
create function ops.create_service_history_from_completion() returns trigger language plpgsql security definer set search_path = ops, crm, system, pg_catalog as $$
declare cadence interval; begin
  if new.event_type = 'owner_marked_complete' then
    select interval_after_completion into cadence from system.maintenance_cadences c
    join ops.jobs j on j.id = (new.payload->>'job_id')::uuid
    join crm.estimates e on e.id = j.estimate_id
    join crm.leads l on l.id = e.lead_id
    where c.service_type = l.service_type and c.active;
    insert into ops.service_history(job_id, contact_id, service_type, completed_at, next_due_at)
    select j.id, l.contact_id, l.service_type, new.created_at, case when cadence is null then null else new.created_at + cadence end
    from ops.jobs j join crm.estimates e on e.id = j.estimate_id join crm.leads l on l.id = e.lead_id
    where j.id = (new.payload->>'job_id')::uuid on conflict (job_id) do nothing;
  end if; return new;
end $$;
create trigger completion_creates_service_history after insert on events.events for each row execute function ops.create_service_history_from_completion();
grant select, insert, update on ops.service_history to ops_agent_role;
create policy ops_manages_service_history on ops.service_history for all to ops_agent_role using (true) with check (true);
grant select on system.maintenance_cadences to cx_agent_role; create policy cx_reads_maintenance_cadences on system.maintenance_cadences for select to cx_agent_role using (active);

create type cx.outreach_campaign_type as enum ('review_request', 'satisfaction_survey', 'referral_offer', 'retention_reminder', 'reengagement');
create type cx.outreach_sequence_status as enum ('pending', 'active', 'completed', 'cancelled', 'suppressed');
create table cx.outreach_sequences (
  id uuid primary key default gen_random_uuid(), customer_id uuid not null references cx.customers(id), job_id uuid references ops.jobs(id),
  campaign_type cx.outreach_campaign_type not null, status cx.outreach_sequence_status not null default 'pending',
  attempts integer not null default 0 check (attempts >= 0), maximum_attempts integer not null check (maximum_attempts > 0),
  last_contact_at timestamptz, next_eligible_contact_at timestamptz, completed_at timestamptz, cancelled_at timestamptz,
  created_at timestamptz not null default now(), updated_at timestamptz not null default now(),
  constraint outreach_attempt_cap check (attempts <= maximum_attempts),
  unique (customer_id, job_id, campaign_type)
);
alter table cx.outreach_sequences enable row level security;
grant select, insert, update on cx.outreach_sequences to cx_agent_role;
create policy cx_manages_outreach_sequences on cx.outreach_sequences for all to cx_agent_role using (true) with check (true);

create type cx.referral_status as enum ('draft', 'offered', 'qualified', 'cancelled');
alter table cx.referrals add column referral_code text unique, add column status cx.referral_status not null default 'draft', add column offered_at timestamptz, add column qualified_at timestamptz, add column cancelled_at timestamptz,
  add constraint referral_code_when_active check (status in ('draft', 'cancelled') or referral_code is not null);
create type cx.referral_reward_status as enum ('proposed', 'awaiting_approval', 'approved', 'eligible', 'issued', 'blocked', 'cancelled');
create table cx.referral_rewards (
  id uuid primary key default gen_random_uuid(), referral_id uuid not null references cx.referrals(id),
  approval_threshold_policy_id uuid not null references system.business_policies(id), qualifying_event_policy_id uuid not null references system.business_policies(id),
  proposed_amount numeric(12,2) not null check (proposed_amount >= 0), currency text not null default 'USD',
  status cx.referral_reward_status not null default 'proposed', block_reason text, approval_id uuid references events.approvals(id),
  qualifying_event_id uuid references events.events(id), proposed_at timestamptz not null default now(), approval_requested_at timestamptz,
  approved_at timestamptz, qualified_at timestamptz, issued_at timestamptz, blocked_at timestamptz, created_at timestamptz not null default now(),
  unique (referral_id, approval_threshold_policy_id, qualifying_event_policy_id)
);
alter table cx.referral_rewards enable row level security;
grant select, insert on cx.referral_rewards to cx_agent_role;
create policy cx_proposes_referral_rewards on cx.referral_rewards for insert to cx_agent_role with check (status in ('proposed','awaiting_approval'));
create policy cx_reads_referral_rewards on cx.referral_rewards for select to cx_agent_role using (true);
create unique index referral_one_issuable_reward on cx.referral_rewards(referral_id) where status in ('approved', 'eligible', 'issued');

create function cx.guard_referral_reward() returns trigger language plpgsql security definer set search_path = cx, system, events, pg_catalog as $$
declare threshold numeric; qualifying_type text; referral_lead uuid; suppressed boolean; approval_ok boolean; event_ok boolean; duplicate_reward boolean; begin
  select (value_json->>'amount')::numeric into threshold from system.business_policies where id = new.approval_threshold_policy_id and policy_key = 'referral_reward_approval_threshold';
  select value_json->>'event_type' into qualifying_type from system.business_policies where id = new.qualifying_event_policy_id and policy_key = 'referral_reward_qualifying_event';
  select r.referred_lead_id, exists(select 1 from cx.contact_suppressions s join cx.customers c on c.contact_id = s.contact_id where c.id = r.referring_customer_id) into referral_lead, suppressed from cx.referrals r where r.id = new.referral_id;
  if referral_lead is null or coalesce(suppressed, false) then new.status := 'blocked'; new.block_reason := 'invalid_or_suppressed_referral_customer';
  elsif exists(select 1 from cx.referral_rewards x where x.referral_id = new.referral_id and x.id is distinct from new.id and x.status in ('approved','eligible','issued')) then new.status := 'blocked'; new.block_reason := 'duplicate_reward';
  elsif new.proposed_amount > threshold then
    select exists(select 1 from events.approvals a join core.users u on u.id = a.decided_by where a.id = new.approval_id and a.status = 'approved' and u.role = 'owner') into approval_ok;
    if not approval_ok then new.status := 'blocked'; new.block_reason := 'owner_approval_required'; end if;
  end if;
  if new.status = 'issued' then
    select exists(select 1 from events.events e where e.id = new.qualifying_event_id and e.event_type = qualifying_type and e.payload->>'lead_id' = referral_lead::text) into event_ok;
    if not event_ok then new.status := 'blocked'; new.block_reason := 'qualifying_event_not_met'; end if;
  end if;
  if new.status = 'blocked' then new.blocked_at := now(); insert into system.governance_actions(action_type, reason, event_id) values ('referral_reward_blocked', new.block_reason, new.qualifying_event_id); end if;
  return new;
end $$;
create trigger referral_reward_guard before insert or update on cx.referral_rewards for each row execute function cx.guard_referral_reward();

create view ops.completed_jobs_for_cx as
select h.job_id, h.contact_id, h.service_type, h.completed_at, h.next_due_at from ops.service_history h;
create view crm.contact_info_for_cx as
select id as contact_id, name, phone, email, address from crm.contacts;
grant select on ops.completed_jobs_for_cx, crm.contact_info_for_cx, bi.customer_ltv to cx_agent_role;
