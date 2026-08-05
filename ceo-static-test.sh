#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "$0")/../.." && pwd)"
node_bin="${NODE_BIN:-node}"
test -f "$root/supabase/migrations/0012_ceo_orchestration.sql"
test -f "$root/workflows/ceo/WF-CEO-01-orchestrate.json"
rg -q "create table system.ceo_run_logs" "$root/supabase/migrations/0012_ceo_orchestration.sql"
rg -q "create materialized view bi.business_state" "$root/supabase/migrations/0012_ceo_orchestration.sql"
rg -q "refresh_business_state" "$root/supabase/migrations/0012_ceo_orchestration.sql"
rg -U -q "health[\s\S]*budget[\s\S]*backlog" "$root/packages/domain-lib/src/ceo-orchestrator.mjs"
"$node_bin" "$root/packages/domain-lib/test/ceo-orchestrator.test.mjs"
"$node_bin" -e "for (const f of ['workflows/ceo/WF-CEO-01-orchestrate.json','workflows/ceo/WF-CEO-02-interrupts.json']) JSON.parse(require('fs').readFileSync(f));"
echo "AI CEO static test passed: orchestration produces no business actions."
