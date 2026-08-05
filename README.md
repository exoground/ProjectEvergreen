# AI CEO workflow contract

Both workflow exports are intentionally inactive. When provisioned in n8n, they use only the `ceo_role` database credential and the `bi.business_state` materialized view.

`WF-CEO-01` runs daily at 06:00 local, with weekly and monthly synthesis schedules. `WF-CEO-02` is the event-triggered interrupt path. Both invoke the same strict control order: health, budget, then backlog. Their only outputs are typed `directive:*` events, `events.approvals` rows for owner-only decisions, limited `system.agent_config` throttles, a `bi.reports` summary, and a `system.ceo_run_logs` audit record.

No workflow has a customer channel, domain-table write, or external credential. A downstream department receiving a directive remains absent in this phase.
