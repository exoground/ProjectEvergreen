-- Approved architecture clarification: the CEO's structured run audit is stored separately from directive events.
create type system.ceo_run_mode as enum ('scheduled_daily','scheduled_weekly','scheduled_monthly','targeted');
create type system.ceo_run_status as enum ('completed','degraded','escalated','failed');
create table system.ceo_run_logs (
  id uuid primary key default gen_random_uuid(),
  agent_run_id uuid not null unique references events.agent_runs(id),
  mode system.ceo_run_mode not null,
  status system.ceo_run_status not null,
  business_state_at timestamptz not null,
  checks_performed jsonb not null default '[]'::jsonb,
  directives_emitted jsonb not null default '[]'::jsonb,
  escalations jsonb not null default '[]'::jsonb,
  created_at timestamptz not null default now(),
  constraint ceo_run_log_no_pii check (
    not (checks_performed ?| array['name','phone','email','address']) and
    not (directives_emitted ?| array['name','phone','email','address']) and
    not (escalations ?| array['name','phone','email','address'])
  )
);
alter table system.ceo_run_logs enable row level security;

-- The CEO consumes a single pre-aggregated snapshot; it never reads business-domain records.
create materialized view bi.business_state as
select
  now() as generated_at,
  (select count(*) from events.approvals where status = 'pending') as open_approvals,
  (select count(*) from events.agent_runs where status = 'failed' and started_at > now() - interval '1 hour') as failed_runs_last_hour,
  coalesce((select jsonb_object_agg(agent_name, jsonb_build_object(
    'spent_usd', total_cost_usd,
    'cap_usd', budget_cap_usd,
    'ratio', case when budget_cap_usd = 0 then 0 else total_cost_usd / budget_cap_usd end
  )) from system.cost_tracking), '{}'::jsonb) as cost_to_budget,
  coalesce((select jsonb_object_agg(coalesce(payload->>'target_department', 'unrouted'), event_count)
    from (select payload, count(*) as event_count from events.events where status = 'pending' group by payload) pending), '{}'::jsonb) as department_backlog,
  coalesce((select jsonb_object_agg(department, metrics) from (
    select distinct on (department) department, metrics from bi.kpi_snapshots order by department, period_end desc, created_at desc
  ) latest), '{}'::jsonb) as rolling_kpi_delta;
create unique index business_state_singleton_idx on bi.business_state ((true));
create function bi.refresh_business_state() returns void language plpgsql security definer set search_path = bi, pg_catalog as $$
begin
  refresh materialized view bi.business_state;
end $$;

grant select on bi.business_state to ceo_role;
grant execute on function bi.refresh_business_state() to ceo_role;
grant select on events.agent_runs, events.approvals to ceo_role;
grant insert on events.agent_runs, events.approvals to ceo_role;
grant select, insert on system.ceo_run_logs to ceo_role;
grant select, insert, update on system.cost_tracking, system.health_checks to ceo_role;
grant select, update on system.agent_config to ceo_role;
grant select, insert on bi.reports to ceo_role;
create policy ceo_reads_runs on events.agent_runs for select to ceo_role using (true);
create policy ceo_records_own_run on events.agent_runs for insert to ceo_role with check (agent_name = 'ceo');
create policy ceo_reads_approvals on events.approvals for select to ceo_role using (true);
create policy ceo_requests_approval on events.approvals for insert to ceo_role with check (requested_by_agent = 'ceo');
create policy ceo_reads_business_state on bi.kpi_snapshots for select to ceo_role using (true);
create policy ceo_reads_reports on bi.reports for select to ceo_role using (true);
create policy ceo_writes_summaries on bi.reports for insert to ceo_role with check (generated_by_agent = 'ceo');
create policy ceo_reads_system_config on system.agent_config for select to ceo_role using (true);
create policy ceo_throttles_agents on system.agent_config for update to ceo_role using (true) with check (true);
create policy ceo_reads_costs on system.cost_tracking for select to ceo_role using (true);
create policy ceo_updates_costs on system.cost_tracking for update to ceo_role using (true) with check (true);
create policy ceo_reads_health on system.health_checks for select to ceo_role using (true);
create policy ceo_writes_health on system.health_checks for insert to ceo_role with check (true);
create policy ceo_writes_run_log on system.ceo_run_logs for insert to ceo_role with check (true);
create policy ceo_reads_run_log on system.ceo_run_logs for select to ceo_role using (true);
create policy dashboard_reads_ceo_run_log on system.ceo_run_logs for select to authenticated using (core.is_dashboard_user() and core.has_mfa());
grant select on system.ceo_run_logs to authenticated;
