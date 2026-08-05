import assert from 'node:assert/strict';
import { coordinateCeoRun } from '../src/ceo-orchestrator.mjs';

const result = coordinateCeoRun({
  failedRunsLastHour: 0, openApprovals: 0, systemCostRatio: 0.4,
  costToBudget: { sales: { spent_usd: 101, cap_usd: 100, ratio: 1.01 } },
  departmentBacklog: { sales: 3 }
});
assert.deepEqual(result.checks, ['health', 'budget', 'backlog']);
assert.equal(result.throttles[0].agentName, 'sales');
assert.equal(result.directives.every(item => item.eventType.startsWith('directive:')), true);
assert.equal(result.approvals.length, 0);
assert.equal(Object.hasOwn(result, 'businessAction'), false);

const weather = coordinateCeoRun({ failedRunsLastHour: 0, systemCostRatio: 0 }, { trigger: 'severe_weather_alert' });
assert.deepEqual(weather.directives.map(item => item.targetDepartment), ['marketing', 'operations']);
const config = coordinateCeoRun({ failedRunsLastHour: 0, systemCostRatio: 0, systemChangeRequests: [{ type: 'model_change' }] });
assert.equal(config.approvals[0].approvalType, 'model_change');

const failed = coordinateCeoRun({ failedRunsLastHour: 1 });
assert.deepEqual(failed.checks, ['health']);
assert.equal(failed.approvals[0].riskTier, 'emergency');
console.log('AI CEO coordination test passed: decisions are directives, throttles, and approvals only.');
