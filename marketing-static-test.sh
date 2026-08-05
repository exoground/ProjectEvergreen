#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "$0")/../.." && pwd)"
migration="$root/supabase/migrations/0016_marketing_tracking.sql"
node_bin="${NODE_BIN:-node}"
rg -q "create view marketing.lead_attribution" "$migration"
rg -q "attributed_opportunities" "$migration"
rg -q "create view cx.approved_photo_consent_for_marketing" "$migration"
rg -q "status = 'approved'" "$migration"
"$node_bin" "$root/packages/domain-lib/test/marketing.test.mjs"
"$node_bin" -e "JSON.parse(require('fs').readFileSync('workflows/marketing/WF-MKT-01-content-publish.json'));"
echo "Marketing static test passed: approved content produces measurable attribution without raw lead access."
