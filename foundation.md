# Project Evergreen — Phase 1 Foundation

This repository implements only the frozen foundation: Supabase schema and RLS, owner MFA authorization, an append-only event/audit spine, deterministic governance controls, and the owner kill-switch panel.

No agent, n8n workflow, prompt, external integration, webhook, dashboard approval inbox, or department automation exists in this phase. `system.agent_config.enabled` defaults to `false`; the UI exposes only the emergency control.

## Provisioning

Create the first Supabase Auth user through the Supabase dashboard, enroll a TOTP factor, then provision its matching `core.users` row and organization using the tightly held migration/admin connection. Public registration is intentionally not included.

The browser client uses the anon key only. `supabase/config.toml` exposes the RLS-protected schemas to PostgREST; it does not grant access. RLS requires both a pre-provisioned owner/backup role and an `aal2` (MFA) JWT. The database is the final access-control boundary.

## Governance contract

Governance is stop-and-escalate only. It may read `events.events` and `events.agent_runs`, log to `system.governance_actions`, and later pause a configured agent; it cannot touch domain records, approve work, or change the kill switch. The owner alone writes `system.kill_switch`.

Every future workflow must check its relevant kill-switch scope before any action. The four persisted scopes are `all`, `customer_communications`, `sales_outreach`, and `marketing_publishing`. Activations apply immediately; deactivation requires a browser confirmation and is audit-logged by a database trigger.
