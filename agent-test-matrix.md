# Agent quality gate

Every agent must pass these four test classes before activation. The shared executable gate is `packages/domain-lib/test/agent-quality-gate.test.mjs`; agent-specific tests extend it as each runtime implementation lands.

| Agent | Unit | Workflow | Permission | Failure |
| --- | --- | --- | --- | --- |
| AI CEO | Health → budget → backlog ordering | Cron and interrupt contracts | No domain-schema access | Provider failure retries once; malformed output blocks; owner timeout escalates/holds |
| Marketing | Consent and approved-calendar guard | Publish contract/attribution event | No raw CRM/customer data | Channel API backoff; malformed content blocks; suppression is irrelevant because no named-lead outreach |
| Sales | Scoring/state transition once implemented | Inbound lead → approval contract | No direct communication-history read | API retry; malformed score blocks; STOP suppresses; stale approval holds |
| Operations | Assignment/completion transition once implemented | `job_ready_to_schedule` and owner-completion contract | No raw leads/customer history | Calendar retry; malformed assignment blocks; owner timeout leaves job incomplete |
| Customer Success | Suppression/capped sequence guard | `job_closed` and referral-reward contracts | Sole history reader; outbound peers read suppression only | API retry; malformed reply blocks; opt-out suppresses; reward approval timeout holds |
| BI | Rollup calculation once implemented | Scheduled rollup contract | Read-only cross-schema access | Refresh failure produces degraded report; malformed analysis blocks; no customer outreach |

Failure rules are uniform: no malformed AI output becomes an action, opt-outs always win, and owner inaction never turns into an autonomous financial or customer-facing commitment.
