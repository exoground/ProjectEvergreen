export function planMeasurableCampaign({ campaignKey, channel, utmCampaign, contentType, approvedCalendarSlot, consentApproved = false }) {
  if (!approvedCalendarSlot) return { status: 'approval_required', reason: 'new_content_format_or_campaign' };
  if (contentType === 'before_after' && !consentApproved) return { status: 'blocked', reason: 'photo_consent_not_approved' };
  return {
    status: 'scheduled',
    content: { campaignKey, channel, utmCampaign, contentType, illustrative: contentType === 'illustrative' },
    tracking: { channel, utmCampaign, eventType: 'marketing_opportunity_attributed' }
  };
}
