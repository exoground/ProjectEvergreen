# Project Evergreen — phase completion report

Date: 2026-08-04

## Status

Repository implementation and clean automated validation are complete. Two release-gate tasks remain externally blocked: applying migrations to an empty staging database and creating a Git commit. The workspace has no writable Git metadata, no Supabase CLI, and no running Docker daemon.

## Features implemented

- Supabase/Postgres foundation with Auth-oriented owner roles, MFA-aware RLS, default-deny access, append-only events, approvals, governance actions, and kill switches.
- AI CEO coordination contract: health → budget → backlog, scheduled/interrupt workflow contracts, throttling, approval routing, and structured run logs.
- Sales schema boundaries: lifecycle state, attribution, and a five-message context view without direct communication-history access.
- Operations schema boundaries: crew capabilities and owner completion through `approvals → owner_marked_complete` event.
- Customer Success: suppression, service history/cadence, capped outreach, typed business policies, referral/reward guardrails, and referral policy-version references.
- Marketing: consent-filtered media access, campaign/content tracking, no-PII attribution, and inactive publishing contracts.
- Cross-agent quality gate plus four side-effect-free business simulations.

## Migrations added

`0001_core_schema.sql` through `0016_marketing_tracking.sql`, including the approved CEO run-log, Sales, Operations, Customer Success, policy, referral-reward, and Marketing additions.

## Workflows added

- CEO: scheduled coordination and interrupt contracts.
- Marketing: approved content publishing contract.
- Customer Success: completed-job flywheel and referral-reward contracts.

All workflow artifacts remain inactive. Marketing and Customer Success contracts include their required kill-switch preflight checks; CEO checks the global `all` scope.

## Tests executed from a clean temporary copy

- Foundation, CEO, Sales boundary, Operations boundary, Customer Success, and Marketing tests.
- Agent quality gate: unit, workflow, permission, and failure contracts for all six agents.
- Business validation A: storm event.
- Business validation B: high-value lead.
- Business validation C: angry customer.
- Business validation D: abnormal Sales agent.

## Test results

All executed tests passed.

- Emergency-stop validation passed at contract level: global and scoped stops deny the relevant Marketing and Customer Success workflows before preparation/publishing, and the CEO checks the global stop.
- Governance-pause validation passed: abnormal Sales activity produces a paused agent state, Emergency owner alert, and no automatic recovery.
- Repository scan passed: no committed local filesystem paths, mock credentials, secrets, or sample customer PII were found.

## Known limitations

- Database migrations have not been executed against an empty local or staging database. Docker is installed but its daemon is not running; Supabase CLI is unavailable.
- RLS checks are static/contract checks only; live PostgreSQL role-denial integration tests remain outstanding.
- Dashboard dependencies were not installed, so a Next.js build/typecheck was not run.
- Workflow files are contracts/templates, not imported n8n workflows; no external credentials are configured.
- This workspace is not a writable Git repository, so no commit was created.

## Remaining operational setup

Follow [the staging deployment runbook](../docs/staging-deployment.md) to provision a dedicated staging Supabase project, apply migrations, run live RLS tests, import inactive workflows, and conduct synthetic kill-switch tests. Do not add production credentials or enable public/customer-facing actions.

## Architecture conflicts and approved resolutions

- CEO run logging: approved dedicated `system.ceo_run_logs` table.
- Sales conversation context: approved five-message read-only context view; no direct `cx.communications` access.
- Sales lifecycle: approved separate operational lifecycle table; existing lead outcome enum retained.
- Sales attribution: approved dedicated CRM attribution table; lead source retained as summary.
- Operations completion: approved existing `approvals` pathway plus database event trigger; no third dashboard write target.
- Operations specialties: approved normalized `ops.crew_capabilities`.
- Customer opt-outs: approved `cx.contact_suppressions` with global override.
- Retention: approved normalized service history and maintenance cadence model.
- Outreach caps: approved `cx.outreach_sequences`, leaving communications as interaction history.
- Referral rewards: approved `cx.referral_rewards` linked to referral identity and policy versions.
- Business governance: approved typed, versioned `system.business_policies` table.

## Recommended checkpoint tag

`v0.1.0-alpha.1` — pre-production architecture implementation checkpoint. Promote only after the outstanding staging migration, live RLS, dashboard build, and Git-release checks pass.
