export const SYSTEM_BUDGET_SOFT_CAP = 0.8;
export const SYSTEM_BUDGET_HARD_CAP = 1;

/**
 * Pure coordinator: it returns event/approval/config intents only. It never invokes a department,
 * customer channel, CRM record, or external API.
 */
export function coordinateCeoRun(state, { mode = 'scheduled_daily', trigger = 'cron' } = {}) {
  const output = { mode, trigger, checks: [], directives: [], approvals: [], throttles: [], summary: { status: 'completed', flagged: [] } };
  output.checks.push('health');
  if (state.failedRunsLastHour > 0 || state.criticalFailure) {
    output.summary.status = 'escalated';
    output.approvals.push(approval('critical_system_failure', 'emergency', 'A critical system health failure requires owner attention.'));
    return output;
  }

  output.checks.push('budget');
  const costs = Object.entries(state.costToBudget ?? {});
  const systemRatio = state.systemCostRatio ?? aggregateRatio(costs.map(([, cost]) => cost));
  for (const [agentName, cost] of costs) {
    if (cost.ratio >= 1) {
      output.throttles.push({ agentName, enabled: false, reason: 'hard_budget_cap' });
      output.directives.push(directive('directive:pause', agentName, 'hard_budget_cap'));
      output.summary.flagged.push(`${agentName} reached its budget cap`);
    } else if (cost.ratio >= SYSTEM_BUDGET_SOFT_CAP) {
      output.throttles.push({ agentName, concurrencyLimit: 0, reason: 'near_budget_cap' });
      output.directives.push(directive('directive:throttle', agentName, 'near_budget_cap'));
    }
  }
  if (systemRatio >= SYSTEM_BUDGET_HARD_CAP) {
    output.approvals.push(approval('system_budget_hard_cap', 'emergency', 'System-wide budget hard cap reached; non-critical work is paused.'));
    output.directives.push(directive('directive:pause_non_critical', 'all', 'system_budget_hard_cap'));
    output.summary.status = 'escalated';
    return output;
  }
  if (systemRatio >= SYSTEM_BUDGET_SOFT_CAP) output.summary.flagged.push('System-wide budget soft cap reached');

  // Interrupts still produce only cross-department event contracts or owner-facing approvals.
  if (trigger === 'severe_weather_alert') {
    output.directives.push(directive('directive:reprioritize', 'marketing', 'severe_weather_alert'));
    output.directives.push(directive('directive:reprioritize', 'operations', 'severe_weather_alert'));
  }
  if (trigger === 'negative_review_flagged') {
    output.approvals.push(approval('negative_review_flagged', 'high', 'Governance blocked an automated reply; owner review is required.'));
  }
  if (trigger === 'approval_stale') output.summary.flagged.push('An approval has remained unresolved for more than 48 hours');

  for (const change of state.systemChangeRequests ?? []) {
    if (['permanent_disable', 'budget_cap_increase', 'model_change'].includes(change.type)) {
      output.approvals.push(approval(change.type, 'high', `Owner approval required for ${change.type}.`));
    }
  }

  output.checks.push('backlog');
  for (const [department, count] of Object.entries(state.departmentBacklog ?? {})) {
    if (count > 0 && department !== 'unrouted') output.directives.push(directive('directive:reprioritize', department, 'pending_backlog'));
  }
  if (state.openApprovals > 0) output.summary.flagged.push(`${state.openApprovals} approval(s) open`);
  return output;
}

function aggregateRatio(costs) {
  const spent = costs.reduce((total, cost) => total + Number(cost.spent_usd ?? 0), 0);
  const cap = costs.reduce((total, cost) => total + Number(cost.cap_usd ?? 0), 0);
  return cap === 0 ? 0 : spent / cap;
}
function directive(eventType, department, reason) { return { eventType, targetDepartment: department, payload: { reason } }; }
function approval(type, riskTier, summary) { return { approvalType: type, riskTier, summary }; }
