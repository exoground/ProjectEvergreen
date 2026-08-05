insert into core.roles_permissions(role, resource_schema, access_level) values
('owner','*','read'),('owner','events','write'),('owner','system','write'),('backup_approver','events','write'),
('sales_agent','crm','write'),('ops_agent','ops','write'),('marketing_agent','marketing','write'),('cx_agent','cx','write'),('bi_agent','*','read'),('governance','events','read'),('ceo_agent','events','read')
on conflict do nothing;
