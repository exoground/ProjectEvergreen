#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "$0")/../.." && pwd)"
migration="$root/supabase/migrations/0013_sales_schema_boundaries.sql"
rg -q "create table crm.lead_lifecycle" "$migration"
rg -q "create table crm.lead_attribution" "$migration"
rg -q "create view cx.sales_conversation_context" "$migration"
rg -q "message_rank <= 5" "$migration"
rg -q "grant select on cx.sales_conversation_context to sales_agent_role" "$migration"
if rg -q "grant select on cx.communications to sales_agent_role" "$migration"; then exit 1; fi
echo "Sales schema-boundary test passed: lifecycle, attribution, and five-message context are isolated."
