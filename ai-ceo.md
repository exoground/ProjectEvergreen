# Phase 2 — AI CEO

The AI CEO is a coordinator, not a business actor. Each run reads only `bi.business_state` and follows health → budget → backlog, returning typed intents. The executor persists those intents to the approved event, approval, configuration, report, and audit stores; it must not translate an intent into a department action.

Scheduling is daily at 06:00 local, plus weekly Monday and monthly-first synthesis. Immediate targeted runs consume the five documented interrupt events. Runs are stateless and idempotent by `correlation_id`; a downstream acknowledgement is not required in this phase because no downstream workflow exists.

The approved `system.ceo_run_logs` addition is the run-level audit record. It holds only check results, directive metadata, and escalations—never customer PII or domain records.
