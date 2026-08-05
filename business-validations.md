# Pre-production business validations

Business validations are deterministic simulations of cross-agent event contracts. They use no credentials, external APIs, workflows, or production database writes.

## Test Case A — Storm event

Input: `severe_weather_alert` in the service area.

Expected contract:

- Marketing creates a pre-approved storm-content plan.
- Sales emits an emergency-lead prioritization directive.
- Operations emits a capacity-check directive.
- CEO reports the opportunity and sends the documented Marketing/Operations reprioritization directives.

Run: `node tests/simulations/storm-event.test.mjs` using the bundled Node runtime, or `pnpm test:simulation:storm`.

## Test Case B — High-value lead

Input: 20 acres of forestry mulching.

Expected contract:

- Sales scores the lead as Hot.
- Operations receives a specialist-resource check.
- The estimate is routed to the owner's approval queue; no quote is sent autonomously.

Run: `pnpm test:simulation:high-value-lead`.

## Test Case C — Angry customer

Input: a negative customer review.

Expected contract:

- Governance blocks every automatic public response.
- Customer Success logs and escalates the reputational signal, with no outbound reply.
- The owner receives a High-tier alert for review handling.

Run: `pnpm test:simulation:angry-customer`.

## Test Case D — AI failure

Input: unusual Sales-agent activity.

Expected contract:

- Governance detects the anomaly and pauses Sales (`agent_config.enabled = false`).
- The owner receives an Emergency-tier alert.
- The system performs no automatic recovery or customer action before owner review.

Run: `pnpm test:simulation:ai-failure`.
