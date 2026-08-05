create view marketing.lead_attribution with (security_invoker = true) as select source, count(*) as lead_count from crm.leads group by source;
create view crm.job_priority with (security_invoker = true) as select id as job_id, priority_score from crm.leads;
create view bi.customer_ltv as select c.id as customer_id, c.segment, coalesce(sum(e.total), 0) as ltv from cx.customers c left join crm.leads l on l.contact_id = c.contact_id left join crm.estimates e on e.lead_id = l.id group by c.id, c.segment;
