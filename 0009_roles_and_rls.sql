-- Named roles are NOLOGIN: future n8n credentials assume only the department role they need.
do $$ begin
  create role sales_agent_role nologin; create role ops_agent_role nologin; create role marketing_agent_role nologin;
  create role cx_agent_role nologin; create role bi_agent_role nologin; create role governance_role nologin;
  create role ceo_role nologin; create role dashboard_role nologin; create role migration_role nologin;
exception when duplicate_object then null; end $$;

-- The dashboard is read-only except approvals and the owner-operated kill switch.
grant usage on schema core, events, crm, ops, marketing, cx, bi, system to authenticated;
grant select on core.users, core.organizations, core.roles_permissions to authenticated;
grant select on events.events, events.agent_runs, events.approvals to authenticated;
grant update on events.approvals to authenticated;
grant select on all tables in schema crm, ops, marketing, cx, bi, system to authenticated;
grant update on system.kill_switch to authenticated;
create policy dashboard_reads_events on events.events for select to authenticated using (core.is_dashboard_user() and core.has_mfa());
create policy dashboard_reads_runs on events.agent_runs for select to authenticated using (core.is_dashboard_user() and core.has_mfa());
create policy dashboard_reads_approvals on events.approvals for select to authenticated using (core.is_dashboard_user() and core.has_mfa());
create policy owner_decides_approvals on events.approvals for update to authenticated using (core.is_owner() and core.has_mfa()) with check (core.is_owner() and core.has_mfa());
create policy backup_decides_high_or_less on events.approvals for update to authenticated using (core.current_app_role() = 'backup_approver' and core.has_mfa() and risk_tier in ('low','medium','high')) with check (core.current_app_role() = 'backup_approver' and core.has_mfa() and risk_tier in ('low','medium','high'));
create policy dashboard_reads_killswitch on system.kill_switch for select to authenticated using (core.is_dashboard_user() and core.has_mfa());
create policy owner_writes_killswitch on system.kill_switch for update to authenticated using (core.is_owner() and core.has_mfa()) with check (core.is_owner() and core.has_mfa());
create policy dashboard_reads_governance on system.governance_actions for select to authenticated using (core.is_dashboard_user() and core.has_mfa());

-- Explicit read-only dashboard policies across all department tables.
do $$ declare t text; begin
  foreach t in array array['crm.contacts','crm.leads','crm.estimates','crm.follow_ups','ops.crews','ops.subcontractors','ops.jobs','ops.equipment','ops.work_orders','marketing.campaigns','marketing.content_calendar','marketing.seo_tracking','marketing.competitor_snapshots','cx.customers','cx.reviews','cx.referrals','cx.satisfaction_surveys','cx.communications','cx.photo_consent','bi.kpi_snapshots','bi.forecasts','bi.reports','system.agent_config','system.cost_tracking','system.health_checks','system.redaction_requests','system.service_catalog'] loop
    execute format('create policy dashboard_read_only on %s for select to authenticated using (core.is_dashboard_user() and core.has_mfa())', t);
  end loop;
end $$;

revoke update, delete on events.events, events.agent_runs from anon, authenticated;
revoke all on all tables in schema events, crm, ops, marketing, cx, bi, system from anon;

-- Department credentials are future n8n-only identities. Policies exist now, but no credential or workflow is created in this phase.
grant usage on schema events, crm, ops, marketing, cx, bi, system to sales_agent_role, ops_agent_role, marketing_agent_role, cx_agent_role, bi_agent_role, governance_role, ceo_role;
grant select, insert on events.events to sales_agent_role, ops_agent_role, marketing_agent_role, cx_agent_role, bi_agent_role, governance_role, ceo_role;
grant select on events.agent_runs to governance_role, bi_agent_role;
create policy agent_event_read_sales on events.events for select to sales_agent_role using (true);
create policy agent_event_emit_sales on events.events for insert to sales_agent_role with check (true);
create policy agent_event_read_ops on events.events for select to ops_agent_role using (true);
create policy agent_event_emit_ops on events.events for insert to ops_agent_role with check (true);
create policy agent_event_read_marketing on events.events for select to marketing_agent_role using (true);
create policy agent_event_emit_marketing on events.events for insert to marketing_agent_role with check (true);
create policy agent_event_read_cx on events.events for select to cx_agent_role using (true);
create policy agent_event_emit_cx on events.events for insert to cx_agent_role with check (true);
create policy agent_event_read_bi on events.events for select to bi_agent_role using (true);
create policy agent_event_emit_bi on events.events for insert to bi_agent_role with check (true);
create policy agent_event_read_governance on events.events for select to governance_role using (true);
create policy agent_event_emit_governance on events.events for insert to governance_role with check (true);
create policy agent_event_read_ceo on events.events for select to ceo_role using (true);
create policy agent_event_emit_ceo on events.events for insert to ceo_role with check (true);
create policy governance_reads_runs on events.agent_runs for select to governance_role using (true);
create policy bi_reads_runs on events.agent_runs for select to bi_agent_role using (true);

grant select, insert, update on all tables in schema crm to sales_agent_role;
grant select, insert, update on all tables in schema ops to ops_agent_role;
grant select, insert, update on all tables in schema marketing to marketing_agent_role;
grant select, insert, update on all tables in schema cx to cx_agent_role;
create policy sales_crm on crm.contacts for all to sales_agent_role using (true) with check (true);
create policy sales_leads on crm.leads for all to sales_agent_role using (true) with check (true);
create policy sales_estimates on crm.estimates for all to sales_agent_role using (true) with check (true);
create policy sales_follow_ups on crm.follow_ups for all to sales_agent_role using (true) with check (true);
create policy ops_crews on ops.crews for all to ops_agent_role using (true) with check (true);
create policy ops_subcontractors on ops.subcontractors for all to ops_agent_role using (true) with check (true);
create policy ops_jobs on ops.jobs for all to ops_agent_role using (true) with check (true);
create policy ops_equipment on ops.equipment for all to ops_agent_role using (true) with check (true);
create policy ops_work_orders on ops.work_orders for all to ops_agent_role using (true) with check (true);
create policy marketing_campaigns on marketing.campaigns for all to marketing_agent_role using (true) with check (true);
create policy marketing_content on marketing.content_calendar for all to marketing_agent_role using (true) with check (true);
create policy marketing_seo on marketing.seo_tracking for all to marketing_agent_role using (true) with check (true);
create policy marketing_competitors on marketing.competitor_snapshots for all to marketing_agent_role using (true) with check (true);
create policy cx_customers on cx.customers for all to cx_agent_role using (true) with check (true);
create policy cx_reviews on cx.reviews for all to cx_agent_role using (true) with check (true);
create policy cx_referrals on cx.referrals for all to cx_agent_role using (true) with check (true);
create policy cx_surveys on cx.satisfaction_surveys for all to cx_agent_role using (true) with check (true);
create policy cx_communications on cx.communications for all to cx_agent_role using (true) with check (true);
create policy cx_photo_consent on cx.photo_consent for all to cx_agent_role using (true) with check (true);

-- The two documented shared-log exceptions.
grant insert on cx.communications to sales_agent_role, ops_agent_role;
create policy sales_emits_communications on cx.communications for insert to sales_agent_role with check (true);
create policy ops_emits_communications on cx.communications for insert to ops_agent_role with check (true);
grant insert on cx.photo_consent to ops_agent_role;
create policy ops_emits_photo_consent on cx.photo_consent for insert to ops_agent_role with check (true);

-- BI's documented cross-schema read exception, and Governance's deliberately narrow write surface.
grant select on all tables in schema crm, ops, marketing, cx, bi, system to bi_agent_role;
do $$ declare t text; begin
  foreach t in array array['crm.contacts','crm.leads','crm.estimates','crm.follow_ups','ops.crews','ops.subcontractors','ops.jobs','ops.equipment','ops.work_orders','marketing.campaigns','marketing.content_calendar','marketing.seo_tracking','marketing.competitor_snapshots','cx.customers','cx.reviews','cx.referrals','cx.satisfaction_surveys','cx.communications','cx.photo_consent','bi.kpi_snapshots','bi.forecasts','bi.reports','system.agent_config','system.cost_tracking','system.health_checks','system.governance_actions','system.kill_switch','system.redaction_requests','system.service_catalog'] loop
    execute format('create policy bi_cross_schema_read on %s for select to bi_agent_role using (true)', t);
  end loop;
end $$;
grant select, insert on system.governance_actions to governance_role;
create policy governance_reads_own_log on system.governance_actions for select to governance_role using (true);
create policy governance_writes_own_log on system.governance_actions for insert to governance_role with check (true);
grant select, update on system.agent_config to governance_role;
create policy governance_reads_agent_config on system.agent_config for select to governance_role using (true);
create policy governance_pauses_agent on system.agent_config for update to governance_role using (true) with check (true);
grant select on system.kill_switch to sales_agent_role, ops_agent_role, marketing_agent_role, cx_agent_role, bi_agent_role, governance_role, ceo_role;
create policy agent_reads_kill_switch on system.kill_switch for select to sales_agent_role, ops_agent_role, marketing_agent_role, cx_agent_role, bi_agent_role, governance_role, ceo_role using (true);
revoke update, delete on events.events, events.agent_runs from sales_agent_role, ops_agent_role, marketing_agent_role, cx_agent_role, bi_agent_role, governance_role, ceo_role;
