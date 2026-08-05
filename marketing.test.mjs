import assert from 'node:assert/strict';
import { planMeasurableCampaign } from '../src/marketing.mjs';
assert.equal(planMeasurableCampaign({ campaignKey: 'storm-2026', channel: 'meta', utmCampaign: 'storm-2026', contentType: 'before_after', approvedCalendarSlot: true }).status, 'blocked');
const plan = planMeasurableCampaign({ campaignKey: 'storm-2026', channel: 'meta', utmCampaign: 'storm-2026', contentType: 'storm_response', approvedCalendarSlot: true });
assert.equal(plan.status, 'scheduled');
assert.equal(plan.tracking.eventType, 'marketing_opportunity_attributed');
assert.equal(Object.hasOwn(plan, 'lead'), false);
console.log('Marketing test passed: approved content creates measurable attribution without raw lead access.');
