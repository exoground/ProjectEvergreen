export function canPrepareOutbound({ suppressions = [], contactId, channel }) {
  return !suppressions.some(item => item.contactId === contactId && (item.scope === 'global' || (item.scope === 'channel' && item.channel === channel)));
}

export function completedJobFutureRevenuePlan({ jobId, customerId, dueAt, isSuppressed }) {
  if (isSuppressed) return { sequences: [], reason: 'suppressed' };
  const sequences = [
    { jobId, customerId, campaignType: 'review_request', maximumAttempts: 2 },
    { jobId, customerId, campaignType: 'satisfaction_survey', maximumAttempts: 1 }
  ];
  if (dueAt) sequences.push({ jobId, customerId, campaignType: 'retention_reminder', maximumAttempts: 1, nextEligibleContactAt: dueAt });
  return { sequences };
}
