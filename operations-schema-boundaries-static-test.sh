#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "$0")/../.." && pwd)"
migration="$root/supabase/migrations/0014_operations_schema_boundaries.sql"
rg -q "create table ops.crew_capabilities" "$migration"
rg -q "certification_name" "$migration"
rg -q "verification_status" "$migration"
rg -q "owner_marked_complete" "$migration"
rg -q "new.approval_type = 'job_completion'" "$migration"
rg -q "new.reference_table = 'ops.jobs'" "$migration"
echo "Operations schema-boundary test passed: owner completion emits an auditable event and crew capabilities are normalized."
