create type events.event_status as enum ('pending','processing','processed','failed','blocked');
create type events.approval_status as enum ('pending','approved','rejected','expired');
create type events.risk_tier as enum ('low','medium','high','emergency');
create table events.events (
  id uuid primary key default gen_random_uuid(), event_type text not null, source text not null, payload jsonb not null default '{}'::jsonb,
  status events.event_status not null default 'pending', correlation_id uuid, created_at timestamptz not null default now(), processed_at timestamptz,
  constraint event_payload_has_no_pii check (not (payload ?| array['name','phone','email','address']))
);
create table events.agent_runs (
  id uuid primary key default gen_random_uuid(), agent_name text not null, event_id uuid references events.events(id), model_used text,
  input_tokens integer not null default 0 check (input_tokens >= 0), output_tokens integer not null default 0 check (output_tokens >= 0),
  cost_usd numeric(12,4) not null default 0 check (cost_usd >= 0), status events.event_status not null default 'pending',
  started_at timestamptz not null default now(), completed_at timestamptz, error_message text
);
create table events.approvals (
  id uuid primary key default gen_random_uuid(), approval_type text not null, reference_table text not null, reference_id uuid not null,
  requested_by_agent text not null, summary text not null, status events.approval_status not null default 'pending',
  risk_tier events.risk_tier not null, sla_breached_at timestamptz, decided_by uuid references core.users(id), decided_at timestamptz, created_at timestamptz not null default now()
);
create index events_pending_type_idx on events.events(status, event_type) where status = 'pending';
create index events_correlation_idx on events.events(correlation_id);
create index events_payload_idx on events.events using gin(payload);
create index agent_runs_event_idx on events.agent_runs(event_id);
create function events.enforce_event_immutability() returns trigger language plpgsql as $$
begin
  if new.id is distinct from old.id or new.event_type is distinct from old.event_type or new.source is distinct from old.source
     or new.payload is distinct from old.payload or new.correlation_id is distinct from old.correlation_id or new.created_at is distinct from old.created_at then
    raise exception 'events are immutable except for status and processed_at';
  end if;
  return new;
end $$;
create trigger events_immutable before update on events.events for each row execute function events.enforce_event_immutability();
alter table events.events enable row level security;
alter table events.agent_runs enable row level security;
alter table events.approvals enable row level security;
