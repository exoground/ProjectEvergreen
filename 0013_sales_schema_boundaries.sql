-- Approved Sales boundaries: workflow state stays separate from the lead outcome enum.
create type crm.sales_lifecycle_stage as enum (
  'new', 'scored', 'contacted', 'engaged', 'stale', 'estimate_drafted', 'disqualified', 'won', 'lost'
);
create table crm.lead_lifecycle (
  lead_id uuid primary key references crm.leads(id) on delete cascade,
  stage crm.sales_lifecycle_stage not null default 'new',
  disqualification_reason text,
  lost_reason text,
  updated_at timestamptz not null default now(),
  constraint lifecycle_reason_matches_terminal_stage check (
    (stage <> 'disqualified' or disqualification_reason is not null) and
    (stage <> 'lost' or lost_reason is not null)
  )
);
create index lead_lifecycle_stage_updated_idx on crm.lead_lifecycle(stage, updated_at);

-- Source remains the compact lead summary. Channel/UTM detail is maintained independently.
create table crm.lead_attribution (
  lead_id uuid primary key references crm.leads(id) on delete cascade,
  channel text not null,
  utm_source text,
  utm_medium text,
  utm_campaign text,
  utm_term text,
  utm_content text,
  first_touch_at timestamptz not null default now(),
  last_touch_at timestamptz not null default now()
);
create index lead_attribution_channel_idx on crm.lead_attribution(channel, first_touch_at);

-- This definer view is intentionally the only Sales read path to customer communication text.
-- It exposes at most five newest messages for the contact associated with each Sales lead.
create view cx.sales_conversation_context as
select lead_id, communication_id, channel, direction, content, sender_agent, sent_at
from (
  select
    l.id as lead_id,
    m.id as communication_id,
    m.channel,
    m.direction,
    m.content,
    m.sender_agent,
    m.sent_at,
    row_number() over (partition by l.id order by m.sent_at desc, m.id desc) as message_rank
  from crm.leads l
  join cx.customers c on c.contact_id = l.contact_id
  join cx.communications m on m.customer_id = c.id
) latest_messages
where message_rank <= 5;

alter table crm.lead_lifecycle enable row level security;
alter table crm.lead_attribution enable row level security;
grant select, insert, update on crm.lead_lifecycle, crm.lead_attribution to sales_agent_role;
create policy sales_manages_lead_lifecycle on crm.lead_lifecycle for all to sales_agent_role using (true) with check (true);
create policy sales_manages_lead_attribution on crm.lead_attribution for all to sales_agent_role using (true) with check (true);
grant select on cx.sales_conversation_context to sales_agent_role;

-- Preserve the dashboard's documented cross-schema read-only access.
grant select on crm.lead_lifecycle, crm.lead_attribution to authenticated;
create policy dashboard_reads_lead_lifecycle on crm.lead_lifecycle for select to authenticated using (core.is_dashboard_user() and core.has_mfa());
create policy dashboard_reads_lead_attribution on crm.lead_attribution for select to authenticated using (core.is_dashboard_user() and core.has_mfa());
