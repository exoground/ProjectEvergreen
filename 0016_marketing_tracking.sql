-- Campaign keys connect published content and inbound UTM attribution without exposing leads to Marketing.
alter table marketing.campaigns add column campaign_key text unique, add column utm_campaign text unique;
alter table marketing.content_calendar add column campaign_id uuid references marketing.campaigns(id), add column published_at timestamptz, add column publication_url text;
create index content_calendar_campaign_schedule_idx on marketing.content_calendar(campaign_id, scheduled_at);

-- Replaces the initial source-only rollup with the approved no-PII attribution surface.
drop view marketing.lead_attribution;
create view marketing.lead_attribution as
select
  a.channel,
  coalesce(a.utm_source, l.source) as source,
  a.utm_medium,
  a.utm_campaign,
  a.utm_term,
  a.utm_content,
  count(*) as attributed_opportunities
from crm.lead_attribution a
join crm.leads l on l.id = a.lead_id
group by a.channel, coalesce(a.utm_source, l.source), a.utm_medium, a.utm_campaign, a.utm_term, a.utm_content;
grant select on marketing.lead_attribution to marketing_agent_role;

-- Marketing's only customer-adjacent read surface: consented job IDs, never contact data.
create view cx.approved_photo_consent_for_marketing as
select id, job_id, status, responded_at from cx.photo_consent where status = 'approved';
grant select on cx.approved_photo_consent_for_marketing to marketing_agent_role;
