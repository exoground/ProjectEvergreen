create table bi.kpi_snapshots (id uuid primary key default gen_random_uuid(), period_start date not null, period_end date not null, department text not null, metrics jsonb not null default '{}', created_at timestamptz not null default now());
create table bi.forecasts (id uuid primary key default gen_random_uuid(), generated_at timestamptz not null default now(), horizon text not null, projected_revenue numeric(12,2), confidence_notes text);
create table bi.reports (id uuid primary key default gen_random_uuid(), report_type text not null, period text not null, generated_by_agent text, summary text, delivered_at timestamptz);
alter table bi.kpi_snapshots enable row level security; alter table bi.forecasts enable row level security; alter table bi.reports enable row level security;
