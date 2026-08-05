#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "$0")/../.." && pwd)"
test -f "$root/supabase/migrations/0009_roles_and_rls.sql"
test -f "$root/apps/dashboard/app/emergency-control/page.tsx"
rg -q "enable row level security" "$root/supabase/migrations"
rg -q "create table events.events" "$root/supabase/migrations/0002_events_schema.sql"
rg -q "event_payload_has_no_pii" "$root/supabase/migrations/0002_events_schema.sql"
rg -q "create table system.kill_switch" "$root/supabase/migrations/0008_system_schema.sql"
rg -q "Governance may change only enabled and concurrency_limit" "$root/supabase/migrations/0008_system_schema.sql"
rg -q "('all'),('customer_communications'),('sales_outreach'),('marketing_publishing')" "$root/supabase/migrations/0008_system_schema.sql"
rg -q "governance_pauses_agent" "$root/supabase/migrations/0009_roles_and_rls.sql"
if rg -n "enabled boolean not null default true" "$root/supabase/migrations"; then exit 1; fi
if rg -n "workflows/|ANTHROPIC_API_KEY|webhook-" "$root/apps" "$root/packages/domain-lib/src"; then exit 1; fi
echo "Foundation static test passed: zero agents are enabled or implemented."
