-- Approved owner-completion bridge: the dashboard remains limited to approvals and kill_switch writes.
create function events.emit_owner_marked_complete() returns trigger language plpgsql security definer set search_path = events, pg_catalog as $$
begin
  if old.status is distinct from new.status
     and new.status = 'approved'
     and new.approval_type = 'job_completion'
     and new.reference_table = 'ops.jobs' then
    insert into events.events(event_type, source, payload, status, correlation_id)
    values (
      'owner_marked_complete',
      'dashboard',
      jsonb_build_object('job_id', new.reference_id, 'approval_id', new.id),
      'pending',
      new.reference_id
    );
  end if;
  return new;
end $$;
create trigger approvals_emit_owner_marked_complete
after update of status on events.approvals
for each row execute function events.emit_owner_marked_complete();

create type ops.capability_verification_status as enum ('pending', 'verified', 'expired', 'rejected');
create table ops.crew_capabilities (
  id uuid primary key default gen_random_uuid(),
  crew_id uuid not null references ops.crews(id) on delete cascade,
  capability text not null,
  certification_name text,
  certification_identifier text,
  certification_expires_at date,
  verification_status ops.capability_verification_status not null default 'pending',
  verified_at timestamptz,
  verified_by uuid references core.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (crew_id, capability, certification_identifier)
);
create index crew_capabilities_assignment_idx on ops.crew_capabilities(crew_id, capability, verification_status);
create index crew_capabilities_reporting_idx on ops.crew_capabilities(capability, verification_status, certification_expires_at);
alter table ops.crew_capabilities enable row level security;

grant select, insert, update on ops.crew_capabilities to ops_agent_role;
create policy ops_manages_crew_capabilities on ops.crew_capabilities for all to ops_agent_role using (true) with check (true);
grant select on ops.crew_capabilities to authenticated;
create policy dashboard_reads_crew_capabilities on ops.crew_capabilities for select to authenticated using (core.is_dashboard_user() and core.has_mfa());
