import assert from 'node:assert/strict';
import { canPrepareOutbound, completedJobFutureRevenuePlan } from '../src/customer-success.mjs';
assert.equal(canPrepareOutbound({ contactId: 'c1', channel: 'sms', suppressions: [{ contactId: 'c1', scope: 'global' }] }), false);
assert.equal(canPrepareOutbound({ contactId: 'c1', channel: 'email', suppressions: [{ contactId: 'c1', scope: 'channel', channel: 'sms' }] }), true);
const plan = completedJobFutureRevenuePlan({ jobId: 'j1', customerId: 'c1', dueAt: '2026-12-01', isSuppressed: false });
assert.deepEqual(plan.sequences.map(item => item.campaignType), ['review_request', 'satisfaction_survey', 'retention_reminder']);
assert.equal(plan.sequences[0].maximumAttempts, 2);
assert.equal(completedJobFutureRevenuePlan({ jobId: 'j1', customerId: 'c1', isSuppressed: true }).sequences.length, 0);
console.log('Customer Success test passed: a completed job creates capped future-revenue sequences without contacting suppressed customers.');
