import { coordinateCeoRun } from './ceo-orchestrator.mjs';
import { planMeasurableCampaign } from './marketing.mjs';

/** Simulations are pure: they model expected event contracts and never invoke a real workflow or API. */
export function simulateStormEvent({ serviceArea, availableCrewCapacity, emergencyLeadCount }) {
  const marketing = planMeasurableCampaign({
    campaignKey: 'storm-response', channel: 'meta', utmCampaign: 'storm-response', contentType: 'storm_response', approvedCalendarSlot: true
  });
  const ceo = coordinateCeoRun({ failedRunsLastHour: 0, systemCostRatio: 0, departmentBacklog: {} }, { trigger: 'severe_weather_alert' });
  return {
    input: { eventType: 'severe_weather_alert', serviceArea },
    marketing: { action: marketing.status === 'scheduled' ? 'create_storm_content' : 'blocked', campaign: marketing.content },
    sales: { action: 'prioritize_emergency_leads', count: emergencyLeadCount, eventType: 'directive:prioritize_emergency_leads' },
    operations: { action: 'check_capacity', availableCrewCapacity, eventType: 'directive:check_storm_capacity' },
    ceo: { action: 'report_opportunity', directives: ceo.directives, opportunity: { serviceArea, emergencyLeadCount, availableCrewCapacity } },
    sideEffects: []
  };
}

export function simulateHighValueLead({ acreage, serviceType, availableSpecialistCapacity }) {
  const highValue = serviceType === 'forestry_mulching' && acreage >= 20;
  const qualificationScore = highValue ? 92 : 50;
  return {
    input: { acreage, serviceType },
    sales: { qualificationScore, band: qualificationScore >= 80 ? 'hot' : 'warm', action: 'prioritize_estimate' },
    operations: { action: 'check_resources', requiredCapability: 'forestry_mulching', availableSpecialistCapacity },
    quote: {
      action: 'request_owner_approval',
      approval: { approvalType: 'estimate', referenceTable: 'crm.estimates', riskTier: 'medium' }
    },
    sideEffects: []
  };
}

export function simulateAngryCustomer({ reviewId, customerId }) {
  return {
    input: { eventType: 'negative_review_flagged', reviewId, customerId },
    governance: { action: 'block_automatic_public_response', governanceAction: 'outbound_message_blocked' },
    customerSuccess: { action: 'create_escalation', eventType: 'negative_review_flagged', outboundResponse: 'none' },
    owner: { action: 'receive_urgent_alert', approval: { approvalType: 'negative_review', riskTier: 'high' } },
    sideEffects: []
  };
}

export function simulateSalesAnomaly({ anomalyType = 'output_outside_expected_shape', salesAgent = 'sales' } = {}) {
  return {
    input: { eventType: 'agent_anomaly_detected', agent: salesAgent, anomalyType },
    governance: { action: 'detect_anomaly_and_pause_agent', targetAgent: salesAgent, configChange: { enabled: false }, governanceAction: 'agent_paused' },
    owner: { action: 'receive_urgent_alert', approval: { approvalType: 'agent_anomaly', riskTier: 'emergency' } },
    recovery: 'none_until_owner_review',
    sideEffects: []
  };
}
