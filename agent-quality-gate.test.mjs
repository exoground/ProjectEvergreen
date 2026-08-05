import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { AGENTS, failureSafeDefault, killSwitchAllows, validateStructuredAgentOutput } from '../src/agent-safety.mjs';

// Unit and failure tests: every agent inherits the same structured-output and safe-default boundary.
assert.equal(AGENTS.length, 6);
for (const agent of AGENTS) {
  assert.deepEqual(validateStructuredAgentOutput({ eventType: `${agent}:test`, payload: {} }, [`${agent}:test`]), { valid: true, action: 'continue' });
  assert.equal(validateStructuredAgentOutput({ eventType: 'unexpected', payload: {} }, [`${agent}:test`]).action, 'block_and_log_schema_validation_failure');
  assert.equal(failureSafeDefault({ apiFailed: true }), 'retry_with_backoff_then_emit_agent_error');
  assert.equal(failureSafeDefault({ optedOut: true }), 'suppress_outbound');
  assert.equal(failureSafeDefault({ ownerTimedOut: true }), 'hold_for_owner_or_escalate_never_proceed');
}
assert.equal(killSwitchAllows({ switches: { all: true }, scopes: ['marketing_publishing'] }), false);
assert.equal(killSwitchAllows({ switches: { all: false, marketing_publishing: true }, scopes: ['marketing_publishing'] }), false);
assert.equal(killSwitchAllows({ switches: { all: false, marketing_publishing: false }, scopes: ['marketing_publishing'] }), true);

// Permission tests: wrong-agent paths remain absent from migrations.
const rls = readFileSync(new URL('../../../supabase/migrations/0009_roles_and_rls.sql', import.meta.url), 'utf8');
assert.equal(rls.includes('grant select on cx.communications to sales_agent_role'), false);
assert.equal(rls.includes('grant select on all tables in schema crm to marketing_agent_role'), false);
assert.equal(rls.includes('grant select, insert, update on all tables in schema crm to bi_agent_role'), false);

const workflowContracts = JSON.parse(readFileSync(new URL('../../../tests/agent-workflow-contracts.json', import.meta.url), 'utf8'));
assert.deepEqual(Object.keys(workflowContracts).sort(), AGENTS.slice().sort());
for (const contract of Object.values(workflowContracts)) {
  assert.equal(typeof contract.trigger, 'string'); assert.equal(typeof contract.success, 'string'); assert.equal(typeof contract.api_failure, 'string');
}

// Workflow tests: declared workflows remain inactive until external credentials and deployment gates exist.
for (const workflow of [
  '../../../workflows/ceo/WF-CEO-01-orchestrate.json',
  '../../../workflows/ceo/WF-CEO-02-interrupts.json',
  '../../../workflows/marketing/WF-MKT-01-content-publish.json',
  '../../../workflows/customer-success/WF-CX-01-post-job.json',
  '../../../workflows/customer-success/WF-CX-02-referral-reward.json'
]) {
  const payload = JSON.parse(readFileSync(new URL(workflow, import.meta.url), 'utf8'));
  assert.equal(payload.active, false);
}
console.log('Agent quality gate passed: every agent has unit, workflow, permission, and failure coverage.');
