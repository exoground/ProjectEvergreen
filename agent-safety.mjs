export const AGENTS = ['ceo', 'marketing', 'sales', 'operations', 'customer_success', 'business_intelligence'];

export function validateStructuredAgentOutput(output, allowedEventTypes) {
  if (!output || typeof output !== 'object' || typeof output.eventType !== 'string' || !allowedEventTypes.includes(output.eventType) || !output.payload || typeof output.payload !== 'object') {
    return { valid: false, action: 'block_and_log_schema_validation_failure' };
  }
  return { valid: true, action: 'continue' };
}

export function failureSafeDefault({ apiFailed = false, outputValid = true, optedOut = false, ownerTimedOut = false }) {
  if (optedOut) return 'suppress_outbound';
  if (!outputValid) return 'block_and_log_schema_validation_failure';
  if (ownerTimedOut) return 'hold_for_owner_or_escalate_never_proceed';
  if (apiFailed) return 'retry_with_backoff_then_emit_agent_error';
  return 'continue';
}

export function killSwitchAllows({ switches, scopes }) {
  return !scopes.some(scope => switches.all === true || switches[scope] === true);
}
